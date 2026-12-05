# MSU-1 music packs

MSU-1 packs replace the SNES soundtrack with recorded music. ALTTP-DX plays
them in the ordinary game and in randomizer seeds, and keeps as many packs as
you like.

## Turning it on

Turn on **MSU Audio** under Sound (`EnableMSU = true`), and pick a pack with
**MSU Pack**. Track `n` plays from `<MSUPath><n>`, as `.pcm`, `.flac`, `.ogg`
or `.opuz`: the first of those there, whichever kind it is. Mono and stereo
output both work, at any **Audio Frequency**.

## The Music screen

**Music** on the start menu is where the soundtracks live. On the left are the
game's own soundtrack, every installed pack and **Import a Pack…**. On the
right is the one picked, with its tracks listed by name. Tracks a pack leaves
out are grayed, because the SNES music plays there instead.

Along the bottom is a player: back, play or pause, next, and stop, with what's
playing, how far in and how long it is. When a track ends, the next one plays.
A pack's tracks play through once. The game's own songs loop forever, so the
player gives each two and a half minutes and fades it out. P (or Y on a pad)
plays and pauses, and `[` `]` (or the shoulder buttons) skip. A click picks a
track, and a click on the picked one plays it.

For each pack:

- **Use This Pack** plays it in the game (so does **MSU Pack** under Sound).
- **Deluxe** says whether it's a deluxe pack.
- **Shrink to FLAC** converts its `.pcm` tracks to FLAC.
- **Rename** changes its name, and `MSUPath` with it if it's the one playing.
- **Show** opens its folder.
- **Delete** removes it, after asking.

The Music screen belongs to the modern start menu. In the retro style,
**Import MSU-1** brings packs in the old way.

## Importing a pack

**Import a Pack…**, or a pack's folder, `.zip` or `.7z` dropped on the
window, finds the tracks whatever the pack calls them and says what it found.
It asks what to call the pack (the folder or archive's name to start with) and
copies it into a folder of its own, `msu/<name>/`. A bar shows how far it's
got, and B or Esc stops it without touching the packs you already have. The
pack you just imported is the one that plays, with MSU switched on if it
wasn't. Importing a pack again replaces only that pack.

A pack of `.pcm` tracks can go in as FLAC, ticked unless you untick it as you
name it. Each track is decoded again and checked against the original, sample
for sample, before the `.pcm` is let go of. A `.7z` is streamed straight to
disk instead of being unpacked in memory, so even a large pack imports with
little memory.

A pack installed by an older version, loose in `msu/` itself, is moved into
`msu/Earlier import/` the first time the game starts, and `MSUPath` follows.

From a terminal:

```sh
zelda3 tools check-msu my_pack.zip
zelda3 tools import-msu my_pack.7z --name "My Pack"
zelda3 tools shrink-msu
```

## Deluxe packs

Deluxe packs have a track for each area and doorway rather than each song. A
pack says it's one in a `pack.ini` beside its tracks (`Deluxe = 1`). An import
sets that when the pack has deluxe-only tracks, and the Music screen's
**Deluxe** switch changes it either way. Where a deluxe pack leaves an area
out, its ordinary track for that song plays. Older inis that said `deluxe`,
`opuz` or `deluxe-opuz` are turned into `true` (and a `pack.ini`) when the
game starts.

## Track formats

FLAC sounds exactly like the `.pcm` in about half the space. Ogg Vorbis takes
about an eighth, and you won't hear the difference either. Tracks can be any
sample rate (the game resamples them to its own) and keep their loop point as
a `LOOPSTART` tag, in samples at the track's own rate, the way game music rips
usually do.

To make your own from a `.pcm`, skip its 8-byte header, which holds the loop
point:

```sh
tail -c +9 track-1.pcm > track-1.raw
oggenc -r -q 5 -c LOOPSTART=123456 -o track-1.ogg track-1.raw
```

MP3 isn't supported: it pads every file with a little silence, which would
click at each loop.
