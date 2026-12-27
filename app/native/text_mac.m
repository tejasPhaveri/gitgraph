// The toolkit draws glyphs with macOS font smoothing off, which leaves light text on a
// dark background thin. It is linked into this executable, so its call lands here first.
// Turn smoothing on for its glyph bitmaps and leave every other caller's choice alone.
#import <CoreGraphics/CoreGraphics.h>
#import <dlfcn.h>

void CGContextSetAllowsFontSmoothing(CGContextRef context, bool allows) {
    static void (*system)(CGContextRef, bool);
    static dispatch_once_t once;
    dispatch_once(&once, ^{ system = dlsym(RTLD_NEXT, "CGContextSetAllowsFontSmoothing"); });
    bool glyphs = CGBitmapContextGetData(context) != NULL && CGBitmapContextGetBitsPerPixel(context) == 8;
    if (system) system(context, allows || glyphs);
}
