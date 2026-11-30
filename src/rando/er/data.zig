//! The Entrance Randomizer's world as data: every region, entrance and
//! location of its open and inverted worlds, the tables EntranceShuffle.py
//! shuffles from, and the door and exit numbers it writes to the ROM.
//! Generated from github.com/cassidoxa/ALttPEntranceRandomizer at
//! 8a1ac4d (the build VT's composer.json pins as z3/entrancerandomizer
//! 31.2, MIT): Regions.py, InvertedRegions.py, Dungeons.py and
//! EntranceShuffle.py. Names are ER's own, so they can be looked up there.
//! Made by a script; edit that, not this.
const std = @import("std");
const locs = @import("../locations.zig");

/// Every region either world has.
pub const Region = enum(u16) {
    @"Light World",
    @"Death Mountain Entrance",
    @"Lake Hylia Central Island",
    @"Blinds Hideout",
    @"Hyrule Castle Secret Entrance",
    @"Zoras River",
    @"Waterfall of Wishing",
    @"Kings Grave Area",
    @"Kings Grave",
    @"North Fairy Cave",
    @"Dam",
    @"Links House",
    @"Chris Houlihan Room",
    @"Tavern",
    @"Elder House",
    @"Snitch Lady (East)",
    @"Snitch Lady (West)",
    @"Bush Covered House",
    @"Tavern (Front)",
    @"Light World Bomb Hut",
    @"Kakariko Shop",
    @"Fortune Teller (Light)",
    @"Lake Hylia Fortune Teller",
    @"Lumberjack House",
    @"Bonk Fairy (Light)",
    @"Bonk Fairy (Dark)",
    @"Lake Hylia Healer Fairy",
    @"Swamp Healer Fairy",
    @"Desert Healer Fairy",
    @"Dark Lake Hylia Healer Fairy",
    @"Dark Lake Hylia Ledge Healer Fairy",
    @"Dark Desert Healer Fairy",
    @"Dark Death Mountain Healer Fairy",
    @"Chicken House",
    @"Aginahs Cave",
    @"Sahasrahlas Hut",
    @"Kakariko Well (top)",
    @"Kakariko Well (bottom)",
    @"Blacksmiths Hut",
    @"Bat Cave Drop Ledge",
    @"Bat Cave (right)",
    @"Bat Cave (left)",
    @"Sick Kids House",
    @"Hobo Bridge",
    @"Lost Woods Hideout (top)",
    @"Lost Woods Hideout (bottom)",
    @"Lumberjack Tree (top)",
    @"Lumberjack Tree (bottom)",
    @"Cave 45 Ledge",
    @"Cave 45",
    @"Graveyard Ledge",
    @"Graveyard Cave",
    @"Checkerboard Cave",
    @"Long Fairy Cave",
    @"Mini Moldorm Cave",
    @"Ice Rod Cave",
    @"Good Bee Cave",
    @"20 Rupee Cave",
    @"Cave Shop (Lake Hylia)",
    @"Cave Shop (Dark Death Mountain)",
    @"Bonk Rock Cave",
    @"Library",
    @"Kakariko Gamble Game",
    @"Potion Shop",
    @"Lake Hylia Island",
    @"Capacity Upgrade",
    @"Two Brothers House",
    @"Maze Race Ledge",
    @"50 Rupee Cave",
    @"Desert Ledge",
    @"Desert Ledge (Northeast)",
    @"Desert Palace Stairs",
    @"Desert Palace Lone Stairs",
    @"Desert Palace Entrance (North) Spot",
    @"Desert Palace Main (Outer)",
    @"Desert Palace Main (Inner)",
    @"Desert Palace East",
    @"Desert Palace North",
    @"Eastern Palace",
    @"Master Sword Meadow",
    @"Lost Woods Gamble",
    @"Hyrule Castle Courtyard",
    @"Hyrule Castle Ledge",
    @"Hyrule Castle",
    @"Sewer Drop",
    @"Sewers (Dark)",
    @"Sewers",
    @"Sanctuary",
    @"Agahnims Tower",
    @"Agahnim 1",
    @"Old Man Cave",
    @"Old Man House",
    @"Old Man House Back",
    @"Death Mountain",
    @"Death Mountain Return Cave",
    @"Death Mountain Return Ledge",
    @"Spectacle Rock Cave (Top)",
    @"Spectacle Rock Cave (Bottom)",
    @"Spectacle Rock Cave (Peak)",
    @"East Death Mountain (Bottom)",
    @"Hookshot Fairy",
    @"Paradox Cave Front",
    @"Paradox Cave Chest Area",
    @"Paradox Cave",
    @"Light World Death Mountain Shop",
    @"East Death Mountain (Top)",
    @"Spiral Cave Ledge",
    @"Spiral Cave (Top)",
    @"Spiral Cave (Bottom)",
    @"Fairy Ascension Plateau",
    @"Fairy Ascension Cave (Bottom)",
    @"Fairy Ascension Cave (Drop)",
    @"Fairy Ascension Cave (Top)",
    @"Fairy Ascension Ledge",
    @"Death Mountain (Top)",
    @"Spectacle Rock",
    @"Tower of Hera (Bottom)",
    @"Tower of Hera (Basement)",
    @"Tower of Hera (Top)",
    @"East Dark World",
    @"Northeast Dark World",
    @"Palace of Darkness Hint",
    @"East Dark World Hint",
    @"South Dark World",
    @"Big Bomb Shop",
    @"Archery Game",
    @"Dark Lake Hylia",
    @"Dark Lake Hylia Central Island",
    @"Dark Lake Hylia Ledge",
    @"Dark Lake Hylia Ledge Hint",
    @"Dark Lake Hylia Ledge Spike Cave",
    @"Hype Cave",
    @"West Dark World",
    @"Dark Grassy Lawn",
    @"Hammer Peg Area",
    @"Bumper Cave Entrance",
    @"Fortune Teller (Dark)",
    @"Village of Outcasts Shop",
    @"Dark Lake Hylia Shop",
    @"Dark World Lumberjack Shop",
    @"Dark World Potion Shop",
    @"Dark World Hammer Peg Cave",
    @"Pyramid Fairy",
    @"Brewery",
    @"C-Shaped House",
    @"Chest Game",
    @"Red Shield Shop",
    @"Dark Sanctuary Hint",
    @"Bumper Cave",
    @"Bumper Cave Ledge",
    @"Skull Woods Forest",
    @"Skull Woods Forest (West)",
    @"Dark Desert",
    @"Mire Shed",
    @"Dark Desert Hint",
    @"Dark Death Mountain (West Bottom)",
    @"Dark Death Mountain (Top)",
    @"Dark Death Mountain Ledge",
    @"Dark Death Mountain Isolated Ledge",
    @"Dark Death Mountain (East Bottom)",
    @"Superbunny Cave",
    @"Spike Cave",
    @"Hookshot Cave",
    @"Death Mountain Floating Island (Dark World)",
    @"Death Mountain Floating Island (Light World)",
    @"Turtle Rock (Top)",
    @"Mimic Cave Ledge",
    @"Mimic Cave",
    @"Swamp Palace (Entrance)",
    @"Swamp Palace (First Room)",
    @"Swamp Palace (Starting Area)",
    @"Swamp Palace (Center)",
    @"Swamp Palace (North)",
    @"Thieves Town (Entrance)",
    @"Thieves Town (Deep)",
    @"Blind Fight",
    @"Skull Woods First Section",
    @"Skull Woods First Section (Right)",
    @"Skull Woods First Section (Left)",
    @"Skull Woods First Section (Top)",
    @"Skull Woods Second Section (Drop)",
    @"Skull Woods Second Section",
    @"Skull Woods Final Section (Entrance)",
    @"Skull Woods Final Section (Mothula)",
    @"Ice Palace (Entrance)",
    @"Ice Palace (Main)",
    @"Ice Palace (East)",
    @"Ice Palace (East Top)",
    @"Ice Palace (Kholdstare)",
    @"Misery Mire (Entrance)",
    @"Misery Mire (Main)",
    @"Misery Mire (West)",
    @"Misery Mire (Final Area)",
    @"Misery Mire (Vitreous)",
    @"Turtle Rock (Entrance)",
    @"Turtle Rock (First Section)",
    @"Turtle Rock (Chain Chomp Room)",
    @"Turtle Rock (Second Section)",
    @"Turtle Rock (Big Chest)",
    @"Turtle Rock (Crystaroller Room)",
    @"Turtle Rock (Dark Room)",
    @"Turtle Rock (Eye Bridge)",
    @"Turtle Rock (Trinexx)",
    @"Palace of Darkness (Entrance)",
    @"Palace of Darkness (Center)",
    @"Palace of Darkness (Big Key Chest)",
    @"Palace of Darkness (Bonk Section)",
    @"Palace of Darkness (North)",
    @"Palace of Darkness (Maze)",
    @"Palace of Darkness (Harmless Hellway)",
    @"Palace of Darkness (Final Section)",
    @"Ganons Tower (Entrance)",
    @"Ganons Tower (Tile Room)",
    @"Ganons Tower (Compass Room)",
    @"Ganons Tower (Hookshot Room)",
    @"Ganons Tower (Map Room)",
    @"Ganons Tower (Firesnake Room)",
    @"Ganons Tower (Teleport Room)",
    @"Ganons Tower (Bottom)",
    @"Ganons Tower (Top)",
    @"Ganons Tower (Before Moldorm)",
    @"Ganons Tower (Moldorm)",
    @"Agahnim 2",
    @"Pyramid",
    @"Bottom of Pyramid",
    @"Pyramid Ledge",
    @"Bush Covered Lawn",
    @"Bomb Hut Area",
    @"Hyrule Castle Secret Entrance Area",
    @"Northeast Light World",
    @"Waterfall Stoop",
    @"Potion Shop Area",
    @"Graveyard Cave Area",
    @"River",
    @"Inverted Links House",
    @"Inverted Agahnims Tower",
    @"Inverted Big Bomb Shop",
    @"Inverted Dark Sanctuary",
    @"Dark Desert Ledge",
    @"Dark Death Mountain",
    @"Inverted Ganons Tower (Entrance)",
    @"The Sky",
};

/// Every entrance (ER's Entrance: a door, a drop, a way between two
/// regions, or a cave's exit) either world has.
pub const Ent = enum(u16) {
    @"Blinds Hideout",
    @"Hyrule Castle Secret Entrance Drop",
    @"Zoras River",
    @"Kings Grave Outer Rocks",
    @"Dam",
    @"Links House",
    @"Tavern North",
    @"Chicken House",
    @"Aginahs Cave",
    @"Sahasrahlas Hut",
    @"Kakariko Well Drop",
    @"Kakariko Well Cave",
    @"Blacksmiths Hut",
    @"Bat Cave Drop Ledge",
    @"Bat Cave Cave",
    @"Sick Kids House",
    @"Hobo Bridge",
    @"Lost Woods Hideout Drop",
    @"Lost Woods Hideout Stump",
    @"Lumberjack Tree Tree",
    @"Lumberjack Tree Cave",
    @"Mini Moldorm Cave",
    @"Ice Rod Cave",
    @"Lake Hylia Central Island Pier",
    @"Bonk Rock Cave",
    @"Library",
    @"Potion Shop",
    @"Two Brothers House (East)",
    @"Desert Palace Stairs",
    @"Eastern Palace",
    @"Master Sword Meadow",
    @"Sanctuary",
    @"Sanctuary Grave",
    @"Death Mountain Entrance Rock",
    @"Flute Spot 1",
    @"Dark Desert Teleporter",
    @"East Hyrule Teleporter",
    @"South Hyrule Teleporter",
    @"Kakariko Teleporter",
    @"Elder House (East)",
    @"Elder House (West)",
    @"North Fairy Cave",
    @"North Fairy Cave Drop",
    @"Lost Woods Gamble",
    @"Snitch Lady (East)",
    @"Snitch Lady (West)",
    @"Tavern (Front)",
    @"Bush Covered House",
    @"Light World Bomb Hut",
    @"Kakariko Shop",
    @"Long Fairy Cave",
    @"Good Bee Cave",
    @"20 Rupee Cave",
    @"Cave Shop (Lake Hylia)",
    @"Waterfall of Wishing",
    @"Hyrule Castle Main Gate",
    @"Bonk Fairy (Light)",
    @"50 Rupee Cave",
    @"Fortune Teller (Light)",
    @"Lake Hylia Fairy",
    @"Light Hype Fairy",
    @"Desert Fairy",
    @"Lumberjack House",
    @"Lake Hylia Fortune Teller",
    @"Kakariko Gamble Game",
    @"Top of Pyramid",
    @"Old Man Cave (West)",
    @"Death Mountain Entrance Drop",
    @"Capacity Upgrade",
    @"Lake Hylia Central Island Teleporter",
    @"Hyrule Castle Secret Entrance Exit",
    @"Kings Grave",
    @"Kings Grave Inner Rocks",
    @"North Fairy Cave Exit",
    @"Links House Exit",
    @"Chris Houlihan Room Exit",
    @"Elder House Exit (East)",
    @"Elder House Exit (West)",
    @"Kakariko Well (top to bottom)",
    @"Kakariko Well Exit",
    @"Bat Cave Drop",
    @"Bat Cave Door",
    @"Bat Cave Exit",
    @"Lost Woods Hideout (top to bottom)",
    @"Lost Woods Hideout Exit",
    @"Lumberjack Tree (top to bottom)",
    @"Lumberjack Tree Exit",
    @"Cave 45",
    @"Graveyard Cave",
    @"Two Brothers House Exit (East)",
    @"Two Brothers House Exit (West)",
    @"Two Brothers House (West)",
    @"Desert Palace Entrance (North) Rocks",
    @"Desert Palace Entrance (West)",
    @"Checkerboard Cave",
    @"Desert Palace Entrance (South)",
    @"Desert Palace Stairs Drop",
    @"Desert Palace Entrance (East)",
    @"Desert Palace Entrance (North)",
    @"Desert Ledge Return Rocks",
    @"Desert Palace Pots (Outer)",
    @"Desert Palace Exit (West)",
    @"Desert Palace Exit (East)",
    @"Desert Palace East Wing",
    @"Desert Palace Exit (South)",
    @"Desert Palace Pots (Inner)",
    @"Desert Palace Exit (North)",
    @"Eastern Palace Exit",
    @"Hyrule Castle Secret Entrance Stairs",
    @"Hyrule Castle Entrance (South)",
    @"Hyrule Castle Entrance (East)",
    @"Hyrule Castle Entrance (West)",
    @"Agahnims Tower",
    @"Hyrule Castle Ledge Courtyard Drop",
    @"Hyrule Castle Exit (East)",
    @"Hyrule Castle Exit (West)",
    @"Hyrule Castle Exit (South)",
    @"Throne Room",
    @"Sewer Drop",
    @"Sewers Door",
    @"Sanctuary Push Door",
    @"Sewers Back Door",
    @"Sanctuary Exit",
    @"Agahnim 1",
    @"Agahnims Tower Exit",
    @"Old Man Cave Exit (East)",
    @"Old Man Cave Exit (West)",
    @"Old Man House Exit (Bottom)",
    @"Old Man House Front to Back",
    @"Old Man House Exit (Top)",
    @"Old Man House Back to Front",
    @"Old Man Cave (East)",
    @"Old Man House (Bottom)",
    @"Old Man House (Top)",
    @"Death Mountain Return Cave (East)",
    @"Spectacle Rock Cave",
    @"Spectacle Rock Cave Peak",
    @"Spectacle Rock Cave (Bottom)",
    @"Broken Bridge (West)",
    @"Death Mountain Teleporter",
    @"Death Mountain Return Cave Exit (West)",
    @"Death Mountain Return Cave Exit (East)",
    @"Death Mountain Return Ledge Drop",
    @"Death Mountain Return Cave (West)",
    @"Spectacle Rock Cave Drop",
    @"Spectacle Rock Cave Exit (Top)",
    @"Spectacle Rock Cave Exit",
    @"Spectacle Rock Cave Peak Drop",
    @"Spectacle Rock Cave Exit (Peak)",
    @"Broken Bridge (East)",
    @"Paradox Cave (Bottom)",
    @"Paradox Cave (Middle)",
    @"East Death Mountain Teleporter",
    @"Hookshot Fairy",
    @"Fairy Ascension Rocks",
    @"Spiral Cave (Bottom)",
    @"Paradox Cave Push Block Reverse",
    @"Paradox Cave Exit (Bottom)",
    @"Light World Death Mountain Shop",
    @"Paradox Cave Push Block",
    @"Paradox Cave Bomb Jump",
    @"Paradox Cave Exit (Middle)",
    @"Paradox Cave Exit (Top)",
    @"Paradox Cave Drop",
    @"Paradox Cave (Top)",
    @"Death Mountain (Top)",
    @"Spiral Cave Ledge Access",
    @"East Death Mountain Drop",
    @"Turtle Rock Teleporter",
    @"Fairy Ascension Ledge",
    @"Spiral Cave",
    @"Spiral Cave Ledge Drop",
    @"Spiral Cave (top to bottom)",
    @"Spiral Cave Exit (Top)",
    @"Spiral Cave Exit",
    @"Fairy Ascension Drop",
    @"Fairy Ascension Cave (Bottom)",
    @"Fairy Ascension Cave Climb",
    @"Fairy Ascension Cave Exit (Bottom)",
    @"Fairy Ascension Cave Pots",
    @"Fairy Ascension Cave Exit (Top)",
    @"Fairy Ascension Cave Drop",
    @"Fairy Ascension Ledge Drop",
    @"Fairy Ascension Cave (Top)",
    @"East Death Mountain (Top)",
    @"Tower of Hera",
    @"Death Mountain Drop",
    @"Spectacle Rock Drop",
    @"Tower of Hera Small Key Door",
    @"Tower of Hera Big Key Door",
    @"Tower of Hera Exit",
    @"Pyramid Fairy",
    @"South Dark World Bridge",
    @"Palace of Darkness",
    @"Dark Lake Hylia Drop (East)",
    @"Dark Lake Hylia Teleporter",
    @"Hyrule Castle Ledge Mirror Spot",
    @"Dark Lake Hylia Fairy",
    @"Palace of Darkness Hint",
    @"East Dark World Hint",
    @"Pyramid Hole",
    @"Northeast Dark World Broken Bridge Pass",
    @"West Dark World Gap",
    @"Dark World Potion Shop",
    @"East Dark World Broken Bridge Pass",
    @"Dark Lake Hylia Drop (South)",
    @"Hype Cave",
    @"Swamp Palace",
    @"Village of Outcasts Heavy Rock",
    @"Maze Race Mirror Spot",
    @"Cave 45 Mirror Spot",
    @"East Dark World Bridge",
    @"Big Bomb Shop",
    @"Archery Game",
    @"Bonk Fairy (Dark)",
    @"Dark Lake Hylia Shop",
    @"Lake Hylia Island Mirror Spot",
    @"East Dark World Pier",
    @"Dark Lake Hylia Ledge",
    @"Ice Palace",
    @"Lake Hylia Central Island Mirror Spot",
    @"Dark Lake Hylia Ledge Drop",
    @"Dark Lake Hylia Ledge Fairy",
    @"Dark Lake Hylia Ledge Hint",
    @"Dark Lake Hylia Ledge Spike Cave",
    @"Village of Outcasts Drop",
    @"East Dark World River Pier",
    @"Brewery",
    @"C-Shaped House",
    @"Chest Game",
    @"Thieves Town",
    @"Graveyard Ledge Mirror Spot",
    @"Kings Grave Mirror Spot",
    @"Bumper Cave Entrance Rock",
    @"Skull Woods Forest",
    @"Village of Outcasts Pegs",
    @"Village of Outcasts Eastern Rocks",
    @"Red Shield Shop",
    @"Dark Sanctuary Hint",
    @"Fortune Teller (Dark)",
    @"Dark World Lumberjack Shop",
    @"Grassy Lawn Pegs",
    @"Dark World Shop",
    @"Bat Cave Drop Ledge Mirror Spot",
    @"Dark World Hammer Peg Cave",
    @"Peg Area Rocks",
    @"Bumper Cave (Bottom)",
    @"Bumper Cave Entrance Mirror Spot",
    @"Bumper Cave Entrance Drop",
    @"Bumper Cave Exit (Bottom)",
    @"Bumper Cave Exit (Top)",
    @"Bumper Cave Ledge Drop",
    @"Bumper Cave (Top)",
    @"Bumper Cave Ledge Mirror Spot",
    @"Skull Woods First Section Hole (East)",
    @"Skull Woods First Section Hole (West)",
    @"Skull Woods First Section Hole (North)",
    @"Skull Woods First Section Door",
    @"Skull Woods Second Section Door (East)",
    @"Skull Woods Second Section Hole",
    @"Skull Woods Second Section Door (West)",
    @"Skull Woods Final Section",
    @"Misery Mire",
    @"Mire Shed",
    @"Desert Ledge (Northeast) Mirror Spot",
    @"Desert Ledge Mirror Spot",
    @"Desert Palace Stairs Mirror Spot",
    @"Desert Palace Entrance (North) Mirror Spot",
    @"Dark Desert Hint",
    @"Dark Desert Fairy",
    @"Spike Cave",
    @"Spectacle Rock Mirror Spot",
    @"Dark Death Mountain Fairy",
    @"Dark Death Mountain Drop (East)",
    @"Dark Death Mountain Drop (West)",
    @"Ganons Tower",
    @"Superbunny Cave (Top)",
    @"Hookshot Cave",
    @"East Death Mountain (Top) Mirror Spot",
    @"Turtle Rock",
    @"Dark Death Mountain Ledge (East)",
    @"Dark Death Mountain Ledge (West)",
    @"Mimic Cave Mirror Spot",
    @"Spiral Cave Mirror Spot",
    @"Isolated Ledge Mirror Spot",
    @"Turtle Rock Isolated Ledge Entrance",
    @"Superbunny Cave (Bottom)",
    @"Cave Shop (Dark Death Mountain)",
    @"Fairy Ascension Mirror Spot",
    @"Superbunny Cave Exit (Top)",
    @"Superbunny Cave Exit (Bottom)",
    @"Hookshot Cave Exit (South)",
    @"Hookshot Cave Exit (North)",
    @"Floating Island Drop",
    @"Hookshot Cave Back Entrance",
    @"Floating Island Mirror Spot",
    @"Turtle Rock Drop",
    @"Mimic Cave",
    @"Swamp Palace Moat",
    @"Swamp Palace Exit",
    @"Swamp Palace Small Key Door",
    @"Swamp Palace (Center)",
    @"Swamp Palace (North)",
    @"Thieves Town Big Key Door",
    @"Thieves Town Exit",
    @"Blind Fight",
    @"Skull Woods First Section Exit",
    @"Skull Woods First Section Bomb Jump",
    @"Skull Woods First Section South Door",
    @"Skull Woods First Section West Door",
    @"Skull Woods First Section (Right) North Door",
    @"Skull Woods First Section (Left) Door to Exit",
    @"Skull Woods First Section (Left) Door to Right",
    @"Skull Woods First Section (Top) One-Way Path",
    @"Skull Woods Second Section (Drop)",
    @"Skull Woods Second Section Exit (East)",
    @"Skull Woods Second Section Exit (West)",
    @"Skull Woods Torch Room",
    @"Skull Woods Final Section Exit",
    @"Ice Palace Entrance Room",
    @"Ice Palace Exit",
    @"Ice Palace (East)",
    @"Ice Palace (Kholdstare)",
    @"Ice Palace (East Top)",
    @"Misery Mire Entrance Gap",
    @"Misery Mire Exit",
    @"Misery Mire (West)",
    @"Misery Mire Big Key Door",
    @"Misery Mire (Vitreous)",
    @"Turtle Rock Entrance Gap",
    @"Turtle Rock Exit (Front)",
    @"Turtle Rock Pokey Room",
    @"Turtle Rock Entrance Gap Reverse",
    @"Turtle Rock (Chain Chomp Room) (North)",
    @"Turtle Rock (Chain Chomp Room) (South)",
    @"Turtle Rock Ledge Exit (West)",
    @"Turtle Rock Chain Chomp Staircase",
    @"Turtle Rock Big Key Door",
    @"Turtle Rock (Big Chest) (North)",
    @"Turtle Rock Ledge Exit (East)",
    @"Turtle Rock Dark Room Staircase",
    @"Turtle Rock Big Key Door Reverse",
    @"Turtle Rock (Dark Room) (North)",
    @"Turtle Rock (Dark Room) (South)",
    @"Turtle Rock Dark Room (South)",
    @"Turtle Rock (Trinexx)",
    @"Turtle Rock Isolated Ledge Exit",
    @"Palace of Darkness Bridge Room",
    @"Palace of Darkness Bonk Wall",
    @"Palace of Darkness Exit",
    @"Palace of Darkness Big Key Chest Staircase",
    @"Palace of Darkness (North)",
    @"Palace of Darkness Big Key Door",
    @"Palace of Darkness Hammer Peg Drop",
    @"Palace of Darkness Spike Statue Room Door",
    @"Palace of Darkness Maze Door",
    @"Ganons Tower (Tile Room)",
    @"Ganons Tower (Hookshot Room)",
    @"Ganons Tower Big Key Door",
    @"Ganons Tower Exit",
    @"Ganons Tower (Tile Room) Key Door",
    @"Ganons Tower (Bottom) (East)",
    @"Ganons Tower (Map Room)",
    @"Ganons Tower (Double Switch Room)",
    @"Ganons Tower (Firesnake Room)",
    @"Ganons Tower (Bottom) (West)",
    @"Ganons Tower Torch Rooms",
    @"Ganons Tower Moldorm Door",
    @"Ganons Tower Moldorm Gap",
    @"Ganon Drop",
    @"Pyramid Exit",
    @"Pyramid Entrance",
    @"Pyramid Drop",
    @"Inverted Big Bomb Shop",
    @"Lake Hylia Island Pier",
    @"Lake Hylia Warp",
    @"Light World River Drop",
    @"East Dark World Mirror Spot",
    @"West Dark World Mirror Spot",
    @"South Dark World Mirror Spot",
    @"Mire Mirror Spot",
    @"Hammer Peg Area Mirror Spot",
    @"Shopping Mall Mirror Spot",
    @"Skull Woods Mirror Spot",
    @"Inverted Pyramid Entrance",
    @"Secret Passage Outer Bushes",
    @"Bush Covered Lawn Outer Bushes",
    @"Potion Shop Outer Bushes",
    @"Graveyard Cave Outer Bushes",
    @"Bomb Hut Outer Bushes",
    @"Bush Covered Lawn Inner Bushes",
    @"Bush Covered Lawn Mirror Spot",
    @"Bomb Hut Inner Bushes",
    @"Bomb Hut Mirror Spot",
    @"Secret Passage Inner Bushes",
    @"Waterfall Stoop",
    @"Potion Shop Outer Rock",
    @"Northeast Dark World Mirror Spot",
    @"Northeast Light World Warp",
    @"Northeast Light World",
    @"Potion Shop Inner Bushes",
    @"Potion Shop Inner Rock",
    @"Potion Shop Mirror Spot",
    @"Potion Shop River Drop",
    @"Graveyard Cave Inner Bushes",
    @"Graveyard Cave Mirror Spot",
    @"Light World Pier",
    @"Potion Shop Pier",
    @"Inverted Links House Exit",
    @"Desert Ledge Drop",
    @"Desert Palace North Mirror Spot",
    @"Inverted Ganons Tower",
    @"Inverted Pyramid Hole",
    @"Inverted Agahnims Tower Exit",
    @"Death Mountain Mirror Spot",
    @"East Death Mountain Mirror Spot (Bottom)",
    @"East Death Mountain Mirror Spot (Top)",
    @"Fairy Ascension Ledge Access",
    @"Mimic Cave Ledge Access",
    @"Dark Death Mountain Ledge Mirror Spot (West)",
    @"Mimic Cave Ledge Drop",
    @"Dark Death Mountain Ledge Mirror Spot (East)",
    @"Laser Bridge Mirror Spot",
    @"Death Mountain (Top) Mirror Spot",
    @"East Dark World Teleporter",
    @"EDW Flute",
    @"NEDW Flute",
    @"Inverted Links House",
    @"South Dark World Teleporter",
    @"Post Aga Teleporter",
    @"SDW Flute",
    @"Dark Lake Hylia Ledge Pier",
    @"Dark Lake Hylia Central Island Teleporter",
    @"DLHL Flute",
    @"Inverted Dark Sanctuary",
    @"West Dark World Teleporter",
    @"WDW Flute",
    @"Dark Grassy Lawn Flute",
    @"Hammer Peg Area Flute",
    @"DD Flute",
    @"Dark Desert Drop",
    @"Inverted Agahnims Tower",
    @"Dark Death Mountain Teleporter (West)",
    @"Turtle Rock Tail Drop",
    @"DDM Flute",
    @"Dark Death Mountain Teleporter (East)",
    @"Dark Death Mountain Teleporter (East Bottom)",
    @"EDDM Flute",
    @"Inverted Ganons Tower Exit",
    @"DDM Landing",
    @"NEDW Landing",
    @"WDW Landing",
    @"SDW Landing",
    @"EDW Landing",
    @"DD Landing",
    @"DLHL Landing",
};

/// Every location either world has, events included.
pub const ErLoc = enum(u16) {
    @"Mushroom",
    @"Bottle Merchant",
    @"Flute Spot",
    @"Sunken Treasure",
    @"Purple Chest",
    @"Blind's Hideout - Top",
    @"Blind's Hideout - Left",
    @"Blind's Hideout - Right",
    @"Blind's Hideout - Far Left",
    @"Blind's Hideout - Far Right",
    @"Link's Uncle",
    @"Secret Passage",
    @"King Zora",
    @"Zora's Ledge",
    @"Waterfall Fairy - Left",
    @"Waterfall Fairy - Right",
    @"King's Tomb",
    @"Floodgate",
    @"Floodgate Chest",
    @"Link's House",
    @"Kakariko Tavern",
    @"Chicken House",
    @"Aginah's Cave",
    @"Sahasrahla's Hut - Left",
    @"Sahasrahla's Hut - Middle",
    @"Sahasrahla's Hut - Right",
    @"Sahasrahla",
    @"Kakariko Well - Top",
    @"Kakariko Well - Left",
    @"Kakariko Well - Middle",
    @"Kakariko Well - Right",
    @"Kakariko Well - Bottom",
    @"Blacksmith",
    @"Missing Smith",
    @"Magic Bat",
    @"Sick Kid",
    @"Hobo",
    @"Lost Woods Hideout",
    @"Lumberjack Tree",
    @"Cave 45",
    @"Graveyard Cave",
    @"Checkerboard Cave",
    @"Mini Moldorm Cave - Far Left",
    @"Mini Moldorm Cave - Left",
    @"Mini Moldorm Cave - Right",
    @"Mini Moldorm Cave - Far Right",
    @"Mini Moldorm Cave - Generous Guy",
    @"Ice Rod Cave",
    @"Bonk Rock Cave",
    @"Library",
    @"Potion Shop",
    @"Lake Hylia Island",
    @"Maze Race",
    @"Desert Ledge",
    @"Desert Palace - Big Chest",
    @"Desert Palace - Torch",
    @"Desert Palace - Map Chest",
    @"Desert Palace - Compass Chest",
    @"Desert Palace - Big Key Chest",
    @"Desert Palace - Boss",
    @"Desert Palace - Prize",
    @"Eastern Palace - Compass Chest",
    @"Eastern Palace - Big Chest",
    @"Eastern Palace - Cannonball Chest",
    @"Eastern Palace - Big Key Chest",
    @"Eastern Palace - Map Chest",
    @"Eastern Palace - Boss",
    @"Eastern Palace - Prize",
    @"Master Sword Pedestal",
    @"Hyrule Castle - Boomerang Chest",
    @"Hyrule Castle - Map Chest",
    @"Hyrule Castle - Zelda's Chest",
    @"Sewers - Dark Cross",
    @"Sewers - Secret Room - Left",
    @"Sewers - Secret Room - Middle",
    @"Sewers - Secret Room - Right",
    @"Sanctuary",
    @"Castle Tower - Room 03",
    @"Castle Tower - Dark Maze",
    @"Agahnim 1",
    @"Old Man",
    @"Spectacle Rock Cave",
    @"Paradox Cave Lower - Far Left",
    @"Paradox Cave Lower - Left",
    @"Paradox Cave Lower - Right",
    @"Paradox Cave Lower - Far Right",
    @"Paradox Cave Lower - Middle",
    @"Paradox Cave Upper - Left",
    @"Paradox Cave Upper - Right",
    @"Spiral Cave",
    @"Ether Tablet",
    @"Spectacle Rock",
    @"Tower of Hera - Basement Cage",
    @"Tower of Hera - Map Chest",
    @"Tower of Hera - Big Key Chest",
    @"Tower of Hera - Compass Chest",
    @"Tower of Hera - Big Chest",
    @"Tower of Hera - Boss",
    @"Tower of Hera - Prize",
    @"Pyramid",
    @"Catfish",
    @"Stumpy",
    @"Digging Game",
    @"Bombos Tablet",
    @"Hype Cave - Top",
    @"Hype Cave - Middle Right",
    @"Hype Cave - Middle Left",
    @"Hype Cave - Bottom",
    @"Hype Cave - Generous Guy",
    @"Frog",
    @"Dark Blacksmith Ruins",
    @"Peg Cave",
    @"Pyramid Fairy - Left",
    @"Pyramid Fairy - Right",
    @"Brewery",
    @"C-Shaped House",
    @"Chest Game",
    @"Bumper Cave Ledge",
    @"Mire Shed - Left",
    @"Mire Shed - Right",
    @"Superbunny Cave - Top",
    @"Superbunny Cave - Bottom",
    @"Spike Cave",
    @"Hookshot Cave - Top Right",
    @"Hookshot Cave - Top Left",
    @"Hookshot Cave - Bottom Right",
    @"Hookshot Cave - Bottom Left",
    @"Floating Island",
    @"Mimic Cave",
    @"Swamp Palace - Entrance",
    @"Swamp Palace - Map Chest",
    @"Swamp Palace - Big Chest",
    @"Swamp Palace - Compass Chest",
    @"Swamp Palace - Big Key Chest",
    @"Swamp Palace - West Chest",
    @"Swamp Palace - Flooded Room - Left",
    @"Swamp Palace - Flooded Room - Right",
    @"Swamp Palace - Waterfall Room",
    @"Swamp Palace - Boss",
    @"Swamp Palace - Prize",
    @"Thieves' Town - Big Key Chest",
    @"Thieves' Town - Map Chest",
    @"Thieves' Town - Compass Chest",
    @"Thieves' Town - Ambush Chest",
    @"Thieves' Town - Attic",
    @"Thieves' Town - Big Chest",
    @"Thieves' Town - Blind's Cell",
    @"Thieves' Town - Boss",
    @"Thieves' Town - Prize",
    @"Skull Woods - Map Chest",
    @"Skull Woods - Pinball Room",
    @"Skull Woods - Compass Chest",
    @"Skull Woods - Pot Prison",
    @"Skull Woods - Big Chest",
    @"Skull Woods - Big Key Chest",
    @"Skull Woods - Bridge Room",
    @"Skull Woods - Boss",
    @"Skull Woods - Prize",
    @"Ice Palace - Compass Chest",
    @"Ice Palace - Freezor Chest",
    @"Ice Palace - Big Chest",
    @"Ice Palace - Iced T Room",
    @"Ice Palace - Spike Room",
    @"Ice Palace - Big Key Chest",
    @"Ice Palace - Map Chest",
    @"Ice Palace - Boss",
    @"Ice Palace - Prize",
    @"Misery Mire - Big Chest",
    @"Misery Mire - Map Chest",
    @"Misery Mire - Main Lobby",
    @"Misery Mire - Bridge Chest",
    @"Misery Mire - Spike Chest",
    @"Misery Mire - Compass Chest",
    @"Misery Mire - Big Key Chest",
    @"Misery Mire - Boss",
    @"Misery Mire - Prize",
    @"Turtle Rock - Compass Chest",
    @"Turtle Rock - Roller Room - Left",
    @"Turtle Rock - Roller Room - Right",
    @"Turtle Rock - Chain Chomps",
    @"Turtle Rock - Big Key Chest",
    @"Turtle Rock - Big Chest",
    @"Turtle Rock - Crystaroller Room",
    @"Turtle Rock - Eye Bridge - Bottom Left",
    @"Turtle Rock - Eye Bridge - Bottom Right",
    @"Turtle Rock - Eye Bridge - Top Left",
    @"Turtle Rock - Eye Bridge - Top Right",
    @"Turtle Rock - Boss",
    @"Turtle Rock - Prize",
    @"Palace of Darkness - Shooter Room",
    @"Palace of Darkness - The Arena - Bridge",
    @"Palace of Darkness - Stalfos Basement",
    @"Palace of Darkness - Big Key Chest",
    @"Palace of Darkness - The Arena - Ledge",
    @"Palace of Darkness - Map Chest",
    @"Palace of Darkness - Compass Chest",
    @"Palace of Darkness - Dark Basement - Left",
    @"Palace of Darkness - Dark Basement - Right",
    @"Palace of Darkness - Dark Maze - Top",
    @"Palace of Darkness - Dark Maze - Bottom",
    @"Palace of Darkness - Big Chest",
    @"Palace of Darkness - Harmless Hellway",
    @"Palace of Darkness - Boss",
    @"Palace of Darkness - Prize",
    @"Ganons Tower - Bob's Torch",
    @"Ganons Tower - Hope Room - Left",
    @"Ganons Tower - Hope Room - Right",
    @"Ganons Tower - Tile Room",
    @"Ganons Tower - Compass Room - Top Left",
    @"Ganons Tower - Compass Room - Top Right",
    @"Ganons Tower - Compass Room - Bottom Left",
    @"Ganons Tower - Compass Room - Bottom Right",
    @"Ganons Tower - DMs Room - Top Left",
    @"Ganons Tower - DMs Room - Top Right",
    @"Ganons Tower - DMs Room - Bottom Left",
    @"Ganons Tower - DMs Room - Bottom Right",
    @"Ganons Tower - Map Chest",
    @"Ganons Tower - Firesnake Room",
    @"Ganons Tower - Randomizer Room - Top Left",
    @"Ganons Tower - Randomizer Room - Top Right",
    @"Ganons Tower - Randomizer Room - Bottom Left",
    @"Ganons Tower - Randomizer Room - Bottom Right",
    @"Ganons Tower - Bob's Chest",
    @"Ganons Tower - Big Chest",
    @"Ganons Tower - Big Key Room - Left",
    @"Ganons Tower - Big Key Room - Right",
    @"Ganons Tower - Big Key Chest",
    @"Ganons Tower - Mini Helmasaur Room - Left",
    @"Ganons Tower - Mini Helmasaur Room - Right",
    @"Ganons Tower - Pre-Moldorm Chest",
    @"Ganons Tower - Validation Chest",
    @"Agahnim 2",
    @"Ganon",
};

