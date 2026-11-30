//! What the Entrance Randomizer's hints call each region, location and
//! item, and the lists its Rom.py write_strings picks hints from.
//! Generated from github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d
//! (MIT): Regions.py, InvertedRegions.py, Items.py, Rom.py and Text.py.
//! Made by a script (other/rando-generators/er/gen_hints.py); edit that,
//! not this.
const std = @import("std");
const data = @import("data.zig");

const Region = data.Region;
const Ent = data.Ent;
const ErLoc = data.ErLoc;

/// Each region's hint_text, the open world's (Regions.py).
pub const kOpenRegionHint = blk: {
    var t: [std.enums.values(Region).len][]const u8 = @splat("Hyrule");
    t[@intFromEnum(Region.@"Light World")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain Entrance")] = "Light World";
    t[@intFromEnum(Region.@"Lake Hylia Central Island")] = "Light World";
    t[@intFromEnum(Region.@"Blinds Hideout")] = "a bounty of five items";
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance")] = "a drop's exit";
    t[@intFromEnum(Region.@"Zoras River")] = "Light World";
    t[@intFromEnum(Region.@"Waterfall of Wishing")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Kings Grave Area")] = "Light World";
    t[@intFromEnum(Region.@"Kings Grave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"North Fairy Cave")] = "a drop's exit";
    t[@intFromEnum(Region.@"Dam")] = "the dam";
    t[@intFromEnum(Region.@"Links House")] = "your house";
    t[@intFromEnum(Region.@"Chris Houlihan Room")] = "I AM ERROR";
    t[@intFromEnum(Region.@"Tavern")] = "the tavern";
    t[@intFromEnum(Region.@"Elder House")] = "a connector";
    t[@intFromEnum(Region.@"Snitch Lady (East)")] = "a boring house";
    t[@intFromEnum(Region.@"Snitch Lady (West)")] = "a boring house";
    t[@intFromEnum(Region.@"Bush Covered House")] = "the grass man";
    t[@intFromEnum(Region.@"Tavern (Front)")] = "the tavern";
    t[@intFromEnum(Region.@"Light World Bomb Hut")] = "a restock room";
    t[@intFromEnum(Region.@"Kakariko Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Fortune Teller (Light)")] = "a fortune teller";
    t[@intFromEnum(Region.@"Lake Hylia Fortune Teller")] = "a fortune teller";
    t[@intFromEnum(Region.@"Lumberjack House")] = "a boring house";
    t[@intFromEnum(Region.@"Bonk Fairy (Light)")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Bonk Fairy (Dark)")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Lake Hylia Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Swamp Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Desert Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Lake Hylia Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Desert Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Death Mountain Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Chicken House")] = "a house with a chest";
    t[@intFromEnum(Region.@"Aginahs Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Sahasrahlas Hut")] = "Sahasrahla";
    t[@intFromEnum(Region.@"Kakariko Well (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Kakariko Well (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Blacksmiths Hut")] = "the smith";
    t[@intFromEnum(Region.@"Bat Cave Drop Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Bat Cave (right)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Bat Cave (left)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sick Kids House")] = "the sick kid";
    t[@intFromEnum(Region.@"Hobo Bridge")] = "Light World";
    t[@intFromEnum(Region.@"Lost Woods Hideout (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lost Woods Hideout (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lumberjack Tree (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lumberjack Tree (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Cave 45 Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Cave 45")] = "a cave with an item";
    t[@intFromEnum(Region.@"Graveyard Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Graveyard Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Checkerboard Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Long Fairy Cave")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Mini Moldorm Cave")] = "a bounty of five items";
    t[@intFromEnum(Region.@"Ice Rod Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Good Bee Cave")] = "a cold bee";
    t[@intFromEnum(Region.@"20 Rupee Cave")] = "a cave with some cash";
    t[@intFromEnum(Region.@"Cave Shop (Lake Hylia)")] = "a common shop";
    t[@intFromEnum(Region.@"Cave Shop (Dark Death Mountain)")] = "a common shop";
    t[@intFromEnum(Region.@"Bonk Rock Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Library")] = "the library";
    t[@intFromEnum(Region.@"Kakariko Gamble Game")] = "a game of chance";
    t[@intFromEnum(Region.@"Potion Shop")] = "the potion shop";
    t[@intFromEnum(Region.@"Lake Hylia Island")] = "Light World";
    t[@intFromEnum(Region.@"Capacity Upgrade")] = "the queen of fairies";
    t[@intFromEnum(Region.@"Two Brothers House")] = "a connector";
    t[@intFromEnum(Region.@"Maze Race Ledge")] = "Light World";
    t[@intFromEnum(Region.@"50 Rupee Cave")] = "a cave with some cash";
    t[@intFromEnum(Region.@"Desert Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Desert Ledge (Northeast)")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Stairs")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Lone Stairs")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Entrance (North) Spot")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Main (Outer)")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace Main (Inner)")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace East")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace North")] = "Desert Palace";
    t[@intFromEnum(Region.@"Eastern Palace")] = "Eastern Palace";
    t[@intFromEnum(Region.@"Master Sword Meadow")] = "Light World";
    t[@intFromEnum(Region.@"Lost Woods Gamble")] = "a game of chance";
    t[@intFromEnum(Region.@"Hyrule Castle Courtyard")] = "Light World";
    t[@intFromEnum(Region.@"Hyrule Castle Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Hyrule Castle")] = "Hyrule Castle";
    t[@intFromEnum(Region.@"Sewer Drop")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sewers (Dark)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sewers")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sanctuary")] = "a drop's exit";
    t[@intFromEnum(Region.@"Agahnims Tower")] = "Castle Tower";
    t[@intFromEnum(Region.@"Agahnim 1")] = "Castle Tower";
    t[@intFromEnum(Region.@"Old Man Cave")] = "a connector";
    t[@intFromEnum(Region.@"Old Man House")] = "a connector";
    t[@intFromEnum(Region.@"Old Man House Back")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain Return Cave")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain Return Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Peak)")] = "a connector";
    t[@intFromEnum(Region.@"East Death Mountain (Bottom)")] = "Light World";
    t[@intFromEnum(Region.@"Hookshot Fairy")] = "fairies deep in a cave";
    t[@intFromEnum(Region.@"Paradox Cave Front")] = "a connector";
    t[@intFromEnum(Region.@"Paradox Cave Chest Area")] = "a connector";
    t[@intFromEnum(Region.@"Paradox Cave")] = "a connector";
    t[@intFromEnum(Region.@"Light World Death Mountain Shop")] = "a common shop";
    t[@intFromEnum(Region.@"East Death Mountain (Top)")] = "Light World";
    t[@intFromEnum(Region.@"Spiral Cave Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Spiral Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Spiral Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Plateau")] = "Light World";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Drop)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain (Top)")] = "Light World";
    t[@intFromEnum(Region.@"Spectacle Rock")] = "Light World";
    t[@intFromEnum(Region.@"Tower of Hera (Bottom)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"Tower of Hera (Basement)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"Tower of Hera (Top)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"East Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Northeast Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Palace of Darkness Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"East Dark World Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"South Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Big Bomb Shop")] = "the bomb shop";
    t[@intFromEnum(Region.@"Archery Game")] = "a game of skill";
    t[@intFromEnum(Region.@"Dark Lake Hylia")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Lake Hylia Central Island")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Spike Cave")] = "a spiky hint";
    t[@intFromEnum(Region.@"Hype Cave")] = "a bounty of five items";
    t[@intFromEnum(Region.@"West Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Grassy Lawn")] = "Dark World";
    t[@intFromEnum(Region.@"Hammer Peg Area")] = "Dark World";
    t[@intFromEnum(Region.@"Bumper Cave Entrance")] = "Dark World";
    t[@intFromEnum(Region.@"Fortune Teller (Dark)")] = "a fortune teller";
    t[@intFromEnum(Region.@"Village of Outcasts Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark Lake Hylia Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Lumberjack Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Potion Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Hammer Peg Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Pyramid Fairy")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Brewery")] = "a house with a chest";
    t[@intFromEnum(Region.@"C-Shaped House")] = "a house with a chest";
    t[@intFromEnum(Region.@"Chest Game")] = "a game of 16 chests";
    t[@intFromEnum(Region.@"Red Shield Shop")] = "the rare shop";
    t[@intFromEnum(Region.@"Dark Sanctuary Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"Bumper Cave")] = "a connector";
    t[@intFromEnum(Region.@"Bumper Cave Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Skull Woods Forest")] = "Dark World";
    t[@intFromEnum(Region.@"Skull Woods Forest (West)")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Desert")] = "Dark World";
    t[@intFromEnum(Region.@"Mire Shed")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Dark Desert Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"Dark Death Mountain (West Bottom)")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain (Top)")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain Isolated Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain (East Bottom)")] = "Dark World";
    t[@intFromEnum(Region.@"Superbunny Cave")] = "a connector";
    t[@intFromEnum(Region.@"Spike Cave")] = "Spike Cave";
    t[@intFromEnum(Region.@"Hookshot Cave")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Dark World)")] = "Dark World";
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Light World)")] = "Light World";
    t[@intFromEnum(Region.@"Turtle Rock (Top)")] = "Dark World";
    t[@intFromEnum(Region.@"Mimic Cave Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Mimic Cave")] = "Mimic Cave";
    t[@intFromEnum(Region.@"Swamp Palace (Entrance)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (First Room)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (Starting Area)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (Center)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (North)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Thieves Town (Entrance)")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Thieves Town (Deep)")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Blind Fight")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Skull Woods First Section")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Right)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Left)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Top)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Second Section (Drop)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Second Section")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Final Section (Entrance)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Final Section (Mothula)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Ice Palace (Entrance)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (Main)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (East)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (East Top)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (Kholdstare)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Misery Mire (Entrance)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Main)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (West)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Final Area)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Vitreous)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Turtle Rock (Entrance)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (First Section)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Chain Chomp Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Second Section)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Big Chest)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Crystaroller Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Dark Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Eye Bridge)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Trinexx)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Palace of Darkness (Entrance)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Center)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Big Key Chest)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Bonk Section)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (North)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Maze)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Harmless Hellway)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Final Section)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Ganons Tower (Entrance)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Tile Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Compass Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Hookshot Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Map Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Firesnake Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Teleport Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Bottom)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Top)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Before Moldorm)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Moldorm)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Agahnim 2")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Pyramid")] = "a drop's exit";
    t[@intFromEnum(Region.@"Bottom of Pyramid")] = "a drop's exit";
    t[@intFromEnum(Region.@"Pyramid Ledge")] = "Dark World";
    break :blk t;
};

