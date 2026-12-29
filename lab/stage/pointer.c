// Prints whether the pointer is hidden or visible right now, whoever hid it.
// With "windows PID" it prints the numbers of that process's ordinary windows, for screencapture -l.
#include <ApplicationServices/ApplicationServices.h>
#include <string.h>
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
static int number(CFDictionaryRef d, CFStringRef k) { int n = 0; CFNumberRef v = CFDictionaryGetValue(d, k); if (v) CFNumberGetValue(v, kCFNumberIntType, &n); return n; }
int main(int argc, char **argv) {
    if (argc < 3 || strcmp(argv[1], "windows")) { puts(CGCursorIsVisible() ? "visible" : "hidden"); return 0; }
    CFArrayRef all = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID);
    for (CFIndex i = 0; all && i < CFArrayGetCount(all); i++) {
        CFDictionaryRef d = CFArrayGetValueAtIndex(all, i); int layer = number(d, kCGWindowLayer);
        if (number(d, kCGWindowOwnerPID) == atoi(argv[2]) && layer >= 0 && layer < 20) printf("%d\n", number(d, kCGWindowNumber));
    }
    return 0;
}
