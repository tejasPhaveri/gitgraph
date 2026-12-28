// The toolkit's Mac host decodes a button on pointer events but only forwards the
// left one. Hand it secondary presses through its public event entry point.
#import <AppKit/AppKit.h>

extern uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);

enum { EV_MOVE = 3, EV_DOWN = 4, EV_UP = 5, RIGHT_BUTTON = 1 << 16 };

static uint64_t target;

uint64_t gitgraph_context_install(uint64_t host) {
    bool first = target == 0;
    target = host;
    if (!first || host == 0) return 1;
    NSEventMask mask = NSEventMaskRightMouseDown | NSEventMaskRightMouseUp;
    id monitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
        NSView *view = event.window.contentView;
        if (!view) return event;
        NSPoint p = [view convertPoint:event.locationInWindow fromView:nil];
        if (!view.isFlipped) p.y = NSHeight(view.bounds) - p.y;
        if (!NSPointInRect(NSMakePoint(p.x, p.y), NSMakeRect(0, 0, NSWidth(view.bounds), NSHeight(view.bounds)))) return event;
        int64_t x = llround(p.x * 16.0), y = llround(p.y * 16.0);
        bool down = event.type == NSEventTypeRightMouseDown;
        if (down) blood_ui_post_event(target, EV_MOVE, 0, x, y);
        blood_ui_post_event(target, down ? EV_DOWN : EV_UP, RIGHT_BUTTON, x, y);
        return event;
    }];
    return monitor != nil;
}

// The live window test sends a real AppKit event through the monitor above.
uint64_t gitgraph_context_probe(double x, double y) {
    NSWindow *window = nil;
    for (NSWindow *w in NSApp.windows) if (w.isVisible && w.contentView) window = w;
    if (!window) return 0;
    NSPoint p = NSMakePoint(x, NSHeight(window.contentView.bounds) - y);
    for (int i = 0; i < 2; i++) {
        NSEvent *event = [NSEvent mouseEventWithType:i ? NSEventTypeRightMouseUp : NSEventTypeRightMouseDown
            location:p modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime
            windowNumber:window.windowNumber context:nil eventNumber:0 clickCount:1 pressure:1];
        [NSApp postEvent:event atStart:NO];
    }
    return 1;
}
