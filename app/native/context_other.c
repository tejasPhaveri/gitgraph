// Other hosts open the same menus with a click on a branch or the row's "…".
#include <stdint.h>
uint64_t dal_context_install(uint64_t host) { (void)host; return 1; }
uint64_t dal_context_probe(double x, double y) { (void)x; (void)y; return 0; }
