/* The one SDL translation unit. build.zig runs translate-c over this file
 * and hands the result to sdl.zig as the "sdl_c" module. */

/* Newlib asks <stddef.h> for wint_t, and the stddef.h translate-c brings
 * along ignores the request, so it is spelled out here first. */
#ifdef __SWITCH__
typedef __WINT_TYPE__ wint_t;
#endif
/* translate-c cannot parse arm_neon.h, which SDL pulls in on ARM targets.
 * SDL2 spelled this guard SDL_DISABLE_ARM_NEON_H. */
#define SDL_DISABLE_NEON 1
/* Optimized builds define _FORTIFY_SOURCE, which makes mingw's headers
 * inline checked wrappers that translate-c turns into unused locals. */
#undef _FORTIFY_SOURCE
#include <SDL3/SDL.h>