/// Each region's hint_text, the Inverted world's (InvertedRegions.py).
pub const kInvertedRegionHint = blk: {
    var t: [std.enums.values(Region).len][]const u8 = @splat("Hyrule");
    t[@intFromEnum(Region.@"Light World")] = "Light World";
    t[@intFromEnum(Region.@"Bush Covered Lawn")] = "Light World";
    t[@intFromEnum(Region.@"Bomb Hut Area")] = "Light World";
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance Area")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain Entrance")] = "Light World";
    t[@intFromEnum(Region.@"Lake Hylia Central Island")] = "Light World";
    t[@intFromEnum(Region.@"Blinds Hideout")] = "a bounty of five items";
    t[@intFromEnum(Region.@"Northeast Light World")] = "Light World";
    t[@intFromEnum(Region.@"Waterfall Stoop")] = "Light World";
    t[@intFromEnum(Region.@"Potion Shop Area")] = "Light World";
    t[@intFromEnum(Region.@"Graveyard Cave Area")] = "Light World";
    t[@intFromEnum(Region.@"River")] = "Light World";
    t[@intFromEnum(Region.@"Hyrule Castle Secret Entrance")] = "a drop's exit";
    t[@intFromEnum(Region.@"Zoras River")] = "Light World";
    t[@intFromEnum(Region.@"Waterfall of Wishing")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Kings Grave Area")] = "Light World";
    t[@intFromEnum(Region.@"Kings Grave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"North Fairy Cave")] = "a drop's exit";
    t[@intFromEnum(Region.@"Dam")] = "the dam";
    t[@intFromEnum(Region.@"Inverted Links House")] = "your house";
    t[@intFromEnum(Region.@"Chris Houlihan Room")] = "I AM ERROR";
    t[@intFromEnum(Region.@"Tavern")] = "the tavern";
    t[@intFromEnum(Region.@"Elder House")] = "a connector";
    t[@intFromEnum(Region.@"Snitch Lady (East)")] = "a boring house";
    t[@intFromEnum(Region.@"Snitch Lady (West)")] = "a boring house";
    t[@intFromEnum(Region.@"Bush Covered House")] = "the grass man";
    t[@intFromEnum(Region.@"Tavern (Front)")] = "the tavern";
    t[@intFromEnum(Region.@"Light World Bomb Hut")] = "a restock room";
    t[@intFromEnum(Region.@"Kakariko Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Fortune Teller (Light)")] = "a fortune teller";
    t[@intFromEnum(Region.@"Lake Hylia Fortune Teller")] = "a fortune teller";
    t[@intFromEnum(Region.@"Lumberjack House")] = "a boring house";
    t[@intFromEnum(Region.@"Bonk Fairy (Light)")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Bonk Fairy (Dark)")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Lake Hylia Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Swamp Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Desert Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Lake Hylia Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Desert Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Dark Death Mountain Healer Fairy")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Chicken House")] = "a house with a chest";
    t[@intFromEnum(Region.@"Aginahs Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Sahasrahlas Hut")] = "Sahasrahla";
    t[@intFromEnum(Region.@"Kakariko Well (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Kakariko Well (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Blacksmiths Hut")] = "the smith";
    t[@intFromEnum(Region.@"Bat Cave Drop Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Bat Cave (right)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Bat Cave (left)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sick Kids House")] = "the sick kid";
    t[@intFromEnum(Region.@"Hobo Bridge")] = "Light World";
    t[@intFromEnum(Region.@"Lost Woods Hideout (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lost Woods Hideout (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lumberjack Tree (top)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Lumberjack Tree (bottom)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Cave 45")] = "a cave with an item";
    t[@intFromEnum(Region.@"Graveyard Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Checkerboard Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Long Fairy Cave")] = "a fairy fountain";
    t[@intFromEnum(Region.@"Mini Moldorm Cave")] = "a bounty of five items";
    t[@intFromEnum(Region.@"Ice Rod Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Good Bee Cave")] = "a cold bee";
    t[@intFromEnum(Region.@"20 Rupee Cave")] = "a cave with some cash";
    t[@intFromEnum(Region.@"Cave Shop (Lake Hylia)")] = "a common shop";
    t[@intFromEnum(Region.@"Cave Shop (Dark Death Mountain)")] = "a common shop";
    t[@intFromEnum(Region.@"Bonk Rock Cave")] = "a cave with a chest";
    t[@intFromEnum(Region.@"Library")] = "the library";
    t[@intFromEnum(Region.@"Kakariko Gamble Game")] = "a game of chance";
    t[@intFromEnum(Region.@"Potion Shop")] = "the potion shop";
    t[@intFromEnum(Region.@"Lake Hylia Island")] = "Light World";
    t[@intFromEnum(Region.@"Capacity Upgrade")] = "the queen of fairies";
    t[@intFromEnum(Region.@"Two Brothers House")] = "a connector";
    t[@intFromEnum(Region.@"Maze Race Ledge")] = "Light World";
    t[@intFromEnum(Region.@"50 Rupee Cave")] = "a cave with some cash";
    t[@intFromEnum(Region.@"Desert Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Stairs")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Lone Stairs")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Entrance (North) Spot")] = "Light World";
    t[@intFromEnum(Region.@"Desert Palace Main (Outer)")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace Main (Inner)")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace East")] = "Desert Palace";
    t[@intFromEnum(Region.@"Desert Palace North")] = "Desert Palace";
    t[@intFromEnum(Region.@"Eastern Palace")] = "Eastern Palace";
    t[@intFromEnum(Region.@"Master Sword Meadow")] = "Light World";
    t[@intFromEnum(Region.@"Lost Woods Gamble")] = "a game of chance";
    t[@intFromEnum(Region.@"Hyrule Castle Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Hyrule Castle")] = "Hyrule Castle";
    t[@intFromEnum(Region.@"Sewer Drop")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sewers (Dark)")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sewers")] = "a drop's exit";
    t[@intFromEnum(Region.@"Sanctuary")] = "a drop's exit";
    t[@intFromEnum(Region.@"Inverted Agahnims Tower")] = "Castle Tower";
    t[@intFromEnum(Region.@"Agahnim 1")] = "Castle Tower";
    t[@intFromEnum(Region.@"Old Man Cave")] = "a connector";
    t[@intFromEnum(Region.@"Old Man House")] = "a connector";
    t[@intFromEnum(Region.@"Old Man House Back")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain Return Cave")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain Return Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Spectacle Rock Cave (Peak)")] = "a connector";
    t[@intFromEnum(Region.@"East Death Mountain (Bottom)")] = "Light World";
    t[@intFromEnum(Region.@"Hookshot Fairy")] = "fairies deep in a cave";
    t[@intFromEnum(Region.@"Paradox Cave Front")] = "a connector";
    t[@intFromEnum(Region.@"Paradox Cave Chest Area")] = "a connector";
    t[@intFromEnum(Region.@"Paradox Cave")] = "a connector";
    t[@intFromEnum(Region.@"Light World Death Mountain Shop")] = "a common shop";
    t[@intFromEnum(Region.@"East Death Mountain (Top)")] = "Light World";
    t[@intFromEnum(Region.@"Spiral Cave Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Mimic Cave Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Spiral Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Spiral Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Plateau")] = "Light World";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Bottom)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Drop)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Cave (Top)")] = "a connector";
    t[@intFromEnum(Region.@"Fairy Ascension Ledge")] = "Light World";
    t[@intFromEnum(Region.@"Death Mountain (Top)")] = "Light World";
    t[@intFromEnum(Region.@"Bumper Cave Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Tower of Hera (Bottom)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"Tower of Hera (Basement)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"Tower of Hera (Top)")] = "Tower of Hera";
    t[@intFromEnum(Region.@"East Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Northeast Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Palace of Darkness Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"East Dark World Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"South Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Inverted Big Bomb Shop")] = "the bomb shop";
    t[@intFromEnum(Region.@"Archery Game")] = "a game of skill";
    t[@intFromEnum(Region.@"Dark Lake Hylia")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"Dark Lake Hylia Ledge Spike Cave")] = "a spiky hint";
    t[@intFromEnum(Region.@"Hype Cave")] = "a bounty of five items";
    t[@intFromEnum(Region.@"West Dark World")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Grassy Lawn")] = "Dark World";
    t[@intFromEnum(Region.@"Hammer Peg Area")] = "Dark World";
    t[@intFromEnum(Region.@"Bumper Cave Entrance")] = "Dark World";
    t[@intFromEnum(Region.@"Fortune Teller (Dark)")] = "a fortune teller";
    t[@intFromEnum(Region.@"Village of Outcasts Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark Lake Hylia Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Lumberjack Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Potion Shop")] = "a common shop";
    t[@intFromEnum(Region.@"Dark World Hammer Peg Cave")] = "a cave with an item";
    t[@intFromEnum(Region.@"Pyramid Fairy")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Brewery")] = "a house with a chest";
    t[@intFromEnum(Region.@"C-Shaped House")] = "a house with a chest";
    t[@intFromEnum(Region.@"Chest Game")] = "a game of 16 chests";
    t[@intFromEnum(Region.@"Red Shield Shop")] = "the rare shop";
    t[@intFromEnum(Region.@"Inverted Dark Sanctuary")] = "a storyteller";
    t[@intFromEnum(Region.@"Bumper Cave")] = "a connector";
    t[@intFromEnum(Region.@"Skull Woods Forest")] = "Dark World";
    t[@intFromEnum(Region.@"Skull Woods Forest (West)")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Desert")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Desert Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Mire Shed")] = "a cave with two chests";
    t[@intFromEnum(Region.@"Dark Desert Hint")] = "a storyteller";
    t[@intFromEnum(Region.@"Dark Death Mountain")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Turtle Rock (Top)")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain Isolated Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"Dark Death Mountain (East Bottom)")] = "Dark World";
    t[@intFromEnum(Region.@"Superbunny Cave")] = "a connector";
    t[@intFromEnum(Region.@"Spike Cave")] = "Spike Cave";
    t[@intFromEnum(Region.@"Hookshot Cave")] = "a connector";
    t[@intFromEnum(Region.@"Death Mountain Floating Island (Dark World)")] = "Dark World";
    t[@intFromEnum(Region.@"Mimic Cave")] = "Mimic Cave";
    t[@intFromEnum(Region.@"Swamp Palace (Entrance)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (First Room)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (Starting Area)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (Center)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Swamp Palace (North)")] = "Swamp Palace";
    t[@intFromEnum(Region.@"Thieves Town (Entrance)")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Thieves Town (Deep)")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Blind Fight")] = "Thieves' Town";
    t[@intFromEnum(Region.@"Skull Woods First Section")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Right)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Left)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods First Section (Top)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Second Section (Drop)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Second Section")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Final Section (Entrance)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Skull Woods Final Section (Mothula)")] = "Skull Woods";
    t[@intFromEnum(Region.@"Ice Palace (Entrance)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (Main)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (East)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (East Top)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Ice Palace (Kholdstare)")] = "Ice Palace";
    t[@intFromEnum(Region.@"Misery Mire (Entrance)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Main)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (West)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Final Area)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Misery Mire (Vitreous)")] = "Misery Mire";
    t[@intFromEnum(Region.@"Turtle Rock (Entrance)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (First Section)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Chain Chomp Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Second Section)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Big Chest)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Crystaroller Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Dark Room)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Eye Bridge)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Turtle Rock (Trinexx)")] = "Turtle Rock";
    t[@intFromEnum(Region.@"Palace of Darkness (Entrance)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Center)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Big Key Chest)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Bonk Section)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (North)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Maze)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Harmless Hellway)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Palace of Darkness (Final Section)")] = "Palace of Darkness";
    t[@intFromEnum(Region.@"Inverted Ganons Tower (Entrance)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Tile Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Compass Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Hookshot Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Map Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Firesnake Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Teleport Room)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Bottom)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Top)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Before Moldorm)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Ganons Tower (Moldorm)")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Agahnim 2")] = "Ganon's Tower";
    t[@intFromEnum(Region.@"Pyramid")] = "a drop's exit";
    t[@intFromEnum(Region.@"Bottom of Pyramid")] = "a drop's exit";
    t[@intFromEnum(Region.@"Pyramid Ledge")] = "Dark World";
    t[@intFromEnum(Region.@"The Sky")] = "A Dark Sky";
    break :blk t;
};

