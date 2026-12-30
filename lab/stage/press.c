// Posts keys and clicks for the on-screen checks. Refuses unless nobody has touched the Mac for 30 seconds.
// Steps, in order: down up (the hold key), wait=MS, other (F19, which no app uses), click, move=X,Y, scroll=N, shot=FILE.png (of the part of the screen in $SHOT), key=right-option|right-command|control-option
// Clicks and moves are for the stage in "solid" mode only, so that none reaches a real app. The pointer goes back at the end.
#include <ApplicationServices/ApplicationServices.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static CGKeyCode codes[2] = {61, 0}; static CGEventFlags bits[2] = {kCGEventFlagMaskAlternate | 0x40, 0}; static int keys = 1; static CGEventFlags held;
static void post(CGKeyCode k, bool down, CGEventFlags f, bool modifier) { CGEventRef e = CGEventCreateKeyboardEvent(NULL, k, down); if (modifier) CGEventSetType(e, kCGEventFlagsChanged); CGEventSetFlags(e, f); CGEventPost(kCGHIDEventTap, e); CFRelease(e); }
static void hold(bool down) { for (int i = 0; i < keys; i++) { held = down ? held | bits[i] : held & ~bits[i]; post(codes[i], down, held, true); } }
static CGPoint where(void) { CGEventRef e = CGEventCreate(NULL); CGPoint p = CGEventGetLocation(e); CFRelease(e); return p; }
static void mouse(CGEventType t, CGPoint p) { CGEventRef e = CGEventCreateMouseEvent(NULL, t, p, 0); CGEventSetFlags(e, held); CGEventPost(kCGHIDEventTap, e); CFRelease(e); }
int main(int argc, char **argv) {
    double idle = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType);
    if (idle < 30) { printf("busy: idle %.0f s\n", idle); return 2; }
    CGPoint home = where(), at = home; bool moved = false;
    for (int i = 1; i < argc; i++) {
        char *a = argv[i], *v = strchr(a, '='); if (v) v++;
        if (!strcmp(a, "down")) hold(true); else if (!strcmp(a, "up")) hold(false);
        else if (!strncmp(a, "wait=", 5)) usleep(atoi(v) * 1000);
        else if (!strcmp(a, "other")) { post(80, true, held, false); usleep(30000); post(80, false, held, false); }
        else if (!strcmp(a, "click")) { mouse(kCGEventLeftMouseDown, at); usleep(40000); mouse(kCGEventLeftMouseUp, at); }
        else if (!strncmp(a, "move=", 5)) { double x, y; if (sscanf(v, "%lf,%lf", &x, &y) == 2) { CGPoint to = {x, y}, from = at; for (int s = 1; s <= 24; s++) { at.x = from.x + (to.x - from.x) * s / 24; at.y = from.y + (to.y - from.y) * s / 24; mouse(kCGEventMouseMoved, at); usleep(8000); } moved = true; } }
        else if (!strncmp(a, "scroll=", 7)) { CGEventRef e = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitLine, 1, atoi(v)); CGEventPost(kCGHIDEventTap, e); CFRelease(e); }
        else if (!strncmp(a, "shot=", 5)) { char rect[64]; snprintf(rect, sizeof rect, "-R%s", getenv("SHOT") ? getenv("SHOT") : "176,336,648,648"); if (!fork()) { execl("/usr/sbin/screencapture", "screencapture", "-x", rect, v, NULL); _exit(1); } wait(NULL); }
        else if (!strcmp(a, "key=right-command")) { codes[0] = 54; bits[0] = kCGEventFlagMaskCommand | 0x10; }
        else if (!strcmp(a, "key=control-option")) { keys = 2; codes[0] = 59; bits[0] = kCGEventFlagMaskControl | 0x1; codes[1] = 58; bits[1] = kCGEventFlagMaskAlternate | 0x20; }
        else if (strcmp(a, "key=right-option")) { fprintf(stderr, "unknown step %s\n", a); hold(false); return 1; }
    }
    if (held) hold(false);
    if (moved) mouse(kCGEventMouseMoved, home);
    printf("posted\n"); return 0;
}
