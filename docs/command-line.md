# Command line, debug keys and checking

For working on ALTTP-DX rather than playing it.

## Options

- `zelda3 --config <path>` uses another ini.
- `zelda3 --build-assets` builds the asset file and exits.
- `zelda3 --data-dir` prints where the ini, assets and saves live.
- `zelda3 --pad-info` says what each connected controller is, what its face
  buttons are labeled and do, and whether it has a rumble motor.
- `zelda3 <rom>` runs the original machine code alongside the game and
  compares RAM every frame. This is how the game is verified.
- `zelda3 --render <chapter> <script> <out.bmp>` plays a button script from a
  snapshot in `saves/ref` with no window and saves the last frame. `s<n>` in
  place of the chapter starts from your own quick-save slot n instead. A script
  is steps of frames and the buttons held for them: `60,1:start,20,1:select,30`.
  `CRT=arcade` (or any look) draws that frame through the real CRT shaders,
  with the look's own curve and bezel, in a window that never shows, and
  `SCALE=n` makes it n pixels to a SNES pixel (3 unless said). It needs SDL's
  GPU renderer. This is how the README's CRT pictures are made. `CRT_FLAT=1`
  leaves off the look's curve and bezel, so shots of different looks line up
  pixel for pixel.
  `VIDEO=path` keeps every frame, not just the last, one after another as
  raw 32-bit pixels (ffmpeg's `-f rawvideo -pix_fmt bgr0 -r 60`, at the size
  it prints; a named pipe into ffmpeg saves the disk). With `CRT=` too, every
  frame goes through the GPU as the window's do, at `SCALE`, so HD water and
  lava and the GPU's lighting are in it (`CRT=off SCALE=5` is 1990x1120);
  without, it's the plain frame, one pixel a SNES pixel. And `AUDIO=path.wav` the sound the script made, at 48000 Hz,
  a sixtieth of a second of it for each frame so the two line up. `MUSIC=0`
  leaves the music out of that sound and keeps the sound effects. Set
  `SET=Sound.EnableMSU=false` to hear the SNES music rather than an MSU
  pack's.
  `ENTRANCE=n` goes in through dungeon entrance n before the script starts
  and prints the room it lands in, as a way into any room. `POKE=addr:value`
  (comma-separated, `0x` for hex) writes bytes of the game's RAM after that,
  to set something up: `POKE=0x202:6` puts the fire rod in Link's hands.
  With `-` for the chapter, `ROOM=n` boots from power-on straight into
  dungeon entrance n on a made-up file, no snapshot needed (4 is Hyrule
  Castle's torchlit hall). `ROOMID=n` with it moves over to room n of that
  dungeon (`ROOM=53 DARK=1 ROOMID=0x14` is Turtle Rock's lava pipe room;
  `DARK=1` makes it a Dark World file), and `BOSS=1` has that room's boss
  beaten already, so a boss room's prize falls as Link comes in.
  `SAY=msg@frame` opens message msg (`0xb4@60`) that many frames into the
  script, as a sign or a telepathic tile would, and
  `LATEPOKE=frame:addr:value;...` is POKE that many frames in, once the
  game's under way (`150:0x20:0xf0` moves Link). `BIRD=k` boots onto the overworld
  where the flute's bird drops Link instead (0 to 7; 7 is Lake Hylia), and
  `OUTSIDE=n` where dungeon room n's exit comes out, or `SPOT=lake` out in
  Lake Hylia by the island. `SRAM=path` reads a sram.dat of three save
  files first, the way the game reads `saves/sram.dat`, to look at the file
  select from power-on (`-` with `700,1:start,150,1:start,150` gets there).
  `AUTOPICK=1`, with `--rando`, has the file select go straight into the
  first file, or to naming one, as the menu's Continue and New Seed do
  (its saves go to `saves/rando/`, so run it somewhere that isn't yours).
  `NEWFILE=1` makes the made-up file a brand-new one instead, as naming a
  file makes it; with `RANDO=n` it's set up for the seed's world state
  and starting items, so on its own an Open mode file
  stops at the menu of places to start (`NEWFILE=1|RANDO=5` with
  `200,5:a,150,120:down,150` picks Link's House and walks out the door) and
  a Standard one (`RSET=mode:standard`) wakes in bed on the rainy night, and
  with `ROOM`, `BIRD` or `OUTSIDE` it starts there on that new file (a
  Standard one with the uncle already gone). `ROOM=n` there counts as going
  in by entrance n's own door, so a Retro seed's shop knows itself and a
  take-any cave (`ROOM=0x3e` for Snitch Lady East) leads into its shop room.
  `RECEIVE=item@frame` hands Link an item that many frames into the script,
  as an NPC would, or as a chest would with `item@frame:chest`: an item
  receipt number (`0x50`) or a randomizer item's name (`progressive_sword`,
  worked out from what Link has then), up
  to eight separated by `;`. It's a way to see what a receipt shows and does
  (`ROOM=4|RANDO=5|RECEIVE=0x4e@100:chest` with `215` is half magic and
  its HUD). `RSET=mode:inverted,goal:pedestal` makes `RANDO`'s seed with
  those settings instead of alttpr.com's defaults: `name:value` pairs split
  by commas, each a setting by its name in the code (`mode`, `glitches`,
  `item_placement`, `dungeon_items`, `accessibility`, `goal`,
  `crystals_tower`, `crystals_ganon`, `weapons`, `item_pool`,
  `item_functionality`, `hints`, `boss_shuffle`) and a value the same way
  (`open`, `standard`, `inverted`, `retro`; `none`, `overworld`,
  `hybrid_major`, `major`, `no_logic`; `basic`, `advanced`; `standard`, `mc`,
  `mcs`, `full`; `items`, `locations`, `none`; `ganon`, `fast_ganon`,
  `dungeons`, `pedestal`, `triforce_hunt`, `ganonhunt`, `completionist`; 0 to
  7; `randomized`, `assured`, `vanilla`, `swordless`; `normal`, `hard`,
  `expert`; `on` or `off` (or 1 or 0); `none`, `simple`, `full`, `random`).
  The Enemizer settings go the same way: `enemy_shuffle` (`none`,
  `shuffled`, `random`), `pot_shuffle` (`on`, `off`), `enemy_damage`
  (`default`, `shuffled`, `random`) and `enemy_health` (`default`, `easy`,
  `hard`, `expert`), so `RSET=enemy_shuffle:random,enemy_health:hard`.
  `entrance_shuffle` takes `none`, `simple`, `restricted`, `full`,
  `crossed` or `insanity` (`RSET=entrance_shuffle:crossed`), and with it
  `OUTSIDE=n` comes out where the shuffle sends room n's exit.
  Anything left out stays the default. `BOSSES=eastern_palace:moldorm,gt_top:kholdstare`
  puts those bosses in those arenas of `RANDO`'s seed (the arena and boss
  names in `src/rando/world.zig`), to look at a swap with `RSET=boss_shuffle:full`. With `RANDO=n`, `TRACKER=overlay` (or `window`, `off`)
  saves the frame at twice its size with the item tracker as it's placed
  (`window` puts the window's picture to the right of the game's), and `TRACKER_OPTS="Size=compact"`
  sets its options the same way. `TRACKER_CLICK="10,118;240,75,right"`
  clicks the tracker at points in its own layout units (SNES pixels from
  its top left), up to eight, and `TRACKER_HOVER="45,120"` leaves the
  pointer there, tooltip and all. `TRACKER_FULL=1` shows the tracker up
  over the whole picture, as its button brings it, and `TRACKER_FULL=RDD`
  moves its cursor with those d-pad presses first; `TRACKER_FULL=SDD` shows
  its settings page instead, two lines down. And
  `SET="Graphics.Particles=0;General.ExtendedAspectRatio=16:9"` overrides
  settings from the ini for that picture.
- `zelda3 --preview "<options>" <script> <out.bmp>` is the same from
  power-on with the options in one argument instead of the environment,
  `ROOM=4|CRT=off|SCALE=2|SET=Graphics.DynamicLighting=0`. It's how the start
  menu takes its pictures of the graphics settings, into `previews/` beside
  the ini.
- `zelda3 --menu-shot <screen> <out.bmp>` draws a start menu screen
  (`main`, `settings`, `features`, `controls`, `achievements`, `rando`,
  `rando_home`, `rando_saves`, `tracker`) with no window, in the style the ini's
  `StartMenuStyle` says. `LIST_ROW=n` picks a row on the lists, `INFO=1`
  opens the info box, `CTL_ROW=n` and `CAPTURE=1` set up the Controls
  screen. For `rando`, the Built-in Randomizer: `RANDO_SEED=n`,
  `RANDO_PRESET=beginner` (or `default`, `veetorp`, `crosskeys`, `quick`,
  `nightmare`), `RANDO_SET=` settings as `RSET` has them, on top of the
  preset, `RANDO_RANDOM=tower` (or `ganon`, or `both`) for Random crystals,
  `RANDO_ROW=preset` (or a setting's name, `roll`, `type_seed`, `spoiler`,
  `tracker_settings`, `play`) for the row picked, and `RANDO_TYPED=123` for
  a seed being typed. `tracker` is the page New Seed's and Continue's
  Tracker Settings open, the tracker's options alone; `LIST_ROW=n` picks one.
  `rando_home` and `rando_saves`, its front page and Continue, show the
  seeds in `saves/rando/` beside the ini: `RANDO_HOME=0` picks New Seed (1,
  Continue) and `RANDO_SAVES_ROW=n` a seed on Continue. `RACE_FILE=path`
  opens that race file's question on the front page, and `RACE_DIALOG=off`
  (or `creator`, `on`, `mystery`) has New Seed's Make Race Seed question up.
  `RACE_DONE=1` shows the window making one ends with, for a made-up code;
  `RACE_LOCK=1` with either ticks the password lock (and makes up a
  password).
- `zelda3 tools rando <seed> [settings]` prints the built-in randomizer's
  spoiler log for a seed: the settings, the medallions, the prizes, the
  bosses when they're shuffled, and every location. The settings are as
  `RSET` has them (`zelda3 tools rando 5 mode:inverted,dungeon_items:full`),
  or `legacy` for the world a file from before the settings (save version 1)
  makes. It exits with 1 when the seed can't be finished.
- `zelda3 --race <file.dxrace> [--password <password>]` plays a race seed
  without the menu, in its race's folder under `saves/rando/`, as opening it
  on the randomizer's front page does. A locked one needs its password.
- `zelda3 tools race <off|creator|on|mystery> [settings] [--lock]` makes a
  race seed file in the working directory, as New Seed's Make Race Seed
  does, with the settings as `RSET` has them, and prints its name and code.
  With `creator`, the spoiler log goes beside it. `--lock` locks it with a
  password, printed and saved beside it as `race-<code>-password.txt`.
  Handy for a bot that hands out race seeds and posts the password at the
  start.
- Seeds from alttpr.com play in alttpr-player, a project of its own;
  `zelda3 seed.sfc` says so and exits.

## Debug keys

| Key | Action |
| --- | --- |
| Tab | Turbo |
| F1-F10 | Load snapshot (Shift saves, Ctrl replays) |
| W | Fill health and magic |
| Ctrl+E | Walk through walls |
| Ctrl+R | Reset |

`zelda3.ini` lists the rest, and every key and gamepad button can be rebound
there.

## Checking against the original

```sh
zig build test
zig run other/check_ancilla_parity.zig
```

The second builds the original C from commit `fbbb3f9` beside ALTTP-DX and
compares them.
