/* SDL2 for the -Dsdl2 build, which the Switch needs because devkitPro has
 * no SDL3. compat.zig is the only thing that sees these declarations; the
 * game keeps talking SDL3 to it. */
/* Newlib asks <stddef.h> for wint_t, and the stddef.h translate-c brings
 * along ignores the request, so it is spelled out here first. */
#ifdef __SWITCH__
typedef __WINT_TYPE__ wint_t;
#endif
#define SDL_MAIN_HANDLED 1
#undef _FORTIFY_SOURCE
#include <SDL.h>