/// Each location's hint_text, from Regions.py's location_table.
pub const kOpenLocHint = blk: {
    @setEvalBranchQuota(100000);
    var t: [std.enums.values(ErLoc).len][]const u8 = @splat("Hyrule");
    t[@intFromEnum(ErLoc.@"Mushroom")] = "in the woods";
    t[@intFromEnum(ErLoc.@"Bottle Merchant")] = "with a merchant";
    t[@intFromEnum(ErLoc.@"Flute Spot")] = "underground";
    t[@intFromEnum(ErLoc.@"Sunken Treasure")] = "underwater";
    t[@intFromEnum(ErLoc.@"Purple Chest")] = "from a box";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Top")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Left")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Right")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Far Left")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Far Right")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Link's Uncle")] = "with your uncle";
    t[@intFromEnum(ErLoc.@"Secret Passage")] = "near your uncle";
    t[@intFromEnum(ErLoc.@"King Zora")] = "at a high price";
    t[@intFromEnum(ErLoc.@"Zora's Ledge")] = "near Zora";
    t[@intFromEnum(ErLoc.@"Waterfall Fairy - Left")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Waterfall Fairy - Right")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"King's Tomb")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Floodgate Chest")] = "in the dam";
    t[@intFromEnum(ErLoc.@"Link's House")] = "in your home";
    t[@intFromEnum(ErLoc.@"Kakariko Tavern")] = "in the bar";
    t[@intFromEnum(ErLoc.@"Chicken House")] = "near poultry";
    t[@intFromEnum(ErLoc.@"Aginah's Cave")] = "with Aginah";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Left")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Middle")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Right")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla")] = "with the elder";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Top")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Left")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Middle")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Right")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Bottom")] = "in a well";
    t[@intFromEnum(ErLoc.@"Blacksmith")] = "with the smith";
    t[@intFromEnum(ErLoc.@"Magic Bat")] = "with the bat";
    t[@intFromEnum(ErLoc.@"Sick Kid")] = "with the sick";
    t[@intFromEnum(ErLoc.@"Hobo")] = "with the hobo";
    t[@intFromEnum(ErLoc.@"Lost Woods Hideout")] = "near a thief";
    t[@intFromEnum(ErLoc.@"Lumberjack Tree")] = "in a hole";
    t[@intFromEnum(ErLoc.@"Cave 45")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Graveyard Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Checkerboard Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Far Left")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Left")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Right")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Far Right")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Generous Guy")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Ice Rod Cave")] = "in a frozen cave";
    t[@intFromEnum(ErLoc.@"Bonk Rock Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Library")] = "near books";
    t[@intFromEnum(ErLoc.@"Potion Shop")] = "near potions";
    t[@intFromEnum(ErLoc.@"Lake Hylia Island")] = "on an island";
    t[@intFromEnum(ErLoc.@"Maze Race")] = "at the race";
    t[@intFromEnum(ErLoc.@"Desert Ledge")] = "in the desert";
    t[@intFromEnum(ErLoc.@"Desert Palace - Big Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Torch")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Map Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Compass Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Big Key Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Boss")] = "with Lanmolas";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Compass Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Big Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Cannonball Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Big Key Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Map Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Boss")] = "with the Armos";
    t[@intFromEnum(ErLoc.@"Master Sword Pedestal")] = "at the pedestal";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Boomerang Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Map Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Zelda's Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Sewers - Dark Cross")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Left")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Middle")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Right")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sanctuary")] = "in Sanctuary";
    t[@intFromEnum(ErLoc.@"Castle Tower - Room 03")] = "in Castle Tower";
    t[@intFromEnum(ErLoc.@"Castle Tower - Dark Maze")] = "in Castle Tower";
    t[@intFromEnum(ErLoc.@"Old Man")] = "with the old man";
    t[@intFromEnum(ErLoc.@"Spectacle Rock Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Far Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Far Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Middle")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Upper - Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Upper - Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Spiral Cave")] = "in spiral cave";
    t[@intFromEnum(ErLoc.@"Ether Tablet")] = "at a monolith";
    t[@intFromEnum(ErLoc.@"Spectacle Rock")] = "atop a rock";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Basement Cage")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Map Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Big Key Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Compass Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Big Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Boss")] = "with Moldorm";
    t[@intFromEnum(ErLoc.@"Pyramid")] = "on the pyramid";
    t[@intFromEnum(ErLoc.@"Catfish")] = "with a catfish";
    t[@intFromEnum(ErLoc.@"Stumpy")] = "with tree boy";
    t[@intFromEnum(ErLoc.@"Digging Game")] = "underground";
    t[@intFromEnum(ErLoc.@"Bombos Tablet")] = "at a monolith";
    t[@intFromEnum(ErLoc.@"Hype Cave - Top")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Middle Right")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Middle Left")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Bottom")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Generous Guy")] = "with a bat-like man";
    t[@intFromEnum(ErLoc.@"Peg Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Pyramid Fairy - Left")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Pyramid Fairy - Right")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Brewery")] = "alone in a home";
    t[@intFromEnum(ErLoc.@"C-Shaped House")] = "alone in a home";
    t[@intFromEnum(ErLoc.@"Chest Game")] = "as a prize";
    t[@intFromEnum(ErLoc.@"Bumper Cave Ledge")] = "on a ledge";
    t[@intFromEnum(ErLoc.@"Mire Shed - Left")] = "near sparks";
    t[@intFromEnum(ErLoc.@"Mire Shed - Right")] = "near sparks";
    t[@intFromEnum(ErLoc.@"Superbunny Cave - Top")] = "in a connection";
    t[@intFromEnum(ErLoc.@"Superbunny Cave - Bottom")] = "in a connection";
    t[@intFromEnum(ErLoc.@"Spike Cave")] = "beyond spikes";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Top Right")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Top Left")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Bottom Right")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Bottom Left")] = "across pits";
    t[@intFromEnum(ErLoc.@"Floating Island")] = "on an island";
    t[@intFromEnum(ErLoc.@"Mimic Cave")] = "in a cave of mimicry";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Entrance")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Map Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Big Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Compass Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Big Key Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - West Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Flooded Room - Left")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Flooded Room - Right")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Waterfall Room")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Boss")] = "with Arrghus";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Big Key Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Map Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Compass Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Ambush Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Attic")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Big Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Blind's Cell")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Boss")] = "with Blind";
    t[@intFromEnum(ErLoc.@"Skull Woods - Compass Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Map Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Big Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Pot Prison")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Pinball Room")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Big Key Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Bridge Room")] = "near Mothula";
    t[@intFromEnum(ErLoc.@"Skull Woods - Boss")] = "with Mothula";
    t[@intFromEnum(ErLoc.@"Ice Palace - Compass Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Freezor Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Big Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Iced T Room")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Spike Room")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Big Key Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Map Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Boss")] = "with Kholdstare";
    t[@intFromEnum(ErLoc.@"Misery Mire - Big Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Map Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Main Lobby")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Bridge Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Spike Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Compass Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Big Key Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Boss")] = "with Vitreous";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Compass Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Roller Room - Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Roller Room - Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Chain Chomps")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Big Key Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Big Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Crystaroller Room")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Bottom Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Bottom Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Top Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Top Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Boss")] = "with Trinexx";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Shooter Room")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - The Arena - Bridge")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Stalfos Basement")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Big Key Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - The Arena - Ledge")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Map Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Compass Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Basement - Left")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Basement - Right")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Maze - Top")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Maze - Bottom")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Big Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Harmless Hellway")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Boss")] = "with Helmasaur King";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Bob's Torch")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Hope Room - Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Hope Room - Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Tile Room")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Map Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Firesnake Room")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Bob's Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Room - Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Room - Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Mini Helmasaur Room - Left")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Mini Helmasaur Room - Right")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Pre-Moldorm Chest")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Validation Chest")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganon")] = "from me";
    t[@intFromEnum(ErLoc.@"Agahnim 1")] = "from Ganon's wizardry form";
    t[@intFromEnum(ErLoc.@"Agahnim 2")] = "from Ganon's wizardry form";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Prize")] = "Eastern Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Prize")] = "Desert Palace";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Prize")] = "Tower of Hera";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Prize")] = "Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Prize")] = "Swamp Palace";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Prize")] = "Thieves' Town";
    t[@intFromEnum(ErLoc.@"Skull Woods - Prize")] = "Skull Woods";
    t[@intFromEnum(ErLoc.@"Ice Palace - Prize")] = "Ice Palace";
    t[@intFromEnum(ErLoc.@"Misery Mire - Prize")] = "Misery Mire";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Prize")] = "Turtle Rock";
    break :blk t;
};

