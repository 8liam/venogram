// Life for the test stage, so that the glass has something real to show: three helper processes that use some CPU,
// open files in /tmp/venogram-stage/files, and connections. All of it is made here and holds nothing of the person's.
// SIGUSR1 opens one more file and one more connection. With "online" the connections go to five public web servers,
// which get one ordinary page request a second. Without it they stay on this Mac.
#import <Foundation/Foundation.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

static NSMutableArray *held; static dispatch_queue_t work;

static void openFile(NSString *name) {
    NSString *dir = @"/tmp/venogram-stage/files", *path = [dir stringByAppendingPathComponent:name];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    [@"synthetic\n" writeToFile:path atomically:NO encoding:NSUTF8StringEncoding error:nil];
    NSFileHandle *h = [NSFileHandle fileHandleForReadingAtPath:path]; if (h) [held addObject:h];
}
// Both ends of a loopback connection, with BYTES sent through it eight times a second.
static void connectHere(int bytes) {
    int l = socket(AF_INET, SOCK_STREAM, 0), c = socket(AF_INET, SOCK_STREAM, 0); struct sockaddr_in a = {.sin_len = sizeof a, .sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK)}; socklen_t n = sizeof a;
    if (bind(l, (void *)&a, n) || listen(l, 1) || getsockname(l, (void *)&a, &n) || connect(c, (void *)&a, n)) { perror("loopback"); exit(1); }
    int s = accept(l, NULL, NULL); close(l);
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, work); dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC / 8, 0);
    dispatch_source_set_event_handler(t, ^{ char b[4096] = {0}; if (send(c, b, bytes, 0) > 0) recv(s, b, sizeof b, 0); }); dispatch_resume(t); [held addObject:t];
}
static void connectOut(NSString *host) {
    static NSURLSession *web; if (!web) { NSURLSessionConfiguration *k = NSURLSessionConfiguration.ephemeralSessionConfiguration; k.HTTPAdditionalHeaders = @{@"User-Agent": @"test"}; web = [NSURLSession sessionWithConfiguration:k]; }
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, work); dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC, 0);
    NSURL *u = [NSURL URLWithString:[NSString stringWithFormat:@"https://%@/robots.txt", host]];
    dispatch_source_set_event_handler(t, ^{ [[web dataTaskWithURL:u] resume]; }); dispatch_resume(t); [held addObject:t];
}
// A helper: uses SHARE of one core until its parent is gone.
static int helper(double share) {
    while (getppid() != 1) { clock_t end = clock() + (clock_t)(share * 0.05 * CLOCKS_PER_SEC); while (clock() < end) {} usleep((useconds_t)((1 - share) * 50000)); }
    return 0;
}
static void startHelper(NSString *name, NSString *share) {
    NSTask *t = [NSTask new]; t.executableURL = [NSBundle.mainBundle.bundleURL URLByAppendingPathComponent:[@"Contents/Helpers/" stringByAppendingString:name]]; t.arguments = @[@"helper", share];
    NSError *e; if (![t launchAndReturnError:&e]) { NSLog(@"%@", e); exit(1); } [held addObject:t];
}
static void live(BOOL online) {
    held = [NSMutableArray new]; work = dispatch_queue_create("life", DISPATCH_QUEUE_SERIAL);
    startHelper(@"Stage Helper (Renderer)", @"0.35"); startHelper(@"Stage Helper (Sync)", @"0.08"); startHelper(@"Stage Helper (Thumbnails)", @"0.02");
    openFile(@"holiday plan.txt"); openFile(@"cover sketch.psd"); openFile(@"budget.csv");
    // Their addresses are the same everywhere, so a picture does not tell where it was taken.
    NSArray *hosts = @[@"www.cloudflare.com", @"pages.github.com", @"dns.google", @"www.fastly.com", @"one.one.one.one"];
    if (online) { for (int i = 0; i < 3; i++) connectOut(hosts[i]); } else { connectHere(4000); connectHere(300); }
    signal(SIGUSR1, SIG_IGN); dispatch_source_t s = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGUSR1, 0, dispatch_get_main_queue()); __block int more = 0;
    dispatch_source_set_event_handler(s, ^{ openFile(more == 0 ? @"new chapter.md" : [NSString stringWithFormat:@"new chapter %d.md", more + 1]); if (online && 3 + more < (int)hosts.count) connectOut(hosts[3 + more]); else connectHere(1500); more++; });
    dispatch_resume(s); [held addObject:s];
}
