#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
int main(int c,char**v){@autoreleasepool{[NSApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
WKWebViewConfiguration*g=[WKWebViewConfiguration new];g.websiteDataStore=[WKWebsiteDataStore nonPersistentDataStore];
WKWebView*w=[[WKWebView alloc]initWithFrame:NSMakeRect(0,0,300,300) configuration:g];[w loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://github.com/robots.txt"]]];
[NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:9]];}}
