#import <objc/message.h>
// Spike: which private Core Animation filters work on a live WindowServer backdrop, without Screen Recording?
// Columns, left to right: 0 blur + luminance curve + tint (the look chosen), 1 blur + tint + per channel curves (orange cast),
// 2 luminance curve alone, 3 backdrop zoom (top row, misplaced) and displacement map (bottom row, layer vanishes),
// 4 warp mesh + inverted tint (true refraction). Top row over light content, bottom row over dark.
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
    for (int half = 0; half < 2; half++) {
        CGFloat y0 = half * 280; NSColor *bg = half ? [NSColor colorWithSRGBRed:.11 green:.11 blue:.13 alpha:1] : [NSColor colorWithSRGBRed:.96 green:.96 blue:.97 alpha:1];
        [bg setFill]; NSRectFill(NSMakeRect(0, y0, 1500, 280));
        NSArray *cols = @[[NSColor systemBlueColor],[NSColor systemOrangeColor],[NSColor systemGreenColor],[NSColor systemPinkColor],[NSColor systemPurpleColor]];
        for (int i = 0; i < 24; i++) { [cols[i % 5] setFill]; [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(fmod(i * 130 + t * 30, 3000) - 130, y0 + 20, 90, 34) xRadius:8 yRadius:8] fill]; }
        NSDictionary *at = @{NSFontAttributeName:[NSFont systemFontOfSize:14], NSForegroundColorAttributeName: half ? [NSColor colorWithWhite:.9 alpha:1] : NSColor.blackColor};
        for (int i = 0; i < 9; i++) [@"Synthetic test window. The quick brown fox jumps over the lazy dog 0123456789. Straight lines show refraction. Synthetic test window. The quick brown fox jumps over the lazy dog 0123456789. Synthetic test window." drawAtPoint:NSMakePoint(12, y0 + 66 + i * 22) withAttributes:at];
    }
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
    CGFloat ox = scr.origin.x + (scr.size.width - BW)/2, oy = scr.origin.y + (scr.size.height - BH)/2 - 130;
    if (back) {
        NSPanel *p = mk(NSMakeRect(ox, oy, BW, BH)); p.opaque = YES; p.level = NSStatusWindowLevel - 1;
        Back *v = [[Back alloc] initWithFrame:NSMakeRect(0,0,BW,BH)]; p.contentView = v; [p orderFrontRegardless];
        [NSTimer scheduledTimerWithTimeInterval:1/60.0 repeats:YES block:^(NSTimer *t){ v->t += 1/60.0; v.needsDisplay = YES; }];
    } else {
        L(@"bundle=%@ screen=%d ax=%d listen=%d os=%@", NSBundle.mainBundle.bundleIdentifier, CGPreflightScreenCaptureAccess(), AXIsProcessTrusted(), CGPreflightListenEventAccess(), NSProcessInfo.processInfo.operatingSystemVersionString);
        Class B = NSClassFromString(@"CABackdropLayer"), F = NSClassFromString(@"CAFilter");
        id (^mkf)(NSString *) = ^id(NSString *n){ return ((id(*)(id,SEL,id))objc_msgSend)(F, NSSelectorFromString(@"filterWithType:"), n); };
        for (int i = 0; i < 10; i++) {
            const CGFloat D = 250; int n = 250;
            NSPanel *p = mk(NSMakeRect(ox + 20 + (i%5) * (D + 45), oy + 15 + (1 - i/5) * 280, D, D));
            NSView *root = p.contentView; root.wantsLayer = YES; NSRect full = NSMakeRect(0,0,D,D);
            CALayer *b = [B layer]; b.frame = full; b.cornerRadius = D/2; b.masksToBounds = YES;
            [b setValue:@YES forKey:@"windowServerAware"]; [b setValue:@1.0 forKey:@"scale"];
            uint8_t *px = calloc(n*n, 4);
            for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
                double u = (x + .5)/n*2-1, v = (y + .5)/n*2-1, r = sqrt(u*u+v*v), e = r > 1 ? 1 : r, d = 0.06*e + 0.94*pow(e, 9), k = r > 0 ? d / r : 0;
                px[(y*n+x)*4+0] = (uint8_t)lround(127.5 + 127.5*(-u*k)); px[(y*n+x)*4+1] = (uint8_t)lround(127.5 + 127.5*(-v*k)); px[(y*n+x)*4+3] = 255;
            }
            CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB(); CGContextRef c = CGBitmapContextCreate(px, n, n, 8, n*4, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast); CGImageRef img = CGBitmapContextCreateImage(c);
            CALayer *m = [CALayer layer]; m.frame = full; m.contents = (__bridge id)img; m.name = @"map";
            float q[20] = {0}; float lr=.30,lg=.59,lb=.11, tint[3]={.42,.80,.95}, base[3]={.01,.03,.05};
            for (int k=0;k<3;k++){ q[k*5+0]=-lr*tint[k]; q[k*5+1]=-lg*tint[k]; q[k*5+2]=-lb*tint[k]; q[k*5+4]=tint[k]+base[k]; } q[18]=1;
            id cm = mkf(@"colorMatrix"); [cm setValue:[NSValue valueWithBytes:q objCType:"{CAColorMatrix=ffffffffffffffffffff}"] forKey:@"inputColorMatrix"];
            id blur = mkf(@"gaussianBlur"); [blur setValue:@1.5 forKey:@"inputRadius"];
            id dm = mkf(@"displacementMap"); [dm setValue:@"map" forKey:@"inputSourceSublayerName"]; [dm setValue:@(-40) forKey:@"inputAmount"];
            float w[20] = {0}; for (int k=0;k<3;k++){ w[k*5+0]=lr*tint[k]; w[k*5+1]=lg*tint[k]; w[k*5+2]=lb*tint[k]; w[k*5+4]=base[k]; } w[18]=1;
            id tm = mkf(@"colorMatrix"); [tm setValue:[NSValue valueWithBytes:w objCType:"{CAColorMatrix=ffffffffffffffffffff}"] forKey:@"inputColorMatrix"];
            id lc = mkf(@"luminanceCurveMap"); [lc setValue:@[@0,@1,@1,@0] forKey:@"inputValues"]; [lc setValue:@1 forKey:@"inputAmount"];
            id cv = mkf(@"curves"); for (NSString *q2 in @[@"inputRedValues",@"inputGreenValues",@"inputBlueValues"]) [cv setValue:@[@0,@1,@1,@0] forKey:q2]; [cv setValue:@[@0,@.33,@.67,@1] forKey:@"inputAlphaValues"];
            switch (i % 5) {
            case 0: b.filters = @[blur, lc, tm]; break;
            case 1: b.filters = @[blur, tm, cv]; break;
            case 2: b.filters = @[lc]; break;
            case 3: if (i < 5) { [b setValue:@1.35 forKey:@"zoom"]; b.filters = @[cm]; } else { [b addSublayer:m]; b.filters = @[dm]; } break;
            case 4: {
                typedef struct { CGPoint from; struct { double x, y, z; } to; } V; typedef struct { unsigned i[4]; float w[4]; } Fc; enum { N = 24 };
                static V vs[(N+1)*(N+1)]; static Fc fs[N*N];
                for (int y = 0; y <= N; y++) for (int x = 0; x <= N; x++) { double u = x/(double)N, v = y/(double)N, cx = u*2-1, cy = v*2-1, r = sqrt(cx*cx+cy*cy); double g = r < 1 ? 1 - 0.45*pow(r, 6) : 0.55; vs[y*(N+1)+x] = (V){{.5+cx*.5*g, .5+cy*.5*g}, {u, v, 0}}; }
                for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) fs[y*N+x] = (Fc){{(unsigned)(y*(N+1)+x),(unsigned)(y*(N+1)+x+1),(unsigned)((y+1)*(N+1)+x+1),(unsigned)((y+1)*(N+1)+x)},{0,0,0,0}};
                id mt = ((id(*)(id,SEL,NSUInteger,void*,NSUInteger,void*,id))objc_msgSend)(NSClassFromString(@"CAMeshTransform"), NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:"), (N+1)*(N+1), vs, N*N, fs, @"none");
                [b setValue:mt forKey:@"meshTransform"]; b.filters = @[cm]; } break;
            }
            [b setValue:@YES forKey:@"tracksLuma"];
            [root.layer addSublayer:b]; 
            [p orderFrontRegardless];
            static NSMutableArray *keep; if (!keep) keep = [NSMutableArray new]; [keep addObject:p];
        }
    }
    [NSTimer scheduledTimerWithTimeInterval:back ? 12 : 10 repeats:NO block:^(NSTimer *t){ exit(0); }];
    [app run];
} return 0; }
