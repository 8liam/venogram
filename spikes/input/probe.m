// Spike: hold key and window under the cursor, from a bundle with no grants at all.
#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#import <mach/mach_time.h>
#import <sys/resource.h>
static FILE *lf; static double t0;
static double now(void) { return CACurrentMediaTime(); }
#define L(...) do { fprintf(lf, "%7.3f ", now() - t0); fprintf(lf, __VA_ARGS__); fputc('\n', lf); fflush(lf); } while (0)
static OSStatus hk(EventHandlerCallRef r, EventRef e, void *u) {
    EventHotKeyID i; GetEventParameter(e, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof i, NULL, &i);
    L("CARBON hotkey id=%u %s", i.id, GetEventKind(e) == kEventHotKeyPressed ? "PRESSED" : "RELEASED"); return noErr;
}
static double cpu(void) { struct rusage r; getrusage(RUSAGE_SELF, &r); return r.ru_utime.tv_sec + r.ru_stime.tv_sec + (r.ru_utime.tv_usec + r.ru_stime.tv_usec) / 1e6; }
int main(int argc, char **argv) { @autoreleasepool {
    lf = fopen(argc > 1 ? argv[1] : "/dev/null", "w"); t0 = now();
    NSApplication *app = NSApplication.sharedApplication; app.activationPolicy = NSApplicationActivationPolicyAccessory;
    L("bundle=%s screen=%d ax=%d listen=%d secureinput=%d", NSBundle.mainBundle.bundleIdentifier.UTF8String, CGPreflightScreenCaptureAccess(), AXIsProcessTrusted(), CGPreflightListenEventAccess(), IsSecureEventInputEnabled());
    EventTypeSpec sp[2] = {{kEventClassKeyboard, kEventHotKeyPressed}, {kEventClassKeyboard, kEventHotKeyReleased}};
    InstallApplicationEventHandler(hk, 2, sp, NULL, NULL);
    EventHotKeyRef r1, r2, r3; EventHotKeyID a = {'vngm', 1}, b = {'vngm', 2}, c = {'vngm', 3};
    L("register F19 -> %d", (int)RegisterEventHotKey(80, 0, a, GetApplicationEventTarget(), 0, &r1));
    L("register right option (61) alone -> %d", (int)RegisterEventHotKey(61, 0, b, GetApplicationEventTarget(), 0, &r2));
    L("register right option (61) with optionKey -> %d", (int)RegisterEventHotKey(61, optionKey, c, GetApplicationEventTarget(), 0, &r3));
    id m1 = [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskFlagsChanged handler:^(NSEvent *e){ L("GLOBAL flagsChanged key=%d flags=%lx", e.keyCode, (unsigned long)e.modifierFlags); }];
    __block int moves = 0;
    id m2 = [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskMouseMoved handler:^(NSEvent *e){ if (!moves++) L("GLOBAL mouseMoved first"); }];
    L("monitors flags=%d mouse=%d", m1 != nil, m2 != nil);
    __block uint64_t last = ~0ull; __block int lastKey = -1, lastF19 = -1; __block uint32_t lastCount = 0; __block NSUInteger lastNS = ~0ul;
    lastCount = CGEventSourceCounterForEventType(kCGEventSourceStateCombinedSessionState, kCGEventKeyDown);
    [NSTimer scheduledTimerWithTimeInterval:1/60.0 repeats:YES block:^(NSTimer *t) {
        uint64_t f = CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState);
        if (f != last) { L("POLL flagsState=%llx", f); last = f; }
        int k = CGEventSourceKeyState(kCGEventSourceStateCombinedSessionState, 61); if (k != lastKey) { L("POLL keyState(61)=%d", k); lastKey = k; }
        k = CGEventSourceKeyState(kCGEventSourceStateCombinedSessionState, 80); if (k != lastF19) { L("POLL keyState(F19)=%d", k); lastF19 = k; }
        NSUInteger n = NSEvent.modifierFlags; if (n != lastNS) { L("POLL NSEvent.modifierFlags=%lx", (unsigned long)n); lastNS = n; }
        uint32_t c = CGEventSourceCounterForEventType(kCGEventSourceStateCombinedSessionState, kCGEventKeyDown); if (c != lastCount) { L("POLL keyDown counter +%u", c - lastCount); lastCount = c; }
    }];
    [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:NO block:^(NSTimer *t) {
        double s = now(); for (int i = 0; i < 10000; i++) (void)CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState); L("cost flagsState %.3f us", (now() - s) * 100);
        CGEventRef e = CGEventCreate(NULL); CGPoint p = CGEventGetLocation(e); CFRelease(e);
        s = now(); for (int i = 0; i < 1000; i++) { CGEventRef e = CGEventCreate(NULL); (void)CGEventGetLocation(e); CFRelease(e); } L("cost CGEventGetLocation %.3f us", (now() - s) * 1000);
        s = now(); for (int i = 0; i < 1000; i++) (void)NSEvent.mouseLocation; L("cost NSEvent.mouseLocation %.3f us", (now() - s) * 1000);
        s = now(); NSInteger w = 0; for (int i = 0; i < 200; i++) w = [NSWindow windowNumberAtPoint:NSEvent.mouseLocation belowWindowWithWindowNumber:0]; L("cost windowNumberAtPoint %.3f us", (now() - s) * 1e6 / 200);
        s = now(); CFArrayRef arr = NULL; for (int i = 0; i < 100; i++) { if (arr) CFRelease(arr); arr = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, 0); } L("cost CGWindowListCopyWindowInfo %.1f us for %ld windows", (now() - s) * 1e6 / 100, CFArrayGetCount(arr));
        L("cursor=%.0f,%.0f windowNumberAtPoint=%ld", p.x, p.y, (long)w); int withName = 0, withOwner = 0, withBounds = 0, hits = 0;
        for (NSDictionary *d in (__bridge NSArray *)arr) {
            withName += [d[(id)kCGWindowName] length] > 0; withOwner += d[(id)kCGWindowOwnerPID] != nil; CGRect r; withBounds += CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)d[(id)kCGWindowBounds], &r);
            if (CGRectContainsPoint(r, p) && hits++ < 6) L("  hit z=%d num=%ld layer=%ld alpha=%.2f pid=%d bounds=%.0fx%.0f%s", hits, [d[(id)kCGWindowNumber] longValue], [d[(id)kCGWindowLayer] longValue], [d[(id)kCGWindowAlpha] doubleValue], [d[(id)kCGWindowOwnerPID] intValue], r.size.width, r.size.height, [d[(id)kCGWindowNumber] longValue] == w ? "  <- windowNumberAtPoint" : "");
        }
        L("list: titles=%d ownerPID=%d bounds=%d of %ld", withName, withOwner, withBounds, CFArrayGetCount(arr));
        s = now(); for (int i = 0; i < 200; i++) { CFArrayRef q = CGWindowListCopyWindowInfo(kCGWindowListOptionIncludingWindow, (CGWindowID)w); if (q) CFRelease(q); } L("cost single window info %.1f us", (now() - s) * 1e6 / 200);
    }];
    double c0 = cpu(); [NSTimer scheduledTimerWithTimeInterval:9 repeats:NO block:^(NSTimer *t){ L("mouse moves seen=%d cpu=%.4f s over 9 s with 60 Hz polling", moves, cpu() - c0); exit(0); }];
    [app run];
} return 0; }
