// Posts F19, right Option and a one pixel mouse nudge that is undone. Refuses unless the machine has been idle for 30 s.
#include <ApplicationServices/ApplicationServices.h>
#include <unistd.h>
static void key(CGKeyCode k, bool down, CGEventFlags f, bool mod) { CGEventRef e = CGEventCreateKeyboardEvent(NULL, k, down); if (mod) CGEventSetType(e, kCGEventFlagsChanged); CGEventSetFlags(e, f); CGEventPost(kCGHIDEventTap, e); CFRelease(e); }
int main(void) {
    double idle = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType);
    if (idle < 30) { printf("busy: idle %.0f s\n", idle); return 2; }
    key(80, true, 0, false); usleep(600000); key(80, false, 0, false); usleep(400000);
    key(61, true, kCGEventFlagMaskAlternate | 0x40, true); usleep(800000); key(61, false, 0, true); usleep(300000);
    CGEventRef e = CGEventCreate(NULL); CGPoint p = CGEventGetLocation(e); CFRelease(e);
    CGPoint q = {p.x > 2 ? p.x - 1 : p.x + 1, p.y}; CGEventRef m = CGEventCreateMouseEvent(NULL, kCGEventMouseMoved, q, 0); CGEventPost(kCGHIDEventTap, m); CFRelease(m); usleep(100000);
    m = CGEventCreateMouseEvent(NULL, kCGEventMouseMoved, p, 0); CGEventPost(kCGHIDEventTap, m); CFRelease(m); printf("posted\n"); return 0;
}
