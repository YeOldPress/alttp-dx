/* What src/os.zig asks of the Switch, and the way into the game. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
#include <switch.h>
#include <SDL.h>

void nx_random(void *buf, size_t len) {
  randomGet(buf, len);
}

int64_t nx_now(void) {
  return (int64_t)time(NULL);
}

/* What the game prints goes to zelda3.log beside it, written out as it comes
 * so that a crash leaves the line before it. main points stdout there, for
 * what's printed from C. */
static RMutex s_log_lock;

void nx_log_lock(void) {
  rmutexLock(&s_log_lock);
}

void nx_log_unlock(void) {
  fflush(stdout);
  fsync(fileno(stdout));
  rmutexUnlock(&s_log_lock);
}

void nx_log(const char *text, size_t len) {
  fwrite(text, 1, len, stdout);
}

bool nx_docked(void) {
  return appletGetOperationMode() == AppletOperationMode_Console;
}

/* Moves the thread it's called on to the second of the three cores there
 * are. Threads all start on the first. */
void nx_other_core(void) {
  Result rc = svcSetThreadCoreMask(CUR_THREAD_HANDLE, 1, 1 << 1);
  if (R_FAILED(rc))
    printf("Sound: staying on the first core, 0x%x\n", rc);
}

/* Rumble for player `pad`, or for the handheld's own Joy-Cons when that's how
 * it's being played. The motors belong to a way of holding a pad, so they're
 * looked up again whenever that changes. */
void nx_rumble(int pad, uint16_t low, uint16_t high) {
  static struct {
    u32 style;
    s32 count;
    HidVibrationDeviceHandle motors[2];
  } s_pads[9];
  static const u32 kBoth[] = {HidNpadStyleTag_NpadFullKey, HidNpadStyleTag_NpadJoyDual, HidNpadStyleTag_NpadHandheld};
  static const u32 kOne[] = {HidNpadStyleTag_NpadJoyLeft, HidNpadStyleTag_NpadJoyRight};

  /* The first player's pad, and the handheld, are both SDL's first. */
  for (int slot = pad; slot <= 8; slot = pad == 0 && slot == 0 ? 8 : 9) {
    HidNpadIdType id = slot == 8 ? HidNpadIdType_Handheld : (HidNpadIdType)(HidNpadIdType_No1 + slot);
    u32 set = hidGetNpadStyleSet(id), style = 0;
    s32 count = 0;
    for (int i = 0; i < 3 && count == 0; i++)
      if (set & kBoth[i])
        style = kBoth[i], count = 2;
    for (int i = 0; i < 2 && count == 0; i++)
      if (set & kOne[i])
        style = kOne[i], count = 1;
    if (style != s_pads[slot].style) {
      s_pads[slot].style = style;
      s_pads[slot].count = 0;
      if (count != 0) {
        Result rc = hidInitializeVibrationDevices(s_pads[slot].motors, count, id, style);
        if (R_SUCCEEDED(rc))
          s_pads[slot].count = count;
        printf("Rumble: player %d, style 0x%x: 0x%x\n", slot == 8 ? 0 : slot + 1, style, rc);
      }
    }
    if (s_pads[slot].count == 0)
      continue;
    HidVibrationValue v[2];
    v[0].amp_low = low / 65535.0f;
    v[0].freq_low = 160.0f;
    v[0].amp_high = high / 65535.0f;
    v[0].freq_high = 320.0f;
    v[1] = v[0];
    hidSendVibrationValues(s_pads[slot].motors, v, s_pads[slot].count);
  }
}

/* The asset builder and the MSU importer keep a few hundred KB each on it. */
enum { kThreadStack = 4 * 1024 * 1024 };

void *nx_thread(int (*run)(void *), void *arg) {
  return SDL_CreateThreadWithStackSize(run, "alttp-dx", kThreadStack, arg);
}

void nx_thread_join(void *t) {
  SDL_WaitThread((SDL_Thread *)t, NULL);
}

void nx_thread_detach(void *t) {
  SDL_DetachThread((SDL_Thread *)t);
}

/* The homebrew loader starts a program on a 1 MB stack, an eighth of what
 * the game has on a desktop, and the randomizer alone can want more than
 * that. So the game's own main runs on a stack of its own. It stays on the
 * main thread, which is the one SDL's video has to be used from. */
enum { kMainStack = 16 * 1024 * 1024 };

int zelda_main(int argc, char **argv);

static int s_argc;
static char **s_argv;
static int s_result;

__attribute__((used)) static void run_main(void) {
  s_result = zelda_main(s_argc, s_argv);
}

__attribute__((noinline)) static void call_on_stack(void *top) {
  __asm__ volatile(
      "mov x19, sp\n"
      "mov sp, %0\n"
      "bl run_main\n"
      "mov sp, x19\n"
      :
      : "r"(top)
      : "x0", "x1", "x2", "x3", "x4", "x5", "x6", "x7", "x8", "x9", "x10", "x11", "x12", "x13", "x14",
        "x15", "x16", "x17", "x18", "x19", "x30", "v0", "v1", "v2", "v3", "v4", "v5", "v6", "v7", "v8",
        "v9", "v10", "v11", "v12", "v13", "v14", "v15", "v16", "v17", "v18", "v19", "v20", "v21", "v22",
        "v23", "v24", "v25", "v26", "v27", "v28", "v29", "v30", "v31", "cc", "memory");
}

int main(int argc, char **argv) {
  /* Some loaders pass no arguments at all, and the game skips the first. */
  static char *no_args[] = {"zelda3", NULL};
  s_argc = argc > 0 ? argc : 1;
  s_argv = argc > 0 ? argv : no_args;
  if (freopen("zelda3.log", "w", stdout) != NULL)
    setvbuf(stdout, NULL, _IOLBF, 1024);
  char *stack = aligned_alloc(0x1000, kMainStack);
  if (stack == NULL)
    return 1;
  call_on_stack(stack + kMainStack);
  free(stack);
  return s_result;
}