/// The randomizer's location each of ER's is, or null for ER's events
/// (the floodgate, the frog, the smith, the purple chest's pickup), which
/// the logic keeps to itself.
pub const kOurLoc = [_]?locs.Loc{
    .mushroom, // Mushroom
    .bottle_merchant, // Bottle Merchant
    .flute_spot, // Flute Spot
    .sunken_treasure, // Sunken Treasure
    .purple_chest, // Purple Chest
    .blinds_hideout_top, // Blind's Hideout - Top
    .blinds_hideout_left, // Blind's Hideout - Left
    .blinds_hideout_right, // Blind's Hideout - Right
    .blinds_hideout_far_left, // Blind's Hideout - Far Left
    .blinds_hideout_far_right, // Blind's Hideout - Far Right
    .links_uncle, // Link's Uncle
    .secret_passage, // Secret Passage
    .king_zora, // King Zora
    .zoras_ledge, // Zora's Ledge
    .waterfall_fairy_left, // Waterfall Fairy - Left
    .waterfall_fairy_right, // Waterfall Fairy - Right
    .kings_tomb, // King's Tomb
    null, // Floodgate
    .floodgate_chest, // Floodgate Chest
    .links_house, // Link's House
    .kakariko_tavern, // Kakariko Tavern
    .chicken_house, // Chicken House
    .aginahs_cave, // Aginah's Cave
    .sahasrahlas_hut_left, // Sahasrahla's Hut - Left
    .sahasrahlas_hut_middle, // Sahasrahla's Hut - Middle
    .sahasrahlas_hut_right, // Sahasrahla's Hut - Right
    .sahasrahla, // Sahasrahla
    .kakariko_well_top, // Kakariko Well - Top
    .kakariko_well_left, // Kakariko Well - Left
    .kakariko_well_middle, // Kakariko Well - Middle
    .kakariko_well_right, // Kakariko Well - Right
    .kakariko_well_bottom, // Kakariko Well - Bottom
    .blacksmith, // Blacksmith
    null, // Missing Smith
    .magic_bat, // Magic Bat
    .sick_kid, // Sick Kid
    .hobo, // Hobo
    .lost_woods_hideout, // Lost Woods Hideout
    .lumberjack_tree, // Lumberjack Tree
    .cave_45, // Cave 45
    .graveyard_ledge, // Graveyard Cave
    .checkerboard_cave, // Checkerboard Cave
    .mini_moldorm_cave_far_left, // Mini Moldorm Cave - Far Left
    .mini_moldorm_cave_left, // Mini Moldorm Cave - Left
    .mini_moldorm_cave_right, // Mini Moldorm Cave - Right
    .mini_moldorm_cave_far_right, // Mini Moldorm Cave - Far Right
    .mini_moldorm_cave_npc, // Mini Moldorm Cave - Generous Guy
    .ice_rod_cave, // Ice Rod Cave
    .pegasus_rocks, // Bonk Rock Cave
    .library, // Library
    .potion_shop, // Potion Shop
    .lake_hylia_island, // Lake Hylia Island
    .maze_race, // Maze Race
    .desert_ledge, // Desert Ledge
    .desert_palace_big_chest, // Desert Palace - Big Chest
    .desert_palace_torch, // Desert Palace - Torch
    .desert_palace_map_chest, // Desert Palace - Map Chest
    .desert_palace_compass_chest, // Desert Palace - Compass Chest
    .desert_palace_big_key_chest, // Desert Palace - Big Key Chest
    .desert_palace_boss, // Desert Palace - Boss
    .desert_palace_prize, // Desert Palace - Prize
    .eastern_palace_compass_chest, // Eastern Palace - Compass Chest
    .eastern_palace_big_chest, // Eastern Palace - Big Chest
    .eastern_palace_cannonball_chest, // Eastern Palace - Cannonball Chest
    .eastern_palace_big_key_chest, // Eastern Palace - Big Key Chest
    .eastern_palace_map_chest, // Eastern Palace - Map Chest
    .eastern_palace_boss, // Eastern Palace - Boss
    .eastern_palace_prize, // Eastern Palace - Prize
    .master_sword_pedestal, // Master Sword Pedestal
    .hyrule_castle_boomerang_chest, // Hyrule Castle - Boomerang Chest
    .hyrule_castle_map_chest, // Hyrule Castle - Map Chest
    .hyrule_castle_zeldas_cell, // Hyrule Castle - Zelda's Chest
    .sewers_dark_cross, // Sewers - Dark Cross
    .sewers_secret_room_left, // Sewers - Secret Room - Left
    .sewers_secret_room_middle, // Sewers - Secret Room - Middle
    .sewers_secret_room_right, // Sewers - Secret Room - Right
    .sanctuary, // Sanctuary
    .castle_tower_room_03, // Castle Tower - Room 03
    .castle_tower_dark_maze, // Castle Tower - Dark Maze
    .agahnim, // Agahnim 1
    .old_man, // Old Man
    .spectacle_rock_cave, // Spectacle Rock Cave
    .paradox_cave_lower_far_left, // Paradox Cave Lower - Far Left
    .paradox_cave_lower_left, // Paradox Cave Lower - Left
    .paradox_cave_lower_right, // Paradox Cave Lower - Right
    .paradox_cave_lower_far_right, // Paradox Cave Lower - Far Right
    .paradox_cave_lower_middle, // Paradox Cave Lower - Middle
    .paradox_cave_upper_left, // Paradox Cave Upper - Left
    .paradox_cave_upper_right, // Paradox Cave Upper - Right
    .spiral_cave, // Spiral Cave
    .ether_tablet, // Ether Tablet
    .spectacle_rock, // Spectacle Rock
    .tower_of_hera_basement_cage, // Tower of Hera - Basement Cage
    .tower_of_hera_map_chest, // Tower of Hera - Map Chest
    .tower_of_hera_big_key_chest, // Tower of Hera - Big Key Chest
    .tower_of_hera_compass_chest, // Tower of Hera - Compass Chest
    .tower_of_hera_big_chest, // Tower of Hera - Big Chest
    .tower_of_hera_boss, // Tower of Hera - Boss
    .tower_of_hera_prize, // Tower of Hera - Prize
    .pyramid, // Pyramid
    .catfish, // Catfish
    .stumpy, // Stumpy
    .digging_game, // Digging Game
    .bombos_tablet, // Bombos Tablet
    .hype_cave_top, // Hype Cave - Top
    .hype_cave_middle_right, // Hype Cave - Middle Right
    .hype_cave_middle_left, // Hype Cave - Middle Left
    .hype_cave_bottom, // Hype Cave - Bottom
    .hype_cave_npc, // Hype Cave - Generous Guy
    null, // Frog
    null, // Dark Blacksmith Ruins
    .hammer_pegs, // Peg Cave
    .pyramid_fairy_left, // Pyramid Fairy - Left
    .pyramid_fairy_right, // Pyramid Fairy - Right
    .brewery, // Brewery
    .c_shaped_house, // C-Shaped House
    .chest_game, // Chest Game
    .bumper_cave, // Bumper Cave Ledge
    .mire_shed_left, // Mire Shed - Left
    .mire_shed_right, // Mire Shed - Right
    .superbunny_cave_top, // Superbunny Cave - Top
    .superbunny_cave_bottom, // Superbunny Cave - Bottom
    .spike_cave, // Spike Cave
    .hookshot_cave_top_right, // Hookshot Cave - Top Right
    .hookshot_cave_top_left, // Hookshot Cave - Top Left
    .hookshot_cave_bottom_right, // Hookshot Cave - Bottom Right
    .hookshot_cave_bottom_left, // Hookshot Cave - Bottom Left
    .floating_island, // Floating Island
    .mimic_cave, // Mimic Cave
    .swamp_palace_entrance, // Swamp Palace - Entrance
    .swamp_palace_map_chest, // Swamp Palace - Map Chest
    .swamp_palace_big_chest, // Swamp Palace - Big Chest
    .swamp_palace_compass_chest, // Swamp Palace - Compass Chest
    .swamp_palace_big_key_chest, // Swamp Palace - Big Key Chest
    .swamp_palace_west_chest, // Swamp Palace - West Chest
    .swamp_palace_flooded_room_left, // Swamp Palace - Flooded Room - Left
    .swamp_palace_flooded_room_right, // Swamp Palace - Flooded Room - Right
    .swamp_palace_waterfall_room, // Swamp Palace - Waterfall Room
    .swamp_palace_boss, // Swamp Palace - Boss
    .swamp_palace_prize, // Swamp Palace - Prize
    .thieves_town_big_key_chest, // Thieves' Town - Big Key Chest
    .thieves_town_map_chest, // Thieves' Town - Map Chest
    .thieves_town_compass_chest, // Thieves' Town - Compass Chest
    .thieves_town_ambush_chest, // Thieves' Town - Ambush Chest
    .thieves_town_attic, // Thieves' Town - Attic
    .thieves_town_big_chest, // Thieves' Town - Big Chest
    .thieves_town_blinds_cell, // Thieves' Town - Blind's Cell
    .thieves_town_boss, // Thieves' Town - Boss
    .thieves_town_prize, // Thieves' Town - Prize
    .skull_woods_map_chest, // Skull Woods - Map Chest
    .skull_woods_pinball_room, // Skull Woods - Pinball Room
    .skull_woods_compass_chest, // Skull Woods - Compass Chest
    .skull_woods_pot_prison, // Skull Woods - Pot Prison
    .skull_woods_big_chest, // Skull Woods - Big Chest
    .skull_woods_big_key_chest, // Skull Woods - Big Key Chest
    .skull_woods_bridge_room, // Skull Woods - Bridge Room
    .skull_woods_boss, // Skull Woods - Boss
    .skull_woods_prize, // Skull Woods - Prize
    .ice_palace_compass_chest, // Ice Palace - Compass Chest
    .ice_palace_freezor_chest, // Ice Palace - Freezor Chest
    .ice_palace_big_chest, // Ice Palace - Big Chest
    .ice_palace_iced_t_room, // Ice Palace - Iced T Room
    .ice_palace_spike_room, // Ice Palace - Spike Room
    .ice_palace_big_key_chest, // Ice Palace - Big Key Chest
    .ice_palace_map_chest, // Ice Palace - Map Chest
    .ice_palace_boss, // Ice Palace - Boss
    .ice_palace_prize, // Ice Palace - Prize
    .misery_mire_big_chest, // Misery Mire - Big Chest
    .misery_mire_map_chest, // Misery Mire - Map Chest
    .misery_mire_main_lobby, // Misery Mire - Main Lobby
    .misery_mire_bridge_chest, // Misery Mire - Bridge Chest
    .misery_mire_spike_chest, // Misery Mire - Spike Chest
    .misery_mire_compass_chest, // Misery Mire - Compass Chest
    .misery_mire_big_key_chest, // Misery Mire - Big Key Chest
    .misery_mire_boss, // Misery Mire - Boss
    .misery_mire_prize, // Misery Mire - Prize
    .turtle_rock_compass_chest, // Turtle Rock - Compass Chest
    .turtle_rock_roller_room_left, // Turtle Rock - Roller Room - Left
    .turtle_rock_roller_room_right, // Turtle Rock - Roller Room - Right
    .turtle_rock_chain_chomps, // Turtle Rock - Chain Chomps
    .turtle_rock_big_key_chest, // Turtle Rock - Big Key Chest
    .turtle_rock_big_chest, // Turtle Rock - Big Chest
    .turtle_rock_crystaroller_room, // Turtle Rock - Crystaroller Room
    .turtle_rock_eye_bridge_bottom_left, // Turtle Rock - Eye Bridge - Bottom Left
    .turtle_rock_eye_bridge_bottom_right, // Turtle Rock - Eye Bridge - Bottom Right
    .turtle_rock_eye_bridge_top_left, // Turtle Rock - Eye Bridge - Top Left
    .turtle_rock_eye_bridge_top_right, // Turtle Rock - Eye Bridge - Top Right
    .turtle_rock_boss, // Turtle Rock - Boss
    .turtle_rock_prize, // Turtle Rock - Prize
    .palace_of_darkness_shooter_room, // Palace of Darkness - Shooter Room
    .palace_of_darkness_the_arena_bridge, // Palace of Darkness - The Arena - Bridge
    .palace_of_darkness_stalfos_basement, // Palace of Darkness - Stalfos Basement
    .palace_of_darkness_big_key_chest, // Palace of Darkness - Big Key Chest
    .palace_of_darkness_the_arena_ledge, // Palace of Darkness - The Arena - Ledge
    .palace_of_darkness_map_chest, // Palace of Darkness - Map Chest
    .palace_of_darkness_compass_chest, // Palace of Darkness - Compass Chest
    .palace_of_darkness_dark_basement_left, // Palace of Darkness - Dark Basement - Left
    .palace_of_darkness_dark_basement_right, // Palace of Darkness - Dark Basement - Right
    .palace_of_darkness_dark_maze_top, // Palace of Darkness - Dark Maze - Top
    .palace_of_darkness_dark_maze_bottom, // Palace of Darkness - Dark Maze - Bottom
    .palace_of_darkness_big_chest, // Palace of Darkness - Big Chest
    .palace_of_darkness_harmless_hellway, // Palace of Darkness - Harmless Hellway
    .palace_of_darkness_boss, // Palace of Darkness - Boss
    .palace_of_darkness_prize, // Palace of Darkness - Prize
    .ganons_tower_bobs_torch, // Ganons Tower - Bob's Torch
    .ganons_tower_hope_room_left, // Ganons Tower - Hope Room - Left
    .ganons_tower_hope_room_right, // Ganons Tower - Hope Room - Right
    .ganons_tower_tile_room, // Ganons Tower - Tile Room
    .ganons_tower_compass_room_top_left, // Ganons Tower - Compass Room - Top Left
    .ganons_tower_compass_room_top_right, // Ganons Tower - Compass Room - Top Right
    .ganons_tower_compass_room_bottom_left, // Ganons Tower - Compass Room - Bottom Left
    .ganons_tower_compass_room_bottom_right, // Ganons Tower - Compass Room - Bottom Right
    .ganons_tower_dms_room_top_left, // Ganons Tower - DMs Room - Top Left
    .ganons_tower_dms_room_top_right, // Ganons Tower - DMs Room - Top Right
    .ganons_tower_dms_room_bottom_left, // Ganons Tower - DMs Room - Bottom Left
    .ganons_tower_dms_room_bottom_right, // Ganons Tower - DMs Room - Bottom Right
    .ganons_tower_map_chest, // Ganons Tower - Map Chest
    .ganons_tower_firesnake_room, // Ganons Tower - Firesnake Room
    .ganons_tower_randomizer_room_top_left, // Ganons Tower - Randomizer Room - Top Left
    .ganons_tower_randomizer_room_top_right, // Ganons Tower - Randomizer Room - Top Right
    .ganons_tower_randomizer_room_bottom_left, // Ganons Tower - Randomizer Room - Bottom Left
    .ganons_tower_randomizer_room_bottom_right, // Ganons Tower - Randomizer Room - Bottom Right
    .ganons_tower_bobs_chest, // Ganons Tower - Bob's Chest
    .ganons_tower_big_chest, // Ganons Tower - Big Chest
    .ganons_tower_big_key_room_left, // Ganons Tower - Big Key Room - Left
    .ganons_tower_big_key_room_right, // Ganons Tower - Big Key Room - Right
    .ganons_tower_big_key_chest, // Ganons Tower - Big Key Chest
    .ganons_tower_mini_helmasaur_room_left, // Ganons Tower - Mini Helmasaur Room - Left
    .ganons_tower_mini_helmasaur_room_right, // Ganons Tower - Mini Helmasaur Room - Right
    .ganons_tower_pre_moldorm_chest, // Ganons Tower - Pre-Moldorm Chest
    .ganons_tower_moldorm_chest, // Ganons Tower - Validation Chest
    .agahnim_2, // Agahnim 2
    .ganon, // Ganon
};

pub const Kind = enum(u2) { lw, dw, cave, dungeon };

pub const Dungeon = enum(u8) {
    @"Hyrule Castle",
    @"Eastern Palace",
    @"Desert Palace",
    @"Tower of Hera",
    @"Palace of Darkness",
    @"Thieves Town",
    @"Skull Woods",
    @"Swamp Palace",
    @"Ice Palace",
    @"Misery Mire",
    @"Turtle Rock",
    @"Agahnims Tower",
    @"Ganons Tower",
};

pub const RegionDef = struct {
    kind: Kind,
    locs: []const ErLoc = &.{},
    exits: []const Ent = &.{},
    dungeon: ?Dungeon = null,
};

