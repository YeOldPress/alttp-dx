/* Folders and file details, which SDL3 has calls for and SDL2 doesn't.
 * compat.zig uses these wherever the game runs on SDL2, and os.zig on the
 * Switch. C, so that each system's own headers say how a dirent is laid out. */
#include <dirent.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

struct files_stat_result {
  int64_t size;
  int64_t modified;
  int is_dir;
};

int files_stat(const char *path, struct files_stat_result *out) {
  struct stat st;
  if (stat(path, &st) != 0)
    return -1;
  out->size = st.st_size;
  out->modified = st.st_mtime;
  out->is_dir = S_ISDIR(st.st_mode);
  return 0;
}

void *files_open_dir(const char *path) {
  return opendir(path);
}

/* The next entry's name, past . and .., or null at the end. */
const char *files_next(void *d) {
  struct dirent *e;
  while ((e = readdir((DIR *)d)) != NULL) {
    if (strcmp(e->d_name, ".") != 0 && strcmp(e->d_name, "..") != 0)
      return e->d_name;
  }
  return NULL;
}

void files_close_dir(void *d) {
  closedir((DIR *)d);
}

static int make_one(const char *path) {
  struct files_stat_result st;
  if (files_stat(path, &st) == 0)
    return st.is_dir ? 0 : -1;
  return mkdir(path, 0777);
}

/* Makes a folder and the ones it's in. Fine if it's already there. */
int files_make_dir(const char *path) {
  char buf[1024];
  size_t n = strlen(path);
  if (n == 0 || n >= sizeof(buf))
    return -1;
  memcpy(buf, path, n + 1);
  while (n > 1 && buf[n - 1] == '/')
    buf[--n] = 0;
  for (size_t i = 1; i < n; i++) {
    /* Not the drive's own slash, in "sdmc:/switch". */
    if (buf[i] != '/' || buf[i - 1] == ':')
      continue;
    buf[i] = 0;
    int rc = make_one(buf);
    buf[i] = '/';
    if (rc != 0)
      return -1;
  }
  return make_one(buf);
}

/* A file or an empty folder. Fine if it's already gone. */
int files_remove(const char *path) {
  struct files_stat_result st;
  if (files_stat(path, &st) != 0)
    return errno == ENOENT ? 0 : -1;
  return st.is_dir ? rmdir(path) : unlink(path);
}

/* A rename that takes the place of what's there. The Switch's own refuses
 * to, where everyone else's does it without being asked. */
int files_rename(const char *from, const char *to) {
#ifdef __SWITCH__
  struct files_stat_result st;
  if (files_stat(from, &st) != 0)
    return -1;
  if (!st.is_dir && strcmp(from, to) != 0)
    files_remove(to);
#endif
  return rename(from, to);
}
