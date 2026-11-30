# Randomizer

ALTTP-DX has a randomizer built in: it makes seeds itself, by the rules
[alttpr.com](https://alttpr.com) uses, and plays them in the game proper,
everything this port adds (widescreen, lighting, MSU packs) included. An
item tracker follows along by itself. Seeds made on alttpr.com play in
alttpr-player, a project of its own.

## Starting a seed

Press **Randomizer** (under Play). Its front page has two choices:

- **New Seed** picks the settings and seed for a new game (below).
- **Continue** lists every seed you're playing, newest first, each with its
  file's name, hearts and when it was last played. The one picked shows
  the rest: its seed and preset, its progress (hearts, items found out of
  216, pendants, crystals, rupees, Triforce pieces in the hunts, and
  whether Ganon's beaten), and every setting it was made with. **A** (or a
  click on the picked one, or Play) goes straight back into it, past the
  title and the file select. **Y** saves its spoiler log. **X** (or Delete),
  twice, deletes it.

- **Race Seed** opens a race file someone shared (below). Dropping one on
  the window does the same.

Each seed you play keeps its own save, in a folder of its own under
`saves/rando/` named for the seed and its settings
(`saves/rando/324618840-beginner/`): its file, that file's backup, and its
quick saves and autosave. A second game of the same seed and settings gets
`-2` on the end. The ordinary game's files stay in `saves/` and never see a
randomized one.

**New Seed** has the settings down the left (in the retro menu, a list
that scrolls), and what the picked one does is on the right. Left and
right, A, a click or the mouse wheel change them.

- **Preset**: one of alttpr.com's, which sets everything under it. Change
  any setting and it says **Custom**.
- The settings, by alttpr.com's names, below.
- **Seed**: a number. **Roll a New Seed** picks one; **Type a Seed** takes one
  (the same seed and settings always make the same game). Beside it is the
  seed's **code**: five item pictures that come from the world the seed
  makes, like alttpr.com's hash code on its file select. Two players who
  see the same five are playing the same game. A mistyped seed, one setting
  apart, or two versions of DX that fill the seed differently all show
  different pictures, so compare them before a race. Continue shows each
  seed's code by its file's name, and the spoiler log names it
  (`Code: Bow, Hammer, Book, Cape, Map`).
- **Save Spoiler Log** writes the settings, the medallions, each dungeon's
  prize, the bosses and entrances when they're shuffled, the code, and where everything is to
  `spoiler-<seed>.txt` beside zelda3.ini. A seed made with anything but the
  defaults gets the preset's name on the end (`spoiler-<seed>-beginner.txt`),
  or `custom-` and six letters and digits that tell one set of settings from
  another. In the game, the Select menu's last page (the map, past
  Achievements, or L from its first page) shows the same log for the seed
  being played. It stays hidden until you press A each time the menu opens.
  Up and down scroll it; left and right jump a part at a time.
- **Make Race Seed** makes a race file to share instead of a seed number
  (below).