/// Each location's hint_text, from InvertedRegions.py's location_table.
pub const kInvertedLocHint = blk: {
    @setEvalBranchQuota(100000);
    var t: [std.enums.values(ErLoc).len][]const u8 = @splat("Hyrule");
    t[@intFromEnum(ErLoc.@"Mushroom")] = "in the woods";
    t[@intFromEnum(ErLoc.@"Bottle Merchant")] = "with a merchant";
    t[@intFromEnum(ErLoc.@"Flute Spot")] = "underground";
    t[@intFromEnum(ErLoc.@"Sunken Treasure")] = "underwater";
    t[@intFromEnum(ErLoc.@"Purple Chest")] = "from a box";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Top")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Left")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Right")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Far Left")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Blind's Hideout - Far Right")] = "in a basement";
    t[@intFromEnum(ErLoc.@"Link's Uncle")] = "with your uncle";
    t[@intFromEnum(ErLoc.@"Secret Passage")] = "near your uncle";
    t[@intFromEnum(ErLoc.@"King Zora")] = "at a high price";
    t[@intFromEnum(ErLoc.@"Zora's Ledge")] = "near Zora";
    t[@intFromEnum(ErLoc.@"Waterfall Fairy - Left")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Waterfall Fairy - Right")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"King's Tomb")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Floodgate Chest")] = "in the dam";
    t[@intFromEnum(ErLoc.@"Link's House")] = "in your home";
    t[@intFromEnum(ErLoc.@"Kakariko Tavern")] = "in the bar";
    t[@intFromEnum(ErLoc.@"Chicken House")] = "near poultry";
    t[@intFromEnum(ErLoc.@"Aginah's Cave")] = "with Aginah";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Left")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Middle")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla's Hut - Right")] = "near the elder";
    t[@intFromEnum(ErLoc.@"Sahasrahla")] = "with the elder";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Top")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Left")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Middle")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Right")] = "in a well";
    t[@intFromEnum(ErLoc.@"Kakariko Well - Bottom")] = "in a well";
    t[@intFromEnum(ErLoc.@"Blacksmith")] = "with the smith";
    t[@intFromEnum(ErLoc.@"Magic Bat")] = "with the bat";
    t[@intFromEnum(ErLoc.@"Sick Kid")] = "with the sick";
    t[@intFromEnum(ErLoc.@"Hobo")] = "with the hobo";
    t[@intFromEnum(ErLoc.@"Lost Woods Hideout")] = "near a thief";
    t[@intFromEnum(ErLoc.@"Lumberjack Tree")] = "in a hole";
    t[@intFromEnum(ErLoc.@"Cave 45")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Graveyard Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Checkerboard Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Far Left")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Left")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Right")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Far Right")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Mini Moldorm Cave - Generous Guy")] = "near Moldorms";
    t[@intFromEnum(ErLoc.@"Ice Rod Cave")] = "in a frozen cave";
    t[@intFromEnum(ErLoc.@"Bonk Rock Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Library")] = "near books";
    t[@intFromEnum(ErLoc.@"Potion Shop")] = "near potions";
    t[@intFromEnum(ErLoc.@"Lake Hylia Island")] = "on an island";
    t[@intFromEnum(ErLoc.@"Maze Race")] = "at the race";
    t[@intFromEnum(ErLoc.@"Desert Ledge")] = "in the desert";
    t[@intFromEnum(ErLoc.@"Desert Palace - Big Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Torch")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Map Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Compass Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Big Key Chest")] = "in Desert Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Boss")] = "with Lanmolas";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Compass Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Big Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Cannonball Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Big Key Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Map Chest")] = "in Eastern Palace";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Boss")] = "with the Armos";
    t[@intFromEnum(ErLoc.@"Master Sword Pedestal")] = "at the pedestal";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Boomerang Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Map Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Hyrule Castle - Zelda's Chest")] = "in Hyrule Castle";
    t[@intFromEnum(ErLoc.@"Sewers - Dark Cross")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Left")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Middle")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sewers - Secret Room - Right")] = "in the sewers";
    t[@intFromEnum(ErLoc.@"Sanctuary")] = "in Sanctuary";
    t[@intFromEnum(ErLoc.@"Castle Tower - Room 03")] = "in Castle Tower";
    t[@intFromEnum(ErLoc.@"Castle Tower - Dark Maze")] = "in Castle Tower";
    t[@intFromEnum(ErLoc.@"Old Man")] = "with the old man";
    t[@intFromEnum(ErLoc.@"Spectacle Rock Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Far Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Far Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Lower - Middle")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Upper - Left")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Paradox Cave Upper - Right")] = "in a cave with seven chests";
    t[@intFromEnum(ErLoc.@"Spiral Cave")] = "in spiral cave";
    t[@intFromEnum(ErLoc.@"Ether Tablet")] = "at a monolith";
    t[@intFromEnum(ErLoc.@"Spectacle Rock")] = "atop a rock";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Basement Cage")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Map Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Big Key Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Compass Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Big Chest")] = "in Tower of Hera";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Boss")] = "with Moldorm";
    t[@intFromEnum(ErLoc.@"Pyramid")] = "on the pyramid";
    t[@intFromEnum(ErLoc.@"Catfish")] = "with a catfish";
    t[@intFromEnum(ErLoc.@"Stumpy")] = "with tree boy";
    t[@intFromEnum(ErLoc.@"Digging Game")] = "underground";
    t[@intFromEnum(ErLoc.@"Bombos Tablet")] = "at a monolith";
    t[@intFromEnum(ErLoc.@"Hype Cave - Top")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Middle Right")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Middle Left")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Bottom")] = "near a bat-like man";
    t[@intFromEnum(ErLoc.@"Hype Cave - Generous Guy")] = "with a bat-like man";
    t[@intFromEnum(ErLoc.@"Peg Cave")] = "alone in a cave";
    t[@intFromEnum(ErLoc.@"Pyramid Fairy - Left")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Pyramid Fairy - Right")] = "near a fairy";
    t[@intFromEnum(ErLoc.@"Brewery")] = "alone in a home";
    t[@intFromEnum(ErLoc.@"C-Shaped House")] = "alone in a home";
    t[@intFromEnum(ErLoc.@"Chest Game")] = "as a prize";
    t[@intFromEnum(ErLoc.@"Bumper Cave Ledge")] = "on a ledge";
    t[@intFromEnum(ErLoc.@"Mire Shed - Left")] = "near sparks";
    t[@intFromEnum(ErLoc.@"Mire Shed - Right")] = "near sparks";
    t[@intFromEnum(ErLoc.@"Superbunny Cave - Top")] = "in a connection";
    t[@intFromEnum(ErLoc.@"Superbunny Cave - Bottom")] = "in a connection";
    t[@intFromEnum(ErLoc.@"Spike Cave")] = "beyond spikes";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Top Right")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Top Left")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Bottom Right")] = "across pits";
    t[@intFromEnum(ErLoc.@"Hookshot Cave - Bottom Left")] = "across pits";
    t[@intFromEnum(ErLoc.@"Floating Island")] = "on an island";
    t[@intFromEnum(ErLoc.@"Mimic Cave")] = "in a cave of mimicry";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Entrance")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Map Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Big Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Compass Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Big Key Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - West Chest")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Flooded Room - Left")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Flooded Room - Right")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Waterfall Room")] = "in Swamp Palace";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Boss")] = "with Arrghus";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Big Key Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Map Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Compass Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Ambush Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Attic")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Big Chest")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Blind's Cell")] = "in Thieves' Town";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Boss")] = "with Blind";
    t[@intFromEnum(ErLoc.@"Skull Woods - Compass Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Map Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Big Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Pot Prison")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Pinball Room")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Big Key Chest")] = "in Skull Woods";
    t[@intFromEnum(ErLoc.@"Skull Woods - Bridge Room")] = "near Mothula";
    t[@intFromEnum(ErLoc.@"Skull Woods - Boss")] = "with Mothula";
    t[@intFromEnum(ErLoc.@"Ice Palace - Compass Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Freezor Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Big Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Iced T Room")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Spike Room")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Big Key Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Map Chest")] = "in Ice Palace";
    t[@intFromEnum(ErLoc.@"Ice Palace - Boss")] = "with Kholdstare";
    t[@intFromEnum(ErLoc.@"Misery Mire - Big Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Map Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Main Lobby")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Bridge Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Spike Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Compass Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Big Key Chest")] = "in Misery Mire";
    t[@intFromEnum(ErLoc.@"Misery Mire - Boss")] = "with Vitreous";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Compass Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Roller Room - Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Roller Room - Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Chain Chomps")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Big Key Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Big Chest")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Crystaroller Room")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Bottom Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Bottom Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Top Left")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Eye Bridge - Top Right")] = "in Turtle Rock";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Boss")] = "with Trinexx";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Shooter Room")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - The Arena - Bridge")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Stalfos Basement")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Big Key Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - The Arena - Ledge")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Map Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Compass Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Basement - Left")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Basement - Right")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Maze - Top")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Dark Maze - Bottom")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Big Chest")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Harmless Hellway")] = "in Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Boss")] = "with Helmasaur King";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Bob's Torch")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Hope Room - Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Hope Room - Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Tile Room")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Compass Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - DMs Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Map Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Firesnake Room")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Top Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Top Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Bottom Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Randomizer Room - Bottom Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Bob's Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Room - Left")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Room - Right")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Big Key Chest")] = "in Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Mini Helmasaur Room - Left")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Mini Helmasaur Room - Right")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Pre-Moldorm Chest")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganons Tower - Validation Chest")] = "atop Ganon's Tower";
    t[@intFromEnum(ErLoc.@"Ganon")] = "from me";
    t[@intFromEnum(ErLoc.@"Agahnim 1")] = "from Ganon's wizardry form";
    t[@intFromEnum(ErLoc.@"Agahnim 2")] = "from Ganon's wizardry form";
    t[@intFromEnum(ErLoc.@"Eastern Palace - Prize")] = "Eastern Palace";
    t[@intFromEnum(ErLoc.@"Desert Palace - Prize")] = "Desert Palace";
    t[@intFromEnum(ErLoc.@"Tower of Hera - Prize")] = "Tower of Hera";
    t[@intFromEnum(ErLoc.@"Palace of Darkness - Prize")] = "Palace of Darkness";
    t[@intFromEnum(ErLoc.@"Swamp Palace - Prize")] = "Swamp Palace";
    t[@intFromEnum(ErLoc.@"Thieves' Town - Prize")] = "Thieves' Town";
    t[@intFromEnum(ErLoc.@"Skull Woods - Prize")] = "Skull Woods";
    t[@intFromEnum(ErLoc.@"Ice Palace - Prize")] = "Ice Palace";
    t[@intFromEnum(ErLoc.@"Misery Mire - Prize")] = "Misery Mire";
    t[@intFromEnum(ErLoc.@"Turtle Rock - Prize")] = "Turtle Rock";
    break :blk t;
};

