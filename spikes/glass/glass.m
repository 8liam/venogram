// Spike: which glass shows live content behind the window without Screen Recording?
// One bundle, two roles. "backdrop" is a synthetic app with moving content. "lens" floats five
// glass candidates over it and logs its own TCC state.
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <ApplicationServices/ApplicationServices.h>

static const CGFloat BW = 1500, BH = 560, D = 260;
static FILE *logf_;
static void L(NSString *f, ...) { va_list a; va_start(a, f); NSString *s = [[NSString alloc] initWithFormat:f arguments:a]; va_end(a); fprintf(logf_, "%s\n", s.UTF8String); fflush(logf_); }

@interface Back : NSView { @public CGFloat t; } @end
@implementation Back
- (BOOL)isFlipped { return YES; }
- (void)drawRect:(NSRect)r {
    [[NSColor colorWithSRGBRed:0.96 green:0.96 blue:0.97 alpha:1] setFill]; NSRectFill(self.bounds);
    NSArray *cols = @[[NSColor systemBlueColor],[NSColor systemOrangeColor],[NSColor systemGreenColor],[NSColor systemPinkColor],[NSColor systemPurpleColor]];
    for (int i = 0; i < 30; i++) {
        [[cols[i % 5] colorWithAlphaComponent:1.0] setFill];
        CGFloat x = fmod(i * 100 + t * 60, 3000) - 100;
        NSRectFill(NSMakeRect(x, 40, 40, 150));
    }
    NSDictionary *at = @{NSFontAttributeName:[NSFont systemFontOfSize:15], NSForegroundColorAttributeName:[NSColor blackColor]};
    for (int i = 0; i < 16; i++) [@"Synthetic test window. The quick brown fox jumps over the lazy dog 0123456789. Straight lines show refraction. Synthetic test window. The quick brown fox jumps over the lazy dog 0123456789." drawAtPoint:NSMakePoint(12, 205 + i * 22) withAttributes:at];
}
@end

static NSPanel *mk(NSRect r) {
    NSPanel *p = [[NSPanel alloc] initWithContentRect:r styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    p.opaque = NO; p.backgroundColor = NSColor.clearColor; p.hasShadow = NO; p.level = NSStatusWindowLevel; p.ignoresMouseEvents = YES;
    p.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary|NSWindowCollectionBehaviorStationary|NSWindowCollectionBehaviorIgnoresCycle;
    p.hidesOnDeactivate = NO; p.releasedWhenClosed = NO;
    return p;
}

int main(int argc, char **argv) { @autoreleasepool {
    BOOL back = argc > 1 && !strcmp(argv[1], "backdrop");
    const char *out = argc > 2 ? argv[2] : "/dev/null";
    logf_ = back ? fopen("/dev/null", "w") : fopen(out, "w");
    NSApplication *app = NSApplication.sharedApplication;
    app.activationPolicy = NSApplicationActivationPolicyAccessory;
    NSRect scr = NSScreen.mainScreen.frame;
    CGFloat ox = scr.origin.x + (scr.size.width - BW)/2, oy = scr.origin.y + (scr.size.height - BH)/2;
    if (back) {
        NSPanel *p = mk(NSMakeRect(ox, oy, BW, BH)); p.opaque = YES; p.level = NSStatusWindowLevel - 1;
        Back *v = [[Back alloc] initWithFrame:NSMakeRect(0,0,BW,BH)]; p.contentView = v; [p orderFrontRegardless];
        [NSTimer scheduledTimerWithTimeInterval:1/60.0 repeats:YES block:^(NSTimer *t){ v->t += 1/60.0; v.needsDisplay = YES; }];
    } else {
        L(@"bundle=%@ screen=%d ax=%d listen=%d os=%@", NSBundle.mainBundle.bundleIdentifier, CGPreflightScreenCaptureAccess(), AXIsProcessTrusted(), CGPreflightListenEventAccess(), NSProcessInfo.processInfo.operatingSystemVersionString);
        for (int i = 0; i < 5; i++) {
            NSPanel *p = mk(NSMakeRect(ox + 20 + i * (D + 35), oy + 170, D, D));
            NSView *root = p.contentView; root.wantsLayer = YES;
            NSRect full = NSMakeRect(0,0,D,D);
            if (i == 0 || i == 1) {
                NSGlassEffectView *g = [[NSGlassEffectView alloc] initWithFrame:full];
                g.cornerRadius = D/2; g.style = i == 0 ? NSGlassEffectViewStyleClear : NSGlassEffectViewStyleRegular;
                if (i == 1) g.tintColor = [NSColor colorWithSRGBRed:0.02 green:0.05 blue:0.10 alpha:0.55];
                [root addSubview:g]; L(@"%d NSGlassEffectView style=%ld", i, (long)g.style);
            } else if (i == 2) {
                NSVisualEffectView *v = [[NSVisualEffectView alloc] initWithFrame:full];
                v.material = NSVisualEffectMaterialHUDWindow; v.blendingMode = NSVisualEffectBlendingModeBehindWindow; v.state = NSVisualEffectStateActive;
                v.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
                NSImage *m = [NSImage imageWithSize:full.size flipped:NO drawingHandler:^BOOL(NSRect r){ [NSColor.blackColor setFill]; [[NSBezierPath bezierPathWithOvalInRect:r] fill]; return YES; }];
                v.maskImage = m; [root addSubview:v]; L(@"2 NSVisualEffectView HUD");
            } else if (i == 3) {
                Class B = NSClassFromString(@"CABackdropLayer"), F = NSClassFromString(@"CAFilter");
                L(@"3 CABackdropLayer=%@ CAFilter=%@", B, F);
                if (B && F) {
                    CALayer *b = [B layer]; b.frame = full; b.cornerRadius = D/2; b.masksToBounds = YES;
                    @try { [b setValue:@YES forKey:@"windowServerAware"]; [b setValue:@1.0 forKey:@"scale"]; } @catch (NSException *e) { L(@"3 kvc %@", e.reason); }
                    #pragma clang diagnostic push
                    #pragma clang diagnostic ignored "-Wundeclared-selector"
                    L(@"3 filter types %@", [[F performSelector:@selector(filterTypes)] componentsJoinedByString:@","]);
                    id f = [F performSelector:@selector(filterWithType:) withObject:@"gaussianBlur"];
                    #pragma clang diagnostic pop
                    [f setValue:@6 forKey:@"inputRadius"]; b.filters = @[f];
                    [root.layer addSublayer:b];
                }
            } else {
                CAGradientLayer *g = [CAGradientLayer layer]; g.type = kCAGradientLayerRadial; g.frame = full; g.cornerRadius = D/2; g.masksToBounds = YES;
                g.startPoint = CGPointMake(0.5,0.5); g.endPoint = CGPointMake(1,1);
                g.colors = @[(id)[NSColor colorWithSRGBRed:0.01 green:0.03 blue:0.06 alpha:0.88].CGColor,(id)[NSColor colorWithSRGBRed:0.05 green:0.2 blue:0.3 alpha:0.55].CGColor];
                g.borderColor = [NSColor colorWithWhite:1 alpha:0.6].CGColor; g.borderWidth = 1; [root.layer addSublayer:g]; L(@"4 drawn");
            }
            [p orderFrontRegardless];
            static NSMutableArray *keep; if (!keep) keep = [NSMutableArray new]; [keep addObject:p];
        }
    }
    [NSTimer scheduledTimerWithTimeInterval:back ? 12 : 10 repeats:NO block:^(NSTimer *t){ exit(0); }];
    [app run];
} return 0; }
