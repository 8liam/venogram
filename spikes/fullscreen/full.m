// A synthetic app that takes its own window full screen for a few seconds, then leaves and quits.
#import <Cocoa/Cocoa.h>
@interface Page : NSView @end
@implementation Page
- (void)drawRect:(NSRect)r { [[NSColor colorWithWhite:0.96 alpha:1] set]; NSRectFill(self.bounds);
    NSDictionary *big = @{NSFontAttributeName: [NSFont boldSystemFontOfSize:44], NSForegroundColorAttributeName: NSColor.blackColor}, *small = @{NSFontAttributeName: [NSFont systemFontOfSize:20], NSForegroundColorAttributeName: NSColor.darkGrayColor};
    [@"Synthetic full screen app" drawAtPoint:NSMakePoint(120, self.bounds.size.height - 160) withAttributes:big];
    for (int i = 0; i < 26; i++) [[NSString stringWithFormat:@"Line %02d of sample text, so the glass has edges to bend and glow.", i] drawAtPoint:NSMakePoint(120 + (i % 3) * 420, self.bounds.size.height - 230 - i * 28) withAttributes:small]; }
@end
int main(int c, char **v) { @autoreleasepool { [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]; double secs = c > 1 ? atof(v[1]) : 6;
    NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(300, 200, 900, 600) styleMask:15 backing:2 defer:NO]; w.title = @"Synthetic full screen app"; w.contentView = [Page new]; w.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary; [w makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES];
    dispatch_after(dispatch_time(0, 5e8), dispatch_get_main_queue(), ^{ [w toggleFullScreen:nil]; });
    dispatch_after(dispatch_time(0, (secs + 1) * 1e9), dispatch_get_main_queue(), ^{ [w toggleFullScreen:nil]; });
    dispatch_after(dispatch_time(0, (secs + 3) * 1e9), dispatch_get_main_queue(), ^{ [NSApp terminate:nil]; });
    [NSApp run]; } }