/// An item of Items.py and its hint_text.
pub const ItemHint = struct { name: []const u8, hint: []const u8 };

/// Every item of Items.py's item_table with a hint_text.
pub const kItemHints = [_]ItemHint{
    .{ .name = "Bow", .hint = "The Bow" },
    .{ .name = "Progressive Bow", .hint = "A Bow" },
    .{ .name = "Book of Mudora", .hint = "The Book" },
    .{ .name = "Hammer", .hint = "The Hammer" },
    .{ .name = "Hookshot", .hint = "The Hookshot" },
    .{ .name = "Magic Mirror", .hint = "The Mirror" },
    .{ .name = "Ocarina", .hint = "The Flute" },
    .{ .name = "Pegasus Boots", .hint = "The Boots" },
    .{ .name = "Power Glove", .hint = "The Glove" },
    .{ .name = "Cape", .hint = "The Cape" },
    .{ .name = "Mushroom", .hint = "The Mushroom" },
    .{ .name = "Shovel", .hint = "The Shovel" },
    .{ .name = "Lamp", .hint = "The Lamp" },
    .{ .name = "Magic Powder", .hint = "The Powder" },
    .{ .name = "Moon Pearl", .hint = "The Moon Pearl" },
    .{ .name = "Cane of Somaria", .hint = "The Red Cane" },
    .{ .name = "Fire Rod", .hint = "The Fire Rod" },
    .{ .name = "Flippers", .hint = "The Flippers" },
    .{ .name = "Ice Rod", .hint = "The Ice Rod" },
    .{ .name = "Titans Mitts", .hint = "The Mitts" },
    .{ .name = "Ether", .hint = "Ether" },
    .{ .name = "Bombos", .hint = "Bombos" },
    .{ .name = "Quake", .hint = "Quake" },
    .{ .name = "Bottle", .hint = "A Bottle" },
    .{ .name = "Bottle (Red Potion)", .hint = "A Bottle" },
    .{ .name = "Bottle (Green Potion)", .hint = "A Bottle" },
    .{ .name = "Bottle (Blue Potion)", .hint = "A Bottle" },
    .{ .name = "Bottle (Fairy)", .hint = "A Bottle" },
    .{ .name = "Bottle (Bee)", .hint = "A Bottle" },
    .{ .name = "Bottle (Good Bee)", .hint = "A Bottle" },
    .{ .name = "Master Sword", .hint = "The Master Sword" },
    .{ .name = "Tempered Sword", .hint = "The Tempered Sword" },
    .{ .name = "Sword and Shield", .hint = "The Sword and Shield" },
    .{ .name = "Fighter Sword", .hint = "The Small Sword" },
    .{ .name = "Golden Sword", .hint = "The Golden Sword" },
    .{ .name = "Progressive Sword", .hint = "A sword" },
    .{ .name = "Progressive Glove", .hint = "A Glove" },
    .{ .name = "Silver Arrows", .hint = "The Silver Arrows" },
    .{ .name = "Triforce", .hint = "The Triforce" },
    .{ .name = "Power Star", .hint = "A Power Star" },
    .{ .name = "Triforce Piece", .hint = "A Triforce Piece" },
    .{ .name = "Single Arrow", .hint = "An arrow" },
    .{ .name = "Arrows (10)", .hint = "Ten arrows" },
    .{ .name = "Arrow Upgrade (+10)", .hint = "An arrow capacity upgrade" },
    .{ .name = "Arrow Upgrade (+5)", .hint = "An arrow capacity upgrade" },
    .{ .name = "Single Bomb", .hint = "A bomb" },
    .{ .name = "Bombs (3)", .hint = "Three bombs" },
    .{ .name = "Bombs (10)", .hint = "Ten bombs" },
    .{ .name = "Bomb Upgrade (+10)", .hint = "A bomb capacity upgrade" },
    .{ .name = "Bomb Upgrade (+5)", .hint = "A bomb capacity upgrade" },
    .{ .name = "Blue Mail", .hint = "The Blue Mail" },
    .{ .name = "Red Mail", .hint = "The Red Mail" },
    .{ .name = "Progressive Armor", .hint = "Some Armor" },
    .{ .name = "Blue Boomerang", .hint = "The Blue Boomerang" },
    .{ .name = "Red Boomerang", .hint = "The Red Boomerang" },
    .{ .name = "Blue Shield", .hint = "The Blue Shield" },
    .{ .name = "Red Shield", .hint = "The Red Shield" },
    .{ .name = "Mirror Shield", .hint = "The Mirror Shield" },
    .{ .name = "Progressive Shield", .hint = "A Shield" },
    .{ .name = "Bug Catching Net", .hint = "The Bug Net" },
    .{ .name = "Cane of Byrna", .hint = "The Blue Cane" },
    .{ .name = "Boss Heart Container", .hint = "A Heart" },
    .{ .name = "Sanctuary Heart Container", .hint = "A Heart" },
    .{ .name = "Piece of Heart", .hint = "A Heart Piece" },
    .{ .name = "Rupee (1)", .hint = "A green rupee" },
    .{ .name = "Rupees (5)", .hint = "A blue rupee" },
    .{ .name = "Rupees (20)", .hint = "A red rupee" },
    .{ .name = "Rupees (50)", .hint = "Fifty rupees" },
    .{ .name = "Rupees (100)", .hint = "One hundred rupees" },
    .{ .name = "Rupees (300)", .hint = "Three hundred rupees" },
    .{ .name = "Rupoor", .hint = "A rupoor" },
    .{ .name = "Red Clock", .hint = "A red clock" },
    .{ .name = "Blue Clock", .hint = "A blue clock" },
    .{ .name = "Green Clock", .hint = "A green clock" },
    .{ .name = "Single RNG", .hint = "A new mystery" },
    .{ .name = "Multi RNG", .hint = "A total mystery" },
    .{ .name = "Magic Upgrade (1/2)", .hint = "Half magic" },
    .{ .name = "Magic Upgrade (1/4)", .hint = "Quarter magic" },
    .{ .name = "Small Key (Eastern Palace)", .hint = "A small key to Eastern Palace" },
    .{ .name = "Big Key (Eastern Palace)", .hint = "A big key to Eastern Palace" },
    .{ .name = "Compass (Eastern Palace)", .hint = "A compass to Eastern Palace" },
    .{ .name = "Map (Eastern Palace)", .hint = "A map to Eastern Palace" },
    .{ .name = "Small Key (Desert Palace)", .hint = "A small key to Desert Palace" },
    .{ .name = "Big Key (Desert Palace)", .hint = "A big key to Desert Palace" },
    .{ .name = "Compass (Desert Palace)", .hint = "A compass to Desert Palace" },
    .{ .name = "Map (Desert Palace)", .hint = "A map to Desert Palace" },
    .{ .name = "Small Key (Tower of Hera)", .hint = "A small key to Tower of Hera" },
    .{ .name = "Big Key (Tower of Hera)", .hint = "A big key to Tower of Hera" },
    .{ .name = "Compass (Tower of Hera)", .hint = "A compass to Tower of Hera" },
    .{ .name = "Map (Tower of Hera)", .hint = "A map to Tower of Hera" },
    .{ .name = "Small Key (Escape)", .hint = "A small key to Hyrule Castle" },
    .{ .name = "Big Key (Escape)", .hint = "A big key to Hyrule Castle" },
    .{ .name = "Compass (Escape)", .hint = "A compass to Hyrule Castle" },
    .{ .name = "Map (Escape)", .hint = "A map to Hyrule Castle" },
    .{ .name = "Small Key (Agahnims Tower)", .hint = "A small key to Castle Tower" },
    .{ .name = "Small Key (Palace of Darkness)", .hint = "A small key to Palace of Darkness" },
    .{ .name = "Big Key (Palace of Darkness)", .hint = "A big key to Palace of Darkness" },
    .{ .name = "Compass (Palace of Darkness)", .hint = "A compass to Palace of Darkness" },
    .{ .name = "Map (Palace of Darkness)", .hint = "A map to Palace of Darkness" },
    .{ .name = "Small Key (Thieves Town)", .hint = "A small key to Thieves' Town" },
    .{ .name = "Big Key (Thieves Town)", .hint = "A big key to Thieves' Town" },
    .{ .name = "Compass (Thieves Town)", .hint = "A compass to Thieves' Town" },
    .{ .name = "Map (Thieves Town)", .hint = "A map to Thieves' Town" },
    .{ .name = "Small Key (Skull Woods)", .hint = "A small key to Skull Woods" },
    .{ .name = "Big Key (Skull Woods)", .hint = "A big key to Skull Woods" },
    .{ .name = "Compass (Skull Woods)", .hint = "A compass to Skull Woods" },
    .{ .name = "Map (Skull Woods)", .hint = "A map to Skull Woods" },
    .{ .name = "Small Key (Swamp Palace)", .hint = "A small key to Swamp Palace" },
    .{ .name = "Big Key (Swamp Palace)", .hint = "A big key to Swamp Palace" },
    .{ .name = "Compass (Swamp Palace)", .hint = "A compass to Swamp Palace" },
    .{ .name = "Map (Swamp Palace)", .hint = "A map to Swamp Palace" },
    .{ .name = "Small Key (Ice Palace)", .hint = "A small key to Ice Palace" },
    .{ .name = "Big Key (Ice Palace)", .hint = "A big key to Ice Palace" },
    .{ .name = "Compass (Ice Palace)", .hint = "A compass to Ice Palace" },
    .{ .name = "Map (Ice Palace)", .hint = "A map to Ice Palace" },
    .{ .name = "Small Key (Misery Mire)", .hint = "A small key to Misery Mire" },
    .{ .name = "Big Key (Misery Mire)", .hint = "A big key to Misery Mire" },
    .{ .name = "Compass (Misery Mire)", .hint = "A compass to Misery Mire" },
    .{ .name = "Map (Misery Mire)", .hint = "A map to Misery Mire" },
    .{ .name = "Small Key (Turtle Rock)", .hint = "A small key to Turtle Rock" },
    .{ .name = "Big Key (Turtle Rock)", .hint = "A big key to Turtle Rock" },
    .{ .name = "Compass (Turtle Rock)", .hint = "A compass to Turtle Rock" },
    .{ .name = "Map (Turtle Rock)", .hint = "A map to Turtle Rock" },
    .{ .name = "Small Key (Ganons Tower)", .hint = "A small key to Ganon's Tower" },
    .{ .name = "Big Key (Ganons Tower)", .hint = "A big key to Ganon's Tower" },
    .{ .name = "Compass (Ganons Tower)", .hint = "a comapss to Ganon's Tower" },
    .{ .name = "Map (Ganons Tower)", .hint = "A map to Ganon's Tower" },
    .{ .name = "Small Key (Universal)", .hint = "A small key" },
    .{ .name = "Nothing", .hint = "Nothing" },
};

