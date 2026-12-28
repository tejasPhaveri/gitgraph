// Other hosts open the same menus with a click on a branch or the row's "…".
#include <stdint.h>
uint64_t gitgraph_context_probe(double x, double y) { (void)x; (void)y; return 0; }
#ifndef _WIN32
uint64_t gitgraph_context_install(uint64_t host) { (void)host; return 1; }
// Linux uses Zenity and xdg-open, which app/desktop.blood runs itself.
int64_t gitgraph_desktop_pick_folder(uint8_t *out, uint64_t size) { (void)out; (void)size; return -1; }
int32_t gitgraph_desktop_open_url(const uint8_t *text, uint64_t size) { (void)text; (void)size; return 0; }
#endif
