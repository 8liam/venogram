// Test stage: covers the display with a plain background and synthetic app windows, light and dark,
// so that screenshots never contain anything of the person's. argv[1] = seconds.
// With "solid" as argv[2] the windows take mouse clicks, so none reaches a real app. Where each click landed is written to clicks.txt beside the bundle.
// "live" makes it a small app with helpers, files and connections, see live.h. "live online" uses public web servers.
#import "live.h"
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
@interface Win : NSView { @public BOOL dark; NSString *title; int kind; } @end
@implementation Win
- (BOOL)isFlipped { return YES; }
- (void)mouseDown:(NSEvent *)e { static NSMutableString *all; if (!all) all = [NSMutableString new]; NSPoint p = NSEvent.mouseLocation; [all appendFormat:@"%.0f,%.0f\n", p.x, p.y]; [all writeToFile:@"/tmp/venogram-stage/clicks.txt" atomically:YES encoding:4 error:nil]; }
- (void)drawRect:(NSRect)r {
    NSRect b = self.bounds; NSColor *bg = dark ? [NSColor colorWithSRGBRed:.118 green:.118 blue:.137 alpha:1] : NSColor.whiteColor;
    NSColor *fg = dark ? [NSColor colorWithWhite:.88 alpha:1] : [NSColor colorWithWhite:.13 alpha:1], *side = dark ? [NSColor colorWithSRGBRed:.16 green:.16 blue:.185 alpha:1] : [NSColor colorWithSRGBRed:.945 green:.945 blue:.955 alpha:1];
    [[NSBezierPath bezierPathWithRoundedRect:b xRadius:12 yRadius:12] addClip]; [bg setFill]; NSRectFill(b);
    [side setFill]; NSRectFill(NSMakeRect(0, 0, 190, b.size.height)); NSRectFill(NSMakeRect(0, 0, b.size.width, 44));
    NSColor *tl[3] = {[NSColor systemRedColor], [NSColor systemYellowColor], [NSColor systemGreenColor]};
    for (int i = 0; i < 3; i++) { [tl[i] setFill]; [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(16 + i * 20, 16, 12, 12)] fill]; }
    NSDictionary *h = @{NSFontAttributeName:[NSFont systemFontOfSize:13 weight:NSFontWeightSemibold], NSForegroundColorAttributeName:fg};
    NSDictionary *t = @{NSFontAttributeName: kind == 1 ? [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular] : [NSFont systemFontOfSize:14], NSForegroundColorAttributeName:fg};
    [title drawAtPoint:NSMakePoint(210, 14) withAttributes:h];
    for (int i = 0; i < 9; i++) { [(dark ? [NSColor colorWithWhite:1 alpha:i == 1 ? .14 : 0] : [NSColor colorWithWhite:0 alpha:i == 1 ? .08 : 0]) setFill]; [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(10, 58 + i * 32, 170, 28) xRadius:7 yRadius:7] fill]; [[NSString stringWithFormat:@"Sidebar item %d", i + 1] drawAtPoint:NSMakePoint(22, 63 + i * 32) withAttributes:h]; }
    NSArray *body = kind == 1 ? @[@"$ make -j8 all", @"  CC  render/scene.o", @"  CC  render/shader.o", @"  CC  net/socket.o", @"  LD  build/app", @"$ ./build/app --serve", @"listening on 127.0.0.1:8080", @"GET /index.html 200 3 ms", @"GET /style.css 200 1 ms", @"GET /api/items 200 18 ms"] : @[@"A plain synthetic document for testing the lens", @"Nothing in this window belongs to a person. The text exists so that", @"straight lines, edges and small type can be judged through the glass.", @"The quick brown fox jumps over the lazy dog, 0123456789.", @"Second paragraph with a link and some more words to fill the line,", @"because the edge of the glass should bend each of these rows."];
    for (NSUInteger i = 0; i < 26; i++) [body[i % body.count] drawAtPoint:NSMakePoint(214, 66 + i * 24 + (kind == 1 ? 0 : (i / 6) * 60)) withAttributes:t];
    if (kind == 0) for (int k = 0; k < 3; k++) { NSRect q = NSMakeRect(214, 214 + k * 204, b.size.width - 250, 46); NSColor *c[3] = {[NSColor systemBlueColor], [NSColor systemOrangeColor], [NSColor systemTealColor]}; [c[k] setFill]; [[NSBezierPath bezierPathWithRoundedRect:q xRadius:9 yRadius:9] fill]; }
}
@end
/// An icon for the stage, because the glass shows the icon of what it looks into: a sheet with a folded corner on blue.
static int icon(NSString *file) {
    NSBitmapImageRep *r = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:512 pixelsHigh:512 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:r];
    NSGradient *g = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:.10 green:.36 blue:.86 alpha:1] endingColor:[NSColor colorWithSRGBRed:.33 green:.72 blue:.98 alpha:1]];
    [g drawInBezierPath:[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(50, 50, 412, 412) xRadius:94 yRadius:94] angle:90];
    NSBezierPath *page = [NSBezierPath new]; [page moveToPoint:NSMakePoint(166, 126)]; [page lineToPoint:NSMakePoint(346, 126)]; [page lineToPoint:NSMakePoint(346, 316)]; [page lineToPoint:NSMakePoint(276, 386)]; [page lineToPoint:NSMakePoint(166, 386)]; [page closePath];
    page.lineJoinStyle = NSLineJoinStyleRound; page.lineWidth = 16; [NSColor.whiteColor set]; [page fill]; [page stroke];
    [[NSColor colorWithSRGBRed:.16 green:.46 blue:.90 alpha:1] set]; for (int i = 0; i < 3; i++) NSRectFill(NSMakeRect(192, 170 + i * 48, i == 0 ? 80 : 128, 16));
    return [[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:file atomically:YES] ? 0 : 1;
}
int main(int argc, char **argv) { @autoreleasepool {
    if (argc > 2 && !strcmp(argv[1], "icon")) return icon(@(argv[2]));
    if (argc > 2 && !strcmp(argv[1], "helper")) return helper(atof(argv[2]));
    BOOL solid = NO, lively = NO, online = NO; for (int i = 2; i < argc; i++) { solid |= !strcmp(argv[i], "solid"); lively |= !strcmp(argv[i], "live"); online |= !strcmp(argv[i], "online"); }
    if (lively) live(online);
    [@"" writeToFile:@"/tmp/venogram-stage/clicks.txt" atomically:YES encoding:4 error:nil]; double secs = argc > 1 ? atof(argv[1]) : 10; NSApplication *app = NSApplication.sharedApplication; app.activationPolicy = NSApplicationActivationPolicyAccessory;
    NSRect f = NSScreen.mainScreen.frame; static NSMutableArray *keep; keep = [NSMutableArray new];
    NSPanel *p = [[NSPanel alloc] initWithContentRect:f styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    p.level = 900; p.ignoresMouseEvents = !solid; p.hidesOnDeactivate = NO; p.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary;
    p.contentView.wantsLayer = YES; CAGradientLayer *g = [CAGradientLayer layer]; g.frame = f; g.colors = @[(id)[NSColor colorWithSRGBRed:.30 green:.36 blue:.46 alpha:1].CGColor, (id)[NSColor colorWithSRGBRed:.52 green:.57 blue:.64 alpha:1].CGColor]; [p.contentView.layer addSublayer:g];
    [p orderFrontRegardless]; [keep addObject:p];
    NSRect rs[3] = {NSMakeRect(90, 150, 900, 720), NSMakeRect(1060, 420, 780, 540), NSMakeRect(1010, 90, 700, 290)}; NSString *ts[3] = {@"Synthetic document", @"Synthetic terminal", @"Synthetic dark notes"};
    for (int i = 0; i < 3; i++) {
        NSPanel *w = [[NSPanel alloc] initWithContentRect:rs[i] styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
        w.level = 901; w.opaque = NO; w.backgroundColor = NSColor.clearColor; w.hasShadow = YES; w.ignoresMouseEvents = !solid; w.hidesOnDeactivate = NO; w.collectionBehavior = p.collectionBehavior;
        Win *v = [[Win alloc] initWithFrame:NSMakeRect(0, 0, rs[i].size.width, rs[i].size.height)]; v->dark = i > 0; v->kind = i == 1; v->title = ts[i]; w.contentView = v; [w orderFrontRegardless]; [keep addObject:w];
    }
    [NSTimer scheduledTimerWithTimeInterval:secs repeats:NO block:^(NSTimer *t){ exit(0); }]; [app run];
} return 0; }