/// An entrance and what a hint calls its door.
pub const EntHint = struct { ent: Ent, text: []const u8 };

/// Rom.py's InconvenientEntrances.
pub const kInconvenientEntrances = [_]EntHint{
    .{ .ent = .@"Turtle Rock", .text = "Turtle Rock Main" },
    .{ .ent = .@"Misery Mire", .text = "Misery Mire" },
    .{ .ent = .@"Ice Palace", .text = "Ice Palace" },
    .{ .ent = .@"Skull Woods Final Section", .text = "The back of Skull Woods" },
    .{ .ent = .@"Death Mountain Return Cave (West)", .text = "The SW DM foothills cave" },
    .{ .ent = .@"Mimic Cave", .text = "Mimic Ledge" },
    .{ .ent = .@"Dark World Hammer Peg Cave", .text = "The rows of pegs" },
    .{ .ent = .@"Pyramid Fairy", .text = "The crack on the pyramid" },
};

/// Rom.py's OtherEntrances.
pub const kOtherEntrances = [_]EntHint{
    .{ .ent = .@"Eastern Palace", .text = "Eastern Palace" },
    .{ .ent = .@"Elder House (East)", .text = "Elder House" },
    .{ .ent = .@"Elder House (West)", .text = "Elder House" },
    .{ .ent = .@"Two Brothers House (East)", .text = "Eastern Quarreling Brothers' house" },
    .{ .ent = .@"Old Man Cave (West)", .text = "The lower DM entrance" },
    .{ .ent = .@"Hyrule Castle Entrance (South)", .text = "The ground level castle door" },
    .{ .ent = .@"Thieves Town", .text = "Thieves' Town" },
    .{ .ent = .@"Bumper Cave (Bottom)", .text = "The lower Bumper Cave" },
    .{ .ent = .@"Swamp Palace", .text = "Swamp Palace" },
    .{ .ent = .@"Dark Death Mountain Ledge (West)", .text = "The East dark DM connector ledge" },
    .{ .ent = .@"Dark Death Mountain Ledge (East)", .text = "The East dark DM connector ledge" },
    .{ .ent = .@"Superbunny Cave (Top)", .text = "The summit of dark DM cave" },
    .{ .ent = .@"Superbunny Cave (Bottom)", .text = "The base of east dark DM" },
    .{ .ent = .@"Hookshot Cave", .text = "The rock on dark DM" },
    .{ .ent = .@"Desert Palace Entrance (South)", .text = "The book sealed passage" },
    .{ .ent = .@"Tower of Hera", .text = "The Tower of Hera" },
    .{ .ent = .@"Two Brothers House (West)", .text = "The door near the race game" },
    .{ .ent = .@"Old Man Cave (East)", .text = "The SW-most cave on west DM" },
    .{ .ent = .@"Old Man House (Bottom)", .text = "A cave with a door on west DM" },
    .{ .ent = .@"Old Man House (Top)", .text = "The eastmost cave on west DM" },
    .{ .ent = .@"Death Mountain Return Cave (East)", .text = "The westmost cave on west DM" },
    .{ .ent = .@"Spectacle Rock Cave Peak", .text = "The highest cave on west DM" },
    .{ .ent = .@"Spectacle Rock Cave", .text = "The right ledge on west DM" },
    .{ .ent = .@"Spectacle Rock Cave (Bottom)", .text = "The left ledge on west DM" },
    .{ .ent = .@"Paradox Cave (Bottom)", .text = "The southmost cave on east DM" },
    .{ .ent = .@"Paradox Cave (Middle)", .text = "The right paired cave on east DM" },
    .{ .ent = .@"Paradox Cave (Top)", .text = "The east DM summit cave" },
    .{ .ent = .@"Fairy Ascension Cave (Bottom)", .text = "The east DM cave behind rocks" },
    .{ .ent = .@"Fairy Ascension Cave (Top)", .text = "The central ledge on east DM" },
    .{ .ent = .@"Spiral Cave", .text = "The left ledge on east DM" },
    .{ .ent = .@"Spiral Cave (Bottom)", .text = "The SWmost cave on east DM" },
    .{ .ent = .@"Palace of Darkness", .text = "Palace of Darkness" },
    .{ .ent = .@"Hyrule Castle Entrance (West)", .text = "The left castle door" },
    .{ .ent = .@"Hyrule Castle Entrance (East)", .text = "The right castle door" },
    .{ .ent = .@"Agahnims Tower", .text = "The sealed castle door" },
    .{ .ent = .@"Desert Palace Entrance (West)", .text = "The westmost building in the desert" },
    .{ .ent = .@"Desert Palace Entrance (North)", .text = "The northmost cave in the desert" },
    .{ .ent = .@"Blinds Hideout", .text = "Blind's old house" },
    .{ .ent = .@"Lake Hylia Fairy", .text = "A cave NE of Lake Hylia" },
    .{ .ent = .@"Light Hype Fairy", .text = "The cave south of your house" },
    .{ .ent = .@"Desert Fairy", .text = "The cave near the desert" },
    .{ .ent = .@"Chicken House", .text = "The chicken lady's house" },
    .{ .ent = .@"Aginahs Cave", .text = "The open desert cave" },
    .{ .ent = .@"Sahasrahlas Hut", .text = "The house near armos" },
    .{ .ent = .@"Cave Shop (Lake Hylia)", .text = "The cave NW Lake Hylia" },
    .{ .ent = .@"Blacksmiths Hut", .text = "The old smithery" },
    .{ .ent = .@"Sick Kids House", .text = "The central house in Kakariko" },
    .{ .ent = .@"Lost Woods Gamble", .text = "A tree trunk door" },
    .{ .ent = .@"Fortune Teller (Light)", .text = "A building NE of Kakariko" },
    .{ .ent = .@"Snitch Lady (East)", .text = "A house guarded by a snitch" },
    .{ .ent = .@"Snitch Lady (West)", .text = "A house guarded by a snitch" },
    .{ .ent = .@"Bush Covered House", .text = "A house with an uncut lawn" },
    .{ .ent = .@"Tavern (Front)", .text = "A building with a backdoor" },
    .{ .ent = .@"Light World Bomb Hut", .text = "A Kakariko building with no door" },
    .{ .ent = .@"Kakariko Shop", .text = "The old Kakariko shop" },
    .{ .ent = .@"Mini Moldorm Cave", .text = "The cave south of Lake Hylia" },
    .{ .ent = .@"Long Fairy Cave", .text = "The eastmost portal cave" },
    .{ .ent = .@"Good Bee Cave", .text = "The open cave SE Lake Hylia" },
    .{ .ent = .@"20 Rupee Cave", .text = "The rock SE Lake Hylia" },
    .{ .ent = .@"50 Rupee Cave", .text = "The rock near the desert" },
    .{ .ent = .@"Ice Rod Cave", .text = "The sealed cave SE Lake Hylia" },
    .{ .ent = .@"Library", .text = "The old library" },
    .{ .ent = .@"Potion Shop", .text = "The witch's building" },
    .{ .ent = .@"Dam", .text = "The old dam" },
    .{ .ent = .@"Lumberjack House", .text = "The lumberjack house" },
    .{ .ent = .@"Lake Hylia Fortune Teller", .text = "The building NW Lake Hylia" },
    .{ .ent = .@"Kakariko Gamble Game", .text = "The old Kakariko gambling den" },
    .{ .ent = .@"Waterfall of Wishing", .text = "Going behind the waterfall" },
    .{ .ent = .@"Capacity Upgrade", .text = "The cave on the island" },
    .{ .ent = .@"Bonk Rock Cave", .text = "The rock pile near Sanctuary" },
    .{ .ent = .@"Graveyard Cave", .text = "The graveyard ledge" },
    .{ .ent = .@"Checkerboard Cave", .text = "The NE desert ledge" },
    .{ .ent = .@"Cave 45", .text = "The ledge south of haunted grove" },
    .{ .ent = .@"Kings Grave", .text = "The northeastmost grave" },
    .{ .ent = .@"Bonk Fairy (Light)", .text = "The rock pile near your home" },
    .{ .ent = .@"Hookshot Fairy", .text = "The left paired cave on east DM" },
    .{ .ent = .@"Bonk Fairy (Dark)", .text = "The rock pile near the old bomb shop" },
    .{ .ent = .@"Dark Sanctuary Hint", .text = "The dark sanctuary cave" },
    .{ .ent = .@"Dark Lake Hylia Fairy", .text = "The cave NE dark Lake Hylia" },
    .{ .ent = .@"C-Shaped House", .text = "The NE house in Village of Outcasts" },
    .{ .ent = .@"Big Bomb Shop", .text = "The old bomb shop" },
    .{ .ent = .@"Dark Death Mountain Fairy", .text = "The SW cave on dark DM" },
    .{ .ent = .@"Dark Lake Hylia Shop", .text = "The building NW dark Lake Hylia" },
    .{ .ent = .@"Dark World Shop", .text = "The hammer sealed building" },
    .{ .ent = .@"Red Shield Shop", .text = "The fenced in building" },
    .{ .ent = .@"Mire Shed", .text = "The western hut in the mire" },
    .{ .ent = .@"East Dark World Hint", .text = "The dark cave near the eastmost portal" },
    .{ .ent = .@"Dark Desert Hint", .text = "The cave east of the mire" },
    .{ .ent = .@"Spike Cave", .text = "The ledge cave on west dark DM" },
    .{ .ent = .@"Palace of Darkness Hint", .text = "The building south of Kiki" },
    .{ .ent = .@"Dark Lake Hylia Ledge Spike Cave", .text = "The rock SE dark Lake Hylia" },
    .{ .ent = .@"Cave Shop (Dark Death Mountain)", .text = "The base of east dark DM" },
    .{ .ent = .@"Dark World Potion Shop", .text = "The building near the catfish" },
    .{ .ent = .@"Archery Game", .text = "The old archery game" },
    .{ .ent = .@"Dark World Lumberjack Shop", .text = "The northmost Dark World building" },
    .{ .ent = .@"Hype Cave", .text = "The cave south of the old bomb shop" },
    .{ .ent = .@"Brewery", .text = "The Village of Outcasts building with no door" },
    .{ .ent = .@"Dark Lake Hylia Ledge Hint", .text = "The open cave SE dark Lake Hylia" },
    .{ .ent = .@"Chest Game", .text = "The westmost building in the Village of Outcasts" },
    .{ .ent = .@"Dark Desert Fairy", .text = "The eastern hut in the mire" },
    .{ .ent = .@"Dark Lake Hylia Ledge Fairy", .text = "The sealed cave SE dark Lake Hylia" },
    .{ .ent = .@"Fortune Teller (Dark)", .text = "The building NE the Village of Outcasts" },
};