/// The open world's regions (Regions.py), by Region; null where it has none.
pub const kOpenRegions = blk: {
    var t: [std.enums.values(Region).len]?RegionDef = @splat(null);
    t[@intFromEnum(Region.@"Light World")] = .{ .kind = .lw, .locs = &.{ .@"Mushroom", .@"Bottle Merchant", .@"Flute Spot", .@"Sunken Treasure", .@"Purple Chest" }, .exits = &.{ .@"Blinds Hideout", .@"Hyrule Castle Secret Entrance Drop", .@"Zoras River", .@"Kings Grave Outer Rocks", .@"Dam", .@"Links House", .@"Tavern North", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Kakariko Well Drop", .@"Kakariko Well Cave", .@"Blacksmiths Hut", .@"Bat Cave Drop Ledge", .@"Bat Cave Cave", .@"Sick Kids House", .@"Hobo Bridge", .@"Lost Woods Hideout Drop", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Tree", .@"Lumberjack Tree Cave", .@"Mini Moldorm Cave", .@"Ice Rod Cave", .@"Lake Hylia Central Island Pier", .@"Bonk Rock Cave", .@"Library", .@"Potion Shop", .@"Two Brothers House (East)", .@"Desert Palace Stairs", .@"Eastern Palace", .@"Master Sword Meadow", .@"Sanctuary", .@"Sanctuary Grave", .@"Death Mountain Entrance Rock", .@"Flute Spot 1", .@"Dark Desert Teleporter", .@"East Hyrule Teleporter", .@"South Hyrule Teleporter", .@"Kakariko Teleporter", .@"Elder House (East)", .@"Elder House (West)", .@"North Fairy Cave", .@"North Fairy Cave Drop", .@"Lost Woods Gamble", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Tavern (Front)", .@"Bush Covered House", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"Cave Shop (Lake Hylia)", .@"Waterfall of Wishing", .@"Hyrule Castle Main Gate", .@"Bonk Fairy (Light)", .@"50 Rupee Cave", .@"Fortune Teller (Light)", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Top of Pyramid" } };
    t[@intFromEnum(Region.@"Death Mountain Entrance")] = .{ .kind = .lw, .exits = &.{ .@"Old Man Cave (West)", .@"Death Mountain Entrance Drop" } };
    t[@intFromEnum(Region.@"Lake Hylia Central Island")] = .{ .kind = .lw, .exits = &.{ .@"Capacity Upgrade", .@"Lake Hylia Central Island Teleporter" } };
    t[@intFromEnum(Region.@"Blinds Hideout")] = .{ .kind = .cave, .locs = &.{ .@"Blind's Hideout - Top", .@"Blind's Hideout - Left", .@"Blind's Hideout - Right", .@"Blind's Hideout - Far Left", .@"Blind's Hideout - Far Right" } };
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance")] = .{ .kind = .cave, .locs = &.{ .@"Link's Uncle", .@"Secret Passage" }, .exits = &.{ .@"Hyrule Castle Secret Entrance Exit" } };
    t[@intFromEnum(Region.@"Zoras River")] = .{ .kind = .lw, .locs = &.{ .@"King Zora", .@"Zora's Ledge" } };
    t[@intFromEnum(Region.@"Waterfall of Wishing")] = .{ .kind = .cave, .locs = &.{ .@"Waterfall Fairy - Left", .@"Waterfall Fairy - Right" } };
    t[@intFromEnum(Region.@"Kings Grave Area")] = .{ .kind = .lw, .exits = &.{ .@"Kings Grave", .@"Kings Grave Inner Rocks" } };
    t[@intFromEnum(Region.@"Kings Grave")] = .{ .kind = .cave, .locs = &.{ .@"King's Tomb" } };
    t[@intFromEnum(Region.@"North Fairy Cave")] = .{ .kind = .cave, .exits = &.{ .@"North Fairy Cave Exit" } };
    t[@intFromEnum(Region.@"Dam")] = .{ .kind = .cave, .locs = &.{ .@"Floodgate", .@"Floodgate Chest" } };
    t[@intFromEnum(Region.@"Links House")] = .{ .kind = .cave, .locs = &.{ .@"Link's House" }, .exits = &.{ .@"Links House Exit" } };
    t[@intFromEnum(Region.@"Chris Houlihan Room")] = .{ .kind = .cave, .exits = &.{ .@"Chris Houlihan Room Exit" } };
    t[@intFromEnum(Region.@"Tavern")] = .{ .kind = .cave, .locs = &.{ .@"Kakariko Tavern" } };
    t[@intFromEnum(Region.@"Elder House")] = .{ .kind = .cave, .exits = &.{ .@"Elder House Exit (East)", .@"Elder House Exit (West)" } };
    t[@intFromEnum(Region.@"Snitch Lady (East)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Snitch Lady (West)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bush Covered House")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Tavern (Front)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Light World Bomb Hut")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Kakariko Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Fortune Teller (Light)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lake Hylia Fortune Teller")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lumberjack House")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Fairy (Light)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Fairy (Dark)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lake Hylia Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Swamp Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Desert Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Desert Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Death Mountain Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Chicken House")] = .{ .kind = .cave, .locs = &.{ .@"Chicken House" } };
    t[@intFromEnum(Region.@"Aginahs Cave")] = .{ .kind = .cave, .locs = &.{ .@"Aginah's Cave" } };
    t[@intFromEnum(Region.@"Sahasrahlas Hut")] = .{ .kind = .cave, .locs = &.{ .@"Sahasrahla's Hut - Left", .@"Sahasrahla's Hut - Middle", .@"Sahasrahla's Hut - Right", .@"Sahasrahla" } };
    t[@intFromEnum(Region.@"Kakariko Well (top)")] = .{ .kind = .cave, .locs = &.{ .@"Kakariko Well - Top", .@"Kakariko Well - Left", .@"Kakariko Well - Middle", .@"Kakariko Well - Right", .@"Kakariko Well - Bottom" }, .exits = &.{ .@"Kakariko Well (top to bottom)" } };
    t[@intFromEnum(Region.@"Kakariko Well (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Kakariko Well Exit" } };
    t[@intFromEnum(Region.@"Blacksmiths Hut")] = .{ .kind = .cave, .locs = &.{ .@"Blacksmith", .@"Missing Smith" } };
    t[@intFromEnum(Region.@"Bat Cave Drop Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Bat Cave Drop" } };
    t[@intFromEnum(Region.@"Bat Cave (right)")] = .{ .kind = .cave, .locs = &.{ .@"Magic Bat" }, .exits = &.{ .@"Bat Cave Door" } };
    t[@intFromEnum(Region.@"Bat Cave (left)")] = .{ .kind = .cave, .exits = &.{ .@"Bat Cave Exit" } };
    t[@intFromEnum(Region.@"Sick Kids House")] = .{ .kind = .cave, .locs = &.{ .@"Sick Kid" } };
    t[@intFromEnum(Region.@"Hobo Bridge")] = .{ .kind = .lw, .locs = &.{ .@"Hobo" } };
    t[@intFromEnum(Region.@"Lost Woods Hideout (top)")] = .{ .kind = .cave, .locs = &.{ .@"Lost Woods Hideout" }, .exits = &.{ .@"Lost Woods Hideout (top to bottom)" } };
    t[@intFromEnum(Region.@"Lost Woods Hideout (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Lost Woods Hideout Exit" } };
    t[@intFromEnum(Region.@"Lumberjack Tree (top)")] = .{ .kind = .cave, .locs = &.{ .@"Lumberjack Tree" }, .exits = &.{ .@"Lumberjack Tree (top to bottom)" } };
    t[@intFromEnum(Region.@"Lumberjack Tree (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Lumberjack Tree Exit" } };
    t[@intFromEnum(Region.@"Cave 45 Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Cave 45" } };
    t[@intFromEnum(Region.@"Cave 45")] = .{ .kind = .cave, .locs = &.{ .@"Cave 45" } };
    t[@intFromEnum(Region.@"Graveyard Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Graveyard Cave" } };
    t[@intFromEnum(Region.@"Graveyard Cave")] = .{ .kind = .cave, .locs = &.{ .@"Graveyard Cave" } };
    t[@intFromEnum(Region.@"Checkerboard Cave")] = .{ .kind = .cave, .locs = &.{ .@"Checkerboard Cave" } };
    t[@intFromEnum(Region.@"Long Fairy Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Mini Moldorm Cave")] = .{ .kind = .cave, .locs = &.{ .@"Mini Moldorm Cave - Far Left", .@"Mini Moldorm Cave - Left", .@"Mini Moldorm Cave - Right", .@"Mini Moldorm Cave - Far Right", .@"Mini Moldorm Cave - Generous Guy" } };
    t[@intFromEnum(Region.@"Ice Rod Cave")] = .{ .kind = .cave, .locs = &.{ .@"Ice Rod Cave" } };
    t[@intFromEnum(Region.@"Good Bee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"20 Rupee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Cave Shop (Lake Hylia)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Cave Shop (Dark Death Mountain)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Rock Cave")] = .{ .kind = .cave, .locs = &.{ .@"Bonk Rock Cave" } };
    t[@intFromEnum(Region.@"Library")] = .{ .kind = .cave, .locs = &.{ .@"Library" } };
    t[@intFromEnum(Region.@"Kakariko Gamble Game")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Potion Shop")] = .{ .kind = .cave, .locs = &.{ .@"Potion Shop" } };
    t[@intFromEnum(Region.@"Lake Hylia Island")] = .{ .kind = .lw, .locs = &.{ .@"Lake Hylia Island" } };
    t[@intFromEnum(Region.@"Capacity Upgrade")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Two Brothers House")] = .{ .kind = .cave, .exits = &.{ .@"Two Brothers House Exit (East)", .@"Two Brothers House Exit (West)" } };
    t[@intFromEnum(Region.@"Maze Race Ledge")] = .{ .kind = .lw, .locs = &.{ .@"Maze Race" }, .exits = &.{ .@"Two Brothers House (West)" } };
    t[@intFromEnum(Region.@"50 Rupee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Desert Ledge")] = .{ .kind = .lw, .locs = &.{ .@"Desert Ledge" }, .exits = &.{ .@"Desert Palace Entrance (North) Rocks", .@"Desert Palace Entrance (West)" } };
    t[@intFromEnum(Region.@"Desert Ledge (Northeast)")] = .{ .kind = .lw, .exits = &.{ .@"Checkerboard Cave" } };
    t[@intFromEnum(Region.@"Desert Palace Stairs")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Entrance (South)" } };
    t[@intFromEnum(Region.@"Desert Palace Lone Stairs")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Stairs Drop", .@"Desert Palace Entrance (East)" } };
    t[@intFromEnum(Region.@"Desert Palace Entrance (North) Spot")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Entrance (North)", .@"Desert Ledge Return Rocks" } };
    t[@intFromEnum(Region.@"Desert Palace Main (Outer)")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Big Chest", .@"Desert Palace - Torch", .@"Desert Palace - Map Chest" }, .exits = &.{ .@"Desert Palace Pots (Outer)", .@"Desert Palace Exit (West)", .@"Desert Palace Exit (East)", .@"Desert Palace East Wing" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace Main (Inner)")] = .{ .kind = .dungeon, .exits = &.{ .@"Desert Palace Exit (South)", .@"Desert Palace Pots (Inner)" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace East")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Compass Chest", .@"Desert Palace - Big Key Chest" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace North")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Boss", .@"Desert Palace - Prize" }, .exits = &.{ .@"Desert Palace Exit (North)" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Eastern Palace")] = .{ .kind = .dungeon, .locs = &.{ .@"Eastern Palace - Compass Chest", .@"Eastern Palace - Big Chest", .@"Eastern Palace - Cannonball Chest", .@"Eastern Palace - Big Key Chest", .@"Eastern Palace - Map Chest", .@"Eastern Palace - Boss", .@"Eastern Palace - Prize" }, .exits = &.{ .@"Eastern Palace Exit" }, .dungeon = .@"Eastern Palace" };
    t[@intFromEnum(Region.@"Master Sword Meadow")] = .{ .kind = .lw, .locs = &.{ .@"Master Sword Pedestal" } };
    t[@intFromEnum(Region.@"Lost Woods Gamble")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Hyrule Castle Courtyard")] = .{ .kind = .lw, .exits = &.{ .@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Entrance (South)" } };
    t[@intFromEnum(Region.@"Hyrule Castle Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Hyrule Castle Entrance (East)", .@"Hyrule Castle Entrance (West)", .@"Agahnims Tower", .@"Hyrule Castle Ledge Courtyard Drop" } };
    t[@intFromEnum(Region.@"Hyrule Castle")] = .{ .kind = .dungeon, .locs = &.{ .@"Hyrule Castle - Boomerang Chest", .@"Hyrule Castle - Map Chest", .@"Hyrule Castle - Zelda's Chest" }, .exits = &.{ .@"Hyrule Castle Exit (East)", .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (South)", .@"Throne Room" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewer Drop")] = .{ .kind = .dungeon, .exits = &.{ .@"Sewer Drop" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewers (Dark)")] = .{ .kind = .dungeon, .locs = &.{ .@"Sewers - Dark Cross" }, .exits = &.{ .@"Sewers Door" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewers")] = .{ .kind = .dungeon, .locs = &.{ .@"Sewers - Secret Room - Left", .@"Sewers - Secret Room - Middle", .@"Sewers - Secret Room - Right" }, .exits = &.{ .@"Sanctuary Push Door", .@"Sewers Back Door" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sanctuary")] = .{ .kind = .dungeon, .locs = &.{ .@"Sanctuary" }, .exits = &.{ .@"Sanctuary Exit" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Agahnims Tower")] = .{ .kind = .dungeon, .locs = &.{ .@"Castle Tower - Room 03", .@"Castle Tower - Dark Maze" }, .exits = &.{ .@"Agahnim 1", .@"Agahnims Tower Exit" }, .dungeon = .@"Agahnims Tower" };
    t[@intFromEnum(Region.@"Agahnim 1")] = .{ .kind = .dungeon, .locs = &.{ .@"Agahnim 1" }, .dungeon = .@"Agahnims Tower" };
    t[@intFromEnum(Region.@"Old Man Cave")] = .{ .kind = .cave, .locs = &.{ .@"Old Man" }, .exits = &.{ .@"Old Man Cave Exit (East)", .@"Old Man Cave Exit (West)" } };
    t[@intFromEnum(Region.@"Old Man House")] = .{ .kind = .cave, .exits = &.{ .@"Old Man House Exit (Bottom)", .@"Old Man House Front to Back" } };
    t[@intFromEnum(Region.@"Old Man House Back")] = .{ .kind = .cave, .exits = &.{ .@"Old Man House Exit (Top)", .@"Old Man House Back to Front" } };
    t[@intFromEnum(Region.@"Death Mountain")] = .{ .kind = .lw, .exits = &.{ .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Bottom)", .@"Broken Bridge (West)", .@"Death Mountain Teleporter" } };
    t[@intFromEnum(Region.@"Death Mountain Return Cave")] = .{ .kind = .cave, .exits = &.{ .@"Death Mountain Return Cave Exit (West)", .@"Death Mountain Return Cave Exit (East)" } };
    t[@intFromEnum(Region.@"Death Mountain Return Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Death Mountain Return Ledge Drop", .@"Death Mountain Return Cave (West)" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Top)")] = .{ .kind = .cave, .locs = &.{ .@"Spectacle Rock Cave" }, .exits = &.{ .@"Spectacle Rock Cave Drop", .@"Spectacle Rock Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Spectacle Rock Cave Exit" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Peak)")] = .{ .kind = .cave, .exits = &.{ .@"Spectacle Rock Cave Peak Drop", .@"Spectacle Rock Cave Exit (Peak)" } };
    t[@intFromEnum(Region.@"East Death Mountain (Bottom)")] = .{ .kind = .lw, .exits = &.{ .@"Broken Bridge (East)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"East Death Mountain Teleporter", .@"Hookshot Fairy", .@"Fairy Ascension Rocks", .@"Spiral Cave (Bottom)" } };
    t[@intFromEnum(Region.@"Hookshot Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Paradox Cave Front")] = .{ .kind = .cave, .exits = &.{ .@"Paradox Cave Push Block Reverse", .@"Paradox Cave Exit (Bottom)", .@"Light World Death Mountain Shop" } };
    t[@intFromEnum(Region.@"Paradox Cave Chest Area")] = .{ .kind = .cave, .locs = &.{ .@"Paradox Cave Lower - Far Left", .@"Paradox Cave Lower - Left", .@"Paradox Cave Lower - Right", .@"Paradox Cave Lower - Far Right", .@"Paradox Cave Lower - Middle", .@"Paradox Cave Upper - Left", .@"Paradox Cave Upper - Right" }, .exits = &.{ .@"Paradox Cave Push Block", .@"Paradox Cave Bomb Jump" } };
    t[@intFromEnum(Region.@"Paradox Cave")] = .{ .kind = .cave, .exits = &.{ .@"Paradox Cave Exit (Middle)", .@"Paradox Cave Exit (Top)", .@"Paradox Cave Drop" } };
    t[@intFromEnum(Region.@"Light World Death Mountain Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"East Death Mountain (Top)")] = .{ .kind = .lw, .exits = &.{ .@"Paradox Cave (Top)", .@"Death Mountain (Top)", .@"Spiral Cave Ledge Access", .@"East Death Mountain Drop", .@"Turtle Rock Teleporter", .@"Fairy Ascension Ledge" } };
    t[@intFromEnum(Region.@"Spiral Cave Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Spiral Cave", .@"Spiral Cave Ledge Drop" } };
    t[@intFromEnum(Region.@"Spiral Cave (Top)")] = .{ .kind = .cave, .locs = &.{ .@"Spiral Cave" }, .exits = &.{ .@"Spiral Cave (top to bottom)", .@"Spiral Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Spiral Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Spiral Cave Exit" } };
    t[@intFromEnum(Region.@"Fairy Ascension Plateau")] = .{ .kind = .lw, .exits = &.{ .@"Fairy Ascension Drop", .@"Fairy Ascension Cave (Bottom)" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Climb", .@"Fairy Ascension Cave Exit (Bottom)" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Drop)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Pots" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Top)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Exit (Top)", .@"Fairy Ascension Cave Drop" } };
    t[@intFromEnum(Region.@"Fairy Ascension Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Fairy Ascension Ledge Drop", .@"Fairy Ascension Cave (Top)" } };
    t[@intFromEnum(Region.@"Death Mountain (Top)")] = .{ .kind = .lw, .locs = &.{ .@"Ether Tablet" }, .exits = &.{ .@"East Death Mountain (Top)", .@"Tower of Hera", .@"Death Mountain Drop" } };
    t[@intFromEnum(Region.@"Spectacle Rock")] = .{ .kind = .lw, .locs = &.{ .@"Spectacle Rock" }, .exits = &.{ .@"Spectacle Rock Drop" } };
    t[@intFromEnum(Region.@"Tower of Hera (Bottom)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Basement Cage", .@"Tower of Hera - Map Chest" }, .exits = &.{ .@"Tower of Hera Small Key Door", .@"Tower of Hera Big Key Door", .@"Tower of Hera Exit" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"Tower of Hera (Basement)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Big Key Chest" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"Tower of Hera (Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Compass Chest", .@"Tower of Hera - Big Chest", .@"Tower of Hera - Boss", .@"Tower of Hera - Prize" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"East Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Pyramid" }, .exits = &.{ .@"Pyramid Fairy", .@"South Dark World Bridge", .@"Palace of Darkness", .@"Dark Lake Hylia Drop (East)", .@"Dark Lake Hylia Teleporter", .@"Hyrule Castle Ledge Mirror Spot", .@"Dark Lake Hylia Fairy", .@"Palace of Darkness Hint", .@"East Dark World Hint", .@"Pyramid Hole", .@"Northeast Dark World Broken Bridge Pass" } };
    t[@intFromEnum(Region.@"Northeast Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Catfish" }, .exits = &.{ .@"West Dark World Gap", .@"Dark World Potion Shop", .@"East Dark World Broken Bridge Pass" } };
    t[@intFromEnum(Region.@"Palace of Darkness Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"East Dark World Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"South Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Stumpy", .@"Digging Game", .@"Bombos Tablet" }, .exits = &.{ .@"Dark Lake Hylia Drop (South)", .@"Hype Cave", .@"Swamp Palace", .@"Village of Outcasts Heavy Rock", .@"Maze Race Mirror Spot", .@"Cave 45 Mirror Spot", .@"East Dark World Bridge", .@"Big Bomb Shop", .@"Archery Game", .@"Bonk Fairy (Dark)", .@"Dark Lake Hylia Shop" } };
    t[@intFromEnum(Region.@"Big Bomb Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Archery Game")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia")] = .{ .kind = .dw, .exits = &.{ .@"Lake Hylia Island Mirror Spot", .@"East Dark World Pier", .@"Dark Lake Hylia Ledge" } };
    t[@intFromEnum(Region.@"Dark Lake Hylia Central Island")] = .{ .kind = .dw, .exits = &.{ .@"Ice Palace", .@"Lake Hylia Central Island Mirror Spot" } };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Dark Lake Hylia Ledge Drop", .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Hint", .@"Dark Lake Hylia Ledge Spike Cave" } };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Spike Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Hype Cave")] = .{ .kind = .cave, .locs = &.{ .@"Hype Cave - Top", .@"Hype Cave - Middle Right", .@"Hype Cave - Middle Left", .@"Hype Cave - Bottom", .@"Hype Cave - Generous Guy" } };
    t[@intFromEnum(Region.@"West Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Frog" }, .exits = &.{ .@"Village of Outcasts Drop", .@"East Dark World River Pier", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Thieves Town", .@"Graveyard Ledge Mirror Spot", .@"Kings Grave Mirror Spot", .@"Bumper Cave Entrance Rock", .@"Skull Woods Forest", .@"Village of Outcasts Pegs", .@"Village of Outcasts Eastern Rocks", .@"Red Shield Shop", .@"Dark Sanctuary Hint", .@"Fortune Teller (Dark)", .@"Dark World Lumberjack Shop" } };
    t[@intFromEnum(Region.@"Dark Grassy Lawn")] = .{ .kind = .dw, .exits = &.{ .@"Grassy Lawn Pegs", .@"Dark World Shop" } };
    t[@intFromEnum(Region.@"Hammer Peg Area")] = .{ .kind = .dw, .locs = &.{ .@"Dark Blacksmith Ruins" }, .exits = &.{ .@"Bat Cave Drop Ledge Mirror Spot", .@"Dark World Hammer Peg Cave", .@"Peg Area Rocks" } };
    t[@intFromEnum(Region.@"Bumper Cave Entrance")] = .{ .kind = .dw, .exits = &.{ .@"Bumper Cave (Bottom)", .@"Bumper Cave Entrance Mirror Spot", .@"Bumper Cave Entrance Drop" } };
    t[@intFromEnum(Region.@"Fortune Teller (Dark)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Village of Outcasts Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Lumberjack Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Potion Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Hammer Peg Cave")] = .{ .kind = .cave, .locs = &.{ .@"Peg Cave" } };
    t[@intFromEnum(Region.@"Pyramid Fairy")] = .{ .kind = .cave, .locs = &.{ .@"Pyramid Fairy - Left", .@"Pyramid Fairy - Right" } };
    t[@intFromEnum(Region.@"Brewery")] = .{ .kind = .cave, .locs = &.{ .@"Brewery" } };
    t[@intFromEnum(Region.@"C-Shaped House")] = .{ .kind = .cave, .locs = &.{ .@"C-Shaped House" } };
    t[@intFromEnum(Region.@"Chest Game")] = .{ .kind = .cave, .locs = &.{ .@"Chest Game" } };
    t[@intFromEnum(Region.@"Red Shield Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Sanctuary Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bumper Cave")] = .{ .kind = .cave, .exits = &.{ .@"Bumper Cave Exit (Bottom)", .@"Bumper Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Bumper Cave Ledge")] = .{ .kind = .dw, .locs = &.{ .@"Bumper Cave Ledge" }, .exits = &.{ .@"Bumper Cave Ledge Drop", .@"Bumper Cave (Top)", .@"Bumper Cave Ledge Mirror Spot" } };
    t[@intFromEnum(Region.@"Skull Woods Forest")] = .{ .kind = .dw, .exits = &.{ .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section Hole (North)", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)" } };
    t[@intFromEnum(Region.@"Skull Woods Forest (West)")] = .{ .kind = .dw, .exits = &.{ .@"Skull Woods Second Section Hole", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section" } };
    t[@intFromEnum(Region.@"Dark Desert")] = .{ .kind = .dw, .exits = &.{ .@"Misery Mire", .@"Mire Shed", .@"Desert Ledge (Northeast) Mirror Spot", .@"Desert Ledge Mirror Spot", .@"Desert Palace Stairs Mirror Spot", .@"Desert Palace Entrance (North) Mirror Spot", .@"Dark Desert Hint", .@"Dark Desert Fairy" } };
    t[@intFromEnum(Region.@"Mire Shed")] = .{ .kind = .cave, .locs = &.{ .@"Mire Shed - Left", .@"Mire Shed - Right" } };
    t[@intFromEnum(Region.@"Dark Desert Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Death Mountain (West Bottom)")] = .{ .kind = .dw, .exits = &.{ .@"Spike Cave", .@"Spectacle Rock Mirror Spot", .@"Dark Death Mountain Fairy" } };
    t[@intFromEnum(Region.@"Dark Death Mountain (Top)")] = .{ .kind = .dw, .exits = &.{ .@"Dark Death Mountain Drop (East)", .@"Dark Death Mountain Drop (West)", .@"Ganons Tower", .@"Superbunny Cave (Top)", .@"Hookshot Cave", .@"East Death Mountain (Top) Mirror Spot", .@"Turtle Rock" } };
    t[@intFromEnum(Region.@"Dark Death Mountain Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Dark Death Mountain Ledge (East)", .@"Dark Death Mountain Ledge (West)", .@"Mimic Cave Mirror Spot", .@"Spiral Cave Mirror Spot" } };
    t[@intFromEnum(Region.@"Dark Death Mountain Isolated Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Isolated Ledge Mirror Spot", .@"Turtle Rock Isolated Ledge Entrance" } };
    t[@intFromEnum(Region.@"Dark Death Mountain (East Bottom)")] = .{ .kind = .dw, .exits = &.{ .@"Superbunny Cave (Bottom)", .@"Cave Shop (Dark Death Mountain)", .@"Fairy Ascension Mirror Spot" } };
    t[@intFromEnum(Region.@"Superbunny Cave")] = .{ .kind = .cave, .locs = &.{ .@"Superbunny Cave - Top", .@"Superbunny Cave - Bottom" }, .exits = &.{ .@"Superbunny Cave Exit (Top)", .@"Superbunny Cave Exit (Bottom)" } };
    t[@intFromEnum(Region.@"Spike Cave")] = .{ .kind = .cave, .locs = &.{ .@"Spike Cave" } };
    t[@intFromEnum(Region.@"Hookshot Cave")] = .{ .kind = .cave, .locs = &.{ .@"Hookshot Cave - Top Right", .@"Hookshot Cave - Top Left", .@"Hookshot Cave - Bottom Right", .@"Hookshot Cave - Bottom Left" }, .exits = &.{ .@"Hookshot Cave Exit (South)", .@"Hookshot Cave Exit (North)" } };
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Dark World)")] = .{ .kind = .dw, .exits = &.{ .@"Floating Island Drop", .@"Hookshot Cave Back Entrance", .@"Floating Island Mirror Spot" } };
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Light World)")] = .{ .kind = .lw, .locs = &.{ .@"Floating Island" } };
    t[@intFromEnum(Region.@"Turtle Rock (Top)")] = .{ .kind = .dw, .exits = &.{ .@"Turtle Rock Drop" } };
    t[@intFromEnum(Region.@"Mimic Cave Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Mimic Cave" } };
    t[@intFromEnum(Region.@"Mimic Cave")] = .{ .kind = .cave, .locs = &.{ .@"Mimic Cave" } };
    t[@intFromEnum(Region.@"Swamp Palace (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Swamp Palace Moat", .@"Swamp Palace Exit" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (First Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Entrance" }, .exits = &.{ .@"Swamp Palace Small Key Door" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (Starting Area)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Map Chest" }, .exits = &.{ .@"Swamp Palace (Center)" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (Center)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Big Chest", .@"Swamp Palace - Compass Chest", .@"Swamp Palace - Big Key Chest", .@"Swamp Palace - West Chest" }, .exits = &.{ .@"Swamp Palace (North)" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (North)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Flooded Room - Left", .@"Swamp Palace - Flooded Room - Right", .@"Swamp Palace - Waterfall Room", .@"Swamp Palace - Boss", .@"Swamp Palace - Prize" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Thieves Town (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Big Key Chest", .@"Thieves' Town - Map Chest", .@"Thieves' Town - Compass Chest", .@"Thieves' Town - Ambush Chest" }, .exits = &.{ .@"Thieves Town Big Key Door", .@"Thieves Town Exit" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Thieves Town (Deep)")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Attic", .@"Thieves' Town - Big Chest", .@"Thieves' Town - Blind's Cell" }, .exits = &.{ .@"Blind Fight" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Blind Fight")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Boss", .@"Thieves' Town - Prize" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Skull Woods First Section")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Map Chest" }, .exits = &.{ .@"Skull Woods First Section Exit", .@"Skull Woods First Section Bomb Jump", .@"Skull Woods First Section South Door", .@"Skull Woods First Section West Door" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Right)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Pinball Room" }, .exits = &.{ .@"Skull Woods First Section (Right) North Door" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Left)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Compass Chest", .@"Skull Woods - Pot Prison" }, .exits = &.{ .@"Skull Woods First Section (Left) Door to Exit", .@"Skull Woods First Section (Left) Door to Right" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Big Chest" }, .exits = &.{ .@"Skull Woods First Section (Top) One-Way Path" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Second Section (Drop)")] = .{ .kind = .dungeon, .exits = &.{ .@"Skull Woods Second Section (Drop)" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Second Section")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Big Key Chest" }, .exits = &.{ .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Second Section Exit (West)" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Final Section (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Bridge Room" }, .exits = &.{ .@"Skull Woods Torch Room", .@"Skull Woods Final Section Exit" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Final Section (Mothula)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Boss", .@"Skull Woods - Prize" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Ice Palace (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ice Palace Entrance Room", .@"Ice Palace Exit" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (Main)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Compass Chest", .@"Ice Palace - Freezor Chest", .@"Ice Palace - Big Chest", .@"Ice Palace - Iced T Room" }, .exits = &.{ .@"Ice Palace (East)", .@"Ice Palace (Kholdstare)" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (East)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Spike Room" }, .exits = &.{ .@"Ice Palace (East Top)" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (East Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Big Key Chest", .@"Ice Palace - Map Chest" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (Kholdstare)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Boss", .@"Ice Palace - Prize" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Misery Mire (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Misery Mire Entrance Gap", .@"Misery Mire Exit" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Main)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Big Chest", .@"Misery Mire - Map Chest", .@"Misery Mire - Main Lobby", .@"Misery Mire - Bridge Chest", .@"Misery Mire - Spike Chest" }, .exits = &.{ .@"Misery Mire (West)", .@"Misery Mire Big Key Door" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (West)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Compass Chest", .@"Misery Mire - Big Key Chest" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Final Area)")] = .{ .kind = .dungeon, .exits = &.{ .@"Misery Mire (Vitreous)" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Vitreous)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Boss", .@"Misery Mire - Prize" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Turtle Rock (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Turtle Rock Entrance Gap", .@"Turtle Rock Exit (Front)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (First Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Compass Chest", .@"Turtle Rock - Roller Room - Left", .@"Turtle Rock - Roller Room - Right" }, .exits = &.{ .@"Turtle Rock Pokey Room", .@"Turtle Rock Entrance Gap Reverse" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Chain Chomp Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Chain Chomps" }, .exits = &.{ .@"Turtle Rock (Chain Chomp Room) (North)", .@"Turtle Rock (Chain Chomp Room) (South)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Second Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Big Key Chest" }, .exits = &.{ .@"Turtle Rock Ledge Exit (West)", .@"Turtle Rock Chain Chomp Staircase", .@"Turtle Rock Big Key Door" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Big Chest)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Big Chest" }, .exits = &.{ .@"Turtle Rock (Big Chest) (North)", .@"Turtle Rock Ledge Exit (East)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Crystaroller Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Crystaroller Room" }, .exits = &.{ .@"Turtle Rock Dark Room Staircase", .@"Turtle Rock Big Key Door Reverse" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Dark Room)")] = .{ .kind = .dungeon, .exits = &.{ .@"Turtle Rock (Dark Room) (North)", .@"Turtle Rock (Dark Room) (South)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Eye Bridge)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Eye Bridge - Bottom Left", .@"Turtle Rock - Eye Bridge - Bottom Right", .@"Turtle Rock - Eye Bridge - Top Left", .@"Turtle Rock - Eye Bridge - Top Right" }, .exits = &.{ .@"Turtle Rock Dark Room (South)", .@"Turtle Rock (Trinexx)", .@"Turtle Rock Isolated Ledge Exit" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Trinexx)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Boss", .@"Turtle Rock - Prize" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Palace of Darkness (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Shooter Room" }, .exits = &.{ .@"Palace of Darkness Bridge Room", .@"Palace of Darkness Bonk Wall", .@"Palace of Darkness Exit" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Center)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - The Arena - Bridge", .@"Palace of Darkness - Stalfos Basement" }, .exits = &.{ .@"Palace of Darkness Big Key Chest Staircase", .@"Palace of Darkness (North)", .@"Palace of Darkness Big Key Door" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Big Key Chest)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Big Key Chest" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Bonk Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - The Arena - Ledge", .@"Palace of Darkness - Map Chest" }, .exits = &.{ .@"Palace of Darkness Hammer Peg Drop" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (North)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Compass Chest", .@"Palace of Darkness - Dark Basement - Left", .@"Palace of Darkness - Dark Basement - Right" }, .exits = &.{ .@"Palace of Darkness Spike Statue Room Door", .@"Palace of Darkness Maze Door" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Maze)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Dark Maze - Top", .@"Palace of Darkness - Dark Maze - Bottom", .@"Palace of Darkness - Big Chest" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Harmless Hellway)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Harmless Hellway" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Final Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Boss", .@"Palace of Darkness - Prize" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Ganons Tower (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Bob's Torch", .@"Ganons Tower - Hope Room - Left", .@"Ganons Tower - Hope Room - Right" }, .exits = &.{ .@"Ganons Tower (Tile Room)", .@"Ganons Tower (Hookshot Room)", .@"Ganons Tower Big Key Door", .@"Ganons Tower Exit" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Tile Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Tile Room" }, .exits = &.{ .@"Ganons Tower (Tile Room) Key Door" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Compass Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Compass Room - Top Left", .@"Ganons Tower - Compass Room - Top Right", .@"Ganons Tower - Compass Room - Bottom Left", .@"Ganons Tower - Compass Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Bottom) (East)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Hookshot Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - DMs Room - Top Left", .@"Ganons Tower - DMs Room - Top Right", .@"Ganons Tower - DMs Room - Bottom Left", .@"Ganons Tower - DMs Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Map Room)", .@"Ganons Tower (Double Switch Room)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Map Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Map Chest" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Firesnake Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Firesnake Room" }, .exits = &.{ .@"Ganons Tower (Firesnake Room)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Teleport Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Randomizer Room - Top Left", .@"Ganons Tower - Randomizer Room - Top Right", .@"Ganons Tower - Randomizer Room - Bottom Left", .@"Ganons Tower - Randomizer Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Bottom) (West)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Bottom)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Bob's Chest", .@"Ganons Tower - Big Chest", .@"Ganons Tower - Big Key Room - Left", .@"Ganons Tower - Big Key Room - Right", .@"Ganons Tower - Big Key Chest" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Top)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ganons Tower Torch Rooms" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Before Moldorm)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Mini Helmasaur Room - Left", .@"Ganons Tower - Mini Helmasaur Room - Right", .@"Ganons Tower - Pre-Moldorm Chest" }, .exits = &.{ .@"Ganons Tower Moldorm Door" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Moldorm)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ganons Tower Moldorm Gap" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Agahnim 2")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Validation Chest", .@"Agahnim 2" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Pyramid")] = .{ .kind = .cave, .locs = &.{ .@"Ganon" }, .exits = &.{ .@"Ganon Drop" } };
    t[@intFromEnum(Region.@"Bottom of Pyramid")] = .{ .kind = .cave, .exits = &.{ .@"Pyramid Exit" } };
    t[@intFromEnum(Region.@"Pyramid Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Pyramid Entrance", .@"Pyramid Drop" } };
    break :blk t;
};

/// The inverted world's (InvertedRegions.py).
pub const kInvertedRegions = blk: {
    var t: [std.enums.values(Region).len]?RegionDef = @splat(null);
    t[@intFromEnum(Region.@"Light World")] = .{ .kind = .lw, .locs = &.{ .@"Mushroom", .@"Bottle Merchant", .@"Flute Spot", .@"Sunken Treasure", .@"Purple Chest", .@"Bombos Tablet" }, .exits = &.{ .@"Blinds Hideout", .@"Hyrule Castle Secret Entrance Drop", .@"Kings Grave Outer Rocks", .@"Dam", .@"Inverted Big Bomb Shop", .@"Tavern North", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Kakariko Well Drop", .@"Kakariko Well Cave", .@"Blacksmiths Hut", .@"Bat Cave Drop Ledge", .@"Bat Cave Cave", .@"Sick Kids House", .@"Hobo Bridge", .@"Lost Woods Hideout Drop", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Tree", .@"Lumberjack Tree Cave", .@"Mini Moldorm Cave", .@"Ice Rod Cave", .@"Lake Hylia Central Island Pier", .@"Lake Hylia Island Pier", .@"Lake Hylia Warp", .@"Bonk Rock Cave", .@"Library", .@"Two Brothers House (East)", .@"Desert Palace Stairs", .@"Eastern Palace", .@"Master Sword Meadow", .@"Sanctuary", .@"Sanctuary Grave", .@"Death Mountain Entrance Rock", .@"Light World River Drop", .@"Elder House (East)", .@"Elder House (West)", .@"North Fairy Cave", .@"North Fairy Cave Drop", .@"Lost Woods Gamble", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Tavern (Front)", .@"Kakariko Shop", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"Cave Shop (Lake Hylia)", .@"Bonk Fairy (Light)", .@"50 Rupee Cave", .@"Fortune Teller (Light)", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"East Dark World Mirror Spot", .@"West Dark World Mirror Spot", .@"South Dark World Mirror Spot", .@"Cave 45", .@"Checkerboard Cave", .@"Mire Mirror Spot", .@"Hammer Peg Area Mirror Spot", .@"Shopping Mall Mirror Spot", .@"Skull Woods Mirror Spot", .@"Inverted Pyramid Entrance", .@"Hyrule Castle Entrance (South)", .@"Secret Passage Outer Bushes", .@"Bush Covered Lawn Outer Bushes", .@"Potion Shop Outer Bushes", .@"Graveyard Cave Outer Bushes", .@"Bomb Hut Outer Bushes" } };
    t[@intFromEnum(Region.@"Bush Covered Lawn")] = .{ .kind = .lw, .exits = &.{ .@"Bush Covered House", .@"Bush Covered Lawn Inner Bushes", .@"Bush Covered Lawn Mirror Spot" } };
    t[@intFromEnum(Region.@"Bomb Hut Area")] = .{ .kind = .lw, .exits = &.{ .@"Light World Bomb Hut", .@"Bomb Hut Inner Bushes", .@"Bomb Hut Mirror Spot" } };
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance Area")] = .{ .kind = .lw, .exits = &.{ .@"Hyrule Castle Secret Entrance Stairs", .@"Secret Passage Inner Bushes" } };
    t[@intFromEnum(Region.@"Death Mountain Entrance")] = .{ .kind = .lw, .exits = &.{ .@"Old Man Cave (West)", .@"Death Mountain Entrance Drop", .@"Bumper Cave Entrance Mirror Spot" } };
    t[@intFromEnum(Region.@"Lake Hylia Central Island")] = .{ .kind = .lw, .exits = &.{ .@"Capacity Upgrade", .@"Lake Hylia Central Island Mirror Spot" } };
    t[@intFromEnum(Region.@"Blinds Hideout")] = .{ .kind = .cave, .locs = &.{ .@"Blind's Hideout - Top", .@"Blind's Hideout - Left", .@"Blind's Hideout - Right", .@"Blind's Hideout - Far Left", .@"Blind's Hideout - Far Right" } };
    t[@intFromEnum(Region.@"Northeast Light World")] = .{ .kind = .lw, .exits = &.{ .@"Zoras River", .@"Waterfall Stoop", .@"Potion Shop Outer Rock", .@"Northeast Dark World Mirror Spot", .@"Northeast Light World Warp" } };
    t[@intFromEnum(Region.@"Waterfall Stoop")] = .{ .kind = .lw, .exits = &.{ .@"Northeast Light World", .@"Waterfall of Wishing" } };
    t[@intFromEnum(Region.@"Potion Shop Area")] = .{ .kind = .lw, .exits = &.{ .@"Potion Shop", .@"Potion Shop Inner Bushes", .@"Potion Shop Inner Rock", .@"Potion Shop Mirror Spot", .@"Potion Shop River Drop" } };
    t[@intFromEnum(Region.@"Graveyard Cave Area")] = .{ .kind = .lw, .exits = &.{ .@"Graveyard Cave", .@"Graveyard Cave Inner Bushes", .@"Graveyard Cave Mirror Spot" } };
    t[@intFromEnum(Region.@"River")] = .{ .kind = .lw, .exits = &.{ .@"Light World Pier", .@"Potion Shop Pier" } };
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance")] = .{ .kind = .cave, .locs = &.{ .@"Link's Uncle", .@"Secret Passage" }, .exits = &.{ .@"Hyrule Castle Secret Entrance Exit" } };
    t[@intFromEnum(Region.@"Zoras River")] = .{ .kind = .lw, .locs = &.{ .@"King Zora", .@"Zora's Ledge" } };
    t[@intFromEnum(Region.@"Waterfall of Wishing")] = .{ .kind = .cave, .locs = &.{ .@"Waterfall Fairy - Left", .@"Waterfall Fairy - Right" } };
    t[@intFromEnum(Region.@"Kings Grave Area")] = .{ .kind = .lw, .exits = &.{ .@"Kings Grave", .@"Kings Grave Inner Rocks" } };
    t[@intFromEnum(Region.@"Kings Grave")] = .{ .kind = .cave, .locs = &.{ .@"King's Tomb" } };
    t[@intFromEnum(Region.@"North Fairy Cave")] = .{ .kind = .cave, .exits = &.{ .@"North Fairy Cave Exit" } };
    t[@intFromEnum(Region.@"Dam")] = .{ .kind = .cave, .locs = &.{ .@"Floodgate", .@"Floodgate Chest" } };
    t[@intFromEnum(Region.@"Inverted Links House")] = .{ .kind = .cave, .locs = &.{ .@"Link's House" }, .exits = &.{ .@"Inverted Links House Exit" } };
    t[@intFromEnum(Region.@"Chris Houlihan Room")] = .{ .kind = .cave, .exits = &.{ .@"Chris Houlihan Room Exit" } };
    t[@intFromEnum(Region.@"Tavern")] = .{ .kind = .cave, .locs = &.{ .@"Kakariko Tavern" } };
    t[@intFromEnum(Region.@"Elder House")] = .{ .kind = .cave, .exits = &.{ .@"Elder House Exit (East)", .@"Elder House Exit (West)" } };
    t[@intFromEnum(Region.@"Snitch Lady (East)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Snitch Lady (West)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bush Covered House")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Tavern (Front)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Light World Bomb Hut")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Kakariko Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Fortune Teller (Light)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lake Hylia Fortune Teller")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lumberjack House")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Fairy (Light)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Fairy (Dark)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Lake Hylia Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Swamp Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Desert Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Desert Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Death Mountain Healer Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Chicken House")] = .{ .kind = .cave, .locs = &.{ .@"Chicken House" } };
    t[@intFromEnum(Region.@"Aginahs Cave")] = .{ .kind = .cave, .locs = &.{ .@"Aginah's Cave" } };
    t[@intFromEnum(Region.@"Sahasrahlas Hut")] = .{ .kind = .cave, .locs = &.{ .@"Sahasrahla's Hut - Left", .@"Sahasrahla's Hut - Middle", .@"Sahasrahla's Hut - Right", .@"Sahasrahla" } };
    t[@intFromEnum(Region.@"Kakariko Well (top)")] = .{ .kind = .cave, .locs = &.{ .@"Kakariko Well - Top", .@"Kakariko Well - Left", .@"Kakariko Well - Middle", .@"Kakariko Well - Right", .@"Kakariko Well - Bottom" }, .exits = &.{ .@"Kakariko Well (top to bottom)" } };
    t[@intFromEnum(Region.@"Kakariko Well (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Kakariko Well Exit" } };
    t[@intFromEnum(Region.@"Blacksmiths Hut")] = .{ .kind = .cave, .locs = &.{ .@"Blacksmith", .@"Missing Smith" } };
    t[@intFromEnum(Region.@"Bat Cave Drop Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Bat Cave Drop" } };
    t[@intFromEnum(Region.@"Bat Cave (right)")] = .{ .kind = .cave, .locs = &.{ .@"Magic Bat" }, .exits = &.{ .@"Bat Cave Door" } };
    t[@intFromEnum(Region.@"Bat Cave (left)")] = .{ .kind = .cave, .exits = &.{ .@"Bat Cave Exit" } };
    t[@intFromEnum(Region.@"Sick Kids House")] = .{ .kind = .cave, .locs = &.{ .@"Sick Kid" } };
    t[@intFromEnum(Region.@"Hobo Bridge")] = .{ .kind = .lw, .locs = &.{ .@"Hobo" } };
    t[@intFromEnum(Region.@"Lost Woods Hideout (top)")] = .{ .kind = .cave, .locs = &.{ .@"Lost Woods Hideout" }, .exits = &.{ .@"Lost Woods Hideout (top to bottom)" } };
    t[@intFromEnum(Region.@"Lost Woods Hideout (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Lost Woods Hideout Exit" } };
    t[@intFromEnum(Region.@"Lumberjack Tree (top)")] = .{ .kind = .cave, .locs = &.{ .@"Lumberjack Tree" }, .exits = &.{ .@"Lumberjack Tree (top to bottom)" } };
    t[@intFromEnum(Region.@"Lumberjack Tree (bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Lumberjack Tree Exit" } };
    t[@intFromEnum(Region.@"Cave 45")] = .{ .kind = .cave, .locs = &.{ .@"Cave 45" } };
    t[@intFromEnum(Region.@"Graveyard Cave")] = .{ .kind = .cave, .locs = &.{ .@"Graveyard Cave" } };
    t[@intFromEnum(Region.@"Checkerboard Cave")] = .{ .kind = .cave, .locs = &.{ .@"Checkerboard Cave" } };
    t[@intFromEnum(Region.@"Long Fairy Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Mini Moldorm Cave")] = .{ .kind = .cave, .locs = &.{ .@"Mini Moldorm Cave - Far Left", .@"Mini Moldorm Cave - Left", .@"Mini Moldorm Cave - Right", .@"Mini Moldorm Cave - Far Right", .@"Mini Moldorm Cave - Generous Guy" } };
    t[@intFromEnum(Region.@"Ice Rod Cave")] = .{ .kind = .cave, .locs = &.{ .@"Ice Rod Cave" } };
    t[@intFromEnum(Region.@"Good Bee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"20 Rupee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Cave Shop (Lake Hylia)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Cave Shop (Dark Death Mountain)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bonk Rock Cave")] = .{ .kind = .cave, .locs = &.{ .@"Bonk Rock Cave" } };
    t[@intFromEnum(Region.@"Library")] = .{ .kind = .cave, .locs = &.{ .@"Library" } };
    t[@intFromEnum(Region.@"Kakariko Gamble Game")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Potion Shop")] = .{ .kind = .cave, .locs = &.{ .@"Potion Shop" } };
    t[@intFromEnum(Region.@"Lake Hylia Island")] = .{ .kind = .lw, .locs = &.{ .@"Lake Hylia Island" } };
    t[@intFromEnum(Region.@"Capacity Upgrade")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Two Brothers House")] = .{ .kind = .cave, .exits = &.{ .@"Two Brothers House Exit (East)", .@"Two Brothers House Exit (West)" } };
    t[@intFromEnum(Region.@"Maze Race Ledge")] = .{ .kind = .lw, .locs = &.{ .@"Maze Race" }, .exits = &.{ .@"Two Brothers House (West)", .@"Maze Race Mirror Spot" } };
    t[@intFromEnum(Region.@"50 Rupee Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Desert Ledge")] = .{ .kind = .lw, .locs = &.{ .@"Desert Ledge" }, .exits = &.{ .@"Desert Palace Entrance (North) Rocks", .@"Desert Palace Entrance (West)", .@"Desert Ledge Drop" } };
    t[@intFromEnum(Region.@"Desert Palace Stairs")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Entrance (South)", .@"Desert Palace Stairs Mirror Spot" } };
    t[@intFromEnum(Region.@"Desert Palace Lone Stairs")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Stairs Drop", .@"Desert Palace Entrance (East)" } };
    t[@intFromEnum(Region.@"Desert Palace Entrance (North) Spot")] = .{ .kind = .lw, .exits = &.{ .@"Desert Palace Entrance (North)", .@"Desert Ledge Return Rocks", .@"Desert Palace North Mirror Spot" } };
    t[@intFromEnum(Region.@"Desert Palace Main (Outer)")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Big Chest", .@"Desert Palace - Torch", .@"Desert Palace - Map Chest" }, .exits = &.{ .@"Desert Palace Pots (Outer)", .@"Desert Palace Exit (West)", .@"Desert Palace Exit (East)", .@"Desert Palace East Wing" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace Main (Inner)")] = .{ .kind = .dungeon, .exits = &.{ .@"Desert Palace Exit (South)", .@"Desert Palace Pots (Inner)" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace East")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Compass Chest", .@"Desert Palace - Big Key Chest" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Desert Palace North")] = .{ .kind = .dungeon, .locs = &.{ .@"Desert Palace - Boss", .@"Desert Palace - Prize" }, .exits = &.{ .@"Desert Palace Exit (North)" }, .dungeon = .@"Desert Palace" };
    t[@intFromEnum(Region.@"Eastern Palace")] = .{ .kind = .dungeon, .locs = &.{ .@"Eastern Palace - Compass Chest", .@"Eastern Palace - Big Chest", .@"Eastern Palace - Cannonball Chest", .@"Eastern Palace - Big Key Chest", .@"Eastern Palace - Map Chest", .@"Eastern Palace - Boss", .@"Eastern Palace - Prize" }, .exits = &.{ .@"Eastern Palace Exit" }, .dungeon = .@"Eastern Palace" };
    t[@intFromEnum(Region.@"Master Sword Meadow")] = .{ .kind = .lw, .locs = &.{ .@"Master Sword Pedestal" } };
    t[@intFromEnum(Region.@"Lost Woods Gamble")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Hyrule Castle Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Hyrule Castle Entrance (East)", .@"Hyrule Castle Entrance (West)", .@"Inverted Ganons Tower", .@"Hyrule Castle Ledge Courtyard Drop", .@"Inverted Pyramid Hole" } };
    t[@intFromEnum(Region.@"Hyrule Castle")] = .{ .kind = .dungeon, .locs = &.{ .@"Hyrule Castle - Boomerang Chest", .@"Hyrule Castle - Map Chest", .@"Hyrule Castle - Zelda's Chest" }, .exits = &.{ .@"Hyrule Castle Exit (East)", .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Exit (South)", .@"Throne Room" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewer Drop")] = .{ .kind = .dungeon, .exits = &.{ .@"Sewer Drop" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewers (Dark)")] = .{ .kind = .dungeon, .locs = &.{ .@"Sewers - Dark Cross" }, .exits = &.{ .@"Sewers Door" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sewers")] = .{ .kind = .dungeon, .locs = &.{ .@"Sewers - Secret Room - Left", .@"Sewers - Secret Room - Middle", .@"Sewers - Secret Room - Right" }, .exits = &.{ .@"Sanctuary Push Door", .@"Sewers Back Door" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Sanctuary")] = .{ .kind = .dungeon, .locs = &.{ .@"Sanctuary" }, .exits = &.{ .@"Sanctuary Exit" }, .dungeon = .@"Hyrule Castle" };
    t[@intFromEnum(Region.@"Inverted Agahnims Tower")] = .{ .kind = .dungeon, .locs = &.{ .@"Castle Tower - Room 03", .@"Castle Tower - Dark Maze" }, .exits = &.{ .@"Agahnim 1", .@"Inverted Agahnims Tower Exit" }, .dungeon = .@"Agahnims Tower" };
    t[@intFromEnum(Region.@"Agahnim 1")] = .{ .kind = .dungeon, .locs = &.{ .@"Agahnim 1" }, .dungeon = .@"Agahnims Tower" };
    t[@intFromEnum(Region.@"Old Man Cave")] = .{ .kind = .cave, .locs = &.{ .@"Old Man" }, .exits = &.{ .@"Old Man Cave Exit (East)", .@"Old Man Cave Exit (West)" } };
    t[@intFromEnum(Region.@"Old Man House")] = .{ .kind = .cave, .exits = &.{ .@"Old Man House Exit (Bottom)", .@"Old Man House Front to Back" } };
    t[@intFromEnum(Region.@"Old Man House Back")] = .{ .kind = .cave, .exits = &.{ .@"Old Man House Exit (Top)", .@"Old Man House Back to Front" } };
    t[@intFromEnum(Region.@"Death Mountain")] = .{ .kind = .lw, .exits = &.{ .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Bottom)", .@"Broken Bridge (West)", .@"Death Mountain Mirror Spot" } };
    t[@intFromEnum(Region.@"Death Mountain Return Cave")] = .{ .kind = .cave, .exits = &.{ .@"Death Mountain Return Cave Exit (West)", .@"Death Mountain Return Cave Exit (East)" } };
    t[@intFromEnum(Region.@"Death Mountain Return Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Death Mountain Return Ledge Drop", .@"Death Mountain Return Cave (West)", .@"Bumper Cave Ledge Mirror Spot" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Top)")] = .{ .kind = .cave, .locs = &.{ .@"Spectacle Rock Cave" }, .exits = &.{ .@"Spectacle Rock Cave Drop", .@"Spectacle Rock Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Spectacle Rock Cave Exit" } };
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Peak)")] = .{ .kind = .cave, .exits = &.{ .@"Spectacle Rock Cave Peak Drop", .@"Spectacle Rock Cave Exit (Peak)" } };
    t[@intFromEnum(Region.@"East Death Mountain (Bottom)")] = .{ .kind = .lw, .exits = &.{ .@"Broken Bridge (East)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"East Death Mountain Mirror Spot (Bottom)", .@"Hookshot Fairy", .@"Fairy Ascension Rocks", .@"Spiral Cave (Bottom)" } };
    t[@intFromEnum(Region.@"Hookshot Fairy")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Paradox Cave Front")] = .{ .kind = .cave, .exits = &.{ .@"Paradox Cave Push Block Reverse", .@"Paradox Cave Exit (Bottom)", .@"Light World Death Mountain Shop" } };
    t[@intFromEnum(Region.@"Paradox Cave Chest Area")] = .{ .kind = .cave, .locs = &.{ .@"Paradox Cave Lower - Far Left", .@"Paradox Cave Lower - Left", .@"Paradox Cave Lower - Right", .@"Paradox Cave Lower - Far Right", .@"Paradox Cave Lower - Middle", .@"Paradox Cave Upper - Left", .@"Paradox Cave Upper - Right" }, .exits = &.{ .@"Paradox Cave Push Block", .@"Paradox Cave Bomb Jump" } };
    t[@intFromEnum(Region.@"Paradox Cave")] = .{ .kind = .cave, .exits = &.{ .@"Paradox Cave Exit (Middle)", .@"Paradox Cave Exit (Top)", .@"Paradox Cave Drop" } };
    t[@intFromEnum(Region.@"Light World Death Mountain Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"East Death Mountain (Top)")] = .{ .kind = .lw, .locs = &.{ .@"Floating Island" }, .exits = &.{ .@"Paradox Cave (Top)", .@"Death Mountain (Top)", .@"Spiral Cave Ledge Access", .@"East Death Mountain Drop", .@"East Death Mountain Mirror Spot (Top)", .@"Fairy Ascension Ledge Access", .@"Mimic Cave Ledge Access", .@"Floating Island Mirror Spot" } };
    t[@intFromEnum(Region.@"Spiral Cave Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Spiral Cave", .@"Spiral Cave Ledge Drop", .@"Dark Death Mountain Ledge Mirror Spot (West)" } };
    t[@intFromEnum(Region.@"Mimic Cave Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Mimic Cave", .@"Mimic Cave Ledge Drop", .@"Dark Death Mountain Ledge Mirror Spot (East)" } };
    t[@intFromEnum(Region.@"Spiral Cave (Top)")] = .{ .kind = .cave, .locs = &.{ .@"Spiral Cave" }, .exits = &.{ .@"Spiral Cave (top to bottom)", .@"Spiral Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Spiral Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Spiral Cave Exit" } };
    t[@intFromEnum(Region.@"Fairy Ascension Plateau")] = .{ .kind = .lw, .exits = &.{ .@"Fairy Ascension Drop", .@"Fairy Ascension Cave (Bottom)" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Bottom)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Climb", .@"Fairy Ascension Cave Exit (Bottom)" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Drop)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Pots" } };
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Top)")] = .{ .kind = .cave, .exits = &.{ .@"Fairy Ascension Cave Exit (Top)", .@"Fairy Ascension Cave Drop" } };
    t[@intFromEnum(Region.@"Fairy Ascension Ledge")] = .{ .kind = .lw, .exits = &.{ .@"Fairy Ascension Ledge Drop", .@"Fairy Ascension Cave (Top)", .@"Laser Bridge Mirror Spot" } };
    t[@intFromEnum(Region.@"Death Mountain (Top)")] = .{ .kind = .lw, .locs = &.{ .@"Ether Tablet", .@"Spectacle Rock" }, .exits = &.{ .@"East Death Mountain (Top)", .@"Tower of Hera", .@"Death Mountain Drop", .@"Death Mountain (Top) Mirror Spot" } };
    t[@intFromEnum(Region.@"Bumper Cave Ledge")] = .{ .kind = .dw, .locs = &.{ .@"Bumper Cave Ledge" }, .exits = &.{ .@"Bumper Cave Ledge Drop", .@"Bumper Cave (Top)" } };
    t[@intFromEnum(Region.@"Tower of Hera (Bottom)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Basement Cage", .@"Tower of Hera - Map Chest" }, .exits = &.{ .@"Tower of Hera Small Key Door", .@"Tower of Hera Big Key Door", .@"Tower of Hera Exit" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"Tower of Hera (Basement)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Big Key Chest" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"Tower of Hera (Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Tower of Hera - Compass Chest", .@"Tower of Hera - Big Chest", .@"Tower of Hera - Boss", .@"Tower of Hera - Prize" }, .dungeon = .@"Tower of Hera" };
    t[@intFromEnum(Region.@"East Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Pyramid" }, .exits = &.{ .@"Pyramid Fairy", .@"South Dark World Bridge", .@"Palace of Darkness", .@"Dark Lake Hylia Drop (East)", .@"Dark Lake Hylia Fairy", .@"Palace of Darkness Hint", .@"East Dark World Hint", .@"Northeast Dark World Broken Bridge Pass", .@"East Dark World Teleporter", .@"EDW Flute" } };
    t[@intFromEnum(Region.@"Northeast Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Catfish" }, .exits = &.{ .@"West Dark World Gap", .@"Dark World Potion Shop", .@"East Dark World Broken Bridge Pass", .@"NEDW Flute", .@"Dark Lake Hylia Teleporter" } };
    t[@intFromEnum(Region.@"Palace of Darkness Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"East Dark World Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"South Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Stumpy", .@"Digging Game" }, .exits = &.{ .@"Dark Lake Hylia Drop (South)", .@"Hype Cave", .@"Swamp Palace", .@"Village of Outcasts Heavy Rock", .@"East Dark World Bridge", .@"Inverted Links House", .@"Archery Game", .@"Bonk Fairy (Dark)", .@"Dark Lake Hylia Shop", .@"South Dark World Teleporter", .@"Post Aga Teleporter", .@"SDW Flute" } };
    t[@intFromEnum(Region.@"Inverted Big Bomb Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Archery Game")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia")] = .{ .kind = .dw, .exits = &.{ .@"East Dark World Pier", .@"Dark Lake Hylia Ledge Pier", .@"Ice Palace", .@"Dark Lake Hylia Central Island Teleporter" } };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Dark Lake Hylia Ledge Drop", .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Hint", .@"Dark Lake Hylia Ledge Spike Cave", .@"DLHL Flute" } };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Spike Cave")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Hype Cave")] = .{ .kind = .cave, .locs = &.{ .@"Hype Cave - Top", .@"Hype Cave - Middle Right", .@"Hype Cave - Middle Left", .@"Hype Cave - Bottom", .@"Hype Cave - Generous Guy" } };
    t[@intFromEnum(Region.@"West Dark World")] = .{ .kind = .dw, .locs = &.{ .@"Frog" }, .exits = &.{ .@"Village of Outcasts Drop", .@"East Dark World River Pier", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Thieves Town", .@"Bumper Cave Entrance Rock", .@"Skull Woods Forest", .@"Village of Outcasts Pegs", .@"Village of Outcasts Eastern Rocks", .@"Red Shield Shop", .@"Inverted Dark Sanctuary", .@"Fortune Teller (Dark)", .@"Dark World Lumberjack Shop", .@"West Dark World Teleporter", .@"WDW Flute" } };
    t[@intFromEnum(Region.@"Dark Grassy Lawn")] = .{ .kind = .dw, .exits = &.{ .@"Grassy Lawn Pegs", .@"Dark World Shop", .@"Dark Grassy Lawn Flute" } };
    t[@intFromEnum(Region.@"Hammer Peg Area")] = .{ .kind = .dw, .locs = &.{ .@"Dark Blacksmith Ruins" }, .exits = &.{ .@"Dark World Hammer Peg Cave", .@"Peg Area Rocks", .@"Hammer Peg Area Flute" } };
    t[@intFromEnum(Region.@"Bumper Cave Entrance")] = .{ .kind = .dw, .exits = &.{ .@"Bumper Cave (Bottom)", .@"Bumper Cave Entrance Drop" } };
    t[@intFromEnum(Region.@"Fortune Teller (Dark)")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Village of Outcasts Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Lake Hylia Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Lumberjack Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Potion Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark World Hammer Peg Cave")] = .{ .kind = .cave, .locs = &.{ .@"Peg Cave" } };
    t[@intFromEnum(Region.@"Pyramid Fairy")] = .{ .kind = .cave, .locs = &.{ .@"Pyramid Fairy - Left", .@"Pyramid Fairy - Right" } };
    t[@intFromEnum(Region.@"Brewery")] = .{ .kind = .cave, .locs = &.{ .@"Brewery" } };
    t[@intFromEnum(Region.@"C-Shaped House")] = .{ .kind = .cave, .locs = &.{ .@"C-Shaped House" } };
    t[@intFromEnum(Region.@"Chest Game")] = .{ .kind = .cave, .locs = &.{ .@"Chest Game" } };
    t[@intFromEnum(Region.@"Red Shield Shop")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Inverted Dark Sanctuary")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Bumper Cave")] = .{ .kind = .cave, .exits = &.{ .@"Bumper Cave Exit (Bottom)", .@"Bumper Cave Exit (Top)" } };
    t[@intFromEnum(Region.@"Skull Woods Forest")] = .{ .kind = .dw, .exits = &.{ .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section Hole (North)", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)" } };
    t[@intFromEnum(Region.@"Skull Woods Forest (West)")] = .{ .kind = .dw, .exits = &.{ .@"Skull Woods Second Section Hole", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section" } };
    t[@intFromEnum(Region.@"Dark Desert")] = .{ .kind = .dw, .exits = &.{ .@"Misery Mire", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Fairy", .@"DD Flute" } };
    t[@intFromEnum(Region.@"Dark Desert Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Dark Desert Drop", .@"Dark Desert Teleporter" } };
    t[@intFromEnum(Region.@"Mire Shed")] = .{ .kind = .cave, .locs = &.{ .@"Mire Shed - Left", .@"Mire Shed - Right" } };
    t[@intFromEnum(Region.@"Dark Desert Hint")] = .{ .kind = .cave };
    t[@intFromEnum(Region.@"Dark Death Mountain")] = .{ .kind = .dw, .exits = &.{ .@"Dark Death Mountain Drop (East)", .@"Inverted Agahnims Tower", .@"Superbunny Cave (Top)", .@"Hookshot Cave", .@"Turtle Rock", .@"Spike Cave", .@"Dark Death Mountain Fairy", .@"Dark Death Mountain Teleporter (West)", .@"Turtle Rock Tail Drop", .@"DDM Flute" } };
    t[@intFromEnum(Region.@"Dark Death Mountain Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Dark Death Mountain Ledge (East)", .@"Dark Death Mountain Ledge (West)" } };
    t[@intFromEnum(Region.@"Turtle Rock (Top)")] = .{ .kind = .dw, .exits = &.{ .@"Dark Death Mountain Teleporter (East)", .@"Turtle Rock Drop" } };
    t[@intFromEnum(Region.@"Dark Death Mountain Isolated Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Turtle Rock Isolated Ledge Entrance" } };
    t[@intFromEnum(Region.@"Dark Death Mountain (East Bottom)")] = .{ .kind = .dw, .exits = &.{ .@"Superbunny Cave (Bottom)", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Teleporter (East Bottom)", .@"EDDM Flute" } };
    t[@intFromEnum(Region.@"Superbunny Cave")] = .{ .kind = .cave, .locs = &.{ .@"Superbunny Cave - Top", .@"Superbunny Cave - Bottom" }, .exits = &.{ .@"Superbunny Cave Exit (Top)", .@"Superbunny Cave Exit (Bottom)" } };
    t[@intFromEnum(Region.@"Spike Cave")] = .{ .kind = .cave, .locs = &.{ .@"Spike Cave" } };
    t[@intFromEnum(Region.@"Hookshot Cave")] = .{ .kind = .cave, .locs = &.{ .@"Hookshot Cave - Top Right", .@"Hookshot Cave - Top Left", .@"Hookshot Cave - Bottom Right", .@"Hookshot Cave - Bottom Left" }, .exits = &.{ .@"Hookshot Cave Exit (South)", .@"Hookshot Cave Exit (North)" } };
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Dark World)")] = .{ .kind = .dw, .exits = &.{ .@"Floating Island Drop", .@"Hookshot Cave Back Entrance" } };
    t[@intFromEnum(Region.@"Mimic Cave")] = .{ .kind = .cave, .locs = &.{ .@"Mimic Cave" } };
    t[@intFromEnum(Region.@"Swamp Palace (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Swamp Palace Moat", .@"Swamp Palace Exit" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (First Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Entrance" }, .exits = &.{ .@"Swamp Palace Small Key Door" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (Starting Area)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Map Chest" }, .exits = &.{ .@"Swamp Palace (Center)" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (Center)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Big Chest", .@"Swamp Palace - Compass Chest", .@"Swamp Palace - Big Key Chest", .@"Swamp Palace - West Chest" }, .exits = &.{ .@"Swamp Palace (North)" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Swamp Palace (North)")] = .{ .kind = .dungeon, .locs = &.{ .@"Swamp Palace - Flooded Room - Left", .@"Swamp Palace - Flooded Room - Right", .@"Swamp Palace - Waterfall Room", .@"Swamp Palace - Boss", .@"Swamp Palace - Prize" }, .dungeon = .@"Swamp Palace" };
    t[@intFromEnum(Region.@"Thieves Town (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Big Key Chest", .@"Thieves' Town - Map Chest", .@"Thieves' Town - Compass Chest", .@"Thieves' Town - Ambush Chest" }, .exits = &.{ .@"Thieves Town Big Key Door", .@"Thieves Town Exit" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Thieves Town (Deep)")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Attic", .@"Thieves' Town - Big Chest", .@"Thieves' Town - Blind's Cell" }, .exits = &.{ .@"Blind Fight" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Blind Fight")] = .{ .kind = .dungeon, .locs = &.{ .@"Thieves' Town - Boss", .@"Thieves' Town - Prize" }, .dungeon = .@"Thieves Town" };
    t[@intFromEnum(Region.@"Skull Woods First Section")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Map Chest" }, .exits = &.{ .@"Skull Woods First Section Exit", .@"Skull Woods First Section Bomb Jump", .@"Skull Woods First Section South Door", .@"Skull Woods First Section West Door" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Right)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Pinball Room" }, .exits = &.{ .@"Skull Woods First Section (Right) North Door" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Left)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Compass Chest", .@"Skull Woods - Pot Prison" }, .exits = &.{ .@"Skull Woods First Section (Left) Door to Exit", .@"Skull Woods First Section (Left) Door to Right" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods First Section (Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Big Chest" }, .exits = &.{ .@"Skull Woods First Section (Top) One-Way Path" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Second Section (Drop)")] = .{ .kind = .dungeon, .exits = &.{ .@"Skull Woods Second Section (Drop)" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Second Section")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Big Key Chest" }, .exits = &.{ .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Second Section Exit (West)" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Final Section (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Bridge Room" }, .exits = &.{ .@"Skull Woods Torch Room", .@"Skull Woods Final Section Exit" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Skull Woods Final Section (Mothula)")] = .{ .kind = .dungeon, .locs = &.{ .@"Skull Woods - Boss", .@"Skull Woods - Prize" }, .dungeon = .@"Skull Woods" };
    t[@intFromEnum(Region.@"Ice Palace (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ice Palace Entrance Room", .@"Ice Palace Exit" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (Main)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Compass Chest", .@"Ice Palace - Freezor Chest", .@"Ice Palace - Big Chest", .@"Ice Palace - Iced T Room" }, .exits = &.{ .@"Ice Palace (East)", .@"Ice Palace (Kholdstare)" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (East)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Spike Room" }, .exits = &.{ .@"Ice Palace (East Top)" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (East Top)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Big Key Chest", .@"Ice Palace - Map Chest" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Ice Palace (Kholdstare)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ice Palace - Boss", .@"Ice Palace - Prize" }, .dungeon = .@"Ice Palace" };
    t[@intFromEnum(Region.@"Misery Mire (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Misery Mire Entrance Gap", .@"Misery Mire Exit" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Main)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Big Chest", .@"Misery Mire - Map Chest", .@"Misery Mire - Main Lobby", .@"Misery Mire - Bridge Chest", .@"Misery Mire - Spike Chest" }, .exits = &.{ .@"Misery Mire (West)", .@"Misery Mire Big Key Door" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (West)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Compass Chest", .@"Misery Mire - Big Key Chest" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Final Area)")] = .{ .kind = .dungeon, .exits = &.{ .@"Misery Mire (Vitreous)" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Misery Mire (Vitreous)")] = .{ .kind = .dungeon, .locs = &.{ .@"Misery Mire - Boss", .@"Misery Mire - Prize" }, .dungeon = .@"Misery Mire" };
    t[@intFromEnum(Region.@"Turtle Rock (Entrance)")] = .{ .kind = .dungeon, .exits = &.{ .@"Turtle Rock Entrance Gap", .@"Turtle Rock Exit (Front)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (First Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Compass Chest", .@"Turtle Rock - Roller Room - Left", .@"Turtle Rock - Roller Room - Right" }, .exits = &.{ .@"Turtle Rock Pokey Room", .@"Turtle Rock Entrance Gap Reverse" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Chain Chomp Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Chain Chomps" }, .exits = &.{ .@"Turtle Rock (Chain Chomp Room) (North)", .@"Turtle Rock (Chain Chomp Room) (South)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Second Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Big Key Chest" }, .exits = &.{ .@"Turtle Rock Ledge Exit (West)", .@"Turtle Rock Chain Chomp Staircase", .@"Turtle Rock Big Key Door" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Big Chest)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Big Chest" }, .exits = &.{ .@"Turtle Rock (Big Chest) (North)", .@"Turtle Rock Ledge Exit (East)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Crystaroller Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Crystaroller Room" }, .exits = &.{ .@"Turtle Rock Dark Room Staircase", .@"Turtle Rock Big Key Door Reverse" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Dark Room)")] = .{ .kind = .dungeon, .exits = &.{ .@"Turtle Rock (Dark Room) (North)", .@"Turtle Rock (Dark Room) (South)" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Eye Bridge)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Eye Bridge - Bottom Left", .@"Turtle Rock - Eye Bridge - Bottom Right", .@"Turtle Rock - Eye Bridge - Top Left", .@"Turtle Rock - Eye Bridge - Top Right" }, .exits = &.{ .@"Turtle Rock Dark Room (South)", .@"Turtle Rock (Trinexx)", .@"Turtle Rock Isolated Ledge Exit" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Turtle Rock (Trinexx)")] = .{ .kind = .dungeon, .locs = &.{ .@"Turtle Rock - Boss", .@"Turtle Rock - Prize" }, .dungeon = .@"Turtle Rock" };
    t[@intFromEnum(Region.@"Palace of Darkness (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Shooter Room" }, .exits = &.{ .@"Palace of Darkness Bridge Room", .@"Palace of Darkness Bonk Wall", .@"Palace of Darkness Exit" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Center)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - The Arena - Bridge", .@"Palace of Darkness - Stalfos Basement" }, .exits = &.{ .@"Palace of Darkness Big Key Chest Staircase", .@"Palace of Darkness (North)", .@"Palace of Darkness Big Key Door" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Big Key Chest)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Big Key Chest" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Bonk Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - The Arena - Ledge", .@"Palace of Darkness - Map Chest" }, .exits = &.{ .@"Palace of Darkness Hammer Peg Drop" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (North)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Compass Chest", .@"Palace of Darkness - Dark Basement - Left", .@"Palace of Darkness - Dark Basement - Right" }, .exits = &.{ .@"Palace of Darkness Spike Statue Room Door", .@"Palace of Darkness Maze Door" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Maze)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Dark Maze - Top", .@"Palace of Darkness - Dark Maze - Bottom", .@"Palace of Darkness - Big Chest" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Harmless Hellway)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Harmless Hellway" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Palace of Darkness (Final Section)")] = .{ .kind = .dungeon, .locs = &.{ .@"Palace of Darkness - Boss", .@"Palace of Darkness - Prize" }, .dungeon = .@"Palace of Darkness" };
    t[@intFromEnum(Region.@"Inverted Ganons Tower (Entrance)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Bob's Torch", .@"Ganons Tower - Hope Room - Left", .@"Ganons Tower - Hope Room - Right" }, .exits = &.{ .@"Ganons Tower (Tile Room)", .@"Ganons Tower (Hookshot Room)", .@"Ganons Tower Big Key Door", .@"Inverted Ganons Tower Exit" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Tile Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Tile Room" }, .exits = &.{ .@"Ganons Tower (Tile Room) Key Door" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Compass Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Compass Room - Top Left", .@"Ganons Tower - Compass Room - Top Right", .@"Ganons Tower - Compass Room - Bottom Left", .@"Ganons Tower - Compass Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Bottom) (East)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Hookshot Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - DMs Room - Top Left", .@"Ganons Tower - DMs Room - Top Right", .@"Ganons Tower - DMs Room - Bottom Left", .@"Ganons Tower - DMs Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Map Room)", .@"Ganons Tower (Double Switch Room)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Map Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Map Chest" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Firesnake Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Firesnake Room" }, .exits = &.{ .@"Ganons Tower (Firesnake Room)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Teleport Room)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Randomizer Room - Top Left", .@"Ganons Tower - Randomizer Room - Top Right", .@"Ganons Tower - Randomizer Room - Bottom Left", .@"Ganons Tower - Randomizer Room - Bottom Right" }, .exits = &.{ .@"Ganons Tower (Bottom) (West)" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Bottom)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Bob's Chest", .@"Ganons Tower - Big Chest", .@"Ganons Tower - Big Key Room - Left", .@"Ganons Tower - Big Key Room - Right", .@"Ganons Tower - Big Key Chest" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Top)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ganons Tower Torch Rooms" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Before Moldorm)")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Mini Helmasaur Room - Left", .@"Ganons Tower - Mini Helmasaur Room - Right", .@"Ganons Tower - Pre-Moldorm Chest" }, .exits = &.{ .@"Ganons Tower Moldorm Door" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Ganons Tower (Moldorm)")] = .{ .kind = .dungeon, .exits = &.{ .@"Ganons Tower Moldorm Gap" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Agahnim 2")] = .{ .kind = .dungeon, .locs = &.{ .@"Ganons Tower - Validation Chest", .@"Agahnim 2" }, .dungeon = .@"Ganons Tower" };
    t[@intFromEnum(Region.@"Pyramid")] = .{ .kind = .cave, .locs = &.{ .@"Ganon" }, .exits = &.{ .@"Ganon Drop" } };
    t[@intFromEnum(Region.@"Bottom of Pyramid")] = .{ .kind = .cave, .exits = &.{ .@"Pyramid Exit" } };
    t[@intFromEnum(Region.@"Pyramid Ledge")] = .{ .kind = .dw, .exits = &.{ .@"Pyramid Drop" } };
    t[@intFromEnum(Region.@"The Sky")] = .{ .kind = .cave, .exits = &.{ .@"DDM Landing", .@"NEDW Landing", .@"WDW Landing", .@"SDW Landing", .@"EDW Landing", .@"DD Landing", .@"DLHL Landing" } };
    break :blk t;
};

/// An exit's data, as EntranceShuffle.py's door_addresses gives it for the
/// door it comes out of (room id, overworld area, VRAM spot, scroll,
/// Link's position, camera, the two "unknown" bytes and the two door
/// overlays).
pub const ExitData = struct {
    room: u16,
    area: u8,
    vram: u16,
    scroll_y: u16,
    scroll_x: u16,
    link_y: u16,
    link_x: u16,
    camera_y: u16,
    camera_x: u16,
    unk1: u8,
    unk2: u8,
    door1: u16,
    door2: u16,
};

/// Where ER writes an entrance's target: an overworld door's index (its
/// entry in the door table at 0xDBB73) and the data its exit comes out with,
/// or a hole's ROM addresses in the hole table at 0xDB84C (and the extra
/// hole at 0x180340).
pub const DoorAddr = union(enum) {
    none,
    door: struct { index: u8, exit: ExitData },
    hole: []const u32,
};

pub const kDoorAddr = blk: {
    var t: [std.enums.values(Ent).len]DoorAddr = @splat(.none);
    t[@intFromEnum(Ent.@"Links House")] = .{ .door = .{ .index = 0x0, .exit = .{ .room = 0x104, .area = 0x2C, .vram = 0x506, .scroll_y = 0xA9A, .scroll_x = 0x832, .link_y = 0xAE8, .link_x = 0x8B8, .camera_y = 0xB07, .camera_x = 0x8BF, .unk1 = 0x6, .unk2 = 0xFE, .door1 = 0x816, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Inverted Big Bomb Shop")] = .{ .door = .{ .index = 0x0, .exit = .{ .room = 0x104, .area = 0x2C, .vram = 0x506, .scroll_y = 0xA9A, .scroll_x = 0x832, .link_y = 0xAE8, .link_x = 0x8B8, .camera_y = 0xB07, .camera_x = 0x8BF, .unk1 = 0x6, .unk2 = 0xFE, .door1 = 0x816, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Desert Palace Entrance (South)")] = .{ .door = .{ .index = 0x8, .exit = .{ .room = 0x84, .area = 0x30, .vram = 0x314, .scroll_y = 0xC56, .scroll_x = 0xA6, .link_y = 0xCA8, .link_x = 0x128, .camera_y = 0xCC3, .camera_x = 0x133, .unk1 = 0xA, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Desert Palace Entrance (West)")] = .{ .door = .{ .index = 0xA, .exit = .{ .room = 0x83, .area = 0x30, .vram = 0x280, .scroll_y = 0xC46, .scroll_x = 0x3, .link_y = 0xC98, .link_x = 0x88, .camera_y = 0xCB3, .camera_x = 0x90, .unk1 = 0xA, .unk2 = 0xFD, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Desert Palace Entrance (North)")] = .{ .door = .{ .index = 0xB, .exit = .{ .room = 0x63, .area = 0x30, .vram = 0x16, .scroll_y = 0xC00, .scroll_x = 0xA2, .link_y = 0xC28, .link_x = 0x128, .camera_y = 0xC6D, .camera_x = 0x12F, .unk1 = 0x0, .unk2 = 0xE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Desert Palace Entrance (East)")] = .{ .door = .{ .index = 0x9, .exit = .{ .room = 0x85, .area = 0x30, .vram = 0x2A8, .scroll_y = 0xC4A, .scroll_x = 0x142, .link_y = 0xC98, .link_x = 0x1C8, .camera_y = 0xCB7, .camera_x = 0x1CF, .unk1 = 0x6, .unk2 = 0xFE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Eastern Palace")] = .{ .door = .{ .index = 0x7, .exit = .{ .room = 0xC9, .area = 0x1E, .vram = 0x5A, .scroll_y = 0x600, .scroll_x = 0xED6, .link_y = 0x618, .link_x = 0xF50, .camera_y = 0x66D, .camera_x = 0xF5B, .unk1 = 0x0, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Tower of Hera")] = .{ .door = .{ .index = 0x32, .exit = .{ .room = 0x77, .area = 0x3, .vram = 0x50, .scroll_y = 0x14, .scroll_x = 0x87C, .link_y = 0x68, .link_x = 0x8F0, .camera_y = 0x83, .camera_x = 0x8FB, .unk1 = 0xA, .unk2 = 0xF4, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hyrule Castle Entrance (South)")] = .{ .door = .{ .index = 0x3, .exit = .{ .room = 0x61, .area = 0x1B, .vram = 0x530, .scroll_y = 0x692, .scroll_x = 0x784, .link_y = 0x6CC, .link_x = 0x7F8, .camera_y = 0x6FF, .camera_x = 0x803, .unk1 = 0xE, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x87BE } } };
    t[@intFromEnum(Ent.@"Hyrule Castle Entrance (West)")] = .{ .door = .{ .index = 0x2, .exit = .{ .room = 0x60, .area = 0x1B, .vram = 0x16, .scroll_y = 0x600, .scroll_x = 0x6AE, .link_y = 0x604, .link_x = 0x728, .camera_y = 0x66D, .camera_x = 0x733, .unk1 = 0x0, .unk2 = 0x2, .door1 = 0x0, .door2 = 0x8124 } } };
    t[@intFromEnum(Ent.@"Hyrule Castle Entrance (East)")] = .{ .door = .{ .index = 0x4, .exit = .{ .room = 0x62, .area = 0x1B, .vram = 0x4A, .scroll_y = 0x600, .scroll_x = 0x856, .link_y = 0x604, .link_x = 0x8C8, .camera_y = 0x66D, .camera_x = 0x8D3, .unk1 = 0x0, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x8158 } } };
    t[@intFromEnum(Ent.@"Inverted Pyramid Entrance")] = .{ .door = .{ .index = 0x35, .exit = .{ .room = 0x10, .area = 0x1B, .vram = 0x418, .scroll_y = 0x679, .scroll_x = 0x6B4, .link_y = 0x6C6, .link_x = 0x728, .camera_y = 0x6E6, .camera_x = 0x733, .unk1 = 0x7, .unk2 = 0xF9, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Agahnims Tower")] = .{ .door = .{ .index = 0x23, .exit = .{ .room = 0xE0, .area = 0x1B, .vram = 0x32, .scroll_y = 0x600, .scroll_x = 0x784, .link_y = 0x634, .link_x = 0x7F8, .camera_y = 0x66D, .camera_x = 0x803, .unk1 = 0x0, .unk2 = 0xA, .door1 = 0x0, .door2 = 0x82BE } } };
    t[@intFromEnum(Ent.@"Inverted Ganons Tower")] = .{ .door = .{ .index = 0x23, .exit = .{ .room = 0xE0, .area = 0x1B, .vram = 0x32, .scroll_y = 0x600, .scroll_x = 0x784, .link_y = 0x634, .link_x = 0x7F8, .camera_y = 0x66D, .camera_x = 0x803, .unk1 = 0x0, .unk2 = 0xA, .door1 = 0x0, .door2 = 0x82BE } } };
    t[@intFromEnum(Ent.@"Thieves Town")] = .{ .door = .{ .index = 0x33, .exit = .{ .room = 0xDB, .area = 0x58, .vram = 0xB2E, .scroll_y = 0x75A, .scroll_x = 0x176, .link_y = 0x7A8, .link_x = 0x1F8, .camera_y = 0x7C7, .camera_x = 0x203, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Skull Woods First Section Door")] = .{ .door = .{ .index = 0x29, .exit = .{ .room = 0x58, .area = 0x40, .vram = 0xF4C, .scroll_y = 0x1F6, .scroll_x = 0x262, .link_y = 0x248, .link_x = 0x2E8, .camera_y = 0x263, .camera_x = 0x2EF, .unk1 = 0xA, .unk2 = 0xFE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Skull Woods Second Section Door (East)")] = .{ .door = .{ .index = 0x28, .exit = .{ .room = 0x57, .area = 0x40, .vram = 0xEB8, .scroll_y = 0x1E6, .scroll_x = 0x1C2, .link_y = 0x238, .link_x = 0x248, .camera_y = 0x253, .camera_x = 0x24F, .unk1 = 0xA, .unk2 = 0xFE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Skull Woods Second Section Door (West)")] = .{ .door = .{ .index = 0x27, .exit = .{ .room = 0x56, .area = 0x40, .vram = 0xC8E, .scroll_y = 0x1A6, .scroll_x = 0x62, .link_y = 0x1F8, .link_x = 0xE8, .camera_y = 0x213, .camera_x = 0xEF, .unk1 = 0xA, .unk2 = 0xE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Skull Woods Final Section")] = .{ .door = .{ .index = 0x2A, .exit = .{ .room = 0x59, .area = 0x40, .vram = 0x282, .scroll_y = 0x66, .scroll_x = 0x16, .link_y = 0xB8, .link_x = 0x98, .camera_y = 0xD3, .camera_x = 0xA3, .unk1 = 0xA, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Ice Palace")] = .{ .door = .{ .index = 0x2C, .exit = .{ .room = 0xE, .area = 0x75, .vram = 0xBC6, .scroll_y = 0xD6A, .scroll_x = 0xC3E, .link_y = 0xDB8, .link_x = 0xCB8, .camera_y = 0xDD7, .camera_x = 0xCC3, .unk1 = 0x6, .unk2 = 0xF2, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Misery Mire")] = .{ .door = .{ .index = 0x26, .exit = .{ .room = 0x98, .area = 0x70, .vram = 0x414, .scroll_y = 0xC79, .scroll_x = 0xA6, .link_y = 0xCC7, .link_x = 0x128, .camera_y = 0xCE6, .camera_x = 0x133, .unk1 = 0x7, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Palace of Darkness")] = .{ .door = .{ .index = 0x25, .exit = .{ .room = 0x4A, .area = 0x5E, .vram = 0x5A, .scroll_y = 0x600, .scroll_x = 0xED6, .link_y = 0x628, .link_x = 0xF50, .camera_y = 0x66D, .camera_x = 0xF5B, .unk1 = 0x0, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Swamp Palace")] = .{ .door = .{ .index = 0x24, .exit = .{ .room = 0x28, .area = 0x7B, .vram = 0x49E, .scroll_y = 0xE8C, .scroll_x = 0x6F2, .link_y = 0xED8, .link_x = 0x778, .camera_y = 0xEF9, .camera_x = 0x77F, .unk1 = 0x4, .unk2 = 0xFE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Turtle Rock")] = .{ .door = .{ .index = 0x34, .exit = .{ .room = 0xD6, .area = 0x47, .vram = 0x712, .scroll_y = 0xDA, .scroll_x = 0xE96, .link_y = 0x128, .link_x = 0xF08, .camera_y = 0x147, .camera_x = 0xF13, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Death Mountain Ledge (West)")] = .{ .door = .{ .index = 0x14, .exit = .{ .room = 0x23, .area = 0x45, .vram = 0x7CA, .scroll_y = 0x103, .scroll_x = 0xC46, .link_y = 0x157, .link_x = 0xCB8, .camera_y = 0x172, .camera_x = 0xCC3, .unk1 = 0xB, .unk2 = 0xA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Death Mountain Ledge (East)")] = .{ .door = .{ .index = 0x18, .exit = .{ .room = 0x24, .area = 0x45, .vram = 0x7E0, .scroll_y = 0x103, .scroll_x = 0xD00, .link_y = 0x157, .link_x = 0xD78, .camera_y = 0x172, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Turtle Rock Isolated Ledge Entrance")] = .{ .door = .{ .index = 0x17, .exit = .{ .room = 0xD5, .area = 0x45, .vram = 0xAD4, .scroll_y = 0x164, .scroll_x = 0xCA6, .link_y = 0x1B8, .link_x = 0xD18, .camera_y = 0x1D3, .camera_x = 0xD23, .unk1 = 0xA, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hyrule Castle Secret Entrance Stairs")] = .{ .door = .{ .index = 0x31, .exit = .{ .room = 0x55, .area = 0x1B, .vram = 0x44A, .scroll_y = 0x67A, .scroll_x = 0x854, .link_y = 0x6C8, .link_x = 0x8C8, .camera_y = 0x6E7, .camera_x = 0x8D3, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Kakariko Well Cave")] = .{ .door = .{ .index = 0x38, .exit = .{ .room = 0x2F, .area = 0x18, .vram = 0x386, .scroll_y = 0x665, .scroll_x = 0x32, .link_y = 0x6B7, .link_x = 0xB8, .camera_y = 0x6D2, .camera_x = 0xBF, .unk1 = 0xB, .unk2 = 0xFE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bat Cave Cave")] = .{ .door = .{ .index = 0x10, .exit = .{ .room = 0xE3, .area = 0x22, .vram = 0x412, .scroll_y = 0x87A, .scroll_x = 0x48E, .link_y = 0x8C8, .link_x = 0x508, .camera_y = 0x8E7, .camera_x = 0x513, .unk1 = 0x6, .unk2 = 0x2, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Elder House (East)")] = .{ .door = .{ .index = 0xD, .exit = .{ .room = 0xF3, .area = 0x18, .vram = 0x2C4, .scroll_y = 0x64A, .scroll_x = 0x222, .link_y = 0x698, .link_x = 0x2A8, .camera_y = 0x6B7, .camera_x = 0x2AF, .unk1 = 0x6, .unk2 = 0xFE, .door1 = 0x5D4, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Elder House (West)")] = .{ .door = .{ .index = 0xC, .exit = .{ .room = 0xF2, .area = 0x18, .vram = 0x2BC, .scroll_y = 0x64C, .scroll_x = 0x1E2, .link_y = 0x698, .link_x = 0x268, .camera_y = 0x6B9, .camera_x = 0x26F, .unk1 = 0x4, .unk2 = 0xFE, .door1 = 0x5CC, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"North Fairy Cave")] = .{ .door = .{ .index = 0x37, .exit = .{ .room = 0x8, .area = 0x15, .vram = 0x88, .scroll_y = 0x400, .scroll_x = 0xA36, .link_y = 0x448, .link_x = 0xAA8, .camera_y = 0x46F, .camera_x = 0xAB3, .unk1 = 0x0, .unk2 = 0xA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lost Woods Hideout Stump")] = .{ .door = .{ .index = 0x2B, .exit = .{ .room = 0xE1, .area = 0x0, .vram = 0xF4E, .scroll_y = 0x1F6, .scroll_x = 0x262, .link_y = 0x248, .link_x = 0x2E8, .camera_y = 0x263, .camera_x = 0x2EF, .unk1 = 0xA, .unk2 = 0xE, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lumberjack Tree Cave")] = .{ .door = .{ .index = 0x11, .exit = .{ .room = 0xE2, .area = 0x2, .vram = 0x118, .scroll_y = 0x15, .scroll_x = 0x4C6, .link_y = 0x67, .link_x = 0x548, .camera_y = 0x82, .camera_x = 0x553, .unk1 = 0xB, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Two Brothers House (East)")] = .{ .door = .{ .index = 0xF, .exit = .{ .room = 0xF5, .area = 0x29, .vram = 0x880, .scroll_y = 0xB07, .scroll_x = 0x200, .link_y = 0xB58, .link_x = 0x238, .camera_y = 0xB74, .camera_x = 0x28D, .unk1 = 0x9, .unk2 = 0x0, .door1 = 0xB86, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Two Brothers House (West)")] = .{ .door = .{ .index = 0xE, .exit = .{ .room = 0xF4, .area = 0x28, .vram = 0x8A0, .scroll_y = 0xB06, .scroll_x = 0x100, .link_y = 0xB58, .link_x = 0x1B8, .camera_y = 0xB73, .camera_x = 0x18D, .unk1 = 0xA, .unk2 = 0x0, .door1 = 0xBB6, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Sanctuary")] = .{ .door = .{ .index = 0x1, .exit = .{ .room = 0x12, .area = 0x13, .vram = 0x1C, .scroll_y = 0x400, .scroll_x = 0x6DE, .link_y = 0x414, .link_x = 0x758, .camera_y = 0x46D, .camera_x = 0x763, .unk1 = 0x0, .unk2 = 0x2, .door1 = 0x0, .door2 = 0x1AA } } };
    t[@intFromEnum(Ent.@"Old Man Cave (West)")] = .{ .door = .{ .index = 0x5, .exit = .{ .room = 0xF0, .area = 0xA, .vram = 0x3A0, .scroll_y = 0x264, .scroll_x = 0x500, .link_y = 0x2B8, .link_x = 0x5A8, .camera_y = 0x2D3, .camera_x = 0x58D, .unk1 = 0xA, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Old Man Cave (East)")] = .{ .door = .{ .index = 0x6, .exit = .{ .room = 0xF1, .area = 0x3, .vram = 0x1402, .scroll_y = 0x294, .scroll_x = 0x604, .link_y = 0x2E8, .link_x = 0x678, .camera_y = 0x303, .camera_x = 0x683, .unk1 = 0xA, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Old Man House (Bottom)")] = .{ .door = .{ .index = 0x2F, .exit = .{ .room = 0xE4, .area = 0x3, .vram = 0x181A, .scroll_y = 0x31E, .scroll_x = 0x6B4, .link_y = 0x3A7, .link_x = 0x728, .camera_y = 0x38D, .camera_x = 0x733, .unk1 = 0x0, .unk2 = 0xC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Old Man House (Top)")] = .{ .door = .{ .index = 0x30, .exit = .{ .room = 0xE5, .area = 0x3, .vram = 0x10C6, .scroll_y = 0x224, .scroll_x = 0x814, .link_y = 0x278, .link_x = 0x888, .camera_y = 0x293, .camera_x = 0x893, .unk1 = 0xA, .unk2 = 0xC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Death Mountain Return Cave (East)")] = .{ .door = .{ .index = 0x2E, .exit = .{ .room = 0xE7, .area = 0x3, .vram = 0xD82, .scroll_y = 0x1C4, .scroll_x = 0x600, .link_y = 0x218, .link_x = 0x648, .camera_y = 0x233, .camera_x = 0x67F, .unk1 = 0xA, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Death Mountain Return Cave (West)")] = .{ .door = .{ .index = 0x2D, .exit = .{ .room = 0xE6, .area = 0xA, .vram = 0xA0, .scroll_y = 0x205, .scroll_x = 0x500, .link_y = 0x257, .link_x = 0x5B8, .camera_y = 0x272, .camera_x = 0x58D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave Peak")] = .{ .door = .{ .index = 0x22, .exit = .{ .room = 0xEA, .area = 0x3, .vram = 0x92C, .scroll_y = 0x133, .scroll_x = 0x754, .link_y = 0x187, .link_x = 0x7C8, .camera_y = 0x1A2, .camera_x = 0x7D3, .unk1 = 0xB, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave")] = .{ .door = .{ .index = 0x21, .exit = .{ .room = 0xFA, .area = 0x3, .vram = 0xEAC, .scroll_y = 0x1E3, .scroll_x = 0x754, .link_y = 0x237, .link_x = 0x7C8, .camera_y = 0x252, .camera_x = 0x7D3, .unk1 = 0xB, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave (Bottom)")] = .{ .door = .{ .index = 0x20, .exit = .{ .room = 0xF9, .area = 0x3, .vram = 0xD9C, .scroll_y = 0x1C3, .scroll_x = 0x6D4, .link_y = 0x217, .link_x = 0x748, .camera_y = 0x232, .camera_x = 0x753, .unk1 = 0xB, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Paradox Cave (Bottom)")] = .{ .door = .{ .index = 0x1D, .exit = .{ .room = 0xFF, .area = 0x5, .vram = 0xEE0, .scroll_y = 0x1E3, .scroll_x = 0xD00, .link_y = 0x237, .link_x = 0xDA8, .camera_y = 0x252, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Paradox Cave (Middle)")] = .{ .door = .{ .index = 0x1E, .exit = .{ .room = 0xEF, .area = 0x5, .vram = 0x17E0, .scroll_y = 0x304, .scroll_x = 0xD00, .link_y = 0x358, .link_x = 0xDC8, .camera_y = 0x373, .camera_x = 0xD7D, .unk1 = 0xA, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Paradox Cave (Top)")] = .{ .door = .{ .index = 0x1F, .exit = .{ .room = 0xDF, .area = 0x5, .vram = 0x460, .scroll_y = 0x93, .scroll_x = 0xD00, .link_y = 0xE7, .link_x = 0xDB8, .camera_y = 0x102, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Fairy Ascension Cave (Bottom)")] = .{ .door = .{ .index = 0x19, .exit = .{ .room = 0xFD, .area = 0x5, .vram = 0xDD4, .scroll_y = 0x1C4, .scroll_x = 0xCA6, .link_y = 0x218, .link_x = 0xD18, .camera_y = 0x233, .camera_x = 0xD23, .unk1 = 0xA, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Fairy Ascension Cave (Top)")] = .{ .door = .{ .index = 0x1A, .exit = .{ .room = 0xED, .area = 0x5, .vram = 0xAD4, .scroll_y = 0x163, .scroll_x = 0xCA6, .link_y = 0x1B7, .link_x = 0xD18, .camera_y = 0x1D2, .camera_x = 0xD23, .unk1 = 0xB, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spiral Cave")] = .{ .door = .{ .index = 0x1C, .exit = .{ .room = 0xEE, .area = 0x5, .vram = 0x7C8, .scroll_y = 0x108, .scroll_x = 0xC46, .link_y = 0x158, .link_x = 0xCB8, .camera_y = 0x177, .camera_x = 0xCC3, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spiral Cave (Bottom)")] = .{ .door = .{ .index = 0x1B, .exit = .{ .room = 0xFE, .area = 0x5, .vram = 0xCCA, .scroll_y = 0x1A3, .scroll_x = 0xC56, .link_y = 0x1F7, .link_x = 0xCC8, .camera_y = 0x212, .camera_x = 0xCD3, .unk1 = 0xB, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bumper Cave (Bottom)")] = .{ .door = .{ .index = 0x15, .exit = .{ .room = 0xFB, .area = 0x4A, .vram = 0x3A0, .scroll_y = 0x263, .scroll_x = 0x500, .link_y = 0x2B7, .link_x = 0x5A8, .camera_y = 0x2D2, .camera_x = 0x58D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bumper Cave (Top)")] = .{ .door = .{ .index = 0x16, .exit = .{ .room = 0xEB, .area = 0x4A, .vram = 0xA0, .scroll_y = 0x20A, .scroll_x = 0x500, .link_y = 0x258, .link_x = 0x5B8, .camera_y = 0x277, .camera_x = 0x58D, .unk1 = 0x6, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Superbunny Cave (Top)")] = .{ .door = .{ .index = 0x13, .exit = .{ .room = 0xE8, .area = 0x45, .vram = 0x460, .scroll_y = 0x93, .scroll_x = 0xD00, .link_y = 0xE7, .link_x = 0xDB8, .camera_y = 0x102, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Superbunny Cave (Bottom)")] = .{ .door = .{ .index = 0x12, .exit = .{ .room = 0xF8, .area = 0x45, .vram = 0xEE0, .scroll_y = 0x1E4, .scroll_x = 0xD00, .link_y = 0x238, .link_x = 0xD78, .camera_y = 0x253, .camera_x = 0xD7D, .unk1 = 0xA, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hookshot Cave")] = .{ .door = .{ .index = 0x39, .exit = .{ .room = 0x3C, .area = 0x45, .vram = 0x4DA, .scroll_y = 0xA3, .scroll_x = 0xCD6, .link_y = 0x107, .link_x = 0xD48, .camera_y = 0x112, .camera_x = 0xD53, .unk1 = 0xB, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hookshot Cave Back Entrance")] = .{ .door = .{ .index = 0x3A, .exit = .{ .room = 0x2C, .area = 0x45, .vram = 0x4C, .scroll_y = 0x0, .scroll_x = 0xC56, .link_y = 0x38, .link_x = 0xCC8, .camera_y = 0x6F, .camera_x = 0xCD3, .unk1 = 0x0, .unk2 = 0xA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Ganons Tower")] = .{ .door = .{ .index = 0x36, .exit = .{ .room = 0xC, .area = 0x43, .vram = 0x52, .scroll_y = 0x0, .scroll_x = 0x884, .link_y = 0x28, .link_x = 0x8F8, .camera_y = 0x6F, .camera_x = 0x903, .unk1 = 0x0, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Inverted Agahnims Tower")] = .{ .door = .{ .index = 0x36, .exit = .{ .room = 0xC, .area = 0x43, .vram = 0x52, .scroll_y = 0x0, .scroll_x = 0x884, .link_y = 0x28, .link_x = 0x8F8, .camera_y = 0x6F, .camera_x = 0x903, .unk1 = 0x0, .unk2 = 0xFC, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Pyramid Entrance")] = .{ .door = .{ .index = 0x35, .exit = .{ .room = 0x10, .area = 0x5B, .vram = 0xB0E, .scroll_y = 0x75A, .scroll_x = 0x674, .link_y = 0x7A8, .link_x = 0x6E8, .camera_y = 0x7C7, .camera_x = 0x6F3, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Skull Woods First Section Hole (West)")] = .{ .hole = &.{ 0xDB84D, 0xDB84E } };
    t[@intFromEnum(Ent.@"Skull Woods First Section Hole (East)")] = .{ .hole = &.{ 0xDB84F, 0xDB850 } };
    t[@intFromEnum(Ent.@"Skull Woods First Section Hole (North)")] = .{ .hole = &.{ 0xDB84C } };
    t[@intFromEnum(Ent.@"Skull Woods Second Section Hole")] = .{ .hole = &.{ 0xDB851, 0xDB852 } };
    t[@intFromEnum(Ent.@"Pyramid Hole")] = .{ .hole = &.{ 0xDB854, 0xDB855, 0xDB856 } };
    t[@intFromEnum(Ent.@"Inverted Pyramid Hole")] = .{ .hole = &.{ 0xDB854, 0xDB855, 0xDB856, 0x180340 } };
    t[@intFromEnum(Ent.@"Waterfall of Wishing")] = .{ .door = .{ .index = 0x5B, .exit = .{ .room = 0x114, .area = 0xF, .vram = 0x80, .scroll_y = 0x200, .scroll_x = 0xE00, .link_y = 0x207, .link_x = 0xE60, .camera_y = 0x26F, .camera_x = 0xE7D, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dam")] = .{ .door = .{ .index = 0x4D, .exit = .{ .room = 0x10B, .area = 0x3B, .vram = 0x4A0, .scroll_y = 0xE8A, .scroll_x = 0x6FA, .link_y = 0xED8, .link_x = 0x778, .camera_y = 0xEF7, .camera_x = 0x77F, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Blinds Hideout")] = .{ .door = .{ .index = 0x60, .exit = .{ .room = 0x119, .area = 0x18, .vram = 0x2B2, .scroll_y = 0x64A, .scroll_x = 0x186, .link_y = 0x697, .link_x = 0x208, .camera_y = 0x6B7, .camera_x = 0x213, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hyrule Castle Secret Entrance Drop")] = .{ .hole = &.{ 0xDB858 } };
    t[@intFromEnum(Ent.@"Bonk Fairy (Light)")] = .{ .door = .{ .index = 0x76, .exit = .{ .room = 0x126, .area = 0x2B, .vram = 0xA0, .scroll_y = 0xA0A, .scroll_x = 0x700, .link_y = 0xA67, .link_x = 0x788, .camera_y = 0xA77, .camera_x = 0x785, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lake Hylia Fairy")] = .{ .door = .{ .index = 0x5D, .exit = .{ .room = 0x115, .area = 0x2E, .vram = 0x16, .scroll_y = 0xA00, .scroll_x = 0xCB6, .link_y = 0xA37, .link_x = 0xD28, .camera_y = 0xA6D, .camera_x = 0xD33, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Light Hype Fairy")] = .{ .door = .{ .index = 0x6B, .exit = .{ .room = 0x115, .area = 0x34, .vram = 0xA0, .scroll_y = 0xC04, .scroll_x = 0x900, .link_y = 0xC58, .link_x = 0x988, .camera_y = 0xC73, .camera_x = 0x985, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Desert Fairy")] = .{ .door = .{ .index = 0x71, .exit = .{ .room = 0x115, .area = 0x3A, .vram = 0x0, .scroll_y = 0xE00, .scroll_x = 0x400, .link_y = 0xE26, .link_x = 0x468, .camera_y = 0xE6D, .camera_x = 0x485, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Kings Grave")] = .{ .door = .{ .index = 0x5A, .exit = .{ .room = 0x113, .area = 0x14, .vram = 0x320, .scroll_y = 0x456, .scroll_x = 0x900, .link_y = 0x4A6, .link_x = 0x998, .camera_y = 0x4C3, .camera_x = 0x97D, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Tavern North")] = .{ .door = .{ .index = 0x42, .exit = .{ .room = 0x103, .area = 0x18, .vram = 0x1440, .scroll_y = 0x8A7, .scroll_x = 0x206, .link_y = 0x8F9, .link_x = 0x288, .camera_y = 0x914, .camera_x = 0x293, .unk1 = 0xF7, .unk2 = 0x9, .door1 = 0xFFFF, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Chicken House")] = .{ .door = .{ .index = 0x4A, .exit = .{ .room = 0x108, .area = 0x18, .vram = 0x1120, .scroll_y = 0x837, .scroll_x = 0x106, .link_y = 0x888, .link_x = 0x188, .camera_y = 0x8A4, .camera_x = 0x193, .unk1 = 0x7, .unk2 = 0xF9, .door1 = 0x1530, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Aginahs Cave")] = .{ .door = .{ .index = 0x70, .exit = .{ .room = 0x10A, .area = 0x30, .vram = 0x656, .scroll_y = 0xCC6, .scroll_x = 0x2AA, .link_y = 0xD18, .link_x = 0x328, .camera_y = 0xD33, .camera_x = 0x32F, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Sahasrahlas Hut")] = .{ .door = .{ .index = 0x44, .exit = .{ .room = 0x105, .area = 0x1E, .vram = 0x610, .scroll_y = 0x6D4, .scroll_x = 0xC76, .link_y = 0x727, .link_x = 0xCF0, .camera_y = 0x743, .camera_x = 0xCFB, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Cave Shop (Lake Hylia)")] = .{ .door = .{ .index = 0x57, .exit = .{ .room = 0x112, .area = 0x35, .vram = 0x22, .scroll_y = 0xC00, .scroll_x = 0xB1A, .link_y = 0xC26, .link_x = 0xB98, .camera_y = 0xC6D, .camera_x = 0xB9F, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Capacity Upgrade")] = .{ .door = .{ .index = 0x5C, .exit = .{ .room = 0x115, .area = 0x35, .vram = 0xA46, .scroll_y = 0xD36, .scroll_x = 0xC2A, .link_y = 0xD88, .link_x = 0xCA8, .camera_y = 0xDA3, .camera_x = 0xCAF, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Kakariko Well Drop")] = .{ .hole = &.{ 0xDB85C, 0xDB85D } };
    t[@intFromEnum(Ent.@"Blacksmiths Hut")] = .{ .door = .{ .index = 0x63, .exit = .{ .room = 0x121, .area = 0x22, .vram = 0x10C, .scroll_y = 0x81A, .scroll_x = 0x466, .link_y = 0x868, .link_x = 0x4D8, .camera_y = 0x887, .camera_x = 0x4E3, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x41A, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bat Cave Drop")] = .{ .hole = &.{ 0xDB859, 0xDB85A } };
    t[@intFromEnum(Ent.@"Sick Kids House")] = .{ .door = .{ .index = 0x3F, .exit = .{ .room = 0x102, .area = 0x18, .vram = 0x10BE, .scroll_y = 0x826, .scroll_x = 0x1F6, .link_y = 0x877, .link_x = 0x278, .camera_y = 0x893, .camera_x = 0x283, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x14CE, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"North Fairy Cave Drop")] = .{ .hole = &.{ 0xDB857 } };
    t[@intFromEnum(Ent.@"Lost Woods Gamble")] = .{ .door = .{ .index = 0x3B, .exit = .{ .room = 0x100, .area = 0x0, .vram = 0x4E, .scroll_y = 0x0, .scroll_x = 0x272, .link_y = 0x8, .link_x = 0x2F0, .camera_y = 0x6F, .camera_x = 0x2F7, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Fortune Teller (Light)")] = .{ .door = .{ .index = 0x64, .exit = .{ .room = 0x122, .area = 0x11, .vram = 0x60E, .scroll_y = 0x4B4, .scroll_x = 0x27D, .link_y = 0x508, .link_x = 0x2F8, .camera_y = 0x523, .camera_x = 0x302, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Snitch Lady (East)")] = .{ .door = .{ .index = 0x3D, .exit = .{ .room = 0x101, .area = 0x18, .vram = 0xAD8, .scroll_y = 0x74A, .scroll_x = 0x2C6, .link_y = 0x798, .link_x = 0x348, .camera_y = 0x7B7, .camera_x = 0x353, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0xDE8, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Snitch Lady (West)")] = .{ .door = .{ .index = 0x3E, .exit = .{ .room = 0x101, .area = 0x18, .vram = 0x788, .scroll_y = 0x706, .scroll_x = 0x46, .link_y = 0x758, .link_x = 0xC8, .camera_y = 0x773, .camera_x = 0xD3, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0xB98, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bush Covered House")] = .{ .door = .{ .index = 0x43, .exit = .{ .room = 0x103, .area = 0x18, .vram = 0x1156, .scroll_y = 0x81A, .scroll_x = 0x2B6, .link_y = 0x868, .link_x = 0x338, .camera_y = 0x887, .camera_x = 0x343, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x1466, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Tavern (Front)")] = .{ .door = .{ .index = 0x41, .exit = .{ .room = 0x103, .area = 0x18, .vram = 0x1842, .scroll_y = 0x916, .scroll_x = 0x206, .link_y = 0x967, .link_x = 0x288, .camera_y = 0x983, .camera_x = 0x293, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x1C50, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Light World Bomb Hut")] = .{ .door = .{ .index = 0x49, .exit = .{ .room = 0x107, .area = 0x18, .vram = 0x1800, .scroll_y = 0x916, .scroll_x = 0x0, .link_y = 0x967, .link_x = 0x68, .camera_y = 0x983, .camera_x = 0x8D, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x9C0C, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Kakariko Shop")] = .{ .door = .{ .index = 0x45, .exit = .{ .room = 0x11F, .area = 0x18, .vram = 0x16A8, .scroll_y = 0x8E7, .scroll_x = 0x136, .link_y = 0x937, .link_x = 0x1B8, .camera_y = 0x954, .camera_x = 0x1C3, .unk1 = 0x7, .unk2 = 0xF9, .door1 = 0x1AB6, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lost Woods Hideout Drop")] = .{ .hole = &.{ 0xDB853 } };
    t[@intFromEnum(Ent.@"Lumberjack Tree Tree")] = .{ .hole = &.{ 0xDB85B } };
    t[@intFromEnum(Ent.@"Cave 45")] = .{ .door = .{ .index = 0x50, .exit = .{ .room = 0x11B, .area = 0x32, .vram = 0x680, .scroll_y = 0xCC9, .scroll_x = 0x400, .link_y = 0xD16, .link_x = 0x438, .camera_y = 0xD36, .camera_x = 0x485, .unk1 = 0x7, .unk2 = 0xF9, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Graveyard Cave")] = .{ .door = .{ .index = 0x51, .exit = .{ .room = 0x11B, .area = 0x14, .vram = 0x16, .scroll_y = 0x400, .scroll_x = 0x8A2, .link_y = 0x446, .link_x = 0x918, .camera_y = 0x46D, .camera_x = 0x91F, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Checkerboard Cave")] = .{ .door = .{ .index = 0x7D, .exit = .{ .room = 0x126, .area = 0x30, .vram = 0xC8, .scroll_y = 0xC0A, .scroll_x = 0x24A, .link_y = 0xC67, .link_x = 0x2C8, .camera_y = 0xC77, .camera_x = 0x2CF, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Mini Moldorm Cave")] = .{ .door = .{ .index = 0x7C, .exit = .{ .room = 0x123, .area = 0x35, .vram = 0x1480, .scroll_y = 0xE96, .scroll_x = 0xA00, .link_y = 0xEE8, .link_x = 0xA68, .camera_y = 0xF03, .camera_x = 0xA85, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Long Fairy Cave")] = .{ .door = .{ .index = 0x54, .exit = .{ .room = 0x11E, .area = 0x2F, .vram = 0x6A0, .scroll_y = 0xACA, .scroll_x = 0xF00, .link_y = 0xB18, .link_x = 0xFA8, .camera_y = 0xB37, .camera_x = 0xF85, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Good Bee Cave")] = .{ .door = .{ .index = 0x6A, .exit = .{ .room = 0x120, .area = 0x37, .vram = 0x84, .scroll_y = 0xC00, .scroll_x = 0xE26, .link_y = 0xC36, .link_x = 0xE98, .camera_y = 0xC6F, .camera_x = 0xEA3, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"20 Rupee Cave")] = .{ .door = .{ .index = 0x7A, .exit = .{ .room = 0x125, .area = 0x37, .vram = 0x200, .scroll_y = 0xC23, .scroll_x = 0xE00, .link_y = 0xC86, .link_x = 0xE68, .camera_y = 0xC92, .camera_x = 0xE7D, .unk1 = 0xD, .unk2 = 0xF3, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"50 Rupee Cave")] = .{ .door = .{ .index = 0x78, .exit = .{ .room = 0x124, .area = 0x3A, .vram = 0x790, .scroll_y = 0xEEA, .scroll_x = 0x47A, .link_y = 0xF47, .link_x = 0x4F8, .camera_y = 0xF57, .camera_x = 0x4FF, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Ice Rod Cave")] = .{ .door = .{ .index = 0x7F, .exit = .{ .room = 0x120, .area = 0x37, .vram = 0x80, .scroll_y = 0xC00, .scroll_x = 0xE00, .link_y = 0xC37, .link_x = 0xE48, .camera_y = 0xC6F, .camera_x = 0xE7D, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bonk Rock Cave")] = .{ .door = .{ .index = 0x79, .exit = .{ .room = 0x124, .area = 0x13, .vram = 0x280, .scroll_y = 0x44A, .scroll_x = 0x600, .link_y = 0x4A7, .link_x = 0x638, .camera_y = 0x4B7, .camera_x = 0x67D, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Library")] = .{ .door = .{ .index = 0x48, .exit = .{ .room = 0x107, .area = 0x29, .vram = 0x100, .scroll_y = 0xA14, .scroll_x = 0x200, .link_y = 0xA67, .link_x = 0x278, .camera_y = 0xA83, .camera_x = 0x285, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x40E, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Potion Shop")] = .{ .door = .{ .index = 0x4B, .exit = .{ .room = 0x109, .area = 0x16, .vram = 0x70A, .scroll_y = 0x4E6, .scroll_x = 0xC56, .link_y = 0x538, .link_x = 0xCC8, .camera_y = 0x553, .camera_x = 0xCD3, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0xA98, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Sanctuary Grave")] = .{ .hole = &.{ 0xDB85E } };
    t[@intFromEnum(Ent.@"Hookshot Fairy")] = .{ .door = .{ .index = 0x4F, .exit = .{ .room = 0x10C, .area = 0x5, .vram = 0xEE0, .scroll_y = 0x1E3, .scroll_x = 0xD00, .link_y = 0x236, .link_x = 0xD78, .camera_y = 0x252, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0xF5, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Pyramid Fairy")] = .{ .door = .{ .index = 0x62, .exit = .{ .room = 0x116, .area = 0x5B, .vram = 0xB1E, .scroll_y = 0x754, .scroll_x = 0x6FA, .link_y = 0x7A7, .link_x = 0x778, .camera_y = 0x7C3, .camera_x = 0x77F, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"East Dark World Hint")] = .{ .door = .{ .index = 0x68, .exit = .{ .room = 0x10E, .area = 0x6F, .vram = 0x6A0, .scroll_y = 0xACA, .scroll_x = 0xF00, .link_y = 0xB18, .link_x = 0xFA8, .camera_y = 0xB37, .camera_x = 0xF85, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Palace of Darkness Hint")] = .{ .door = .{ .index = 0x67, .exit = .{ .room = 0x11A, .area = 0x5E, .vram = 0xC24, .scroll_y = 0x794, .scroll_x = 0xD12, .link_y = 0x7E8, .link_x = 0xD90, .camera_y = 0x803, .camera_x = 0xD97, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Lake Hylia Fairy")] = .{ .door = .{ .index = 0x6C, .exit = .{ .room = 0x115, .area = 0x6E, .vram = 0x16, .scroll_y = 0xA00, .scroll_x = 0xCB6, .link_y = 0xA36, .link_x = 0xD28, .camera_y = 0xA6D, .camera_x = 0xD33, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Lake Hylia Ledge Fairy")] = .{ .door = .{ .index = 0x80, .exit = .{ .room = 0x115, .area = 0x77, .vram = 0x80, .scroll_y = 0xC00, .scroll_x = 0xE00, .link_y = 0xC37, .link_x = 0xE48, .camera_y = 0xC6F, .camera_x = 0xE7D, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Lake Hylia Ledge Spike Cave")] = .{ .door = .{ .index = 0x7B, .exit = .{ .room = 0x125, .area = 0x77, .vram = 0x200, .scroll_y = 0xC27, .scroll_x = 0xE00, .link_y = 0xC86, .link_x = 0xE68, .camera_y = 0xC96, .camera_x = 0xE7D, .unk1 = 0x9, .unk2 = 0xF7, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Lake Hylia Ledge Hint")] = .{ .door = .{ .index = 0x69, .exit = .{ .room = 0x10E, .area = 0x77, .vram = 0x84, .scroll_y = 0xC00, .scroll_x = 0xE26, .link_y = 0xC36, .link_x = 0xE98, .camera_y = 0xC6F, .camera_x = 0xEA3, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Hype Cave")] = .{ .door = .{ .index = 0x3C, .exit = .{ .room = 0x11E, .area = 0x74, .vram = 0xA0, .scroll_y = 0xC0A, .scroll_x = 0x900, .link_y = 0xC58, .link_x = 0x988, .camera_y = 0xC77, .camera_x = 0x97D, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Bonk Fairy (Dark)")] = .{ .door = .{ .index = 0x77, .exit = .{ .room = 0x126, .area = 0x6B, .vram = 0xA0, .scroll_y = 0xA05, .scroll_x = 0x700, .link_y = 0xA66, .link_x = 0x788, .camera_y = 0xA72, .camera_x = 0x785, .unk1 = 0xB, .unk2 = 0xF5, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Brewery")] = .{ .door = .{ .index = 0x47, .exit = .{ .room = 0x106, .area = 0x58, .vram = 0x16A8, .scroll_y = 0x8E4, .scroll_x = 0x13E, .link_y = 0x938, .link_x = 0x1B8, .camera_y = 0x953, .camera_x = 0x1C3, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x1AB6, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"C-Shaped House")] = .{ .door = .{ .index = 0x53, .exit = .{ .room = 0x11C, .area = 0x58, .vram = 0x9D8, .scroll_y = 0x744, .scroll_x = 0x2CE, .link_y = 0x797, .link_x = 0x348, .camera_y = 0x7B3, .camera_x = 0x353, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0xDE8, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Chest Game")] = .{ .door = .{ .index = 0x46, .exit = .{ .room = 0x106, .area = 0x58, .vram = 0x78A, .scroll_y = 0x705, .scroll_x = 0x4E, .link_y = 0x758, .link_x = 0xC8, .camera_y = 0x774, .camera_x = 0xD3, .unk1 = 0x9, .unk2 = 0xF7, .door1 = 0xB98, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark World Hammer Peg Cave")] = .{ .door = .{ .index = 0x7E, .exit = .{ .room = 0x127, .area = 0x62, .vram = 0x894, .scroll_y = 0x91E, .scroll_x = 0x492, .link_y = 0x9A6, .link_x = 0x508, .camera_y = 0x98B, .camera_x = 0x50F, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Red Shield Shop")] = .{ .door = .{ .index = 0x74, .exit = .{ .room = 0x110, .area = 0x5A, .vram = 0x79A, .scroll_y = 0x6E8, .scroll_x = 0x4D6, .link_y = 0x738, .link_x = 0x548, .camera_y = 0x755, .camera_x = 0x553, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0xAA8, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Sanctuary Hint")] = .{ .door = .{ .index = 0x59, .exit = .{ .room = 0x112, .area = 0x53, .vram = 0x1E, .scroll_y = 0x400, .scroll_x = 0x6E2, .link_y = 0x446, .link_x = 0x758, .camera_y = 0x46D, .camera_x = 0x75F, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Inverted Dark Sanctuary")] = .{ .door = .{ .index = 0x59, .exit = .{ .room = 0x112, .area = 0x53, .vram = 0x1E, .scroll_y = 0x400, .scroll_x = 0x6E2, .link_y = 0x446, .link_x = 0x758, .camera_y = 0x46D, .camera_x = 0x75F, .unk1 = 0x0, .unk2 = 0x0, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Fortune Teller (Dark)")] = .{ .door = .{ .index = 0x65, .exit = .{ .room = 0x122, .area = 0x51, .vram = 0x610, .scroll_y = 0x4B4, .scroll_x = 0x27E, .link_y = 0x507, .link_x = 0x2F8, .camera_y = 0x523, .camera_x = 0x303, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x91E, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark World Shop")] = .{ .door = .{ .index = 0x5F, .exit = .{ .room = 0x10F, .area = 0x58, .vram = 0x1058, .scroll_y = 0x814, .scroll_x = 0x2BE, .link_y = 0x868, .link_x = 0x338, .camera_y = 0x883, .camera_x = 0x343, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark World Lumberjack Shop")] = .{ .door = .{ .index = 0x56, .exit = .{ .room = 0x10F, .area = 0x42, .vram = 0x41C, .scroll_y = 0x74, .scroll_x = 0x4E2, .link_y = 0xC7, .link_x = 0x558, .camera_y = 0xE3, .camera_x = 0x55F, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark World Potion Shop")] = .{ .door = .{ .index = 0x6E, .exit = .{ .room = 0x10F, .area = 0x56, .vram = 0x80E, .scroll_y = 0x4F4, .scroll_x = 0xC66, .link_y = 0x548, .link_x = 0xCD8, .camera_y = 0x563, .camera_x = 0xCE3, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Archery Game")] = .{ .door = .{ .index = 0x58, .exit = .{ .room = 0x111, .area = 0x69, .vram = 0x69E, .scroll_y = 0xAC4, .scroll_x = 0x2EA, .link_y = 0xB18, .link_x = 0x368, .camera_y = 0xB33, .camera_x = 0x36F, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x9AC, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Mire Shed")] = .{ .door = .{ .index = 0x5E, .exit = .{ .room = 0x10D, .area = 0x70, .vram = 0x384, .scroll_y = 0xC69, .scroll_x = 0x1E, .link_y = 0xCB6, .link_x = 0x98, .camera_y = 0xCD6, .camera_x = 0xA3, .unk1 = 0x7, .unk2 = 0xF9, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Desert Hint")] = .{ .door = .{ .index = 0x61, .exit = .{ .room = 0x114, .area = 0x70, .vram = 0x654, .scroll_y = 0xCC5, .scroll_x = 0x2AA, .link_y = 0xD16, .link_x = 0x328, .camera_y = 0xD32, .camera_x = 0x32F, .unk1 = 0x9, .unk2 = 0xF7, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Desert Fairy")] = .{ .door = .{ .index = 0x55, .exit = .{ .room = 0x115, .area = 0x70, .vram = 0x3A8, .scroll_y = 0xC6A, .scroll_x = 0x13A, .link_y = 0xCB7, .link_x = 0x1B8, .camera_y = 0xCD7, .camera_x = 0x1BF, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Spike Cave")] = .{ .door = .{ .index = 0x40, .exit = .{ .room = 0x117, .area = 0x43, .vram = 0xED4, .scroll_y = 0x1E4, .scroll_x = 0x8AA, .link_y = 0x236, .link_x = 0x928, .camera_y = 0x253, .camera_x = 0x92F, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Cave Shop (Dark Death Mountain)")] = .{ .door = .{ .index = 0x6D, .exit = .{ .room = 0x112, .area = 0x45, .vram = 0xEE0, .scroll_y = 0x1E3, .scroll_x = 0xD00, .link_y = 0x236, .link_x = 0xDAA, .camera_y = 0x252, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0xF5, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Death Mountain Fairy")] = .{ .door = .{ .index = 0x6F, .exit = .{ .room = 0x115, .area = 0x43, .vram = 0x1400, .scroll_y = 0x294, .scroll_x = 0x600, .link_y = 0x2E8, .link_x = 0x678, .camera_y = 0x303, .camera_x = 0x685, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Mimic Cave")] = .{ .door = .{ .index = 0x4E, .exit = .{ .room = 0x10C, .area = 0x5, .vram = 0x7E0, .scroll_y = 0x103, .scroll_x = 0xD00, .link_y = 0x156, .link_x = 0xD78, .camera_y = 0x172, .camera_x = 0xD7D, .unk1 = 0xB, .unk2 = 0xF5, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Big Bomb Shop")] = .{ .door = .{ .index = 0x52, .exit = .{ .room = 0x11C, .area = 0x6C, .vram = 0x506, .scroll_y = 0xA9A, .scroll_x = 0x832, .link_y = 0xAE7, .link_x = 0x8B8, .camera_y = 0xB07, .camera_x = 0x8BF, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x816, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Inverted Links House")] = .{ .door = .{ .index = 0x52, .exit = .{ .room = 0x11C, .area = 0x6C, .vram = 0x506, .scroll_y = 0xA9A, .scroll_x = 0x832, .link_y = 0xAE7, .link_x = 0x8B8, .camera_y = 0xB07, .camera_x = 0x8BF, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x816, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Dark Lake Hylia Shop")] = .{ .door = .{ .index = 0x73, .exit = .{ .room = 0x10F, .area = 0x75, .vram = 0x380, .scroll_y = 0xC6A, .scroll_x = 0xA00, .link_y = 0xCB8, .link_x = 0xA58, .camera_y = 0xCD7, .camera_x = 0xA85, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lumberjack House")] = .{ .door = .{ .index = 0x75, .exit = .{ .room = 0x11F, .area = 0x2, .vram = 0x49C, .scroll_y = 0x88, .scroll_x = 0x4E6, .link_y = 0xD8, .link_x = 0x558, .camera_y = 0xF7, .camera_x = 0x563, .unk1 = 0x8, .unk2 = 0xF8, .door1 = 0x7AA, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Lake Hylia Fortune Teller")] = .{ .door = .{ .index = 0x72, .exit = .{ .room = 0x122, .area = 0x35, .vram = 0x380, .scroll_y = 0xC6A, .scroll_x = 0xA00, .link_y = 0xCB8, .link_x = 0xA58, .camera_y = 0xCD7, .camera_x = 0xA85, .unk1 = 0x6, .unk2 = 0xFA, .door1 = 0x0, .door2 = 0x0 } } };
    t[@intFromEnum(Ent.@"Kakariko Gamble Game")] = .{ .door = .{ .index = 0x66, .exit = .{ .room = 0x118, .area = 0x29, .vram = 0x69E, .scroll_y = 0xAC4, .scroll_x = 0x2EA, .link_y = 0xB18, .link_x = 0x368, .camera_y = 0xB33, .camera_x = 0x36F, .unk1 = 0xA, .unk2 = 0xF6, .door1 = 0x9AC, .door2 = 0x0 } } };
    break :blk t;
};

/// exit_ids: a cave exit's entrance number (what a door leading to it is
/// written as) and exit number (its row in the exit table at 0x15AEE).
pub const ExitId = struct { entrance: ?u8, exit: u8 };
pub const kExitIdEnt = blk: {
    var t: [std.enums.values(Ent).len]?ExitId = @splat(null);
    t[@intFromEnum(Ent.@"Links House Exit")] = .{ .entrance = 0x1, .exit = 0x0 };
    t[@intFromEnum(Ent.@"Inverted Links House Exit")] = .{ .entrance = 0x1, .exit = 0x0 };
    t[@intFromEnum(Ent.@"Chris Houlihan Room Exit")] = .{ .entrance = null, .exit = 0x3D };
    t[@intFromEnum(Ent.@"Desert Palace Exit (South)")] = .{ .entrance = 0x9, .exit = 0xA };
    t[@intFromEnum(Ent.@"Desert Palace Exit (West)")] = .{ .entrance = 0xB, .exit = 0xC };
    t[@intFromEnum(Ent.@"Desert Palace Exit (East)")] = .{ .entrance = 0xA, .exit = 0xB };
    t[@intFromEnum(Ent.@"Desert Palace Exit (North)")] = .{ .entrance = 0xC, .exit = 0xD };
    t[@intFromEnum(Ent.@"Eastern Palace Exit")] = .{ .entrance = 0x8, .exit = 0x9 };
    t[@intFromEnum(Ent.@"Tower of Hera Exit")] = .{ .entrance = 0x33, .exit = 0x2D };
    t[@intFromEnum(Ent.@"Hyrule Castle Exit (South)")] = .{ .entrance = 0x4, .exit = 0x3 };
    t[@intFromEnum(Ent.@"Hyrule Castle Exit (West)")] = .{ .entrance = 0x3, .exit = 0x2 };
    t[@intFromEnum(Ent.@"Hyrule Castle Exit (East)")] = .{ .entrance = 0x5, .exit = 0x4 };
    t[@intFromEnum(Ent.@"Agahnims Tower Exit")] = .{ .entrance = 0x24, .exit = 0x25 };
    t[@intFromEnum(Ent.@"Inverted Agahnims Tower Exit")] = .{ .entrance = 0x24, .exit = 0x25 };
    t[@intFromEnum(Ent.@"Thieves Town Exit")] = .{ .entrance = 0x34, .exit = 0x35 };
    t[@intFromEnum(Ent.@"Skull Woods First Section Exit")] = .{ .entrance = 0x2A, .exit = 0x2B };
    t[@intFromEnum(Ent.@"Skull Woods Second Section Exit (East)")] = .{ .entrance = 0x29, .exit = 0x2A };
    t[@intFromEnum(Ent.@"Skull Woods Second Section Exit (West)")] = .{ .entrance = 0x28, .exit = 0x29 };
    t[@intFromEnum(Ent.@"Skull Woods Final Section Exit")] = .{ .entrance = 0x2B, .exit = 0x2C };
    t[@intFromEnum(Ent.@"Ice Palace Exit")] = .{ .entrance = 0x2D, .exit = 0x2E };
    t[@intFromEnum(Ent.@"Misery Mire Exit")] = .{ .entrance = 0x27, .exit = 0x28 };
    t[@intFromEnum(Ent.@"Palace of Darkness Exit")] = .{ .entrance = 0x26, .exit = 0x27 };
    t[@intFromEnum(Ent.@"Swamp Palace Exit")] = .{ .entrance = 0x25, .exit = 0x26 };
    t[@intFromEnum(Ent.@"Turtle Rock Exit (Front)")] = .{ .entrance = 0x35, .exit = 0x34 };
    t[@intFromEnum(Ent.@"Turtle Rock Ledge Exit (West)")] = .{ .entrance = 0x15, .exit = 0x16 };
    t[@intFromEnum(Ent.@"Turtle Rock Ledge Exit (East)")] = .{ .entrance = 0x19, .exit = 0x1A };
    t[@intFromEnum(Ent.@"Turtle Rock Isolated Ledge Exit")] = .{ .entrance = 0x18, .exit = 0x19 };
    t[@intFromEnum(Ent.@"Hyrule Castle Secret Entrance Exit")] = .{ .entrance = 0x32, .exit = 0x33 };
    t[@intFromEnum(Ent.@"Kakariko Well Exit")] = .{ .entrance = 0x39, .exit = 0x3A };
    t[@intFromEnum(Ent.@"Bat Cave Exit")] = .{ .entrance = 0x11, .exit = 0x12 };
    t[@intFromEnum(Ent.@"Elder House Exit (East)")] = .{ .entrance = 0xE, .exit = 0xF };
    t[@intFromEnum(Ent.@"Elder House Exit (West)")] = .{ .entrance = 0xD, .exit = 0xE };
    t[@intFromEnum(Ent.@"North Fairy Cave Exit")] = .{ .entrance = 0x38, .exit = 0x39 };
    t[@intFromEnum(Ent.@"Lost Woods Hideout Exit")] = .{ .entrance = 0x2C, .exit = 0x36 };
    t[@intFromEnum(Ent.@"Lumberjack Tree Exit")] = .{ .entrance = 0x12, .exit = 0x13 };
    t[@intFromEnum(Ent.@"Two Brothers House Exit (East)")] = .{ .entrance = 0x10, .exit = 0x11 };
    t[@intFromEnum(Ent.@"Two Brothers House Exit (West)")] = .{ .entrance = 0xF, .exit = 0x10 };
    t[@intFromEnum(Ent.@"Sanctuary Exit")] = .{ .entrance = 0x2, .exit = 0x1 };
    t[@intFromEnum(Ent.@"Old Man Cave Exit (East)")] = .{ .entrance = 0x7, .exit = 0x8 };
    t[@intFromEnum(Ent.@"Old Man Cave Exit (West)")] = .{ .entrance = 0x6, .exit = 0x7 };
    t[@intFromEnum(Ent.@"Old Man House Exit (Bottom)")] = .{ .entrance = 0x30, .exit = 0x31 };
    t[@intFromEnum(Ent.@"Old Man House Exit (Top)")] = .{ .entrance = 0x31, .exit = 0x32 };
    t[@intFromEnum(Ent.@"Death Mountain Return Cave Exit (West)")] = .{ .entrance = 0x2E, .exit = 0x2F };
    t[@intFromEnum(Ent.@"Death Mountain Return Cave Exit (East)")] = .{ .entrance = 0x2F, .exit = 0x30 };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave Exit")] = .{ .entrance = 0x21, .exit = 0x22 };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave Exit (Top)")] = .{ .entrance = 0x22, .exit = 0x23 };
    t[@intFromEnum(Ent.@"Spectacle Rock Cave Exit (Peak)")] = .{ .entrance = 0x23, .exit = 0x24 };
    t[@intFromEnum(Ent.@"Paradox Cave Exit (Bottom)")] = .{ .entrance = 0x1E, .exit = 0x1F };
    t[@intFromEnum(Ent.@"Paradox Cave Exit (Middle)")] = .{ .entrance = 0x1F, .exit = 0x20 };
    t[@intFromEnum(Ent.@"Paradox Cave Exit (Top)")] = .{ .entrance = 0x20, .exit = 0x21 };
    t[@intFromEnum(Ent.@"Fairy Ascension Cave Exit (Bottom)")] = .{ .entrance = 0x1A, .exit = 0x1B };
    t[@intFromEnum(Ent.@"Fairy Ascension Cave Exit (Top)")] = .{ .entrance = 0x1B, .exit = 0x1C };
    t[@intFromEnum(Ent.@"Spiral Cave Exit")] = .{ .entrance = 0x1C, .exit = 0x1D };
    t[@intFromEnum(Ent.@"Spiral Cave Exit (Top)")] = .{ .entrance = 0x1D, .exit = 0x1E };
    t[@intFromEnum(Ent.@"Bumper Cave Exit (Top)")] = .{ .entrance = 0x17, .exit = 0x18 };
    t[@intFromEnum(Ent.@"Bumper Cave Exit (Bottom)")] = .{ .entrance = 0x16, .exit = 0x17 };
    t[@intFromEnum(Ent.@"Superbunny Cave Exit (Top)")] = .{ .entrance = 0x14, .exit = 0x15 };
    t[@intFromEnum(Ent.@"Superbunny Cave Exit (Bottom)")] = .{ .entrance = 0x13, .exit = 0x14 };
    t[@intFromEnum(Ent.@"Hookshot Cave Exit (South)")] = .{ .entrance = 0x3A, .exit = 0x3B };
    t[@intFromEnum(Ent.@"Hookshot Cave Exit (North)")] = .{ .entrance = 0x3B, .exit = 0x3C };
    t[@intFromEnum(Ent.@"Ganons Tower Exit")] = .{ .entrance = 0x37, .exit = 0x38 };
    t[@intFromEnum(Ent.@"Inverted Ganons Tower Exit")] = .{ .entrance = 0x37, .exit = 0x38 };
    t[@intFromEnum(Ent.@"Pyramid Exit")] = .{ .entrance = 0x36, .exit = 0x37 };
    break :blk t;
};
/// exit_ids for a region: a single-entrance cave's or a drop's entrance
/// number, which a door or hole leading there is written as.
pub const kExitIdRegion = blk: {
    var t: [std.enums.values(Region).len]?u8 = @splat(null);
    t[@intFromEnum(Region.@"Waterfall of Wishing")] = 0x5C;
    t[@intFromEnum(Region.@"Dam")] = 0x4E;
    t[@intFromEnum(Region.@"Blinds Hideout")] = 0x61;
    t[@intFromEnum(Region.@"Lumberjack House")] = 0x6B;
    t[@intFromEnum(Region.@"Bonk Fairy (Light)")] = 0x71;
    t[@intFromEnum(Region.@"Bonk Fairy (Dark)")] = 0x71;
    t[@intFromEnum(Region.@"Lake Hylia Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Swamp Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Desert Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Dark Lake Hylia Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Dark Desert Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Dark Death Mountain Healer Fairy")] = 0x5E;
    t[@intFromEnum(Region.@"Fortune Teller (Light)")] = 0x65;
    t[@intFromEnum(Region.@"Lake Hylia Fortune Teller")] = 0x65;
    t[@intFromEnum(Region.@"Kings Grave")] = 0x5B;
    t[@intFromEnum(Region.@"Tavern")] = 0x43;
    t[@intFromEnum(Region.@"Chicken House")] = 0x4B;
    t[@intFromEnum(Region.@"Aginahs Cave")] = 0x4D;
    t[@intFromEnum(Region.@"Sahasrahlas Hut")] = 0x45;
    t[@intFromEnum(Region.@"Cave Shop (Lake Hylia)")] = 0x58;
    t[@intFromEnum(Region.@"Cave Shop (Dark Death Mountain)")] = 0x58;
    t[@intFromEnum(Region.@"Capacity Upgrade")] = 0x5D;
    t[@intFromEnum(Region.@"Blacksmiths Hut")] = 0x64;
    t[@intFromEnum(Region.@"Sick Kids House")] = 0x40;
    t[@intFromEnum(Region.@"Lost Woods Gamble")] = 0x3C;
    t[@intFromEnum(Region.@"Snitch Lady (East)")] = 0x3E;
    t[@intFromEnum(Region.@"Snitch Lady (West)")] = 0x3F;
    t[@intFromEnum(Region.@"Bush Covered House")] = 0x44;
    t[@intFromEnum(Region.@"Tavern (Front)")] = 0x42;
    t[@intFromEnum(Region.@"Light World Bomb Hut")] = 0x4A;
    t[@intFromEnum(Region.@"Kakariko Shop")] = 0x46;
    t[@intFromEnum(Region.@"Cave 45")] = 0x51;
    t[@intFromEnum(Region.@"Graveyard Cave")] = 0x52;
    t[@intFromEnum(Region.@"Checkerboard Cave")] = 0x72;
    t[@intFromEnum(Region.@"Mini Moldorm Cave")] = 0x6C;
    t[@intFromEnum(Region.@"Long Fairy Cave")] = 0x55;
    t[@intFromEnum(Region.@"Good Bee Cave")] = 0x56;
    t[@intFromEnum(Region.@"20 Rupee Cave")] = 0x6F;
    t[@intFromEnum(Region.@"50 Rupee Cave")] = 0x6D;
    t[@intFromEnum(Region.@"Ice Rod Cave")] = 0x84;
    t[@intFromEnum(Region.@"Bonk Rock Cave")] = 0x6E;
    t[@intFromEnum(Region.@"Library")] = 0x49;
    t[@intFromEnum(Region.@"Kakariko Gamble Game")] = 0x67;
    t[@intFromEnum(Region.@"Potion Shop")] = 0x4C;
    t[@intFromEnum(Region.@"Hookshot Fairy")] = 0x50;
    t[@intFromEnum(Region.@"Pyramid Fairy")] = 0x63;
    t[@intFromEnum(Region.@"East Dark World Hint")] = 0x69;
    t[@intFromEnum(Region.@"Palace of Darkness Hint")] = 0x68;
    t[@intFromEnum(Region.@"Big Bomb Shop")] = 0x53;
    t[@intFromEnum(Region.@"Inverted Big Bomb Shop")] = 0x53;
    t[@intFromEnum(Region.@"Village of Outcasts Shop")] = 0x60;
    t[@intFromEnum(Region.@"Dark Lake Hylia Shop")] = 0x60;
    t[@intFromEnum(Region.@"Dark World Lumberjack Shop")] = 0x60;
    t[@intFromEnum(Region.@"Dark World Potion Shop")] = 0x60;
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Spike Cave")] = 0x70;
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Hint")] = 0x6A;
    t[@intFromEnum(Region.@"Hype Cave")] = 0x3D;
    t[@intFromEnum(Region.@"Brewery")] = 0x48;
    t[@intFromEnum(Region.@"C-Shaped House")] = 0x54;
    t[@intFromEnum(Region.@"Chest Game")] = 0x47;
    t[@intFromEnum(Region.@"Dark World Hammer Peg Cave")] = 0x83;
    t[@intFromEnum(Region.@"Red Shield Shop")] = 0x57;
    t[@intFromEnum(Region.@"Dark Sanctuary Hint")] = 0x5A;
    t[@intFromEnum(Region.@"Inverted Dark Sanctuary")] = 0x5A;
    t[@intFromEnum(Region.@"Fortune Teller (Dark)")] = 0x66;
    t[@intFromEnum(Region.@"Archery Game")] = 0x59;
    t[@intFromEnum(Region.@"Mire Shed")] = 0x5F;
    t[@intFromEnum(Region.@"Dark Desert Hint")] = 0x62;
    t[@intFromEnum(Region.@"Spike Cave")] = 0x41;
    t[@intFromEnum(Region.@"Mimic Cave")] = 0x4F;
    t[@intFromEnum(Region.@"Kakariko Well (top)")] = 0x80;
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance")] = 0x7D;
    t[@intFromEnum(Region.@"Bat Cave (right)")] = 0x7E;
    t[@intFromEnum(Region.@"North Fairy Cave")] = 0x7C;
    t[@intFromEnum(Region.@"Lost Woods Hideout (top)")] = 0x7A;
    t[@intFromEnum(Region.@"Lumberjack Tree (top)")] = 0x7F;
    t[@intFromEnum(Region.@"Sewer Drop")] = 0x81;
    t[@intFromEnum(Region.@"Skull Woods Second Section (Drop)")] = 0x79;
    t[@intFromEnum(Region.@"Skull Woods First Section (Left)")] = 0x77;
    t[@intFromEnum(Region.@"Skull Woods First Section (Right)")] = 0x78;
    t[@intFromEnum(Region.@"Skull Woods First Section (Top)")] = 0x76;
    t[@intFromEnum(Region.@"Pyramid")] = 0x7B;
    break :blk t;
};

// ------------------------------------------------- EntranceShuffle.py's lists

pub const Conn = struct { Ent, Region };
/// A cave in a list of them: one exit's name (a str in Python), or a list or
/// tuple of its exits. unbias_some_entrances reorders the lists, not the
/// tuples; connect_mandatory_exits never takes a single name.
pub const CaveDef = struct { kind: enum { str, list, tuple }, e: []const Ent };
pub const ExitPair = struct { Ent, Ent };

pub const LW_Dungeon_Entrances = [_]Ent{ .@"Desert Palace Entrance (South)", .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)", .@"Eastern Palace", .@"Tower of Hera", .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Agahnims Tower" };
pub const LW_Dungeon_Entrances_Must_Exit = [_]Ent{ .@"Desert Palace Entrance (East)" };
pub const DW_Dungeon_Entrances = [_]Ent{ .@"Thieves Town", .@"Skull Woods Final Section", .@"Ice Palace", .@"Misery Mire", .@"Palace of Darkness", .@"Swamp Palace", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)" };
pub const DW_Dungeon_Entrances_Must_Exit = [_]Ent{ .@"Dark Death Mountain Ledge (East)", .@"Turtle Rock Isolated Ledge Entrance" };
pub const Dungeon_Exits_Base = [_]CaveDef{
    .{ .kind = .list, .e = &.{ .@"Desert Palace Exit (South)", .@"Desert Palace Exit (West)", .@"Desert Palace Exit (East)" } },
    .{ .kind = .str, .e = &.{ .@"Desert Palace Exit (North)" } },
    .{ .kind = .str, .e = &.{ .@"Eastern Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Tower of Hera Exit" } },
    .{ .kind = .str, .e = &.{ .@"Thieves Town Exit" } },
    .{ .kind = .str, .e = &.{ .@"Skull Woods Final Section Exit" } },
    .{ .kind = .str, .e = &.{ .@"Ice Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Misery Mire Exit" } },
    .{ .kind = .str, .e = &.{ .@"Palace of Darkness Exit" } },
    .{ .kind = .str, .e = &.{ .@"Swamp Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Agahnims Tower Exit" } },
    .{ .kind = .list, .e = &.{ .@"Turtle Rock Ledge Exit (East)", .@"Turtle Rock Exit (Front)", .@"Turtle Rock Ledge Exit (West)", .@"Turtle Rock Isolated Ledge Exit" } },
};
pub const DW_Entrances_Must_Exit = [_]Ent{ .@"Bumper Cave (Top)", .@"Hookshot Cave Back Entrance" };
pub const Two_Door_Caves_Directional = [_][]const Ent{
    &.{ .@"Bumper Cave (Bottom)", .@"Bumper Cave (Top)" },
    &.{ .@"Hookshot Cave", .@"Hookshot Cave Back Entrance" },
};
pub const Two_Door_Caves = [_][]const Ent{
    &.{ .@"Elder House (East)", .@"Elder House (West)" },
    &.{ .@"Two Brothers House (East)", .@"Two Brothers House (West)" },
    &.{ .@"Superbunny Cave (Bottom)", .@"Superbunny Cave (Top)" },
};
pub const Old_Man_Entrances = [_]Ent{ .@"Old Man Cave (East)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Bottom)" };
pub const Old_Man_House_Base = [_]CaveDef{
    .{ .kind = .list, .e = &.{ .@"Old Man House Exit (Bottom)", .@"Old Man House Exit (Top)" } },
};
pub const Cave_Exits_Base = [_]CaveDef{
    .{ .kind = .list, .e = &.{ .@"Elder House Exit (East)", .@"Elder House Exit (West)" } },
    .{ .kind = .list, .e = &.{ .@"Two Brothers House Exit (East)", .@"Two Brothers House Exit (West)" } },
    .{ .kind = .list, .e = &.{ .@"Death Mountain Return Cave Exit (West)", .@"Death Mountain Return Cave Exit (East)" } },
    .{ .kind = .list, .e = &.{ .@"Fairy Ascension Cave Exit (Bottom)", .@"Fairy Ascension Cave Exit (Top)" } },
    .{ .kind = .list, .e = &.{ .@"Bumper Cave Exit (Top)", .@"Bumper Cave Exit (Bottom)" } },
    .{ .kind = .list, .e = &.{ .@"Hookshot Cave Exit (South)", .@"Hookshot Cave Exit (North)" } },
    .{ .kind = .tuple, .e = &.{ .@"Superbunny Cave Exit (Bottom)", .@"Superbunny Cave Exit (Top)" } },
    .{ .kind = .tuple, .e = &.{ .@"Spiral Cave Exit (Top)", .@"Spiral Cave Exit" } },
};
pub const Cave_Three_Exits_Base = [_]CaveDef{
    .{ .kind = .tuple, .e = &.{ .@"Spectacle Rock Cave Exit (Peak)", .@"Spectacle Rock Cave Exit (Top)", .@"Spectacle Rock Cave Exit" } },
    .{ .kind = .list, .e = &.{ .@"Paradox Cave Exit (Top)", .@"Paradox Cave Exit (Middle)", .@"Paradox Cave Exit (Bottom)" } },
};
pub const LW_Entrances = [_]Ent{ .@"Elder House (East)", .@"Elder House (West)", .@"Two Brothers House (East)", .@"Two Brothers House (West)", .@"Old Man Cave (West)", .@"Old Man House (Bottom)", .@"Death Mountain Return Cave (West)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Spiral Cave (Bottom)" };
pub const DW_Entrances = [_]Ent{ .@"Bumper Cave (Bottom)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave" };
pub const Bomb_Shop_Multi_Cave_Doors = [_]Ent{ .@"Hyrule Castle Entrance (South)", .@"Misery Mire", .@"Thieves Town", .@"Bumper Cave (Bottom)", .@"Swamp Palace", .@"Hyrule Castle Secret Entrance Stairs", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section", .@"Ice Palace", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)", .@"Dark Death Mountain Ledge (East)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave", .@"Ganons Tower", .@"Desert Palace Entrance (South)", .@"Tower of Hera", .@"Two Brothers House (West)", .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Death Mountain Return Cave (West)", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave (Bottom)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Spiral Cave (Bottom)", .@"Palace of Darkness", .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Agahnims Tower", .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)" };
pub const Blacksmith_Multi_Cave_Doors = [_]Ent{ .@"Eastern Palace", .@"Elder House (East)", .@"Elder House (West)", .@"Two Brothers House (East)", .@"Old Man Cave (West)", .@"Sanctuary", .@"Lumberjack Tree Cave", .@"Lost Woods Hideout Stump", .@"North Fairy Cave", .@"Bat Cave Cave", .@"Kakariko Well Cave" };
pub const LW_Single_Cave_Doors = [_]Ent{ .@"Blinds Hideout", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Library", .@"Potion Shop", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Bonk Rock Cave", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Cave 45", .@"Kings Grave", .@"Bonk Fairy (Light)", .@"Hookshot Fairy", .@"Mimic Cave" };
pub const DW_Single_Cave_Doors = [_]Ent{ .@"Bonk Fairy (Dark)", .@"Dark Sanctuary Hint", .@"Dark Lake Hylia Fairy", .@"C-Shaped House", .@"Big Bomb Shop", .@"Dark Death Mountain Fairy", .@"Dark Lake Hylia Shop", .@"Dark World Shop", .@"Red Shield Shop", .@"Mire Shed", .@"East Dark World Hint", .@"Dark Desert Hint", .@"Spike Cave", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Ledge Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark World Potion Shop", .@"Pyramid Fairy", .@"Archery Game", .@"Dark World Lumberjack Shop", .@"Hype Cave", .@"Brewery", .@"Dark Lake Hylia Ledge Hint", .@"Chest Game", .@"Dark Desert Fairy", .@"Dark Lake Hylia Ledge Fairy", .@"Fortune Teller (Dark)", .@"Dark World Hammer Peg Cave" };
pub const Blacksmith_Single_Cave_Doors = [_]Ent{ .@"Blinds Hideout", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Library", .@"Potion Shop", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game" };
pub const Bomb_Shop_Single_Cave_Doors = [_]Ent{ .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Bonk Rock Cave", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Cave 45", .@"Kings Grave", .@"Bonk Fairy (Light)", .@"Hookshot Fairy", .@"East Dark World Hint", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Fairy", .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Red Shield Shop", .@"Dark Sanctuary Hint", .@"Fortune Teller (Dark)", .@"Dark World Shop", .@"Dark World Lumberjack Shop", .@"Dark World Potion Shop", .@"Archery Game", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Fairy", .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Fairy", .@"Mimic Cave", .@"Big Bomb Shop", .@"Dark Lake Hylia Shop" };
pub const Single_Cave_Doors = [_]Ent{ .@"Pyramid Fairy" };
pub const Single_Cave_Targets = [_]Region{ .@"Blinds Hideout", .@"Bonk Fairy (Light)", .@"Lake Hylia Healer Fairy", .@"Swamp Healer Fairy", .@"Desert Healer Fairy", .@"Kings Grave", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Cave 45", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Bonk Rock Cave", .@"Library", .@"Potion Shop", .@"Hookshot Fairy", .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Pyramid Fairy", .@"East Dark World Hint", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Healer Fairy", .@"Dark Lake Hylia Ledge Healer Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Red Shield Shop", .@"Dark Sanctuary Hint", .@"Fortune Teller (Dark)", .@"Village of Outcasts Shop", .@"Dark Lake Hylia Shop", .@"Dark World Lumberjack Shop", .@"Archery Game", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Healer Fairy", .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Healer Fairy", .@"Mimic Cave", .@"Dark World Potion Shop", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Dam" };
pub const Inverted_LW_Dungeon_Entrances = [_]Ent{ .@"Desert Palace Entrance (South)", .@"Eastern Palace", .@"Tower of Hera", .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)" };
pub const Inverted_DW_Dungeon_Entrances = [_]Ent{ .@"Thieves Town", .@"Skull Woods Final Section", .@"Ice Palace", .@"Misery Mire", .@"Palace of Darkness", .@"Swamp Palace", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)", .@"Dark Death Mountain Ledge (East)", .@"Turtle Rock Isolated Ledge Entrance", .@"Inverted Agahnims Tower" };
pub const Inverted_LW_Dungeon_Entrances_Must_Exit = [_]Ent{ .@"Desert Palace Entrance (East)" };
pub const Inverted_Dungeon_Exits_Base = [_]CaveDef{
    .{ .kind = .list, .e = &.{ .@"Desert Palace Exit (South)", .@"Desert Palace Exit (West)", .@"Desert Palace Exit (East)" } },
    .{ .kind = .str, .e = &.{ .@"Desert Palace Exit (North)" } },
    .{ .kind = .str, .e = &.{ .@"Eastern Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Tower of Hera Exit" } },
    .{ .kind = .str, .e = &.{ .@"Thieves Town Exit" } },
    .{ .kind = .str, .e = &.{ .@"Skull Woods Final Section Exit" } },
    .{ .kind = .str, .e = &.{ .@"Ice Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Misery Mire Exit" } },
    .{ .kind = .str, .e = &.{ .@"Palace of Darkness Exit" } },
    .{ .kind = .str, .e = &.{ .@"Swamp Palace Exit" } },
    .{ .kind = .str, .e = &.{ .@"Inverted Agahnims Tower Exit" } },
    .{ .kind = .list, .e = &.{ .@"Turtle Rock Ledge Exit (East)", .@"Turtle Rock Exit (Front)", .@"Turtle Rock Ledge Exit (West)", .@"Turtle Rock Isolated Ledge Exit" } },
};
pub const Inverted_LW_Entrances_Must_Exit = [_]Ent{ .@"Death Mountain Return Cave (West)", .@"Two Brothers House (West)" };
pub const Inverted_Two_Door_Caves_Directional = [_][]const Ent{
    &.{ .@"Old Man Cave (West)", .@"Death Mountain Return Cave (West)" },
    &.{ .@"Two Brothers House (East)", .@"Two Brothers House (West)" },
};
pub const Inverted_Two_Door_Caves = [_][]const Ent{
    &.{ .@"Elder House (East)", .@"Elder House (West)" },
    &.{ .@"Superbunny Cave (Bottom)", .@"Superbunny Cave (Top)" },
    &.{ .@"Hookshot Cave", .@"Hookshot Cave Back Entrance" },
};
pub const Inverted_Old_Man_Entrances = [_]Ent{ .@"Dark Death Mountain Fairy", .@"Spike Cave" };
pub const Inverted_LW_Entrances = [_]Ent{ .@"Elder House (East)", .@"Elder House (West)", .@"Two Brothers House (East)", .@"Old Man Cave (East)", .@"Old Man Cave (West)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Bottom)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Spiral Cave (Bottom)" };
pub const Inverted_DW_Entrances = [_]Ent{ .@"Bumper Cave (Bottom)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave", .@"Hookshot Cave Back Entrance" };
pub const Inverted_Bomb_Shop_Multi_Cave_Doors = [_]Ent{ .@"Hyrule Castle Entrance (South)", .@"Misery Mire", .@"Thieves Town", .@"Bumper Cave (Bottom)", .@"Swamp Palace", .@"Hyrule Castle Secret Entrance Stairs", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section", .@"Ice Palace", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)", .@"Dark Death Mountain Ledge (East)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave", .@"Inverted Agahnims Tower", .@"Desert Palace Entrance (South)", .@"Tower of Hera", .@"Two Brothers House (West)", .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Death Mountain Return Cave (West)", .@"Spectacle Rock Cave Peak", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Spiral Cave (Bottom)", .@"Palace of Darkness", .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Inverted Ganons Tower", .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)" };
pub const Inverted_Blacksmith_Multi_Cave_Doors = [_]Ent{ .@"Eastern Palace", .@"Elder House (East)", .@"Elder House (West)", .@"Two Brothers House (East)", .@"Old Man Cave (West)", .@"Sanctuary", .@"Lumberjack Tree Cave", .@"Lost Woods Hideout Stump", .@"North Fairy Cave", .@"Bat Cave Cave", .@"Kakariko Well Cave" };
pub const Inverted_LW_Single_Cave_Doors = [_]Ent{ .@"Blinds Hideout", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Library", .@"Potion Shop", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Bonk Rock Cave", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Cave 45", .@"Kings Grave", .@"Bonk Fairy (Light)", .@"Hookshot Fairy", .@"Mimic Cave", .@"Inverted Big Bomb Shop" };
pub const Inverted_DW_Single_Cave_Doors = [_]Ent{ .@"Bonk Fairy (Dark)", .@"Inverted Dark Sanctuary", .@"Inverted Links House", .@"Dark Lake Hylia Fairy", .@"C-Shaped House", .@"Bumper Cave (Top)", .@"Dark Lake Hylia Shop", .@"Dark World Shop", .@"Red Shield Shop", .@"Mire Shed", .@"East Dark World Hint", .@"Dark Desert Hint", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Ledge Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark World Potion Shop", .@"Pyramid Fairy", .@"Archery Game", .@"Dark World Lumberjack Shop", .@"Hype Cave", .@"Brewery", .@"Dark Lake Hylia Ledge Hint", .@"Chest Game", .@"Dark Desert Fairy", .@"Dark Lake Hylia Ledge Fairy", .@"Fortune Teller (Dark)", .@"Dark World Hammer Peg Cave" };
pub const Inverted_Bomb_Shop_Single_Cave_Doors = [_]Ent{ .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Bonk Rock Cave", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Cave 45", .@"Kings Grave", .@"Bonk Fairy (Light)", .@"Hookshot Fairy", .@"East Dark World Hint", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Fairy", .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Red Shield Shop", .@"Inverted Dark Sanctuary", .@"Fortune Teller (Dark)", .@"Dark World Shop", .@"Dark World Lumberjack Shop", .@"Dark World Potion Shop", .@"Archery Game", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Fairy", .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Bumper Cave (Top)", .@"Mimic Cave", .@"Dark Lake Hylia Shop", .@"Inverted Links House" };
pub const Inverted_Blacksmith_Single_Cave_Doors = [_]Ent{ .@"Blinds Hideout", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Library", .@"Potion Shop", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Inverted Big Bomb Shop" };
pub const Inverted_Single_Cave_Targets = [_]Region{ .@"Blinds Hideout", .@"Bonk Fairy (Light)", .@"Lake Hylia Healer Fairy", .@"Swamp Healer Fairy", .@"Desert Healer Fairy", .@"Kings Grave", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Cave 45", .@"Graveyard Cave", .@"Checkerboard Cave", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Bonk Rock Cave", .@"Library", .@"Potion Shop", .@"Hookshot Fairy", .@"Waterfall of Wishing", .@"Capacity Upgrade", .@"Pyramid Fairy", .@"East Dark World Hint", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Healer Fairy", .@"Dark Lake Hylia Ledge Healer Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Red Shield Shop", .@"Fortune Teller (Dark)", .@"Village of Outcasts Shop", .@"Dark Lake Hylia Shop", .@"Dark World Lumberjack Shop", .@"Archery Game", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Healer Fairy", .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Healer Fairy", .@"Mimic Cave", .@"Dark World Potion Shop", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Kakariko Gamble Game", .@"Dam" };
pub const Inverted_Dark_Sanctuary_Doors = [_]Ent{ .@"Inverted Dark Sanctuary", .@"Fortune Teller (Dark)", .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Lumberjack Shop", .@"Red Shield Shop", .@"Bumper Cave (Bottom)", .@"Bumper Cave (Top)", .@"Thieves Town" };
pub const Isolated_LH_Doors = [_]Ent{ .@"Kings Grave", .@"Waterfall of Wishing", .@"Desert Palace Entrance (South)", .@"Desert Palace Entrance (North)", .@"Capacity Upgrade", .@"Ice Palace", .@"Skull Woods Final Section", .@"Dark World Hammer Peg Cave", .@"Turtle Rock Isolated Ledge Entrance" };
pub const Must_Exit_Invalid_Connections = [_]struct { Ent, []const Ent }{
    .{ .@"Dark Death Mountain Ledge (East)", &.{ .@"Dark Death Mountain Ledge (West)", .@"Mimic Cave" } },
    .{ .@"Dark Death Mountain Ledge (West)", &.{ .@"Dark Death Mountain Ledge (East)", .@"Mimic Cave" } },
    .{ .@"Mimic Cave", &.{ .@"Dark Death Mountain Ledge (East)", .@"Dark Death Mountain Ledge (West)" } },
    .{ .@"Bumper Cave (Top)", &.{ .@"Death Mountain Return Cave (West)" } },
    .{ .@"Death Mountain Return Cave (West)", &.{ .@"Bumper Cave (Top)" } },
    .{ .@"Skull Woods Second Section Door (West)", &.{ .@"Skull Woods Final Section" } },
    .{ .@"Skull Woods Final Section", &.{ .@"Skull Woods Second Section Door (West)" } },
};
pub const Inverted_Must_Exit_Invalid_Connections = [_]struct { Ent, []const Ent }{
    .{ .@"Bumper Cave (Top)", &.{ .@"Death Mountain Return Cave (West)" } },
    .{ .@"Death Mountain Return Cave (West)", &.{ .@"Bumper Cave (Top)" } },
    .{ .@"Desert Palace Entrance (North)", &.{ .@"Desert Palace Entrance (West)" } },
    .{ .@"Desert Palace Entrance (West)", &.{ .@"Desert Palace Entrance (North)" } },
    .{ .@"Inverted Ganons Tower", &.{ .@"Hyrule Castle Entrance (East)", .@"Hyrule Castle Entrance (West)" } },
    .{ .@"Hyrule Castle Entrance (West)", &.{ .@"Hyrule Castle Entrance (East)", .@"Inverted Ganons Tower" } },
    .{ .@"Hyrule Castle Entrance (East)", &.{ .@"Hyrule Castle Entrance (West)", .@"Inverted Ganons Tower" } },
};
pub const mandatory_connections = [_]Conn{
    .{ .@"Lake Hylia Central Island Pier", .@"Lake Hylia Central Island" },
    .{ .@"Lake Hylia Central Island Teleporter", .@"Dark Lake Hylia Central Island" },
    .{ .@"Zoras River", .@"Zoras River" },
    .{ .@"Kings Grave Outer Rocks", .@"Kings Grave Area" },
    .{ .@"Kings Grave Inner Rocks", .@"Light World" },
    .{ .@"Kings Grave Mirror Spot", .@"Kings Grave Area" },
    .{ .@"Kakariko Well (top to bottom)", .@"Kakariko Well (bottom)" },
    .{ .@"Master Sword Meadow", .@"Master Sword Meadow" },
    .{ .@"Hobo Bridge", .@"Hobo Bridge" },
    .{ .@"Desert Palace East Wing", .@"Desert Palace East" },
    .{ .@"Bat Cave Drop Ledge", .@"Bat Cave Drop Ledge" },
    .{ .@"Bat Cave Door", .@"Bat Cave (left)" },
    .{ .@"Lost Woods Hideout (top to bottom)", .@"Lost Woods Hideout (bottom)" },
    .{ .@"Lumberjack Tree (top to bottom)", .@"Lumberjack Tree (bottom)" },
    .{ .@"Desert Palace Stairs", .@"Desert Palace Stairs" },
    .{ .@"Desert Palace Stairs Drop", .@"Light World" },
    .{ .@"Desert Palace Entrance (North) Rocks", .@"Desert Palace Entrance (North) Spot" },
    .{ .@"Desert Ledge Return Rocks", .@"Desert Ledge" },
    .{ .@"Hyrule Castle Ledge Courtyard Drop", .@"Hyrule Castle Courtyard" },
    .{ .@"Hyrule Castle Main Gate", .@"Hyrule Castle Courtyard" },
    .{ .@"Throne Room", .@"Sewers (Dark)" },
    .{ .@"Sewers Door", .@"Sewers" },
    .{ .@"Sanctuary Push Door", .@"Sanctuary" },
    .{ .@"Sewer Drop", .@"Sewers" },
    .{ .@"Sewers Back Door", .@"Sewers (Dark)" },
    .{ .@"Agahnim 1", .@"Agahnim 1" },
    .{ .@"Flute Spot 1", .@"Death Mountain" },
    .{ .@"Death Mountain Entrance Rock", .@"Death Mountain Entrance" },
    .{ .@"Death Mountain Entrance Drop", .@"Light World" },
    .{ .@"Spectacle Rock Cave Drop", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Spectacle Rock Cave Peak Drop", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Death Mountain Return Ledge Drop", .@"Light World" },
    .{ .@"Old Man House Front to Back", .@"Old Man House Back" },
    .{ .@"Old Man House Back to Front", .@"Old Man House" },
    .{ .@"Broken Bridge (West)", .@"East Death Mountain (Bottom)" },
    .{ .@"Broken Bridge (East)", .@"Death Mountain" },
    .{ .@"East Death Mountain Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave Ledge Access", .@"Spiral Cave Ledge" },
    .{ .@"Spiral Cave Ledge Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave (top to bottom)", .@"Spiral Cave (Bottom)" },
    .{ .@"East Death Mountain (Top)", .@"East Death Mountain (Top)" },
    .{ .@"Death Mountain (Top)", .@"Death Mountain (Top)" },
    .{ .@"Death Mountain Drop", .@"Death Mountain" },
    .{ .@"Spectacle Rock Drop", .@"Death Mountain (Top)" },
    .{ .@"Tower of Hera Small Key Door", .@"Tower of Hera (Basement)" },
    .{ .@"Tower of Hera Big Key Door", .@"Tower of Hera (Top)" },
    .{ .@"Top of Pyramid", .@"East Dark World" },
    .{ .@"Dark Lake Hylia Drop (East)", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Drop (South)", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Teleporter", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Ledge", .@"Dark Lake Hylia Ledge" },
    .{ .@"Dark Lake Hylia Ledge Drop", .@"Dark Lake Hylia" },
    .{ .@"East Dark World Pier", .@"East Dark World" },
    .{ .@"Lake Hylia Island Mirror Spot", .@"Lake Hylia Island" },
    .{ .@"Lake Hylia Central Island Mirror Spot", .@"Lake Hylia Central Island" },
    .{ .@"Hyrule Castle Ledge Mirror Spot", .@"Hyrule Castle Ledge" },
    .{ .@"South Dark World Bridge", .@"South Dark World" },
    .{ .@"East Dark World Bridge", .@"East Dark World" },
    .{ .@"Maze Race Mirror Spot", .@"Maze Race Ledge" },
    .{ .@"Village of Outcasts Heavy Rock", .@"West Dark World" },
    .{ .@"Village of Outcasts Drop", .@"South Dark World" },
    .{ .@"Village of Outcasts Eastern Rocks", .@"Hammer Peg Area" },
    .{ .@"Village of Outcasts Pegs", .@"Dark Grassy Lawn" },
    .{ .@"Peg Area Rocks", .@"West Dark World" },
    .{ .@"Grassy Lawn Pegs", .@"West Dark World" },
    .{ .@"Bat Cave Drop Ledge Mirror Spot", .@"Bat Cave Drop Ledge" },
    .{ .@"East Dark World River Pier", .@"East Dark World" },
    .{ .@"West Dark World Gap", .@"West Dark World" },
    .{ .@"East Dark World Broken Bridge Pass", .@"East Dark World" },
    .{ .@"Northeast Dark World Broken Bridge Pass", .@"Northeast Dark World" },
    .{ .@"Bumper Cave Entrance Rock", .@"Bumper Cave Entrance" },
    .{ .@"Bumper Cave Entrance Drop", .@"West Dark World" },
    .{ .@"Bumper Cave Entrance Mirror Spot", .@"Death Mountain Entrance" },
    .{ .@"Bumper Cave Ledge Drop", .@"West Dark World" },
    .{ .@"Bumper Cave Ledge Mirror Spot", .@"Death Mountain Return Ledge" },
    .{ .@"Skull Woods Forest", .@"Skull Woods Forest" },
    .{ .@"Desert Ledge Mirror Spot", .@"Desert Ledge" },
    .{ .@"Desert Ledge (Northeast) Mirror Spot", .@"Desert Ledge (Northeast)" },
    .{ .@"Desert Palace Entrance (North) Mirror Spot", .@"Desert Palace Entrance (North) Spot" },
    .{ .@"Dark Desert Teleporter", .@"Dark Desert" },
    .{ .@"Desert Palace Stairs Mirror Spot", .@"Desert Palace Stairs" },
    .{ .@"East Hyrule Teleporter", .@"East Dark World" },
    .{ .@"South Hyrule Teleporter", .@"South Dark World" },
    .{ .@"Kakariko Teleporter", .@"West Dark World" },
    .{ .@"Death Mountain Teleporter", .@"Dark Death Mountain (West Bottom)" },
    .{ .@"Paradox Cave Push Block Reverse", .@"Paradox Cave Chest Area" },
    .{ .@"Paradox Cave Push Block", .@"Paradox Cave Front" },
    .{ .@"Paradox Cave Bomb Jump", .@"Paradox Cave" },
    .{ .@"Paradox Cave Drop", .@"Paradox Cave Chest Area" },
    .{ .@"Light World Death Mountain Shop", .@"Light World Death Mountain Shop" },
    .{ .@"Fairy Ascension Rocks", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Mirror Spot", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Fairy Ascension Ledge Drop", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Ledge", .@"Fairy Ascension Ledge" },
    .{ .@"Fairy Ascension Cave Climb", .@"Fairy Ascension Cave (Top)" },
    .{ .@"Fairy Ascension Cave Pots", .@"Fairy Ascension Cave (Bottom)" },
    .{ .@"Fairy Ascension Cave Drop", .@"Fairy Ascension Cave (Drop)" },
    .{ .@"Spectacle Rock Mirror Spot", .@"Spectacle Rock" },
    .{ .@"Dark Death Mountain Drop (East)", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Dark Death Mountain Drop (West)", .@"Dark Death Mountain (West Bottom)" },
    .{ .@"East Death Mountain (Top) Mirror Spot", .@"East Death Mountain (Top)" },
    .{ .@"Turtle Rock Teleporter", .@"Turtle Rock (Top)" },
    .{ .@"Turtle Rock Drop", .@"Dark Death Mountain (Top)" },
    .{ .@"Floating Island Drop", .@"Dark Death Mountain (Top)" },
    .{ .@"Floating Island Mirror Spot", .@"Death Mountain Floating Island (Light World)" },
    .{ .@"East Death Mountain Teleporter", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Isolated Ledge Mirror Spot", .@"Fairy Ascension Ledge" },
    .{ .@"Spiral Cave Mirror Spot", .@"Spiral Cave Ledge" },
    .{ .@"Mimic Cave Mirror Spot", .@"Mimic Cave Ledge" },
    .{ .@"Cave 45 Mirror Spot", .@"Cave 45 Ledge" },
    .{ .@"Graveyard Ledge Mirror Spot", .@"Graveyard Ledge" },
    .{ .@"Swamp Palace Moat", .@"Swamp Palace (First Room)" },
    .{ .@"Swamp Palace Small Key Door", .@"Swamp Palace (Starting Area)" },
    .{ .@"Swamp Palace (Center)", .@"Swamp Palace (Center)" },
    .{ .@"Swamp Palace (North)", .@"Swamp Palace (North)" },
    .{ .@"Thieves Town Big Key Door", .@"Thieves Town (Deep)" },
    .{ .@"Skull Woods Torch Room", .@"Skull Woods Final Section (Mothula)" },
    .{ .@"Skull Woods First Section Bomb Jump", .@"Skull Woods First Section (Top)" },
    .{ .@"Skull Woods First Section South Door", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section West Door", .@"Skull Woods First Section (Left)" },
    .{ .@"Skull Woods First Section (Right) North Door", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section (Left) Door to Right", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section (Left) Door to Exit", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section (Top) One-Way Path", .@"Skull Woods First Section" },
    .{ .@"Skull Woods Second Section (Drop)", .@"Skull Woods Second Section" },
    .{ .@"Blind Fight", .@"Blind Fight" },
    .{ .@"Desert Palace Pots (Outer)", .@"Desert Palace Main (Inner)" },
    .{ .@"Desert Palace Pots (Inner)", .@"Desert Palace Main (Outer)" },
    .{ .@"Ice Palace Entrance Room", .@"Ice Palace (Main)" },
    .{ .@"Ice Palace (East)", .@"Ice Palace (East)" },
    .{ .@"Ice Palace (East Top)", .@"Ice Palace (East Top)" },
    .{ .@"Ice Palace (Kholdstare)", .@"Ice Palace (Kholdstare)" },
    .{ .@"Misery Mire Entrance Gap", .@"Misery Mire (Main)" },
    .{ .@"Misery Mire (West)", .@"Misery Mire (West)" },
    .{ .@"Misery Mire Big Key Door", .@"Misery Mire (Final Area)" },
    .{ .@"Misery Mire (Vitreous)", .@"Misery Mire (Vitreous)" },
    .{ .@"Turtle Rock Entrance Gap", .@"Turtle Rock (First Section)" },
    .{ .@"Turtle Rock Entrance Gap Reverse", .@"Turtle Rock (Entrance)" },
    .{ .@"Turtle Rock Pokey Room", .@"Turtle Rock (Chain Chomp Room)" },
    .{ .@"Turtle Rock (Chain Chomp Room) (North)", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock (Chain Chomp Room) (South)", .@"Turtle Rock (First Section)" },
    .{ .@"Turtle Rock Chain Chomp Staircase", .@"Turtle Rock (Chain Chomp Room)" },
    .{ .@"Turtle Rock (Big Chest) (North)", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock Big Key Door", .@"Turtle Rock (Crystaroller Room)" },
    .{ .@"Turtle Rock Big Key Door Reverse", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock Dark Room Staircase", .@"Turtle Rock (Dark Room)" },
    .{ .@"Turtle Rock (Dark Room) (North)", .@"Turtle Rock (Crystaroller Room)" },
    .{ .@"Turtle Rock (Dark Room) (South)", .@"Turtle Rock (Eye Bridge)" },
    .{ .@"Turtle Rock Dark Room (South)", .@"Turtle Rock (Dark Room)" },
    .{ .@"Turtle Rock (Trinexx)", .@"Turtle Rock (Trinexx)" },
    .{ .@"Palace of Darkness Bridge Room", .@"Palace of Darkness (Center)" },
    .{ .@"Palace of Darkness Bonk Wall", .@"Palace of Darkness (Bonk Section)" },
    .{ .@"Palace of Darkness Big Key Chest Staircase", .@"Palace of Darkness (Big Key Chest)" },
    .{ .@"Palace of Darkness (North)", .@"Palace of Darkness (North)" },
    .{ .@"Palace of Darkness Big Key Door", .@"Palace of Darkness (Final Section)" },
    .{ .@"Palace of Darkness Hammer Peg Drop", .@"Palace of Darkness (Center)" },
    .{ .@"Palace of Darkness Spike Statue Room Door", .@"Palace of Darkness (Harmless Hellway)" },
    .{ .@"Palace of Darkness Maze Door", .@"Palace of Darkness (Maze)" },
    .{ .@"Ganons Tower (Tile Room)", .@"Ganons Tower (Tile Room)" },
    .{ .@"Ganons Tower (Tile Room) Key Door", .@"Ganons Tower (Compass Room)" },
    .{ .@"Ganons Tower (Bottom) (East)", .@"Ganons Tower (Bottom)" },
    .{ .@"Ganons Tower (Hookshot Room)", .@"Ganons Tower (Hookshot Room)" },
    .{ .@"Ganons Tower (Map Room)", .@"Ganons Tower (Map Room)" },
    .{ .@"Ganons Tower (Double Switch Room)", .@"Ganons Tower (Firesnake Room)" },
    .{ .@"Ganons Tower (Firesnake Room)", .@"Ganons Tower (Teleport Room)" },
    .{ .@"Ganons Tower (Bottom) (West)", .@"Ganons Tower (Bottom)" },
    .{ .@"Ganons Tower Big Key Door", .@"Ganons Tower (Top)" },
    .{ .@"Ganons Tower Torch Rooms", .@"Ganons Tower (Before Moldorm)" },
    .{ .@"Ganons Tower Moldorm Door", .@"Ganons Tower (Moldorm)" },
    .{ .@"Ganons Tower Moldorm Gap", .@"Agahnim 2" },
    .{ .@"Ganon Drop", .@"Bottom of Pyramid" },
    .{ .@"Pyramid Drop", .@"East Dark World" },
};
pub const inverted_mandatory_connections = [_]Conn{
    .{ .@"Lake Hylia Central Island Pier", .@"Lake Hylia Central Island" },
    .{ .@"Lake Hylia Island Pier", .@"Lake Hylia Island" },
    .{ .@"Lake Hylia Warp", .@"Northeast Light World" },
    .{ .@"Northeast Light World Warp", .@"Light World" },
    .{ .@"Zoras River", .@"Zoras River" },
    .{ .@"Kings Grave Outer Rocks", .@"Kings Grave Area" },
    .{ .@"Kings Grave Inner Rocks", .@"Light World" },
    .{ .@"Kakariko Well (top to bottom)", .@"Kakariko Well (bottom)" },
    .{ .@"Master Sword Meadow", .@"Master Sword Meadow" },
    .{ .@"Hobo Bridge", .@"Hobo Bridge" },
    .{ .@"Desert Palace East Wing", .@"Desert Palace East" },
    .{ .@"Bat Cave Drop Ledge", .@"Bat Cave Drop Ledge" },
    .{ .@"Bat Cave Door", .@"Bat Cave (left)" },
    .{ .@"Lost Woods Hideout (top to bottom)", .@"Lost Woods Hideout (bottom)" },
    .{ .@"Lumberjack Tree (top to bottom)", .@"Lumberjack Tree (bottom)" },
    .{ .@"Desert Palace Stairs", .@"Desert Palace Stairs" },
    .{ .@"Desert Palace Stairs Drop", .@"Light World" },
    .{ .@"Desert Palace Entrance (North) Rocks", .@"Desert Palace Entrance (North) Spot" },
    .{ .@"Desert Ledge Return Rocks", .@"Desert Ledge" },
    .{ .@"Throne Room", .@"Sewers (Dark)" },
    .{ .@"Sewers Door", .@"Sewers" },
    .{ .@"Sanctuary Push Door", .@"Sanctuary" },
    .{ .@"Sewer Drop", .@"Sewers" },
    .{ .@"Sewers Back Door", .@"Sewers (Dark)" },
    .{ .@"Agahnim 1", .@"Agahnim 1" },
    .{ .@"Death Mountain Entrance Rock", .@"Death Mountain Entrance" },
    .{ .@"Death Mountain Entrance Drop", .@"Light World" },
    .{ .@"Spectacle Rock Cave Drop", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Spectacle Rock Cave Peak Drop", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Death Mountain Return Ledge Drop", .@"Light World" },
    .{ .@"Old Man House Front to Back", .@"Old Man House Back" },
    .{ .@"Old Man House Back to Front", .@"Old Man House" },
    .{ .@"Broken Bridge (West)", .@"East Death Mountain (Bottom)" },
    .{ .@"Broken Bridge (East)", .@"Death Mountain" },
    .{ .@"East Death Mountain Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave Ledge Access", .@"Spiral Cave Ledge" },
    .{ .@"Spiral Cave Ledge Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave (top to bottom)", .@"Spiral Cave (Bottom)" },
    .{ .@"East Death Mountain (Top)", .@"East Death Mountain (Top)" },
    .{ .@"Death Mountain (Top)", .@"Death Mountain (Top)" },
    .{ .@"Death Mountain Drop", .@"Death Mountain" },
    .{ .@"Tower of Hera Small Key Door", .@"Tower of Hera (Basement)" },
    .{ .@"Tower of Hera Big Key Door", .@"Tower of Hera (Top)" },
    .{ .@"Dark Lake Hylia Drop (East)", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Drop (South)", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Teleporter", .@"Dark Lake Hylia" },
    .{ .@"Dark Lake Hylia Ledge Pier", .@"Dark Lake Hylia Ledge" },
    .{ .@"Dark Lake Hylia Ledge Drop", .@"Dark Lake Hylia" },
    .{ .@"East Dark World Pier", .@"East Dark World" },
    .{ .@"South Dark World Bridge", .@"South Dark World" },
    .{ .@"East Dark World Bridge", .@"East Dark World" },
    .{ .@"Village of Outcasts Heavy Rock", .@"West Dark World" },
    .{ .@"Village of Outcasts Drop", .@"South Dark World" },
    .{ .@"Village of Outcasts Eastern Rocks", .@"Hammer Peg Area" },
    .{ .@"Village of Outcasts Pegs", .@"Dark Grassy Lawn" },
    .{ .@"Peg Area Rocks", .@"West Dark World" },
    .{ .@"Grassy Lawn Pegs", .@"West Dark World" },
    .{ .@"East Dark World River Pier", .@"Northeast Dark World" },
    .{ .@"West Dark World Gap", .@"West Dark World" },
    .{ .@"East Dark World Broken Bridge Pass", .@"East Dark World" },
    .{ .@"Northeast Dark World Broken Bridge Pass", .@"Northeast Dark World" },
    .{ .@"Bumper Cave Entrance Rock", .@"Bumper Cave Entrance" },
    .{ .@"Bumper Cave Entrance Drop", .@"West Dark World" },
    .{ .@"Bumper Cave Ledge Drop", .@"West Dark World" },
    .{ .@"Skull Woods Forest", .@"Skull Woods Forest" },
    .{ .@"Paradox Cave Push Block Reverse", .@"Paradox Cave Chest Area" },
    .{ .@"Paradox Cave Push Block", .@"Paradox Cave Front" },
    .{ .@"Paradox Cave Bomb Jump", .@"Paradox Cave" },
    .{ .@"Paradox Cave Drop", .@"Paradox Cave Chest Area" },
    .{ .@"Light World Death Mountain Shop", .@"Light World Death Mountain Shop" },
    .{ .@"Fairy Ascension Rocks", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Fairy Ascension Ledge Drop", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Ledge Access", .@"Fairy Ascension Ledge" },
    .{ .@"Fairy Ascension Cave Climb", .@"Fairy Ascension Cave (Top)" },
    .{ .@"Fairy Ascension Cave Pots", .@"Fairy Ascension Cave (Bottom)" },
    .{ .@"Fairy Ascension Cave Drop", .@"Fairy Ascension Cave (Drop)" },
    .{ .@"Dark Death Mountain Drop (East)", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Swamp Palace Moat", .@"Swamp Palace (First Room)" },
    .{ .@"Swamp Palace Small Key Door", .@"Swamp Palace (Starting Area)" },
    .{ .@"Swamp Palace (Center)", .@"Swamp Palace (Center)" },
    .{ .@"Swamp Palace (North)", .@"Swamp Palace (North)" },
    .{ .@"Thieves Town Big Key Door", .@"Thieves Town (Deep)" },
    .{ .@"Skull Woods Torch Room", .@"Skull Woods Final Section (Mothula)" },
    .{ .@"Skull Woods First Section Bomb Jump", .@"Skull Woods First Section (Top)" },
    .{ .@"Skull Woods First Section South Door", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section West Door", .@"Skull Woods First Section (Left)" },
    .{ .@"Skull Woods First Section (Right) North Door", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section (Left) Door to Right", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section (Left) Door to Exit", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section (Top) One-Way Path", .@"Skull Woods First Section" },
    .{ .@"Skull Woods Second Section (Drop)", .@"Skull Woods Second Section" },
    .{ .@"Blind Fight", .@"Blind Fight" },
    .{ .@"Desert Palace Pots (Outer)", .@"Desert Palace Main (Inner)" },
    .{ .@"Desert Palace Pots (Inner)", .@"Desert Palace Main (Outer)" },
    .{ .@"Ice Palace Entrance Room", .@"Ice Palace (Main)" },
    .{ .@"Ice Palace (East)", .@"Ice Palace (East)" },
    .{ .@"Ice Palace (East Top)", .@"Ice Palace (East Top)" },
    .{ .@"Ice Palace (Kholdstare)", .@"Ice Palace (Kholdstare)" },
    .{ .@"Misery Mire Entrance Gap", .@"Misery Mire (Main)" },
    .{ .@"Misery Mire (West)", .@"Misery Mire (West)" },
    .{ .@"Misery Mire Big Key Door", .@"Misery Mire (Final Area)" },
    .{ .@"Misery Mire (Vitreous)", .@"Misery Mire (Vitreous)" },
    .{ .@"Turtle Rock Entrance Gap", .@"Turtle Rock (First Section)" },
    .{ .@"Turtle Rock Entrance Gap Reverse", .@"Turtle Rock (Entrance)" },
    .{ .@"Turtle Rock Pokey Room", .@"Turtle Rock (Chain Chomp Room)" },
    .{ .@"Turtle Rock (Chain Chomp Room) (North)", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock (Chain Chomp Room) (South)", .@"Turtle Rock (First Section)" },
    .{ .@"Turtle Rock Chain Chomp Staircase", .@"Turtle Rock (Chain Chomp Room)" },
    .{ .@"Turtle Rock (Big Chest) (North)", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock Big Key Door", .@"Turtle Rock (Crystaroller Room)" },
    .{ .@"Turtle Rock Big Key Door Reverse", .@"Turtle Rock (Second Section)" },
    .{ .@"Turtle Rock Dark Room Staircase", .@"Turtle Rock (Dark Room)" },
    .{ .@"Turtle Rock (Dark Room) (North)", .@"Turtle Rock (Crystaroller Room)" },
    .{ .@"Turtle Rock (Dark Room) (South)", .@"Turtle Rock (Eye Bridge)" },
    .{ .@"Turtle Rock Dark Room (South)", .@"Turtle Rock (Dark Room)" },
    .{ .@"Turtle Rock (Trinexx)", .@"Turtle Rock (Trinexx)" },
    .{ .@"Palace of Darkness Bridge Room", .@"Palace of Darkness (Center)" },
    .{ .@"Palace of Darkness Bonk Wall", .@"Palace of Darkness (Bonk Section)" },
    .{ .@"Palace of Darkness Big Key Chest Staircase", .@"Palace of Darkness (Big Key Chest)" },
    .{ .@"Palace of Darkness (North)", .@"Palace of Darkness (North)" },
    .{ .@"Palace of Darkness Big Key Door", .@"Palace of Darkness (Final Section)" },
    .{ .@"Palace of Darkness Hammer Peg Drop", .@"Palace of Darkness (Center)" },
    .{ .@"Palace of Darkness Spike Statue Room Door", .@"Palace of Darkness (Harmless Hellway)" },
    .{ .@"Palace of Darkness Maze Door", .@"Palace of Darkness (Maze)" },
    .{ .@"Ganons Tower (Tile Room)", .@"Ganons Tower (Tile Room)" },
    .{ .@"Ganons Tower (Tile Room) Key Door", .@"Ganons Tower (Compass Room)" },
    .{ .@"Ganons Tower (Bottom) (East)", .@"Ganons Tower (Bottom)" },
    .{ .@"Ganons Tower (Hookshot Room)", .@"Ganons Tower (Hookshot Room)" },
    .{ .@"Ganons Tower (Map Room)", .@"Ganons Tower (Map Room)" },
    .{ .@"Ganons Tower (Double Switch Room)", .@"Ganons Tower (Firesnake Room)" },
    .{ .@"Ganons Tower (Firesnake Room)", .@"Ganons Tower (Teleport Room)" },
    .{ .@"Ganons Tower (Bottom) (West)", .@"Ganons Tower (Bottom)" },
    .{ .@"Ganons Tower Big Key Door", .@"Ganons Tower (Top)" },
    .{ .@"Ganons Tower Torch Rooms", .@"Ganons Tower (Before Moldorm)" },
    .{ .@"Ganons Tower Moldorm Door", .@"Ganons Tower (Moldorm)" },
    .{ .@"Ganons Tower Moldorm Gap", .@"Agahnim 2" },
    .{ .@"Ganon Drop", .@"Bottom of Pyramid" },
    .{ .@"Pyramid Drop", .@"East Dark World" },
    .{ .@"Post Aga Teleporter", .@"Light World" },
    .{ .@"Secret Passage Inner Bushes", .@"Light World" },
    .{ .@"Secret Passage Outer Bushes", .@"Hyrule Castle Secret Entrance Area" },
    .{ .@"Potion Shop Inner Bushes", .@"Light World" },
    .{ .@"Potion Shop Outer Bushes", .@"Potion Shop Area" },
    .{ .@"Potion Shop Inner Rock", .@"Northeast Light World" },
    .{ .@"Potion Shop Outer Rock", .@"Potion Shop Area" },
    .{ .@"Potion Shop River Drop", .@"River" },
    .{ .@"Graveyard Cave Inner Bushes", .@"Light World" },
    .{ .@"Graveyard Cave Outer Bushes", .@"Graveyard Cave Area" },
    .{ .@"Graveyard Cave Mirror Spot", .@"West Dark World" },
    .{ .@"Light World River Drop", .@"River" },
    .{ .@"Light World Pier", .@"Light World" },
    .{ .@"Potion Shop Pier", .@"Potion Shop Area" },
    .{ .@"Hyrule Castle Ledge Courtyard Drop", .@"Light World" },
    .{ .@"Mimic Cave Ledge Access", .@"Mimic Cave Ledge" },
    .{ .@"Mimic Cave Ledge Drop", .@"East Death Mountain (Bottom)" },
    .{ .@"Turtle Rock Tail Drop", .@"Turtle Rock (Top)" },
    .{ .@"Turtle Rock Drop", .@"Dark Death Mountain" },
    .{ .@"Desert Ledge Drop", .@"Light World" },
    .{ .@"Floating Island Drop", .@"Dark Death Mountain" },
    .{ .@"Dark Lake Hylia Central Island Teleporter", .@"Lake Hylia Central Island" },
    .{ .@"Dark Desert Teleporter", .@"Light World" },
    .{ .@"East Dark World Teleporter", .@"Light World" },
    .{ .@"South Dark World Teleporter", .@"Light World" },
    .{ .@"West Dark World Teleporter", .@"Light World" },
    .{ .@"Dark Death Mountain Teleporter (West)", .@"Death Mountain" },
    .{ .@"Dark Death Mountain Teleporter (East)", .@"East Death Mountain (Top)" },
    .{ .@"Dark Death Mountain Teleporter (East Bottom)", .@"East Death Mountain (Bottom)" },
    .{ .@"Mire Mirror Spot", .@"Dark Desert" },
    .{ .@"Dark Desert Drop", .@"Dark Desert" },
    .{ .@"Desert Palace Stairs Mirror Spot", .@"Dark Desert" },
    .{ .@"Desert Palace North Mirror Spot", .@"Dark Desert" },
    .{ .@"Maze Race Mirror Spot", .@"West Dark World" },
    .{ .@"Lake Hylia Central Island Mirror Spot", .@"Dark Lake Hylia" },
    .{ .@"Hammer Peg Area Mirror Spot", .@"Hammer Peg Area" },
    .{ .@"Bumper Cave Ledge Mirror Spot", .@"Bumper Cave Ledge" },
    .{ .@"Bumper Cave Entrance Mirror Spot", .@"Bumper Cave Entrance" },
    .{ .@"Death Mountain Mirror Spot", .@"Dark Death Mountain" },
    .{ .@"East Death Mountain Mirror Spot (Top)", .@"Dark Death Mountain" },
    .{ .@"East Death Mountain Mirror Spot (Bottom)", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Death Mountain (Top) Mirror Spot", .@"Dark Death Mountain" },
    .{ .@"Dark Death Mountain Ledge Mirror Spot (East)", .@"Dark Death Mountain Ledge" },
    .{ .@"Dark Death Mountain Ledge Mirror Spot (West)", .@"Dark Death Mountain Ledge" },
    .{ .@"Floating Island Mirror Spot", .@"Death Mountain Floating Island (Dark World)" },
    .{ .@"Laser Bridge Mirror Spot", .@"Dark Death Mountain Isolated Ledge" },
    .{ .@"East Dark World Mirror Spot", .@"East Dark World" },
    .{ .@"West Dark World Mirror Spot", .@"West Dark World" },
    .{ .@"South Dark World Mirror Spot", .@"South Dark World" },
    .{ .@"Potion Shop Mirror Spot", .@"Northeast Dark World" },
    .{ .@"Northeast Dark World Mirror Spot", .@"Northeast Dark World" },
    .{ .@"Shopping Mall Mirror Spot", .@"Dark Lake Hylia Ledge" },
    .{ .@"Skull Woods Mirror Spot", .@"Skull Woods Forest (West)" },
    .{ .@"DDM Flute", .@"The Sky" },
    .{ .@"DDM Landing", .@"Dark Death Mountain" },
    .{ .@"NEDW Flute", .@"The Sky" },
    .{ .@"NEDW Landing", .@"Northeast Dark World" },
    .{ .@"WDW Flute", .@"The Sky" },
    .{ .@"WDW Landing", .@"West Dark World" },
    .{ .@"SDW Flute", .@"The Sky" },
    .{ .@"SDW Landing", .@"South Dark World" },
    .{ .@"EDW Flute", .@"The Sky" },
    .{ .@"EDW Landing", .@"East Dark World" },
    .{ .@"DLHL Flute", .@"The Sky" },
    .{ .@"DLHL Landing", .@"Dark Lake Hylia Ledge" },
    .{ .@"DD Flute", .@"The Sky" },
    .{ .@"DD Landing", .@"Dark Desert Ledge" },
    .{ .@"EDDM Flute", .@"The Sky" },
    .{ .@"Dark Grassy Lawn Flute", .@"The Sky" },
    .{ .@"Hammer Peg Area Flute", .@"The Sky" },
    .{ .@"Chris Houlihan Room Exit", .@"Pyramid Ledge" },
    .{ .@"Bush Covered Lawn Inner Bushes", .@"Light World" },
    .{ .@"Bush Covered Lawn Outer Bushes", .@"Bush Covered Lawn" },
    .{ .@"Bush Covered Lawn Mirror Spot", .@"Dark Grassy Lawn" },
    .{ .@"Bomb Hut Inner Bushes", .@"Light World" },
    .{ .@"Bomb Hut Outer Bushes", .@"Bomb Hut Area" },
    .{ .@"Bomb Hut Mirror Spot", .@"West Dark World" },
    .{ .@"Northeast Light World", .@"Northeast Light World" },
    .{ .@"Waterfall Stoop", .@"Waterfall Stoop" },
};
pub const default_connections = [_]Conn{
    .{ .@"Waterfall of Wishing", .@"Waterfall of Wishing" },
    .{ .@"Blinds Hideout", .@"Blinds Hideout" },
    .{ .@"Dam", .@"Dam" },
    .{ .@"Lumberjack House", .@"Lumberjack House" },
    .{ .@"Hyrule Castle Secret Entrance Drop", .@"Hyrule Castle Secret Entrance" },
    .{ .@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Secret Entrance" },
    .{ .@"Hyrule Castle Secret Entrance Exit", .@"Hyrule Castle Courtyard" },
    .{ .@"Bonk Fairy (Light)", .@"Bonk Fairy (Light)" },
    .{ .@"Lake Hylia Fairy", .@"Lake Hylia Healer Fairy" },
    .{ .@"Lake Hylia Fortune Teller", .@"Lake Hylia Fortune Teller" },
    .{ .@"Light Hype Fairy", .@"Swamp Healer Fairy" },
    .{ .@"Desert Fairy", .@"Desert Healer Fairy" },
    .{ .@"Kings Grave", .@"Kings Grave" },
    .{ .@"Tavern North", .@"Tavern" },
    .{ .@"Chicken House", .@"Chicken House" },
    .{ .@"Aginahs Cave", .@"Aginahs Cave" },
    .{ .@"Sahasrahlas Hut", .@"Sahasrahlas Hut" },
    .{ .@"Cave Shop (Lake Hylia)", .@"Cave Shop (Lake Hylia)" },
    .{ .@"Capacity Upgrade", .@"Capacity Upgrade" },
    .{ .@"Kakariko Well Drop", .@"Kakariko Well (top)" },
    .{ .@"Kakariko Well Cave", .@"Kakariko Well (bottom)" },
    .{ .@"Kakariko Well Exit", .@"Light World" },
    .{ .@"Blacksmiths Hut", .@"Blacksmiths Hut" },
    .{ .@"Bat Cave Drop", .@"Bat Cave (right)" },
    .{ .@"Bat Cave Cave", .@"Bat Cave (left)" },
    .{ .@"Bat Cave Exit", .@"Light World" },
    .{ .@"Sick Kids House", .@"Sick Kids House" },
    .{ .@"Elder House (East)", .@"Elder House" },
    .{ .@"Elder House (West)", .@"Elder House" },
    .{ .@"Elder House Exit (East)", .@"Light World" },
    .{ .@"Elder House Exit (West)", .@"Light World" },
    .{ .@"North Fairy Cave Drop", .@"North Fairy Cave" },
    .{ .@"North Fairy Cave", .@"North Fairy Cave" },
    .{ .@"North Fairy Cave Exit", .@"Light World" },
    .{ .@"Lost Woods Gamble", .@"Lost Woods Gamble" },
    .{ .@"Fortune Teller (Light)", .@"Fortune Teller (Light)" },
    .{ .@"Snitch Lady (East)", .@"Snitch Lady (East)" },
    .{ .@"Snitch Lady (West)", .@"Snitch Lady (West)" },
    .{ .@"Bush Covered House", .@"Bush Covered House" },
    .{ .@"Tavern (Front)", .@"Tavern (Front)" },
    .{ .@"Light World Bomb Hut", .@"Light World Bomb Hut" },
    .{ .@"Kakariko Shop", .@"Kakariko Shop" },
    .{ .@"Lost Woods Hideout Drop", .@"Lost Woods Hideout (top)" },
    .{ .@"Lost Woods Hideout Stump", .@"Lost Woods Hideout (bottom)" },
    .{ .@"Lost Woods Hideout Exit", .@"Light World" },
    .{ .@"Lumberjack Tree Tree", .@"Lumberjack Tree (top)" },
    .{ .@"Lumberjack Tree Cave", .@"Lumberjack Tree (bottom)" },
    .{ .@"Lumberjack Tree Exit", .@"Light World" },
    .{ .@"Cave 45", .@"Cave 45" },
    .{ .@"Graveyard Cave", .@"Graveyard Cave" },
    .{ .@"Checkerboard Cave", .@"Checkerboard Cave" },
    .{ .@"Mini Moldorm Cave", .@"Mini Moldorm Cave" },
    .{ .@"Long Fairy Cave", .@"Long Fairy Cave" },
    .{ .@"Good Bee Cave", .@"Good Bee Cave" },
    .{ .@"20 Rupee Cave", .@"20 Rupee Cave" },
    .{ .@"50 Rupee Cave", .@"50 Rupee Cave" },
    .{ .@"Ice Rod Cave", .@"Ice Rod Cave" },
    .{ .@"Bonk Rock Cave", .@"Bonk Rock Cave" },
    .{ .@"Library", .@"Library" },
    .{ .@"Kakariko Gamble Game", .@"Kakariko Gamble Game" },
    .{ .@"Potion Shop", .@"Potion Shop" },
    .{ .@"Two Brothers House (East)", .@"Two Brothers House" },
    .{ .@"Two Brothers House (West)", .@"Two Brothers House" },
    .{ .@"Two Brothers House Exit (East)", .@"Light World" },
    .{ .@"Two Brothers House Exit (West)", .@"Maze Race Ledge" },
    .{ .@"Sanctuary", .@"Sanctuary" },
    .{ .@"Sanctuary Grave", .@"Sewer Drop" },
    .{ .@"Sanctuary Exit", .@"Light World" },
    .{ .@"Old Man Cave (West)", .@"Old Man Cave" },
    .{ .@"Old Man Cave (East)", .@"Old Man Cave" },
    .{ .@"Old Man Cave Exit (West)", .@"Light World" },
    .{ .@"Old Man Cave Exit (East)", .@"Death Mountain" },
    .{ .@"Old Man House (Bottom)", .@"Old Man House" },
    .{ .@"Old Man House Exit (Bottom)", .@"Death Mountain" },
    .{ .@"Old Man House (Top)", .@"Old Man House Back" },
    .{ .@"Old Man House Exit (Top)", .@"Death Mountain" },
    .{ .@"Death Mountain Return Cave (East)", .@"Death Mountain Return Cave" },
    .{ .@"Death Mountain Return Cave (West)", .@"Death Mountain Return Cave" },
    .{ .@"Death Mountain Return Cave Exit (West)", .@"Death Mountain Return Ledge" },
    .{ .@"Death Mountain Return Cave Exit (East)", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Peak)" },
    .{ .@"Spectacle Rock Cave (Bottom)", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Spectacle Rock Cave", .@"Spectacle Rock Cave (Top)" },
    .{ .@"Spectacle Rock Cave Exit", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Exit (Top)", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Exit (Peak)", .@"Death Mountain" },
    .{ .@"Paradox Cave (Bottom)", .@"Paradox Cave Front" },
    .{ .@"Paradox Cave (Middle)", .@"Paradox Cave" },
    .{ .@"Paradox Cave (Top)", .@"Paradox Cave" },
    .{ .@"Paradox Cave Exit (Bottom)", .@"East Death Mountain (Bottom)" },
    .{ .@"Paradox Cave Exit (Middle)", .@"East Death Mountain (Bottom)" },
    .{ .@"Paradox Cave Exit (Top)", .@"East Death Mountain (Top)" },
    .{ .@"Hookshot Fairy", .@"Hookshot Fairy" },
    .{ .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Bottom)" },
    .{ .@"Fairy Ascension Cave (Top)", .@"Fairy Ascension Cave (Top)" },
    .{ .@"Fairy Ascension Cave Exit (Bottom)", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Cave Exit (Top)", .@"Fairy Ascension Ledge" },
    .{ .@"Spiral Cave", .@"Spiral Cave (Top)" },
    .{ .@"Spiral Cave (Bottom)", .@"Spiral Cave (Bottom)" },
    .{ .@"Spiral Cave Exit", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave Exit (Top)", .@"Spiral Cave Ledge" },
    .{ .@"Pyramid Fairy", .@"Pyramid Fairy" },
    .{ .@"East Dark World Hint", .@"East Dark World Hint" },
    .{ .@"Palace of Darkness Hint", .@"Palace of Darkness Hint" },
    .{ .@"Big Bomb Shop", .@"Big Bomb Shop" },
    .{ .@"Dark Lake Hylia Shop", .@"Dark Lake Hylia Shop" },
    .{ .@"Dark Lake Hylia Fairy", .@"Dark Lake Hylia Healer Fairy" },
    .{ .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Healer Fairy" },
    .{ .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Spike Cave" },
    .{ .@"Dark Lake Hylia Ledge Hint", .@"Dark Lake Hylia Ledge Hint" },
    .{ .@"Hype Cave", .@"Hype Cave" },
    .{ .@"Bonk Fairy (Dark)", .@"Bonk Fairy (Dark)" },
    .{ .@"Brewery", .@"Brewery" },
    .{ .@"C-Shaped House", .@"C-Shaped House" },
    .{ .@"Chest Game", .@"Chest Game" },
    .{ .@"Dark World Hammer Peg Cave", .@"Dark World Hammer Peg Cave" },
    .{ .@"Bumper Cave (Bottom)", .@"Bumper Cave" },
    .{ .@"Bumper Cave (Top)", .@"Bumper Cave" },
    .{ .@"Red Shield Shop", .@"Red Shield Shop" },
    .{ .@"Dark Sanctuary Hint", .@"Dark Sanctuary Hint" },
    .{ .@"Fortune Teller (Dark)", .@"Fortune Teller (Dark)" },
    .{ .@"Dark World Shop", .@"Village of Outcasts Shop" },
    .{ .@"Dark World Lumberjack Shop", .@"Dark World Lumberjack Shop" },
    .{ .@"Dark World Potion Shop", .@"Dark World Potion Shop" },
    .{ .@"Archery Game", .@"Archery Game" },
    .{ .@"Bumper Cave Exit (Top)", .@"Bumper Cave Ledge" },
    .{ .@"Bumper Cave Exit (Bottom)", .@"West Dark World" },
    .{ .@"Mire Shed", .@"Mire Shed" },
    .{ .@"Dark Desert Hint", .@"Dark Desert Hint" },
    .{ .@"Dark Desert Fairy", .@"Dark Desert Healer Fairy" },
    .{ .@"Spike Cave", .@"Spike Cave" },
    .{ .@"Hookshot Cave", .@"Hookshot Cave" },
    .{ .@"Superbunny Cave (Top)", .@"Superbunny Cave" },
    .{ .@"Cave Shop (Dark Death Mountain)", .@"Cave Shop (Dark Death Mountain)" },
    .{ .@"Dark Death Mountain Fairy", .@"Dark Death Mountain Healer Fairy" },
    .{ .@"Superbunny Cave (Bottom)", .@"Superbunny Cave" },
    .{ .@"Superbunny Cave Exit (Top)", .@"Dark Death Mountain (Top)" },
    .{ .@"Superbunny Cave Exit (Bottom)", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Hookshot Cave Exit (South)", .@"Dark Death Mountain (Top)" },
    .{ .@"Hookshot Cave Exit (North)", .@"Death Mountain Floating Island (Dark World)" },
    .{ .@"Hookshot Cave Back Entrance", .@"Hookshot Cave" },
    .{ .@"Mimic Cave", .@"Mimic Cave" },
    .{ .@"Pyramid Hole", .@"Pyramid" },
    .{ .@"Pyramid Exit", .@"Pyramid Ledge" },
    .{ .@"Pyramid Entrance", .@"Bottom of Pyramid" },
};
pub const inverted_default_connections = [_]Conn{
    .{ .@"Waterfall of Wishing", .@"Waterfall of Wishing" },
    .{ .@"Blinds Hideout", .@"Blinds Hideout" },
    .{ .@"Dam", .@"Dam" },
    .{ .@"Lumberjack House", .@"Lumberjack House" },
    .{ .@"Hyrule Castle Secret Entrance Drop", .@"Hyrule Castle Secret Entrance" },
    .{ .@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Secret Entrance" },
    .{ .@"Hyrule Castle Secret Entrance Exit", .@"Light World" },
    .{ .@"Bonk Fairy (Light)", .@"Bonk Fairy (Light)" },
    .{ .@"Lake Hylia Fairy", .@"Lake Hylia Healer Fairy" },
    .{ .@"Lake Hylia Fortune Teller", .@"Lake Hylia Fortune Teller" },
    .{ .@"Light Hype Fairy", .@"Swamp Healer Fairy" },
    .{ .@"Desert Fairy", .@"Desert Healer Fairy" },
    .{ .@"Kings Grave", .@"Kings Grave" },
    .{ .@"Tavern North", .@"Tavern" },
    .{ .@"Chicken House", .@"Chicken House" },
    .{ .@"Aginahs Cave", .@"Aginahs Cave" },
    .{ .@"Sahasrahlas Hut", .@"Sahasrahlas Hut" },
    .{ .@"Cave Shop (Lake Hylia)", .@"Cave Shop (Lake Hylia)" },
    .{ .@"Capacity Upgrade", .@"Capacity Upgrade" },
    .{ .@"Kakariko Well Drop", .@"Kakariko Well (top)" },
    .{ .@"Kakariko Well Cave", .@"Kakariko Well (bottom)" },
    .{ .@"Kakariko Well Exit", .@"Light World" },
    .{ .@"Blacksmiths Hut", .@"Blacksmiths Hut" },
    .{ .@"Bat Cave Drop", .@"Bat Cave (right)" },
    .{ .@"Bat Cave Cave", .@"Bat Cave (left)" },
    .{ .@"Bat Cave Exit", .@"Light World" },
    .{ .@"Sick Kids House", .@"Sick Kids House" },
    .{ .@"Elder House (East)", .@"Elder House" },
    .{ .@"Elder House (West)", .@"Elder House" },
    .{ .@"Elder House Exit (East)", .@"Light World" },
    .{ .@"Elder House Exit (West)", .@"Light World" },
    .{ .@"North Fairy Cave Drop", .@"North Fairy Cave" },
    .{ .@"North Fairy Cave", .@"North Fairy Cave" },
    .{ .@"North Fairy Cave Exit", .@"Light World" },
    .{ .@"Lost Woods Gamble", .@"Lost Woods Gamble" },
    .{ .@"Fortune Teller (Light)", .@"Fortune Teller (Light)" },
    .{ .@"Snitch Lady (East)", .@"Snitch Lady (East)" },
    .{ .@"Snitch Lady (West)", .@"Snitch Lady (West)" },
    .{ .@"Bush Covered House", .@"Bush Covered House" },
    .{ .@"Tavern (Front)", .@"Tavern (Front)" },
    .{ .@"Light World Bomb Hut", .@"Light World Bomb Hut" },
    .{ .@"Kakariko Shop", .@"Kakariko Shop" },
    .{ .@"Lost Woods Hideout Drop", .@"Lost Woods Hideout (top)" },
    .{ .@"Lost Woods Hideout Stump", .@"Lost Woods Hideout (bottom)" },
    .{ .@"Lost Woods Hideout Exit", .@"Light World" },
    .{ .@"Lumberjack Tree Tree", .@"Lumberjack Tree (top)" },
    .{ .@"Lumberjack Tree Cave", .@"Lumberjack Tree (bottom)" },
    .{ .@"Lumberjack Tree Exit", .@"Light World" },
    .{ .@"Cave 45", .@"Cave 45" },
    .{ .@"Graveyard Cave", .@"Graveyard Cave" },
    .{ .@"Checkerboard Cave", .@"Checkerboard Cave" },
    .{ .@"Mini Moldorm Cave", .@"Mini Moldorm Cave" },
    .{ .@"Long Fairy Cave", .@"Long Fairy Cave" },
    .{ .@"Good Bee Cave", .@"Good Bee Cave" },
    .{ .@"20 Rupee Cave", .@"20 Rupee Cave" },
    .{ .@"50 Rupee Cave", .@"50 Rupee Cave" },
    .{ .@"Ice Rod Cave", .@"Ice Rod Cave" },
    .{ .@"Bonk Rock Cave", .@"Bonk Rock Cave" },
    .{ .@"Library", .@"Library" },
    .{ .@"Kakariko Gamble Game", .@"Kakariko Gamble Game" },
    .{ .@"Potion Shop", .@"Potion Shop" },
    .{ .@"Two Brothers House (East)", .@"Two Brothers House" },
    .{ .@"Two Brothers House (West)", .@"Two Brothers House" },
    .{ .@"Two Brothers House Exit (East)", .@"Light World" },
    .{ .@"Two Brothers House Exit (West)", .@"Maze Race Ledge" },
    .{ .@"Sanctuary", .@"Sanctuary" },
    .{ .@"Sanctuary Grave", .@"Sewer Drop" },
    .{ .@"Sanctuary Exit", .@"Light World" },
    .{ .@"Old Man House (Bottom)", .@"Old Man House" },
    .{ .@"Old Man House Exit (Bottom)", .@"Death Mountain" },
    .{ .@"Old Man House (Top)", .@"Old Man House Back" },
    .{ .@"Old Man House Exit (Top)", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave (Peak)" },
    .{ .@"Spectacle Rock Cave (Bottom)", .@"Spectacle Rock Cave (Bottom)" },
    .{ .@"Spectacle Rock Cave", .@"Spectacle Rock Cave (Top)" },
    .{ .@"Spectacle Rock Cave Exit", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Exit (Top)", .@"Death Mountain" },
    .{ .@"Spectacle Rock Cave Exit (Peak)", .@"Death Mountain" },
    .{ .@"Paradox Cave (Bottom)", .@"Paradox Cave Front" },
    .{ .@"Paradox Cave (Middle)", .@"Paradox Cave" },
    .{ .@"Paradox Cave (Top)", .@"Paradox Cave" },
    .{ .@"Paradox Cave Exit (Bottom)", .@"East Death Mountain (Bottom)" },
    .{ .@"Paradox Cave Exit (Middle)", .@"East Death Mountain (Bottom)" },
    .{ .@"Paradox Cave Exit (Top)", .@"East Death Mountain (Top)" },
    .{ .@"Hookshot Fairy", .@"Hookshot Fairy" },
    .{ .@"Fairy Ascension Cave (Bottom)", .@"Fairy Ascension Cave (Bottom)" },
    .{ .@"Fairy Ascension Cave (Top)", .@"Fairy Ascension Cave (Top)" },
    .{ .@"Fairy Ascension Cave Exit (Bottom)", .@"Fairy Ascension Plateau" },
    .{ .@"Fairy Ascension Cave Exit (Top)", .@"Fairy Ascension Ledge" },
    .{ .@"Spiral Cave", .@"Spiral Cave (Top)" },
    .{ .@"Spiral Cave (Bottom)", .@"Spiral Cave (Bottom)" },
    .{ .@"Spiral Cave Exit", .@"East Death Mountain (Bottom)" },
    .{ .@"Spiral Cave Exit (Top)", .@"Spiral Cave Ledge" },
    .{ .@"Pyramid Fairy", .@"Pyramid Fairy" },
    .{ .@"East Dark World Hint", .@"East Dark World Hint" },
    .{ .@"Palace of Darkness Hint", .@"Palace of Darkness Hint" },
    .{ .@"Dark Lake Hylia Shop", .@"Dark Lake Hylia Shop" },
    .{ .@"Dark Lake Hylia Fairy", .@"Dark Lake Hylia Healer Fairy" },
    .{ .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Healer Fairy" },
    .{ .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Spike Cave" },
    .{ .@"Dark Lake Hylia Ledge Hint", .@"Dark Lake Hylia Ledge Hint" },
    .{ .@"Hype Cave", .@"Hype Cave" },
    .{ .@"Bonk Fairy (Dark)", .@"Bonk Fairy (Dark)" },
    .{ .@"Brewery", .@"Brewery" },
    .{ .@"C-Shaped House", .@"C-Shaped House" },
    .{ .@"Chest Game", .@"Chest Game" },
    .{ .@"Dark World Hammer Peg Cave", .@"Dark World Hammer Peg Cave" },
    .{ .@"Red Shield Shop", .@"Red Shield Shop" },
    .{ .@"Fortune Teller (Dark)", .@"Fortune Teller (Dark)" },
    .{ .@"Dark World Shop", .@"Village of Outcasts Shop" },
    .{ .@"Dark World Lumberjack Shop", .@"Dark World Lumberjack Shop" },
    .{ .@"Dark World Potion Shop", .@"Dark World Potion Shop" },
    .{ .@"Archery Game", .@"Archery Game" },
    .{ .@"Mire Shed", .@"Mire Shed" },
    .{ .@"Dark Desert Hint", .@"Dark Desert Hint" },
    .{ .@"Dark Desert Fairy", .@"Dark Desert Healer Fairy" },
    .{ .@"Spike Cave", .@"Spike Cave" },
    .{ .@"Hookshot Cave", .@"Hookshot Cave" },
    .{ .@"Superbunny Cave (Top)", .@"Superbunny Cave" },
    .{ .@"Cave Shop (Dark Death Mountain)", .@"Cave Shop (Dark Death Mountain)" },
    .{ .@"Superbunny Cave (Bottom)", .@"Superbunny Cave" },
    .{ .@"Superbunny Cave Exit (Bottom)", .@"Dark Death Mountain (East Bottom)" },
    .{ .@"Hookshot Cave Exit (North)", .@"Death Mountain Floating Island (Dark World)" },
    .{ .@"Hookshot Cave Back Entrance", .@"Hookshot Cave" },
    .{ .@"Mimic Cave", .@"Mimic Cave" },
    .{ .@"Inverted Pyramid Hole", .@"Pyramid" },
    .{ .@"Inverted Links House", .@"Inverted Links House" },
    .{ .@"Inverted Links House Exit", .@"South Dark World" },
    .{ .@"Inverted Big Bomb Shop", .@"Inverted Big Bomb Shop" },
    .{ .@"Inverted Dark Sanctuary", .@"Inverted Dark Sanctuary" },
    .{ .@"Old Man Cave (West)", .@"Bumper Cave" },
    .{ .@"Old Man Cave (East)", .@"Death Mountain Return Cave" },
    .{ .@"Old Man Cave Exit (West)", .@"West Dark World" },
    .{ .@"Old Man Cave Exit (East)", .@"Dark Death Mountain" },
    .{ .@"Dark Death Mountain Fairy", .@"Old Man Cave" },
    .{ .@"Bumper Cave (Bottom)", .@"Old Man Cave" },
    .{ .@"Bumper Cave (Top)", .@"Dark Death Mountain Healer Fairy" },
    .{ .@"Bumper Cave Exit (Top)", .@"Death Mountain Return Ledge" },
    .{ .@"Bumper Cave Exit (Bottom)", .@"Light World" },
    .{ .@"Death Mountain Return Cave (West)", .@"Bumper Cave" },
    .{ .@"Death Mountain Return Cave (East)", .@"Death Mountain Return Cave" },
    .{ .@"Death Mountain Return Cave Exit (West)", .@"Death Mountain" },
    .{ .@"Death Mountain Return Cave Exit (East)", .@"Death Mountain" },
    .{ .@"Hookshot Cave Exit (South)", .@"Dark Death Mountain" },
    .{ .@"Superbunny Cave Exit (Top)", .@"Dark Death Mountain" },
    .{ .@"Pyramid Exit", .@"Light World" },
    .{ .@"Inverted Pyramid Entrance", .@"Bottom of Pyramid" },
};
pub const default_dungeon_connections = [_]Conn{
    .{ .@"Desert Palace Entrance (South)", .@"Desert Palace Main (Inner)" },
    .{ .@"Desert Palace Entrance (West)", .@"Desert Palace Main (Outer)" },
    .{ .@"Desert Palace Entrance (North)", .@"Desert Palace North" },
    .{ .@"Desert Palace Entrance (East)", .@"Desert Palace Main (Outer)" },
    .{ .@"Desert Palace Exit (South)", .@"Desert Palace Stairs" },
    .{ .@"Desert Palace Exit (West)", .@"Desert Ledge" },
    .{ .@"Desert Palace Exit (East)", .@"Desert Palace Lone Stairs" },
    .{ .@"Desert Palace Exit (North)", .@"Desert Palace Entrance (North) Spot" },
    .{ .@"Eastern Palace", .@"Eastern Palace" },
    .{ .@"Eastern Palace Exit", .@"Light World" },
    .{ .@"Tower of Hera", .@"Tower of Hera (Bottom)" },
    .{ .@"Tower of Hera Exit", .@"Death Mountain (Top)" },
    .{ .@"Hyrule Castle Entrance (South)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Entrance (East)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Exit (South)", .@"Hyrule Castle Courtyard" },
    .{ .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Ledge" },
    .{ .@"Hyrule Castle Exit (East)", .@"Hyrule Castle Ledge" },
    .{ .@"Agahnims Tower", .@"Agahnims Tower" },
    .{ .@"Agahnims Tower Exit", .@"Hyrule Castle Ledge" },
    .{ .@"Thieves Town", .@"Thieves Town (Entrance)" },
    .{ .@"Thieves Town Exit", .@"West Dark World" },
    .{ .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section (Left)" },
    .{ .@"Skull Woods First Section Hole (North)", .@"Skull Woods First Section (Top)" },
    .{ .@"Skull Woods First Section Door", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section Exit", .@"Skull Woods Forest" },
    .{ .@"Skull Woods Second Section Hole", .@"Skull Woods Second Section (Drop)" },
    .{ .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section" },
    .{ .@"Skull Woods Second Section Door (West)", .@"Skull Woods Second Section" },
    .{ .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Forest" },
    .{ .@"Skull Woods Second Section Exit (West)", .@"Skull Woods Forest (West)" },
    .{ .@"Skull Woods Final Section", .@"Skull Woods Final Section (Entrance)" },
    .{ .@"Skull Woods Final Section Exit", .@"Skull Woods Forest (West)" },
    .{ .@"Ice Palace", .@"Ice Palace (Entrance)" },
    .{ .@"Ice Palace Exit", .@"Dark Lake Hylia Central Island" },
    .{ .@"Misery Mire", .@"Misery Mire (Entrance)" },
    .{ .@"Misery Mire Exit", .@"Dark Desert" },
    .{ .@"Palace of Darkness", .@"Palace of Darkness (Entrance)" },
    .{ .@"Palace of Darkness Exit", .@"East Dark World" },
    .{ .@"Swamp Palace", .@"Swamp Palace (Entrance)" },
    .{ .@"Swamp Palace Exit", .@"South Dark World" },
    .{ .@"Turtle Rock", .@"Turtle Rock (Entrance)" },
    .{ .@"Turtle Rock Exit (Front)", .@"Dark Death Mountain (Top)" },
    .{ .@"Turtle Rock Ledge Exit (West)", .@"Dark Death Mountain Ledge" },
    .{ .@"Turtle Rock Ledge Exit (East)", .@"Dark Death Mountain Ledge" },
    .{ .@"Dark Death Mountain Ledge (West)", .@"Turtle Rock (Second Section)" },
    .{ .@"Dark Death Mountain Ledge (East)", .@"Turtle Rock (Big Chest)" },
    .{ .@"Turtle Rock Isolated Ledge Exit", .@"Dark Death Mountain Isolated Ledge" },
    .{ .@"Turtle Rock Isolated Ledge Entrance", .@"Turtle Rock (Eye Bridge)" },
    .{ .@"Ganons Tower", .@"Ganons Tower (Entrance)" },
    .{ .@"Ganons Tower Exit", .@"Dark Death Mountain (Top)" },
};
pub const inverted_default_dungeon_connections = [_]Conn{
    .{ .@"Desert Palace Entrance (South)", .@"Desert Palace Main (Inner)" },
    .{ .@"Desert Palace Entrance (West)", .@"Desert Palace Main (Outer)" },
    .{ .@"Desert Palace Entrance (North)", .@"Desert Palace North" },
    .{ .@"Desert Palace Entrance (East)", .@"Desert Palace Main (Outer)" },
    .{ .@"Desert Palace Exit (South)", .@"Desert Palace Stairs" },
    .{ .@"Desert Palace Exit (West)", .@"Desert Ledge" },
    .{ .@"Desert Palace Exit (East)", .@"Desert Palace Lone Stairs" },
    .{ .@"Desert Palace Exit (North)", .@"Desert Palace Entrance (North) Spot" },
    .{ .@"Eastern Palace", .@"Eastern Palace" },
    .{ .@"Eastern Palace Exit", .@"Light World" },
    .{ .@"Tower of Hera", .@"Tower of Hera (Bottom)" },
    .{ .@"Tower of Hera Exit", .@"Death Mountain (Top)" },
    .{ .@"Hyrule Castle Entrance (South)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Entrance (East)", .@"Hyrule Castle" },
    .{ .@"Hyrule Castle Exit (South)", .@"Light World" },
    .{ .@"Hyrule Castle Exit (West)", .@"Hyrule Castle Ledge" },
    .{ .@"Hyrule Castle Exit (East)", .@"Hyrule Castle Ledge" },
    .{ .@"Thieves Town", .@"Thieves Town (Entrance)" },
    .{ .@"Thieves Town Exit", .@"West Dark World" },
    .{ .@"Skull Woods First Section Hole (East)", .@"Skull Woods First Section (Right)" },
    .{ .@"Skull Woods First Section Hole (West)", .@"Skull Woods First Section (Left)" },
    .{ .@"Skull Woods First Section Hole (North)", .@"Skull Woods First Section (Top)" },
    .{ .@"Skull Woods First Section Door", .@"Skull Woods First Section" },
    .{ .@"Skull Woods First Section Exit", .@"Skull Woods Forest" },
    .{ .@"Skull Woods Second Section Hole", .@"Skull Woods Second Section (Drop)" },
    .{ .@"Skull Woods Second Section Door (East)", .@"Skull Woods Second Section" },
    .{ .@"Skull Woods Second Section Door (West)", .@"Skull Woods Second Section" },
    .{ .@"Skull Woods Second Section Exit (East)", .@"Skull Woods Forest" },
    .{ .@"Skull Woods Second Section Exit (West)", .@"Skull Woods Forest (West)" },
    .{ .@"Skull Woods Final Section", .@"Skull Woods Final Section (Entrance)" },
    .{ .@"Skull Woods Final Section Exit", .@"Skull Woods Forest (West)" },
    .{ .@"Ice Palace", .@"Ice Palace (Entrance)" },
    .{ .@"Misery Mire", .@"Misery Mire (Entrance)" },
    .{ .@"Misery Mire Exit", .@"Dark Desert" },
    .{ .@"Palace of Darkness", .@"Palace of Darkness (Entrance)" },
    .{ .@"Palace of Darkness Exit", .@"East Dark World" },
    .{ .@"Swamp Palace", .@"Swamp Palace (Entrance)" },
    .{ .@"Swamp Palace Exit", .@"South Dark World" },
    .{ .@"Turtle Rock", .@"Turtle Rock (Entrance)" },
    .{ .@"Turtle Rock Ledge Exit (West)", .@"Dark Death Mountain Ledge" },
    .{ .@"Turtle Rock Ledge Exit (East)", .@"Dark Death Mountain Ledge" },
    .{ .@"Dark Death Mountain Ledge (West)", .@"Turtle Rock (Second Section)" },
    .{ .@"Dark Death Mountain Ledge (East)", .@"Turtle Rock (Big Chest)" },
    .{ .@"Turtle Rock Isolated Ledge Exit", .@"Dark Death Mountain Isolated Ledge" },
    .{ .@"Turtle Rock Isolated Ledge Entrance", .@"Turtle Rock (Eye Bridge)" },
    .{ .@"Inverted Ganons Tower", .@"Inverted Ganons Tower (Entrance)" },
    .{ .@"Inverted Ganons Tower Exit", .@"Hyrule Castle Ledge" },
    .{ .@"Inverted Agahnims Tower", .@"Inverted Agahnims Tower" },
    .{ .@"Inverted Agahnims Tower Exit", .@"Dark Death Mountain" },
    .{ .@"Turtle Rock Exit (Front)", .@"Dark Death Mountain" },
    .{ .@"Ice Palace Exit", .@"Dark Lake Hylia" },
};

