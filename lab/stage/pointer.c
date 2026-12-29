// Prints whether the pointer is hidden or visible right now, whoever hid it.
#include <ApplicationServices/ApplicationServices.h>
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
int main(void) { puts(CGCursorIsVisible() ? "visible" : "hidden"); return 0; }
