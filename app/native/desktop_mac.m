// The folder picker and links. Blood's ui.desktop package does this too, but it cannot be
// built on Windows (anomalyco/blood issue 214), and one dependency serves every platform.
#import <AppKit/AppKit.h>

// Returns the length of the chosen path, 0 when the user cancels and -1 on failure.
int64_t gitgraph_desktop_pick_folder(uint8_t *out, uint64_t size) {
    @autoreleasepool {
        if (NSApp == nil || !NSThread.isMainThread) return -1;
        NSOpenPanel *panel = NSOpenPanel.openPanel;
        panel.canChooseFiles = NO;
        panel.canChooseDirectories = YES;
        panel.title = @"Open a Git repository";
        panel.prompt = @"Open";
        if ([panel runModal] != NSModalResponseOK) return 0;
        const char *path = panel.URL.fileSystemRepresentation;
        if (path == NULL) return -1;
        size_t n = strlen(path);
        if (n == 0 || n > size) return -1;
        memcpy(out, path, n);
        return (int64_t)n;
    }
}

int32_t gitgraph_desktop_open_url(const uint8_t *text, uint64_t size) {
    @autoreleasepool {
        NSString *s = [[NSString alloc] initWithBytes:text length:size encoding:NSUTF8StringEncoding];
        NSURL *url = s ? [NSURL URLWithString:s] : nil;
        return url && [NSWorkspace.sharedWorkspace openURL:url] ? 1 : 0;
    }
}