- **Tracker Settings** opens a page of the tracker's options alone (the
  ones under [Options](#options)), so they can be set before a game. Back
  comes back to New Seed as you left it. Continue has the same button.
- **Play** (or Start, from anywhere) starts a new game of the seed: name
  the file and you're in. It's on Continue from then on. A randomized file
  keeps its seed and settings for good, and shows them under its name on
  the file select (`Seed 324618840, Beginner`).

Randomized files from before seeds had folders get one each the first time
the game or the randomizer's front page starts, keeping when they were last
saved. Those in the ordinary save are taken out of it, which is kept whole
first as `saves/sram.before-rando-split.dat`, and the randomizer's old
three-file save is kept as `saves/rando/sram.before-seed-folders.dat`.
Quick saves made before stay where they were, and still load.

### Race seeds

A race seed is a game shared as a small file (`race-<code>.dxrace`) instead
of a seed number, the way alttpr.com shares its race ROMs. Nobody sees its
seed number, not even whoever made it, so nobody can type it into New Seed
and read the spoiler log before the race.

To make one, pick the settings on New Seed and press **Make Race Seed**.
It asks who gets the spoiler log, with alttpr.com's choices:

| Spoilers | Who sees what |
| --- | --- |
| Off | Nobody sees the spoiler log, not even you. The settings show. |
| Creator Only | Only you: the spoiler log is saved beside the race file. The racers don't get it. |
| On | Everyone racing it can see the spoiler log, a spoiler race. |
| Mystery | Nobody sees the spoiler log or the settings. The racers find out what they're playing as they go. |

Tick **Lock it with a password** to seal the file until the race starts
(see below). Then the system's save window asks where the file goes; it's
named for the seed's code (`race-bow-hammer-book-cape-map.dxrace`) and
starts in the folder the last one went in. With Creator Only, the spoiler
log goes beside it. A window shows the code to post with the file (and a
locked one's password, with **Copy Password**), **Add to Continue** keeps
the race for you to play later too (fair with spoilers Off), and **Show in
Folder** finds the file.

To play one, press **Race Seed** on the randomizer's front page (or drop
the file on the window). It shows the code, the settings (unless it's a
mystery) and the spoilers before you start, so everyone can check they have
the same game. **Play** starts it, and **Save for Later** keeps it on
Continue, marked "Not started", so the file isn't needed again. Its save
goes in `saves/rando/race-<code>/`, so opening the same file again
continues it. On Continue, the file select and the Select
menu, a race shows as "Race Seed" without its number, and the spoiler log
stays out of reach unless the race shares it.

The seed and settings are scrambled inside the file. That stops anyone
spoiling a race by accident. It can't stop someone determined to dig the
seed out, since the game has to unscramble it to play it; alttpr.com's ROMs
can be dug through the same way. A race file only plays in a version of DX
that fills its seed the same way, and another version says so instead of
playing a different game.

#### Locked race seeds

A locked race file is encrypted with a password that only its maker gets,
sixteen letters and digits (`79Y1-34JY-13A6-P8FG`). Nobody can open it
before then, not with DX's code or any tool, so it can go round hours or
days before the race:

1. The organizer makes it with **Lock it with a password** ticked and
   shares the file. The password is shown, copied with **Copy Password**,
   and saved beside the file as `race-<code>-password.txt` (don't share
   that one).
2. Racers open the file with **Race Seed**. It shows the code, so everyone
   can check they have the same file, and asks for the password.
3. At the start, the organizer posts the password. Racers paste it in (any
   case, with or without the dashes) and the race opens as any other does.

Once unlocked and started or saved for later, it's on Continue and doesn't
ask again. After the start a locked race is as open as any other, so it
guards the time before the race, not the race itself. The maker knows the
password, so whoever makes a locked race shouldn't race it unless the
spoilers are Off and everyone trusts them.

From a terminal, `zelda3 --rando <seed>` (or `--rando random`) starts a new
game of that seed with the default settings, in a folder of its own, and
`zelda3 tools rando <seed> [settings]` prints the spoiler ([the command
line](command-line.md) has the settings' spelling). `zelda3 --race
<file.dxrace>` plays a race seed, and `zelda3 tools race <spoilers>
[settings]` makes one.

### The settings

| Setting | Choices (alttpr.com's default first) | What it does |
| --- | --- | --- |
| World State | **Open**, Standard, Inverted, Retro | Open starts with Zelda rescued, at Link's House or the Sanctuary. Standard plays the prologue first, with an uncle who always gives you something to fight with. Inverted starts in the Dark World, with Ganon's and Agahnim's Towers swapped and the portals and Mirror the other way round. Retro has a bow that shoots rupees once a shop's quiver is bought, small keys that open any dungeon's doors and can be anywhere or bought, and take-any caves. |
| Glitches Required | **None**, Overworld Glitches, Hybrid Major Glitches, Major Glitches, No Logic | What the logic may expect you to know: overworld clips, Super Bunny and the like; then underworld clips into other dungeons; then fake flutes and screenwraps; or nothing at all. |
| Item Placement | **Advanced**, Basic | Basic keeps things gentler: nothing in obscure spots, a better sword before the bosses that want one, more hearts and a bottle or two before the late dungeons, and the Lamp for dark rooms. |
| Dungeon Item Shuffle | **Standard**, Maps/Compasses, Maps/Compasses/Small Keys, Keysanity | Which of a dungeon's own items may be found outside it. |
| Accessibility | **100% Inventory**, 100% Locations, Beatable Only | Every item can be had; every location can be reached; or only finishing is sure. |
| Goal | **Defeat Ganon**, Fast Ganon, All Dungeons, Master Sword Pedestal, Triforce Pieces, Ganonhunt, Completionist | What finishes the game. Fast Ganon opens the hole to him; All Dungeons wants every dungeon beaten; Triforce Pieces wants 20 of 30 pieces taken to Murahdahla; Ganonhunt wants pieces before Ganon can be hurt; Completionist wants everything. |
| Open Tower | **7 Crystals**, 0 to 7, Random | The crystals Ganon's Tower wants. |
| Ganon Vulnerable | **7 Crystals**, 0 to 7, Random | The crystals Ganon wants before he can be hurt. |
| Swords | **Randomized**, Assured, Vanilla, Swordless | Shuffled in; one to start with and the rest shuffled; where the original has them; or none at all, with the Hammer doing their jobs. |
| Item Pool | **Normal**, Hard, Expert | Fewer hearts, armor, swords, shields and upgrades in the pool. |
| Item Functionality | **Normal**, Hard, Expert | Weaker potions, no fairies in the net, a hungrier Cape, and less stunning. |
| Hints | **On**, Off | Whether the telepathic tiles tell you about the seed. |
| Boss Shuffle | **None**, Simple, Full, Random | Which boss waits in each arena, Ganon's Tower's three included. |
| Entrance Shuffle | **None**, Simple, Restricted, Full, Crossed, Insanity | Where the doors lead: dungeons among dungeons and caves among caves, then single-entrance caves and houses all over, then everything within each world, then across both worlds, and last every door and exit apart. |
| Enemy Shuffle | **None**, Shuffled, Random | New enemies in every room and area, to suit its sprite graphics, and a new enemy under each area's bushes. Random also hides more enemies under bushes, throws the tile rooms' tiles in a pattern, and may leave Thieves unkillable. |
| Pot Shuffle | **Off**, On | What's under a room's pots moves among its pots. |
| Enemy Damage | **Default**, Shuffled, Random | Each kind of enemy hits in a damage class picked at random, and each class hits for a new amount: up to four hearts with mail cutting it as usual, or (Random) up to eight with each mail's picked on its own. |
| Enemy Health | **Default**, Easy, Hard, Expert | Every enemy but the bosses has 1 to 3 health, 2 to 24, or 4 to 49. |

A Random crystal count is picked from the seed when Play is pressed, so the
same seed always comes to the same number, and the spoiler log says it.
Choosing All Dungeons sets Ganon to seven crystals (and changing his count
after puts the goal back to Defeat Ganon), and Completionist sets 100%
Locations, as alttpr.com does.

A glitched logic gets the glitches it expects even with Misc Bug Fixes on,
as alttpr.com's ROM keeps them: from Overworld Glitches up, Water Walk,
dungeon bunny revival, the original dash into slopes that boots clips and
super speed use, and the exploration and jingle glitches alttpr.com leaves
in (with entrance shuffle, as the Entrance Randomizer's ROM has it, the
exploration glitch only for No Logic and the jingle glitch never); with
Major Glitches and No Logic, the overworld YBA (fake flutes) too.
From Overworld Glitches up, Turn While Dashing is off too, so the boots dash
the game's way (it keeps going when A is let go of, and a turn stops it),
as the logic's dash setups expect. Major Glitches and No Logic also keep the original 4:3 camera in widescreen, since screenwraps
and mirror wraps are that camera's scrolling gone wrong, so past an area's
edge the margins go dark.

### Presets

| Preset | What it is |
| --- | --- |
| Default | Everything as above. |
| Beginner | Standard, Basic placement, 100% Locations, swords Assured, hints off. |
| OWG (Veetorp's Favorite) | Overworld Glitches, Basic placement, 100% Locations, Fast Ganon. |
| Crosskeys | Keysanity, Crossed entrance shuffle, 100% Locations, Fast Ganon. |
| Super Quick | Fast Ganon with 0 crystals for either, Basic placement, Beatable Only, swords Assured, hints off. |
| Nightmare | Inverted, Keysanity, Insanity entrance shuffle, Beatable Only, Random bosses, Swordless, Expert pool and functionality, hints off, Random enemies and enemy damage, Expert enemy health. |

Every setting works in the game.

Boss Shuffle draws the arenas the way Enemizer (the tool alttpr.com uses for
the swap) leaves them, odd corners included: Kholdstare's and Trinexx's
shells take their arena's colors, Kholdstare in Skull Woods has a dark
square round his shell, and with Kholdstare in the Tower of Hera the pits
round the platform go black and the floor outside the walls changes tiles.

Entrance Shuffle moves where the doors lead, mode by mode as alttpr.com's
does (alttpr.com runs the ALttP Entrance Randomizer for it, and this is a
port of that shuffle and its logic). Simple swaps the one-door dungeons
among themselves, the four-door ones as wholes, and the caves with more than
one way out among the doors that go together. Restricted also sends the
houses and one-door caves anywhere in their world, Full sends dungeons and
caves anywhere in their world too, Crossed mixes the Light World's doors
with the Dark World's, and Insanity takes every door and exit apart, so
going back out the way you came in can leave you somewhere else. The drops
(the pyramid's hole among them), Ganon's Tower and the Sanctuary move with
the rest, and in Inverted Link's House and the Dark Sanctuary do too. The
items go where the Entrance Randomizer's own logic can reach them in the
world as shuffled. Coming out of a cave puts Link in the world of the door
it comes out at, a bunny there without the Moon Pearl, and from Restricted
on the frog and the smith follow him through any door. The spoiler log
lists every connection as the Entrance Randomizer's does: `Sanctuary <=>
North Fairy Cave Exit` leads in by the Sanctuary's door and back out there,
`=>` is a door that only leads in, and `<=` an exit that only comes out
there.

Dying to Ganon puts Link back at the pyramid only while the pyramid's hole
still drops into Ganon's room (the castle's ledge in Inverted); otherwise he
comes back in the world he was in. With Retro, the five take-any caves are
the Entrance Randomizer's pick (five of its list, the last the old man's
sword cave, each of the others leading into one of the three shop rooms at
random), each wherever its door is now. As there, the old man's sword is one
of the pool's (twenty rupees in its place), and the logic counts on it once
his cave can be reached. The whole script is the Entrance Randomizer's own,
not VT's: its rewrite of the game's, nearly VT's line for line but not
quite (some signs, jokes and spellings differ, and the flophouse man has
moved everyone's house), laid out its way, with its
own lists of jokes for the uncle, Blind, the tavern man, Ganon, the
Triforce and the bomb shop's big bomb, Sahasrahla saying one of his once
he's handed over his item (VT keeps him quiet), the tablets and the
pedestal naming their item in its words, and its goal signs and Ganon's
refusals. With hints on, the telepathic tiles, the man under the tree by the
Palace of Darkness and the Dark Sanctuary's man say where eight of the doors
lead ("The rows of pegs leads to a bounty of five items."), what three
awkward spots hold, and where five of the items worth knowing about are,
with jokes for the rest, and the WANTED poster says the tiles can have
hints. Hints on or off, Sahasrahla and the bomb shop name their prizes'
dungeons in its words, and Ganon, facing a bow without silver arrows, asks
where they are. On the tracker's maps, a cave's or dungeon's marker sits at
the door (or drop) that leads into it now, on that door's map.

Enemy Shuffle, Pot Shuffle, Enemy Damage and Enemy Health do what Enemizer
does to the ROM for them, from its own data, worked out from the seed (each
from its own stream, so they never move the items, and the same seed and
settings always make the same enemies). Enemy Shuffle picks new sheets for
the sprite sets, keeping the ones rooms, NPCs and bosses need, gives each
room and overworld area a set its fixed sprites, keys and doors can live
with, and fills it with enemies that set can draw: something killable in a
room whose doors open once it's cleared, something killable that can carry
a key for an enemy that drops one, swimmers in water rooms, now and then a
Stal, and never what Enemizer keeps out of a room. Every sprite loses its
parameters as Enemizer leaves them, Wallmasters become the kind that drops
from the ceiling, the Mimic Cave loses its barrier, Enemizer's Mimic
(an unused sprite it turns into one) turns up, and so does the cannon
soldier, a soldier with a cannon who turns to Link, braces and fires (the
game has him but never puts him anywhere, so this port plays his code as
the ROM has it). Terrorpins get Enemizer's AI fix: instead of always
heading for Link, each picks a direction of its own every half second or
so. The odd corners come along: a room or area whose set has no enemy
keeps the ones it had, which may not
look right in the new set. Thieves can be killed (by a coin flip with
Random) and start with a soldier's health. Enemy Damage changes every
enemy's damage class but the bosses', the whole byte as Enemizer writes it,
so a few behaviors that byte also carried (what a boss's death clears from
the room, what powder and bees go after) change with it. Pot Shuffle uses
Enemizer's list of each room's pots, and writes over the start of the
room's own list as it does, so in a few rooms a pot of the game's keeps its
old contents. And as on alttpr.com, any
seed with one of these settings or Boss Shuffle (the seeds alttpr.com runs
Enemizer on) gets what Enemizer always does: Moldorm has one to eight eyes,
from the seed, and Trinexx's ice breath no longer freezes the floor.

### What it is

The [VT randomizer](https://github.com/sporchia/alttp_vt_randomizer)'s
logic, the one alttpr.com runs, ported to this game. Every one of its 216
locations gives the seed's item: chests, heart pieces (showing the item they
hold), bosses, NPCs, the tablets, the pedestal, the digging spots and the
Chest Game. Swords, shields, mail, gloves and the bow are progressive.
The item menu is alttpr.com's: no list of abilities under the items, and
with dungeon items shuffled, a panel of every dungeon below them (HC, AT,
L1 to L3, D1 to D7, GT) with its small keys and big key, or its map and
compass, and its boss under glitched logic. With small keys or big keys
shuffled, holding Select in the item menu turns the panel to the maps and
compasses; a tap of Select still opens the save menu, once it's let go of. In the
item menu, Y switches between the shovel and the flute, the mushroom and the
powder, and the two boomerangs, once both have been found, as on alttpr.com.
A pendant or crystal goes the way of the prize wherever it is, as on
alttpr.com: a pendant in the Palace of Darkness has its fanfare, a crystal
in the Eastern Palace rises into its cutscene, and no maiden appears after
any crystal. A dungeon's music is its prize's (the Light World dungeons'
for a pendant, the Dark World's for a crystal, or either at random with
maps shuffled). Each world map marks its own dungeons' prizes from the
start, a pendant in its color and a crystal blinking with its number
(Crystals 5 and 6 in red), until the prize is taken; with maps shuffled, a
dungeon's prize shows once its map is found, or once Sahasrahla or the bomb
shop names it.

Everyone says what they say on alttpr.com: the whole script is the one
alttpr.com writes into its ROMs (VT's own rewrite of the game's, jokes and
one-liners for nearly every line), laid out the same way, nineteen
characters to a line and three lines to a box. The lines it blanks aren't
shown at all, as there: the uncle hands over his item without a word, and
so do the old man, the smiths, the Magic Bat and the rest; the maidens and
the escort keep quiet; and Sahasrahla says only his errand, which names the
dungeon the Pendant of Courage is in, as the bomb shop's pitch names
Crystals 5 and 6's (and he offers his big bomb line once Link has those
two crystals, whatever else). The lines alttpr.com writes per seed are
written here too: the uncle's parting words, Blind's, the tavern man's and
Ganon's taunts from its lists of jokes, the tablets' and the pedestal's
clue to their item, Ganon's word on where the silver arrows are, the goal's
signs and Ganon's refusal to die, and Inverted's signs. It's drawn in
alttpr.com's font (z3randomizer's), every letter a cell of the same width,
so its choices, centered signs and spacing come out as they do there,
colons, tildes, the Hylian bird and the arrows included. Of the seed's two
progressive bows, one is picked at random to be handed over as alttpr.com's
alternate bow: the same bow, but while Link has a bow and no silver arrows,
Ganon names where that one is until it's been found, then where the other
is. The script is in English, alttpr.com's only language, so in another
language it shows in the English text. Files made before the settings were
here (save version 1) keep the game's script, with the item texts and hints
this port gave them.

The fairies of the wishing ponds take only bottles, as alttpr.com's do:
step up to the pond and the first empty bottle goes in, with no question
and no item menu; without one, the fairy says to come back with bottles.
Files made before the settings were here keep the game's ponds.

A few of the game's bugs are fixed the way alttpr.com's ROM fixes them,
logic by logic as it sets them. Loading a file (or dying) outside a dungeon
in the Dark World puts Link back in the Light World before Agahnim's beaten,
or when he has no Magic Mirror to get home or the old man along; a death in
a dungeon leaves the world as it was (No Glitches only); Swamp Palace's two
first flooded rooms drain again on the way out, between screens and on the
flute, unless their keys are taken (not for Major Glitches or No Logic);
beating Agahnim sets the world for where he sends Link (No Glitches only),
and which Agahnim it is goes by the room, not the world; and
once a boss's heart container is taken, the menu and Save and Quit open in
its room. Files made before the settings were here keep the game's own
behavior. Seeds with entrance shuffle get all of them, as the Entrance
Randomizer's ROM has them, and its fix for the exploration glitch too
unless it's No Logic.

How it differs from alttpr.com: a seed number doesn't make the same game as
there (the placement is this port's own, from the same rules, and so are
the entrances and enemies they shuffle), and it has no Crowd Control item
pool. King Zora and the bottle merchant say what they're selling before
you pay (alttpr.com blanks their lines), and in this game's own font. The
two bits of Japanese in alttpr.com's script (a tutorial guard's line and
"Team Sugoi" on the tile under Ganon) are written out in English letters:
alttpr.com draws them in the Japanese ROM's kana, which this port, built
from the US ROM, hasn't got.
Seeds with entrance shuffle use the Entrance Randomizer's script, odd
corners and all: what it doesn't know in VT's signs (the arrows) is a
space, and Ganonhunt's sign says "You need  d triforce pieces to beat
Ganon.", as its Rom.py writes it without the number filled in. With
hints on, the telepathic tiles give alttpr.com's hints (the boots, a few
nuisance checks, some of the important items, the rest at random, and a
joke or two; with entrance shuffle, the Entrance Randomizer's, as above),
from the seed. Files made before the settings were
here (save version 1) keep the world they always had: pendants and crystals
shuffled among their own kind, and Misery Mire and Turtle Rock with their
usual medallions.


## The tracker

It shows while a randomized file is being played (from the moment it's
loaded until you're back at the file select). It reads the game's save data
every frame, so it keeps up by itself, and it draws its icons and maps from
the game's own graphics, so it looks like the game. It goes over the game,
in a window of its own, or nowhere. T switches between those while playing.
The window opens beside the game's without taking the keyboard from it, and
closing it puts the tracker away, with the game's window back in front.

A dungeon's prize shows once you have its map, unless the options say
otherwise. With entrance shuffle, the maps put each cave's and dungeon's marker at the
door that leads into it in that seed, rather than where its own door is.

**Full screen.** While you play a seed, the controller's
right trigger (R2) brings the tracker up over the whole picture in the big
layout, and the game pauses under it (the music plays on). The d-pad moves a cursor between the map
markers, the dungeons and their prizes and medallions, showing what's in each
as the mouse does; A does what a click does there (marks a marker done, or
guesses a prize or medallion) and Y what a right click does. X (or Select,
or a click on the line of buttons at the bottom) turns it to the tracker's
settings, the same ones as the start menu's Tracker Settings page: up and
down pick one, left and right change it, and it takes at once and is saved
to `zelda3.ini`; B goes back to the tracker. R2, B or Start
goes back to the game, which doesn't see the button that closed it until
it's let go, so B doesn't swing the sword. Full-Screen Trigger picks the
left trigger (L2) instead, or none. The SNES pad has no triggers, so R and
everything else work as they always have.

**What's in logic.** The randomizer knows its seed's logic, so the
tracker colors every map marker and dungeon by it, worked out again whenever
you find something: **green** when everything left there is in logic,
**amber** when some of it is, **red** when none of it is yet, and **grey**
when there's nothing left. With Logic Colors switched off, it uses the
colors that don't need the logic instead: cyan
for not looked at, gold for partly done, grey for done, and for dungeons red
while the boss lives.

**The mouse.** Over the game, full screen or in its own window, the tracker
can be pointed at; the game never sees the mouse while
it's over the tracker.

- Point at a map marker or a dungeon and a box lists its checks, each in its
  color: green in logic, red not, grey done.
- Click a map marker to mark it done by hand (it goes grey and stops
  counting), and right-click it to clear that.
- Click a dungeon's prize to guess at it until you know it: green pendant,
  then blue or red pendant (half of each), then crystal, then crystal 5 or 6.
  Guesses are ghosts of the real thing, with a gold question mark.
- Click Misery Mire's or Turtle Rock's medallion to guess which one it wants:
  Bombos, Ether, Quake. Right-click a guess to clear it.

The marks belong to the file: they're kept in `tracker-marks.txt` in its
seed's folder under `saves/rando`, beside its save, so they're there when you
come back, and a new file starts with none.

The **large** layout, the default:

- **Counter:** items found out of the seed's total, hearts, and crystals
  against what Ganon's Tower and Ganon need (green once you have enough).
- **Items:** everything in the inventory, dim until found, with the level of
  the sword, shield, mail and gloves and the count of bottles, pendants and
  crystals in the corner, and half or quarter magic.
- **Dungeons**, a tile each in two columns, the Light World's down the left
  and the Dark World's down the right. A stripe in its color, its prize (or
  your guess, or a question mark), its name, small keys found, big key, map
  and compass, Misery Mire's and Turtle Rock's medallion, the checks left in
  the HUD's own digits with how many of them are in logic under them when
  it's only some, and the boss's skull, which says whether the prize can be
  had: green when the boss can be beaten in logic, red when not yet, grey
  once it's beaten (without the logic, red until beaten, then green).
  Agahnim's two count as bosses. Ganon's Tower shows the crystals it wants.
  The spare tile counts every check left and how many are in logic.
- **Both world maps**, with a marker on every check, bigger ones with a dark
  middle for dungeons, in the colors above. The map you're in has a gold
  frame, and a legend underneath says what the colors mean.

The **compact** layout fits the same into less room: a row a dungeon in two
columns, with small pictures for the prize and medallion and the checks left
as "in logic/left" when only some are, and the maps side by side.

The **big** layout puts the large layout's items and
dungeons side by side, a box under the items with what's left in each world
and how much of it is in logic, and both maps under all that at almost twice
the large layout's size. It's the game's own shape: it's what the
tracker's own window shows unless Window Layout says otherwise, and what
the Full-Screen Trigger brings up. The window can be made any size, and the
tracker's drawn at as many whole pixels to its own as fit, so it stays
sharp.

## Options

All on the **Tracker Settings** page (from New Seed or Continue) and the
full-screen tracker's own settings, and kept in `[Randomizer]` in
`zelda3.ini`, apart from the normal game's settings.

| Option | Key | Values (first is the default) |
| --- | --- | --- |
| Placement | `Tracker` | `overlay`, `window`, `off` |
| Overlay Layout | `TrackerSize` | `large`, `compact`, `big` |
| Window Layout | `TrackerWindowSize` | `big`, `large`, `compact` |
| Full-Screen Trigger | `TrackerButton` | `r2`, `l2`, `off` |
| Show Items | `TrackerItems` | `1`, `0` |
| Show Dungeons | `TrackerDungeons` | `1`, `0` |
| Show Maps | `TrackerMaps` | `both`, `current`, `off` |
| Dungeon Names | `TrackerNames` | `full`, `short` |
| Small Keys | `TrackerKeys` | `1`, `0` |
| Big Key/Map/Compass | `TrackerDungeonItems` | `1`, `0` |
| Bosses | `TrackerBosses` | `1`, `0` |
| Dungeon Prizes | `TrackerPrizes` | `map` (once you have its map), `always` (a spoiler), `off` |
| MM/TR Medallions | `TrackerMedallions` | `0`, `1` (a spoiler) |
| Item Counter | `TrackerCounter` | `1`, `0` |
| Missing Items | `TrackerMissing` | `dim`, `hide` |
| Cleared Checks | `TrackerCleared` | `grey`, `hide` |
| Map Markers | `TrackerMarkers` | `large`, `small` |
| Background | `TrackerBackground` | `dark`, `black`, `green`, `magenta` (the last two key out on a stream) |
| Overlay Opacity | `TrackerOpacity` | `80%`, `10%` to `100%` |
| Overlay Corner | `TrackerCorner` | `bottom-right`, `bottom-left`, `top-right`, `top-left` |
| Overlay Size | `TrackerOverlaySize` | `small`, `large` |
| Map Legend | `TrackerLegend` | `1`, `0` |
| Logic Colors | `TrackerLogic` | `1`, `0` (green, amber and red for what's in logic) |
