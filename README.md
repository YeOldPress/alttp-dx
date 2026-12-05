# ALTTP-DX

*The Legend of Zelda: A Link to the Past*, rebuilt to run natively on PC,
with the extras a modern re-release would have.

<img src="docs/screenshots/start-menu.png" alt="The ALTTP-DX start menu: the Triforce and the title in gold rings, with Settings, Features, Controls, Achievements, Tools, Music, Play and Randomizer" width="640">

- **Dynamic lighting:** torches that really light the room, soft shadows,
  glowing lava and magic, a storm on the opening night, and a lantern whose
  light walls and cliffs block
- **HD water and lava,** redrawn at your screen's own resolution, with waves,
  foam, reflections and a wake behind Link when he swims
- **Particles:** embers, sparks, leaves, splashes, mist, fireflies, drifting
  dust, heat shimmer and shockwaves
- **Difficulty:** Easy, Normal or Hard for each save file, or every part of
  it set by hand, and a **Retry Room** that puts Link back at the door when
  he falls
- **Widescreen,** with a camera that keeps the whole wide picture in the area
  you're in and a HUD that moves out to the edges
- **CRT filters:** seven looks, from clean scanlines to a composite signal
  falling apart on a cheap TV, run as real GPU shaders, with curvature, a TV
  bezel, afterglow and HDR
- **Randomizer:** built in, with alttpr.com's settings and presets, and an
  item tracker that updates itself
- **MSU-1** music packs, as many as you like, with tracks as `.pcm`, FLAC, Ogg
  Vorbis or `.opuz`
- **Quality of life:** item switching with L and R, a second item on X, Save
  and Continue, continuing from the dungeon you saved in, and optional
  gameplay tweaks and bug fixes
- **Achievements:** 49 of them, from the story to the secrets to a few
  challenges
- **Rumble** for hits, explosions, bosses, the hammer and more
- **Updates itself:** the start menu offers each new version and installs it
  when you say so
- **Modding and languages:** the tools are built in, under **Tools** on the
  start menu

You bring your own US ROM. No game data ships here, and once the assets are
built the ROM isn't needed again.

## Download