/// Rom.py's InsanityEntrances.
pub const kInsanityEntrances = [_]EntHint{
    .{ .ent = .@"Sanctuary", .text = "Sanctuary" },
    .{ .ent = .@"Lumberjack Tree Cave", .text = "The cave Behind Lumberjacks" },
    .{ .ent = .@"Lost Woods Hideout Stump", .text = "The stump in Lost Woods" },
    .{ .ent = .@"North Fairy Cave", .text = "The cave East of Graveyard" },
    .{ .ent = .@"Bat Cave Cave", .text = "The cave in eastern Kakariko" },
    .{ .ent = .@"Kakariko Well Cave", .text = "The cave in northern Kakariko" },
    .{ .ent = .@"Hyrule Castle Secret Entrance Stairs", .text = "The tunnel near the castle" },
    .{ .ent = .@"Skull Woods First Section Door", .text = "The southeastmost skull" },
    .{ .ent = .@"Skull Woods Second Section Door (East)", .text = "The central open skull" },
    .{ .ent = .@"Skull Woods Second Section Door (West)", .text = "The westmost open skull" },
    .{ .ent = .@"Desert Palace Entrance (East)", .text = "The eastern building in the desert" },
    .{ .ent = .@"Turtle Rock Isolated Ledge Entrance", .text = "The isolated ledge on east dark DM" },
    .{ .ent = .@"Bumper Cave (Top)", .text = "The upper Bumper Cave" },
    .{ .ent = .@"Hookshot Cave Back Entrance", .text = "The stairs on the floating island" },
};

