<p align="center">
  <img src="docs/logo.png" alt="The ALTTP-DX emblem: DX in large gold capitals under ALTTP, with Native Port beneath, on a starry navy disc inside a ring of gold" width="260">
</p>

<h1 align="center">ALTTP-DX</h1>

<p align="center">
  <b><i>The Legend of Zelda: A Link to the Past</i>, running natively on Windows, macOS and Linux,<br>
  with dynamic lighting, HD water, widescreen and a built-in randomizer.</b>
</p>

<p align="center">
  <a href="https://github.com/YeOldPress/alttp-dx/releases/latest"><img src="https://img.shields.io/github/v/release/YeOldPress/alttp-dx?label=release&color=d4a93c" alt="Latest release"></a>
  <a href="https://github.com/YeOldPress/alttp-dx/releases"><img src="https://img.shields.io/github/downloads/YeOldPress/alttp-dx/total?color=2e8b57" alt="Downloads"></a>
  <a href="https://github.com/YeOldPress/alttp-dx/actions/workflows/build.yaml"><img src="https://github.com/YeOldPress/alttp-dx/actions/workflows/build.yaml/badge.svg" alt="Build"></a>
  <img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20Windows-4a6fa5" alt="macOS, Linux and Windows">
  <img src="https://img.shields.io/badge/Zig-0.17-f7a41d?logo=zig&logoColor=white" alt="Written in Zig 0.17">
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#download">Download</a> ·
  <a href="#lighting-water-and-weather">Lighting</a> ·
  <a href="#crt-filters">CRT filters</a> ·
  <a href="#randomizer">Randomizer</a> ·
  <a href="#difficulty">Difficulty</a> ·
  <a href="#tools">Tools</a> ·
  <a href="#building">Building</a>
</p>

<p align="center">
  <img src="docs/screenshots/anim-rain.gif" alt="On a dark, rainy night, Link walks past his house carrying his lantern, a warm pool of light moving with him through the falling rain" width="800">
</p>