[Releases](https://github.com/YeOldPress/alttp-dx/releases) have the game for
each platform, with everything it needs inside, the tools included:

| | Download |
| --- | --- |
| macOS 11+, Apple Silicon | `alttp-dx-*-macos-arm64.zip` |
| Linux x86_64, glibc 2.35+ | `alttp-dx-*-x86_64.AppImage` |
| Windows x86_64 | `alttp-dx-*-windows-x86_64.zip` |

The numbered releases are the ones to play. **Nightly** is the latest work in
progress, rebuilt overnight whenever something's changed.

- **Mac:** the app isn't notarized, so the first time, run
  `xattr -dr com.apple.quarantine /Applications/ALTTP-DX.app` or allow it
  under System Settings → Privacy & Security.
- **Linux:** `chmod +x` the AppImage first. If it complains about FUSE,
  install `libfuse2` or `fuse3`, or run it with `--appimage-extract-and-run`.
- **Windows:** SmartScreen asks once: "More info", then "Run anyway".

Put the game somewhere you can write to, so it can update itself. Up to v1.8
the tools were a separate download, `zelda3-tools`; they're inside the game
now, and the old download can go.

### Updates

When the start menu opens, it asks GitHub in the background whether there's a
newer version. If there is, an **Update** button shows up under the title.
Nothing downloads until you press it. The game checks the download against
the size and SHA-256 GitHub publishes, puts it in place and restarts:

- **Mac:** the whole `ALTTP-DX.app` is swapped for the new one. A file the
  game downloads itself isn't quarantined, so `xattr` is a one-time thing.
- **Linux:** the AppImage is replaced in place, under the same name, so your
  shortcuts keep working.
- **Windows:** the files beside `zelda3.exe` are replaced, except your
  `zelda3.ini`.

Your saves and settings carry over. Under General, **Check For Updates** turns
this off, and **Update Channel** picks **Releases** or **Nightly**. The start
menu's bottom-right corner shows which version you're on, and a build you made
yourself never offers to update. From a terminal, `--version` prints the
version, `--check-update releases` asks without changing anything, and
`--update releases` (or `nightly`) does the whole thing.

## Playing

Start the game, give it your ROM when it asks (drag the `.sfc` onto the
window), and press **Play**. It builds its assets from the ROM once and checks
them every time after that. A new save file asks how hard you want it, right
after you name it.

| Button | Key | | Key | Action |
| --- | --- | --- | --- | --- |
| D-pad | Arrows | | Alt+Enter | Fullscreen |
| Start | Enter | | P | Pause |
| Select | Right Shift | | Ctrl+Up/Down | Window size |
| A | X | | Shift+= / Shift+- | Volume |
| B | Z | | | |
| X | S | | | |
| Y | A | | | |
| L / R | C / V | | | |

Everything can be rebound, from **Controls** in the start menu or in the game.
The menus name each button by what's printed on your pad, Xbox, PlayStation or
Switch.

The Mac app and the AppImage keep `zelda3.ini`, the assets and your saves in
`~/Library/Application Support/alttp-dx` or `~/.local/share/alttp-dx`. On
Windows everything stays in the game's folder. If you played it back when it
was called alttp-zig, your old folder moves over by itself on the first start.

## Difficulty

Each save file has its own difficulty. A new file asks for **Easy**,
**Normal** or **Hard** after you name it, and the **Difficulty** page of the
Select menu changes it any time, or sets each part of it by hand:

<table>
  <tr>
    <td><img src="docs/screenshots/difficulty-choose.png" alt="Choose Your Difficulty, as a new file asks it: Easy, Normal or Hard, each with a line on what it does" width="384"></td>
    <td><img src="docs/screenshots/settings-difficulty.png" alt="The Difficulty page with the Easy preset: half damage taken, double invincibility, more hearts when low, safe pit falls and Retry Room" width="384"></td>
  </tr>
</table>

| Setting | Choices |
| --- | --- |
| **Damage Taken** | Quarter, Half, Three Quarters, Normal, One and a Half, Double, Quadruple, One Hit |
| **Damage Dealt** | Half, Three Quarters, Normal, One and a Half, Double |
| **Invincibility** | how long Link blinks after a hit: Normal, One and a Half, Double, Triple |
| **Hearts** | None, Normal, or More When Low (a heart where an enemy would have dropped nothing, while the low health beep is sounding) |
| **Pit Falls** | Hurt, or Safe |
| **Magic and Ammo** | Normal, Half Magic, or Free (no magic, arrows or bombs used up) |
| **Game Over** | Normal, or Retry Room |

- **Easy** halves the damage Link takes, doubles his invincibility, drops
  more hearts when he's low, makes pits safe and turns on Retry Room.
- **Normal** is the game exactly as it was made.
- **Hard** doubles the damage Link takes, and enemies, grass and pots stop
  giving out hearts.

Changing any row by hand makes it **Custom**.

**Retry Room** takes a snapshot in memory each time Link walks into a new room
or area. When he falls, the game over screen offers to put him back where he
came in, with at least the hearts Continue would give him. The save file isn't
touched, so whatever he picked up in that room since walking in is gone again.
**Game Over** leaves the usual choices.

Playing a file on anything easier than Normal turns its achievements off for
good, the same as cheats do. Just looking through the settings doesn't count.
Randomizer seeds always play on Normal: they have plenty of settings of their
own.

## Lighting, water and weather

Dark rooms are lit for real. Torches, braziers and sconces flicker and light
the room around them, walls cast soft shadows, and anything that burns,
sparks or glows lights up its surroundings, from fire rod shots to Turtle
Rock's lava to Agahnim's lightning. Rooms that aren't dark dim a little when
they have a fire for it to light, and rooms without one are left as the
original draws them.

<table>
  <tr>
    <td><img src="docs/screenshots/lighting-torches.png" alt="A dark castle passage lit by flickering wall torches, their light pooling on the purple stone" width="384"></td>
    <td><img src="docs/screenshots/lighting-lava.png" alt="Turtle Rock's lava glowing orange under the pipes, with embers rising off it" width="384"></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/lighting-lightning.png" alt="Agahnim bringing down lightning, its cold light spreading across the floor" width="384"></td>
    <td><img src="docs/screenshots/lighting-lasers.png" alt="Laser eyes in Turtle Rock firing red beams that light the floor below them" width="384"></td>
  </tr>
</table>

**Water,** out in the world and down in caves and dungeons, is redrawn at the
screen's own resolution. Deep water reads darker than the shallows, small
waves catch the light, foam breaks along the shore, Link leaves a wake when he
swims, and he and anything else in the water are reflected in it. Swamp
Palace's water stays clear, so the floor shows through. Turtle Rock's lava is
redrawn the same way, churning under a cooling crust.

**The opening night** gets a proper storm: heavier rain that splashes where it
lands, and lightning that no longer strikes on a fixed beat. Link's lantern
throws a warm pool of light around him, held a step ahead, and the house,
cliffs, bushes and rocks cast shadows in it.

<table>
  <tr>
    <td><img src="docs/screenshots/lighting-water.png" alt="Link swimming in Lake Hylia by the whirlpool, the water redrawn smooth with drifting light and foam" width="384"></td>
    <td><img src="docs/screenshots/lighting-rain.png" alt="The rainy opening night outside Link's house, his lantern lighting the grass around him" width="384"></td>
  </tr>
</table>

**Particles:** embers rise off fire, the sword sparks off walls, cut bushes
shed leaves, waterfalls throw up mist, the air shimmers over lava and the
desert sand, bombs send shockwaves rippling out, fireflies blink in the Lost
Woods, dust drifts in the light from windows, and magic and crystals bloom.

It's all drawing: the game plays the same with it on or off. **Dynamic
Lighting**, **Lighting Quality** (Full, or Simple for slower graphics cards),
**Room Dimming**, **Particles** and **HD Water/Lava** are under Graphics in
Settings, each with a before-and-after picture of your own game. Shadows,
glow and HD Water/Lava need a GPU. **Dim Flashes** softens the lightning and
the flicker.

## Settings

**The start menu** opens before the game: Play, Settings, Features, Controls,
Music, Tools, Randomizer and the achievements. Press Y or I on any setting to
see what it does. **Start Menu Style** under General switches between the
modern menu and the retro 8x8 one, and **Start Menu** turns it off. It plays
the file select's music softly while it's open; **Menu Music** turns that
off.

<img src="docs/screenshots/start-settings.png" alt="The start menu's Settings screen, its General settings listed down the left with an info panel beside them" width="640">

**In the game,** press Select. The menu slides down with Continue, Save and
Continue, and Save and Quit, with the settings on the pages after it: General,
Graphics, Sound, Features, Controls, Achievements and Difficulty. L and R move
between them, and Select again puts it away. The player select screen has the
settings too.

<table>
  <tr>
    <td><img src="docs/screenshots/pause-menu.png" alt="The Select menu: Paused, with Continue, Save and Continue, and Save and Quit" width="384"></td>
    <td><img src="docs/screenshots/settings-general.png" alt="The General settings page: Start Menu, Start Menu Style, Menu Music, 40th Banner, Check For Updates, Update Channel and Autosave" width="384"></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/settings-info.png" alt="The info box for Start Menu, explaining what it does and when it takes effect" width="384"></td>
    <td><img src="docs/screenshots/file-select.png" alt="The player select screen, with Settings beside Quit Game" width="384"></td>
  </tr>
</table>

Most settings take effect straight away. The ones that can't say so.

### Gameplay tweaks

Under **Features**, each one off or on:

- **Switch Items With L/R** and **Second Item On X**
- **Continue From Dungeon:** save in a dungeon, and continuing starts at its
  entrance instead of Link's House or the Sanctuary
- **Turn While Dashing**, **Cancel Bird Travel**, and **Mirror To Dark World**
- **Collect With Sword** (hearts and the like) and **Break Pots With Sword**
- **More Active Bombs**, **Carry More Rupees**, and **Max Items In Yellow**
- **Digging Game Pity:** the digging game's heart piece after 250 digs
  without it
- **No Low Health Beep** and **Skip Intro**
- **Misc Bug Fixes**, and **Game Changing Fixes** for the ones that change
  how the game plays

### CRT filters

**CRT Filter**, under Graphics, draws the picture like an old screen. With
SDL's GPU renderer (Metal on a Mac, Vulkan on Windows and Linux) the looks run
as real shaders.

<img src="docs/screenshots/crt-tv-full.png" alt="Consumer TV: the Tower of Hera in widescreen on a curved tube, framed by a TV bezel that catches the screen's light" width="796">

Up close, at the size they're drawn:

<table>
  <tr>
    <td><img src="docs/screenshots/crt-off.png" alt="Off: plain, even pixels" width="420"><br><b>Off</b>: plain pixels</td>
    <td><img src="docs/screenshots/crt-scanlines.png" alt="Scanlines: dark gaps between the lines" width="420"><br><b>Scanlines</b>: scanlines alone, the beams fattening on bright colors and thinning in the dark</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/crt-arcade.png" alt="Arcade: hard lines and a strong aperture grille" width="420"><br><b>Arcade</b>: hard lines and a strong grille, like an arcade monitor up close</td>
    <td><img src="docs/screenshots/crt-soft.png" alt="Soft: gentle lines and a faint shadow mask" width="420"><br><b>Soft</b>: gentle lines and a faint shadow mask</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/crt-tv.png" alt="Consumer TV: soft lines, a slot mask and a glow" width="420"><br><b>Consumer TV</b>: a home TV: soft lines, a slot mask, a glow, a little smear and darker corners, curved and framed</td>
    <td><img src="docs/screenshots/crt-composite.png" alt="Composite: color bleeding past its edges, halos and a ghost" width="420"><br><b>Composite</b>: a real NTSC signal taken apart by a cheap TV: rainbows on dithering, dot crawl, color bleeding, halos and a ghost from the cable</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/crt-lcd.png" alt="LCD: a fine grid between the pixels" width="420"><br><b>LCD</b>: a handheld's screen: a fine grid between the pixels, no lines</td>
    <td></td>
  </tr>
</table>

**CRT Scanlines**, **CRT Mask**, **CRT Glow** and **CRT Afterglow** turn each
part up or down, from 0 to 200% of the look as it comes. **CRT Curvature**
bows the picture like a tube, **TV Bezel** puts it in a frame whose plastic
catches the light from the screen, and **HDR** lets it shine past white on a
display that has it. Picking a look loads its own defaults, and **Reset CRT
Settings** puts them back. Randomizer seeds get the filters on the game, but
not on the tracker. Without a GPU renderer, each look falls back to a simpler
version of itself.

**Pixel Scaling** decides how the pixels are blown up to the window:
**Sharp** (even, square pixels at any size, with soft edges), **Nearest**
(crispest, but uneven at most sizes), **Smooth** (blurred) or **xBR**
(diagonals and curves rounded off, flat areas crisp).

### Achievements

There are 49 achievements: the story, collecting things, the side quests and
secrets, and a few challenges, such as beating a boss without being hit. Each
one unlocks with a banner at the top of the screen. The list is in the start
menu and on the Select menu's Achievements page, with what each one asks for.

They count across all three save files and are kept in
`saves/achievements.txt`. Loading a save that's already far along unlocks
everything it has done. Cheats pause them until you're back at the title or
the file select. Randomizer seeds and files played easier than Normal don't
count.

### Music and MSU-1

**Music** on the start menu holds the game's own soundtrack and every MSU-1
pack you've installed, each to listen to track by track. **Import a Pack…**
(or a folder, `.zip` or `.7z` dropped on the window) copies a pack into a
folder of its own and can store its `.pcm` tracks as FLAC, about half the
size with exactly the same sound. Turn on **MSU Audio** under Sound and pick
the pack with **MSU Pack**. Deluxe packs, with a track for each area, work
too.

[The MSU-1 guide](docs/msu.md) has the rest: the Music screen, importing,
deluxe packs and track formats.

## Randomizer

**Randomizer** in the start menu makes a seed here and plays it in the game
itself, with everything this port adds. Pick one of alttpr.com's presets or
set its settings one by one: world state, glitches, item placement, dungeon
items, accessibility, goal, crystals, swords, item pool and functionality,
hints and boss shuffle. Then roll or type a seed and play. Each seed keeps its
own save, apart from the ordinary game's, and **Continue** lists them with
their progress and settings.

It's the [VT randomizer](https://github.com/sporchia/alttp_vt_randomizer)'s
logic (alttpr.com's) ported over, every location randomized and every seed
checked to be beatable. An item tracker goes over the game, in its own window
or over the whole picture on a controller trigger. It colors what's in logic
and takes clicks, for checks you've done and guesses at prizes and medallions.
Seeds generated on [alttpr.com](https://alttpr.com) itself play in
alttpr-player, a project of its own.

[The randomizer guide](docs/randomizer.md) has the rest: the settings and how
they differ from alttpr.com, the tracker and its options.

## Tools

Everything to do with the assets besides playing: building them, exporting the
maps, text, graphics and music to edit, building them back (by itself, each
time you save a change, if you like), and playing to try it. They show the
exported pictures, check `.zspr` Link sprites, and add languages from
translated ROMs. **Tools** on the start menu opens them right there in the
menu: the pages down the left, the one you picked in the middle, and what each
job has to say in a column of its own. Mouse, keys or a pad all drive it, and
**Back** returns to the menu. Mods and translations play straight from the
start menu, which marks them as custom assets.

<table>
  <tr>
    <td><img src="docs/screenshots/tools-build.png" alt="Tools in the start menu: its pages down the left, the Build Assets page in the middle, and the activity column on the right" width="480"></td>
    <td><img src="docs/screenshots/tools-mod.png" alt="The Mod the Game page: a work folder to export to and build back from, with an option to rebuild whenever a file is saved" width="480"></td>
  </tr>
</table>

From a terminal, `zelda3 tools` opens the window, and a command does the job
without one:

```sh
zelda3 tools export --rom zelda3.sfc --out my_mod
zelda3 tools build --from my_mod
zelda3 tools extract-dialogue --rom german.sfc --out langs
zelda3 tools build --languages de,fr --lang-dir langs
zelda3 tools help
```

On a Mac, `zelda3` is `ALTTP-DX.app/Contents/MacOS/zelda3`; on Linux, the
AppImage takes the same commands.

To play in a language you've added, pick it with **Language** under General.
Only the US ROM builds the asset file; its SHA-256 is
`66871d66be19ad2c34c927d6b14cd8eb6fc3181965b6e517cb361f7316009cfb`.

## Building

ALTTP-DX is written in [Zig](https://ziglang.org). You need Zig 0.17.0 and
SDL3:

```sh
sudo apt install libsdl3-dev   # Ubuntu 25.10 or newer
sudo dnf install SDL3-devel    # Fedora
sudo pacman -S sdl3            # Arch
brew install sdl3              # macOS

git clone https://github.com/YeOldPress/alttp-dx
cd alttp-dx
zig build run                      # build and start the game
zig build tools                    # build and open the tools window
zig build assets                   # build the asset file, no window
zig build test                     # the tests
zig build -Doptimize=ReleaseSafe   # a faster build
```

On Windows, take `SDL3-devel-<version>-mingw.zip` from
[SDL's releases](https://github.com/libsdl-org/SDL/releases), build with
`-Dsdl-include=<sdl>\x86_64-w64-mingw32\include -Dsdl-lib=<sdl>\x86_64-w64-mingw32\bin`,
and copy `SDL3.dll` next to the binaries. The same flags with
`-Dtarget=x86_64-windows` cross-compile from Linux or macOS.

[The command-line notes](docs/command-line.md) cover the debug keys, rendering
frames without a window, and checking the game against the original.

## Contributing

Pull requests go against `dev`, one feature per pull request. Ideas and code
are welcome as issues too, one issue per feature. Everything gets a look,
though not everything gets merged. Menu and UI changes are the exception: the
menus are being built as one system, so those stay in house.

## Where it comes from

ALTTP-DX began as a fork of [snesrev/zelda3](https://github.com/snesrev/zelda3),
the reverse-engineered reimplementation of the whole game, and it can still be
run frame for frame against the original machine code to prove it plays the
same. Upstream's Discord:
https://discord.gg/AJJbJAzNNJ

## Credits

- **snesrev**, who reverse engineered the game and wrote the reimplementation
  this grew out of, and the upstream contributors: FitzRoyX, Keaton Greve,
  xander-haj, Patrick Mollohan, DaBanana64, Jason Shearer, KiritoDev, Nutzzz,
  UltraHDR, DPS2004, David Girón, Goodlyay, Jarrod Makin, Rémy F, Stefan
  Sperling, Thomas, Timár Csaba, VictorXPDE, hgdagon, liffy, makolyte and
  vanfanel.
- **spannerism**, for the Zelda 3 JP disassembly, and the authors of the other
  disassemblies that named the game's functions and variables.
- **elzo_d**, for [LakeSnes](https://github.com/elzo-d/LakeSnes): the PPU and
  DSP upstream optimized, and the rest of the console that plays randomizer
  seeds.
- The [ALttP Randomizer](https://alttpr.com) team: **sporchia** and the
  [generator](https://github.com/sporchia/alttp_vt_randomizer) (MIT), whose
  logic, item pool and fill the built-in randomizer is ported from, and whose
  code says where a seed keeps its settings; and **KatDevsGames** and the
  [z3randomizer](https://github.com/KatDevsGames/z3randomizer) contributors,
  whose code shows how each item spot, Open mode and the item menu swap work
  in the game, and says where it keeps what you've found and how its MSU-1
  tracks work.
- **kattothepast** and the [alttptracker](https://github.com/kattothepast/alttptracker)
  contributors, for which save data flag is which check and where each one
  sits on the map.
- The fan translators behind the
  [Spanish](https://www.romhacking.net/translations/2195/),
  [Polish](https://www.romhacking.net/translations/5760/),
  [Portuguese](https://www.romhacking.net/translations/6530/),
  [Dutch](https://www.romhacking.net/translations/1124/),
  [Swedish](https://www.romhacking.net/translations/982/) and English Redux
  ([1](https://www.romhacking.net/translations/6657/),
  [2](https://www.romhacking.net/hacks/2594/)) versions the tools can read.
- [SDL](https://libsdl.org), and [Opus](https://opus-codec.org) by the
  Xiph.Org Foundation.
- Nintendo, for the game.

## License

MIT, see `LICENSE.txt`, which keeps the original notices: Copyright (c) 2022
snesrev and Copyright (c) 2021 elzo_d.

Vendored in `third_party/`: Opus 1.3.1 (3-clause BSD, `COPYING` there and in
`LICENSE.txt`), dr_flac (public domain or MIT-0) and stb_vorbis and
stb_truetype (public domain or MIT). SDL3 is a system dependency.

No game assets are distributed here.