/// Rom.py's InconvenientLocations.
pub const kInconvenientLocations = [_][]const u8{
    "Spike Cave",
    "Sahasrahla",
    "Purple Chest",
    "Swamp Left",
    "Mire Left",
    "Tower of Hera - Big Key Chest",
    "Eastern Palace - Big Key Chest",
    "Thieves' Town - Big Chest",
    "Ice Palace - Big Chest",
    "Ganons Tower - Big Chest",
    "Magic Bat",
};

/// Rom.py's RelevantItems.
pub const kRelevantItems = [_][]const u8{
    "Bow",
    "Book of Mudora",
    "Hammer",
    "Hookshot",
    "Magic Mirror",
    "Ocarina",
    "Pegasus Boots",
    "Power Glove",
    "Cape",
    "Mushroom",
    "Shovel",
    "Lamp",
    "Magic Powder",
    "Moon Pearl",
    "Cane of Somaria",
    "Fire Rod",
    "Flippers",
    "Ice Rod",
    "Titans Mitts",
    "Ether",
    "Bombos",
    "Quake",
    "Bottle",
    "Bottle (Red Potion)",
    "Bottle (Green Potion)",
    "Bottle (Blue Potion)",
    "Bottle (Fairy)",
    "Bottle (Bee)",
    "Bottle (Good Bee)",
    "Master Sword",
    "Tempered Sword",
    "Fighter Sword",
    "Golden Sword",
    "Progressive Sword",
    "Progressive Glove",
    "Master Sword",
    "Power Star",
    "Triforce Piece",
    "Single Arrow",
    "Blue Mail",
    "Red Mail",
    "Progressive Armor",
    "Blue Boomerang",
    "Red Boomerang",
    "Blue Shield",
    "Red Shield",
    "Mirror Shield",
    "Progressive Shield",
    "Bug Catching Net",
    "Cane of Byrna",
    "Magic Upgrade (1/2)",
    "Magic Upgrade (1/4)",
};

/// Rom.py's KeysanityItems.
pub const kKeysanityItems = [_][]const u8{
    "Small Key (Eastern Palace)",
    "Big Key (Eastern Palace)",
    "Small Key (Escape)",
    "Small Key (Desert Palace)",
    "Big Key (Desert Palace)",
    "Small Key (Tower of Hera)",
    "Big Key (Tower of Hera)",
    "Small Key (Agahnims Tower)",
    "Small Key (Palace of Darkness)",
    "Big Key (Palace of Darkness)",
    "Small Key (Thieves Town)",
    "Big Key (Thieves Town)",
    "Small Key (Swamp Palace)",
    "Big Key (Swamp Palace)",
    "Small Key (Skull Woods)",
    "Big Key (Skull Woods)",
    "Small Key (Ice Palace)",
    "Big Key (Ice Palace)",
    "Small Key (Misery Mire)",
    "Big Key (Misery Mire)",
    "Small Key (Turtle Rock)",
    "Big Key (Turtle Rock)",
    "Small Key (Ganons Tower)",
    "Big Key (Ganons Tower)",
};

/// Text.py's junk_texts, in dialogue.txt's spelling (the color code
/// left out, [...] for the ellipsis, [Name] for Link's name).
pub const kJunk = [_][]const u8{
    "It's a secret\nto everybody.\n>",
    "Dodongo\ndislikes\nsmoke.      >",
    "> Digdogger\nhates certain\nkind of sound.",
    "I bet you'd\nlike to have\nmore bombs. >",
    ">Secret power\nis said to be\nin the arrow.",
    "Aim at the\neyes of Gohma.\n>",
    "Grumble,\ngrumble[...]\n>",
    "10th enemy\nhas the bomb.\n>",
    "Go to the\nnext room.\n>",
    ">Thanks, [Name]\nYou're the\nhero of Hyrule",
    "There's always\nmoney in the\nBanana Stand>",
    "\nJust walk away\n>",
    "everybody is\nlooking for\nsomething   >",
    "Candy Is Dandy\nBut liquor\nIs quicker. >",
    "Spring Ball\nare behind\nRidley      >",
    "The gnome asks\nyou to guess\nhis name.   >",
    "I heard beans\non toast is a\ngreat meal. >",
    "> Sweetcorn\non pizza is a\ngreat choice.",
    "> race roms\ndon't have\nspoiler logs",
    "I bet a nice\ncup of tea\nwould help! >",
    "I bet you\nexpected help,\ndidn't you? >",
    "Learn to make\nplogues, easy\nand yummy!  >",
};