ALTTP-DX is a native port of the 1991 classic, written in Zig on top of
[snesrev's reverse-engineered reimplementation](https://github.com/snesrev/zelda3)
of the whole game. It plays exactly like the original and can be checked frame
by frame against it. On top of that it adds what a modern re-release would:
dynamic lighting, HD water, widescreen, difficulty options, a built-in
randomizer, MSU-1 soundtracks, CRT shaders and a menu for every setting.

You bring your own ROM, US or Japanese. No game data ships with it, and once
the assets are built, the ROM isn't needed again.

## Before and after

<table>
  <tr>
    <th>Original (SNES)</th>
    <th>ALTTP-DX</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/compare-lake-original.png" alt="Lake Hylia in the original: flat blue pixel water in the SNES's 8:7 frame" width="288"></td>
    <td><img src="docs/screenshots/compare-lake-dx.png" alt="Lake Hylia in ALTTP-DX: smooth water with drifting light, foam and Link's reflection, in 16:9" width="448"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><b>HD water and widescreen</b>: water redrawn at your screen's resolution, in a 16:9 picture</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/compare-torch-original.png" alt="A dark passage under Hyrule Castle in the original: flat purple stone and dim sconces" width="288"></td>
    <td><img src="docs/screenshots/compare-torch-dx.png" alt="The same passage in ALTTP-DX: each sconce burning and throwing a soft pool of light on the stone, embers drifting up" width="448"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><b>Dynamic lighting</b>: torches that actually light a dark room, with embers rising off them</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/compare-rain-original.png" alt="The rainy opening night outside Link's house in the original" width="288"></td>
    <td><img src="docs/screenshots/compare-rain-dx.png" alt="The same night in ALTTP-DX: darker and stormier, Link's lantern throwing a warm pool of light that the bushes and the house shadow" width="448"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><b>The opening night</b>: a real storm, and a lantern that casts shadows</td>
  </tr>
</table>

## Features

| Feature | What you get |
| --- | --- |
| **Dynamic lighting** | Torches, braziers and sconces that flicker and light the room, soft shadows, glowing lava and magic, lightning that washes the room |
| **HD water and lava** | Redrawn at your screen's resolution, with waves, foam, reflections and a wake behind Link when he swims |
| **Particles** | Embers, sparks, leaves, splashes, waterfall mist, fireflies, dust in the window light, heat shimmer and shockwaves |
| **Widescreen** | True 16:9: the camera shows more of each area, and the HUD moves out to the edges |
| **Difficulty** | Easy, Normal or Hard for each save file, every part of it adjustable, and a Retry Room that puts Link back at the door when he falls |
| **CRT filters** | Six looks run as GPU shaders, from clean scanlines to a composite signal on a cheap TV, with curvature, a TV bezel, afterglow and HDR |
| **Randomizer** | Built in, with alttpr.com's settings and presets, and an item tracker that updates itself |
| **MSU-1** | As many soundtrack packs as you like, deluxe packs included, with tracks as `.pcm`, FLAC, Ogg Vorbis or `.opuz` |
| **Quality of life** | Item switching with L and R, a second item on X, Save and Continue, restarting at the dungeon you saved in, and optional tweaks and bug fixes |
| **Achievements** | 49 of them, from the story to the secrets to a few challenges |
| **Rumble** | For hits, explosions, bosses, the hammer and more |
| **Updates itself** | The start menu offers each new version and installs it when you say so |
| **Modding** | Built-in asset tools: export the maps, text, graphics and music, edit them and build them back, or add a language from a translated ROM |

## Download

<p align="center">
  <a href="https://github.com/YeOldPress/alttp-dx/releases/latest"><img src="https://img.shields.io/github/v/release/YeOldPress/alttp-dx?label=Download&style=for-the-badge&color=d4a93c" alt="Download the latest release"></a>
</p>

| Platform | Download |
| --- | --- |
| macOS 11+, Apple Silicon | `alttp-dx-*-macos-arm64.zip` |
| Linux x86_64, glibc 2.35+ | `alttp-dx-*-x86_64.AppImage` |
| Windows x86_64 | `alttp-dx-*-windows-x86_64.zip` |

Each download has everything the game needs inside, the tools included. The
numbered releases are the ones to play.
**[Nightly](https://github.com/YeOldPress/alttp-dx/releases/tag/nightly)** is
the latest work in progress, rebuilt overnight whenever something's changed.

- **Mac:** the app isn't notarized, so the first time, run
  `xattr -dr com.apple.quarantine /Applications/ALTTP-DX.app` or allow it
  under System Settings → Privacy & Security.
- **Linux:** `chmod +x` the AppImage first. If it complains about FUSE,
  install `libfuse2` or `fuse3`, or run it with `--appimage-extract-and-run`.
- **Windows:** SmartScreen asks once: "More info", then "Run anyway".

Keep the game somewhere you can write to, so it can update itself.

<details>
<summary><b>How updates work</b></summary>

<br>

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

Up to v1.8 the tools were a separate download, `zelda3-tools`. They're inside
the game now, and the old download can go.

</details>

## Getting started

1. Download the game for your platform and start it.
2. Give it your ROM (`.sfc`) when it asks: press **Browse** to pick it, or
   drag it onto the window. Put it in the same folder as the AppImage (or the
   game, on Windows) and it's found for you, whatever it's called. On Linux,
   your Downloads, Desktop, Documents and home folders work too. The game
   builds its assets from it once and checks them every time after that. It
   takes the US ROM, whose SHA-256 is
   `66871d66be19ad2c34c927d6b14cd8eb6fc3181965b6e517cb361f7316009cfb`, or the
   first Japanese one (1.0), whose is
   `794e040b02c7591b59ad8843b51e7c619b88f87cddc6083a8e7a4027b96a2271`.
3. Press **Play**. A new save file asks how hard you want it, right after you
   name it.

| Button | Key |
| --- | --- |
| D-pad | Arrow keys |
| A / B / X / Y | X / Z / S / A |
| L / R | C / V |
| Start / Select | Enter / Right Shift |

**Alt+Enter** fullscreen · **P** pause · **Ctrl+Up/Down** window size ·
**Shift+= / Shift+-** volume

Everything can be rebound, from **Controls** in the start menu or in the game.
The menus name each button by what's printed on your pad, whether it's Xbox,
PlayStation or Switch.

<details>
<summary><b>Where your saves and settings live</b></summary>

<br>

The Mac app and the AppImage keep `zelda3.ini`, the assets and your saves in
`~/Library/Application Support/alttp-dx` or `~/.local/share/alttp-dx`. On
Windows everything stays in the game's folder. If you played it back when it
was called alttp-zig, your old folder moves over by itself on the first start.

</details>

## Lighting, water and weather

**Dark rooms are lit by their own fires.** Torches, braziers and sconces
flicker and light the room around them, walls cast soft shadows, and anything
that burns, sparks or glows lights up its surroundings, from fire rod shots to
Turtle Rock's lava to Agahnim's lightning. Lit rooms with a fire in them dim
slightly so the flames show; rooms without one look exactly as they did.

<p align="center">
  <img src="docs/screenshots/lighting-lava.png" alt="Turtle Rock's lava churning orange under the pipes, embers rising off it" width="32%">
  <img src="docs/screenshots/lighting-lightning.png" alt="Agahnim bringing down lightning, its cold light spreading across the floor" width="32%">
  <img src="docs/screenshots/lighting-lasers.png" alt="Laser eyes in Turtle Rock firing red beams that light the floor below them" width="32%">
</p>

**Water,** out in the world and down in caves and dungeons, is redrawn at the
screen's own resolution. Deep water reads darker than the shallows, small
waves catch the light, foam breaks along the shore, Link leaves a wake when he
swims, and he and anything else in the water are reflected in it. Swamp
Palace's water stays clear, so the floor shows through. Turtle Rock's lava is
redrawn the same way, churning under a cooling crust.

<p align="center">
  <img src="docs/screenshots/anim-lake.gif" alt="A close look at Link swimming a loop through Lake Hylia's HD water: rings of wake spread out behind him as he goes, his reflection moves beneath him, and light ripples across the surface" width="560">
</p>

**The opening night** gets a proper storm: heavier rain that splashes where it
lands, and lightning that no longer strikes on a fixed beat. Link's lantern
throws a warm pool of light around him, and the house, cliffs, bushes and
rocks cast shadows in it.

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

## CRT filters

**CRT Filter**, under Graphics, draws the picture like an old screen. With
SDL's GPU renderer (Metal on a Mac, Vulkan on Windows and Linux) the looks run
as real shaders.

<p align="center">
  <img src="docs/screenshots/crt-tv-full.png" alt="Consumer TV: the top of Hyrule Castle's tower at sunset, on a curved tube with a soft glow, framed by a TV bezel that catches the screen's light" width="796">
</p>

**Every look, side by side.** The same frame, cut into a strip for each:

<p align="center">
  <img src="docs/screenshots/crt-all.png" alt="One sunset frame cut into seven vertical strips, labeled Off, Scanlines, Arcade, Soft, Consumer TV, Composite and LCD, each strip drawn through that look" width="796">
</p>

**Up close,** at the exact size they're drawn, four screen pixels to a SNES
pixel:

<p align="center">
  <img src="docs/screenshots/crt-off.png" alt="Off: plain, even pixels, the sunset and Link drawn crisp" width="400">
  <img src="docs/screenshots/crt-scanlines.png" alt="Scanlines: dark gaps between the lines, the beams fattening on the bright sun" width="400">
</p>
<p align="center">
  <img src="docs/screenshots/crt-arcade.png" alt="Arcade: hard lines and a strong aperture grille, red, green and blue stripes visible in the sky" width="400">
  <img src="docs/screenshots/crt-soft.png" alt="Soft: gentle lines and a faint shadow mask" width="400">
</p>
<p align="center">
  <img src="docs/screenshots/crt-tv.png" alt="Consumer TV: soft lines, a slot mask, and a warm glow around the sun and the gold stone" width="400">
  <img src="docs/screenshots/crt-composite.png" alt="Composite: colors bleeding past their edges, halos around Link, and a faint ghost from the cable" width="400">
</p>
<p align="center">
  <img src="docs/screenshots/crt-lcd.png" alt="LCD: a fine grid between the pixels, no scanlines" width="400">
  <img src="docs/screenshots/crt-bezel.png" alt="The corner of the Consumer TV picture: the image bowed like a tube, inside a dark plastic bezel lit by the screen" width="400">
</p>

| Look | What it imitates |
| --- | --- |
| **Scanlines** | Scanlines alone, the beams fattening on bright colors and thinning in the dark |
| **Arcade** | Hard lines and a strong grille, like an arcade monitor up close |
| **Soft** | Gentle lines and a faint shadow mask |
| **Consumer TV** | A home TV: soft lines, a slot mask, a glow, a little smear and darker corners, curved and framed |
| **Composite** | A real NTSC signal taken apart by a cheap TV: rainbows on dithering, dot crawl, color bleeding, halos and a ghost from the cable |
| **LCD** | A handheld's screen: a fine grid between the pixels, no lines |

**CRT Scanlines**, **CRT Mask**, **CRT Glow** and **CRT Afterglow** turn each
part up or down, from 0 to 200% of the look as it comes. **CRT Curvature**
bows the picture like a tube, **TV Bezel** puts it in a frame whose plastic
catches the light from the screen, and **HDR** lets it shine past white on a
display that has it. Picking a look loads its own defaults, and **Reset CRT
Settings** puts them back. Without a GPU renderer, each look falls back to a
simpler version of itself.

**Pixel Scaling** decides how the pixels are blown up to the window:
**Sharp** (even, square pixels at any size, with soft edges), **Nearest**
(crispest, but uneven at most sizes), **Smooth** (blurred) or **xBR**
(diagonals and curves rounded off, flat areas crisp).

## Randomizer

**Randomizer** in the start menu makes a seed and plays it in the game itself,
with everything this port adds. Pick one of alttpr.com's presets or set its
settings one by one: world state, glitches, item placement, dungeon items,
accessibility, goal, crystals, swords, item pool and functionality, hints and
boss shuffle. Then roll or type a seed and play. Each seed keeps its own save,
apart from the ordinary game's, and **Continue** lists them with their
progress and settings.

It's the [VT randomizer](https://github.com/sporchia/alttp_vt_randomizer)'s
logic (alttpr.com's) ported over, every location randomized and every seed
checked to be beatable. An item tracker goes over the game, in its own window
or over the whole picture on a controller trigger. It colors what's in logic
and takes clicks, for checks you've done and guesses at prizes and medallions.

[The randomizer guide](docs/randomizer.md) covers the rest: the settings and
how they differ from alttpr.com, the tracker and its options.

## Difficulty

Each save file has its own difficulty. A new file asks for **Easy**,
**Normal** or **Hard** after you name it, and the **Difficulty** page of the
Select menu changes it any time, or sets each part of it by hand.

<p align="center">
  <img src="docs/screenshots/difficulty-choose.png" alt="Choose Your Difficulty, as a new file asks it: Easy, Normal or Hard, each with a line on what it does" width="49%">
  <img src="docs/screenshots/settings-difficulty.png" alt="The Difficulty page with the Easy preset: half damage taken, double invincibility, more hearts when low, safe pit falls and Retry Room" width="49%">
</p>

| Preset | What it does |
| --- | --- |
| **Easy** | Half the damage taken, double invincibility after a hit, more hearts when Link's low, safe pits, and Retry Room |
| **Normal** | The game exactly as it was made |
| **Hard** | Double the damage taken, and enemies, grass and pots stop giving out hearts |

<details>
<summary><b>Every difficulty setting</b></summary>

<br>

| Setting | Choices |
| --- | --- |
| **Damage Taken** | Quarter, Half, Three Quarters, Normal, One and a Half, Double, Quadruple, One Hit |
| **Damage Dealt** | Half, Three Quarters, Normal, One and a Half, Double |
| **Invincibility** | How long Link blinks after a hit: Normal, One and a Half, Double, Triple |
| **Hearts** | None, Normal, or More When Low (a heart where an enemy would have dropped nothing, while the low health beep is sounding) |
| **Pit Falls** | Hurt, or Safe |
| **Magic and Ammo** | Normal, Half Magic, or Free (no magic, arrows or bombs used up) |
| **Game Over** | Normal, or Retry Room |

Changing any setting by hand makes the preset **Custom**.

</details>

**Retry Room** takes a snapshot in memory each time Link walks into a new room
or area. When he falls, the game over screen offers to put him back where he
came in, with at least the hearts Continue would give him. The save file isn't
touched, so whatever he picked up in that room since walking in is gone again.
Picking **Game Over** on that screen instead gives the usual Continue, Save
and Quit.

Playing a file on anything easier than Normal turns its achievements off for
good, the same as cheats do. Just looking through the settings doesn't count.
Randomizer seeds always play on Normal: they have plenty of settings of their
own.

## Music and MSU-1

**Music** on the start menu holds the game's own soundtrack and every MSU-1
pack you've installed, each to listen to track by track. **Import a Pack…**
(or a folder, `.zip` or `.7z` dropped on the window) copies a pack into a
folder of its own and can store its `.pcm` tracks as FLAC, about half the
size with exactly the same sound. Turn on **MSU Audio** under Sound and pick
the pack with **MSU Pack**. Deluxe packs, with a track for each area, work
too.

[The MSU-1 guide](docs/msu.md) covers the rest: the Music screen, importing,
deluxe packs and track formats.

## Menus and settings

**The start menu** opens before the game: Play, Randomizer, Settings,
Features, Controls, Achievements, Save Settings, Build Assets, Tools and
Music. Press Y or I on any setting to see what it does, and the graphics
settings show a before-and-after picture of your own game.

<p align="center">
  <img src="docs/screenshots/start-menu.png" alt="The start menu: the gold Triforce emblem on the left; Settings, Features, Controls, Achievements, Save Settings, Build Assets, Tools, Music, Play and Randomizer on the right" width="49%">
  <img src="docs/screenshots/start-settings.png" alt="The start menu's Settings on HD Water/Lava, its info panel showing Lake Hylia split down the middle, off on the left and on on the right" width="49%">
</p>

**In the game,** press Select. The menu slides down with Continue, Save and
Continue, and Save and Quit, with the settings on the pages after it: General,
Graphics, Sound, Features, Controls, Achievements and Difficulty. L and R move
between them, and Select again puts it away. The player select screen has the
settings too. Most settings take effect straight away; the ones that can't
say so.

<p align="center">
  <img src="docs/screenshots/pause-menu.png" alt="The Select menu: Paused, with Continue, Save and Continue, and Save and Quit" width="49%">
  <img src="docs/screenshots/settings-general.png" alt="The General settings page: Start Menu, Start Menu Style, Menu Music, 40th Banner, Check For Updates, Update Channel and Autosave" width="49%">
</p>

<details>
<summary><b>More about the menus</b></summary>

<br>

**Start Menu Style** under General switches between the modern menu and the
retro 8x8 one, and **Start Menu** turns it off. It plays the file select's
music softly while it's open; **Menu Music** turns that off. Randomizer seeds
get the CRT filters on the game, but not on the tracker.

</details>

### Gameplay tweaks

Under **Features**, each one off or on:

| Tweak | What it does |
| --- | --- |
| **Switch Items With L/R**, **Second Item On X** | Change items without the menu, and keep a second one on X |
| **Continue From Dungeon** | Save in a dungeon, and continuing starts at its entrance instead of Link's House or the Sanctuary |
| **Turn While Dashing**, **Cancel Bird Travel**, **Mirror To Dark World** | Looser controls and travel |
| **Collect With Sword**, **Break Pots With Sword** | Pick up hearts and the like, and break pots, with a swing |
| **More Active Bombs**, **Carry More Rupees**, **Max Items In Yellow** | Bigger limits, and a reminder when something's full |
| **Digging Game Pity** | The digging game's heart piece after 250 digs without it |
| **No Low Health Beep**, **Skip Intro** | Quieter, and quicker to start |
| **Misc Bug Fixes**, **Game Changing Fixes** | Fixes for the original's bugs, the second set for the ones that change how it plays |

### Achievements

There are 49 achievements: the story, collecting things, the side quests and
secrets, and a few challenges, such as beating a boss without being hit. Each
one unlocks with a banner at the top of the screen. The list is in the start
menu and on the Select menu's Achievements page, with what each one asks for.
They count across all three save files, and loading a save that's already far
along unlocks everything it has done.

<details>
<summary><b>The fine print</b></summary>

<br>

Achievements are kept in `saves/achievements.txt`. Cheats pause them until
you're back at the title or the file select. Randomizer seeds and files played
easier than Normal don't count.

</details>

## Tools

**Tools** in the start menu covers everything besides playing: build the
assets, export the maps, text, graphics and music to a folder, edit them and
build them back in (automatically on every save, if you like). It also
previews exported pictures, checks `.zspr` Link sprites and adds languages from
translated ROMs. Mouse, keyboard or controller all work, and mods play straight
from the start menu, marked as custom assets.

<p align="center">
  <img src="docs/screenshots/tools-build.png" alt="Tools in the start menu: its pages down the left, the Build Assets page in the middle, and the activity column on the right" width="800">
</p>

From a terminal, `zelda3 tools` opens them, and a command does the job
without a window:

```sh
zelda3 tools export --rom zelda3.sfc --out my_mod
zelda3 tools build --from my_mod
zelda3 tools extract-dialogue --rom german.sfc --out langs
zelda3 tools build --languages de,fr --lang-dir langs
zelda3 tools help
```

On a Mac, `zelda3` is `ALTTP-DX.app/Contents/MacOS/zelda3`; on Linux, the
AppImage takes the same commands. To play in a language you've added, pick it
with **Language** under General. The asset file itself is built from the US ROM
or the Japanese one, and exporting files to edit needs the US one.

### Playing in Japanese

With only the Japanese ROM, the whole game is that one's: its title, its art,
its script in kana and kanji, its maps where they differ, and Japanese item
names. So are the file select and the name screen, with hiragana, katakana and
capitals, and room for four letters as in the original. The port's own menus
are in English.

Saves work with either ROM. With the US one, a name in kana is spelled out, so
リンク is Rinku.

With both, build from the US ROM and add Japanese with `--languages ja`. Then
only the dialogue changes, as with any other language.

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

<details>
<summary><b>Building on Windows</b></summary>

<br>

Take `SDL3-devel-<version>-mingw.zip` from
[SDL's releases](https://github.com/libsdl-org/SDL/releases), build with
`-Dsdl-include=<sdl>\x86_64-w64-mingw32\include -Dsdl-lib=<sdl>\x86_64-w64-mingw32\bin`,
and copy `SDL3.dll` next to the binaries. The same flags with
`-Dtarget=x86_64-windows` cross-compile from Linux or macOS.

</details>

[The command-line notes](docs/command-line.md) cover the debug keys, rendering
frames without a window, and checking the game against the original.

## Contributing

Pull requests go against `dev`, one feature per pull request. Ideas and bug
reports are welcome as issues, one per feature. Everything gets a look, though
not everything gets merged. Menu and UI changes are the exception: the menus
are being built as one system, so those stay in house.

## Where it comes from

ALTTP-DX began as a fork of [snesrev/zelda3](https://github.com/snesrev/zelda3),
the reverse-engineered reimplementation of the whole game, and it can still be
run frame by frame against the original machine code to prove it plays the
same. [Upstream's Discord](https://discord.gg/AJJbJAzNNJ) is for the
reimplementation; questions about ALTTP-DX go to
[Issues](https://github.com/YeOldPress/alttp-dx/issues).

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

No game assets are distributed here. ALTTP-DX is a fan project, not affiliated
with or endorsed by Nintendo.
