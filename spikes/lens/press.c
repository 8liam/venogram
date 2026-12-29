// Posts three right Option gestures: a hold, a tap, and a hold with another key pressed. Only the first should open the glass.
// F19 stands in for typing because no app uses it. Refuses unless the machine has been idle for 30 s.
#include <ApplicationServices/ApplicationServices.h>
#include <unistd.h>
static void key(CGKeyCode k, bool down, CGEventFlags f, bool mod) { CGEventRef e = CGEventCreateKeyboardEvent(NULL, k, down); if (mod) CGEventSetType(e, kCGEventFlagsChanged); CGEventSetFlags(e, f); CGEventPost(kCGHIDEventTap, e); CFRelease(e); }
static void option(bool down) { key(61, down, down ? kCGEventFlagMaskAlternate | 0x40 : 0, true); }
static void click(void) {
    CGEventRef e = CGEventCreate(NULL); CGPoint p = CGEventGetLocation(e); CFRelease(e);
    for (int up = 0; up < 2; up++) { CGEventRef m = CGEventCreateMouseEvent(NULL, up ? kCGEventLeftMouseUp : kCGEventLeftMouseDown, p, 0); CGEventSetFlags(m, 0); CGEventPost(kCGHIDEventTap, m); CFRelease(m); usleep(40000); }
}
// "click" posts one hold with a click in it. Use it only over the solid stage, so the click cannot reach a real app.
int main(int argc, char **argv) {
    double idle = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType);
    if (idle < 30) { printf("busy: idle %.0f s\n", idle); return 2; }
    if (argc > 1) { option(true); usleep(700000); click(); usleep(700000); option(false); printf("posted\n"); return 0; }
    option(true); usleep(1400000); option(false); usleep(600000);
    option(true); usleep(60000); option(false); usleep(400000);
    option(true); usleep(40000); key(80, true, kCGEventFlagMaskAlternate | 0x40, false); usleep(30000); key(80, false, kCGEventFlagMaskAlternate | 0x40, false); usleep(500000); option(false);
    printf("posted\n"); return 0;
}
