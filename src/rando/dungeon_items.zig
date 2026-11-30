//! Keys, big keys, maps and compasses that leave their dungeons: alttpr.com's
//! Dungeon Items setting (VT's dungeonItems, mc, mcs or full) and Retro's
//! keys that open any dungeon's doors, while a randomized file is played.
//!
//! VT writes each dungeon item as its own receipt number (z3randomizer's
//! 0x70 to 0xaf: the map, compass, big key or small key of one dungeon),
//! and z3randomizer's AddReceivedItemExpanded credits that dungeon whatever
//! dungeon Link is in (newitems.asm's free_map, free_compass, free_bigkey,
//! free_smallkey). Here the game keeps its own four receipt numbers (0x24
//! small key, 0x25 compass, 0x32 big key, 0x33 map), so the item's graphic,
//! the chest, the NPCs and every table indexed by receipt stay as they are,
//! and the dungeon rides alongside: receipt.byteFor notes which dungeon's
//! item it's handing over (noteGiving), and the item receipt
//! (misc.zig's AncillaAdd_ItemReceipt) asks receive() to credit that one.
//!
//! What crediting does, as z3randomizer has it:
//!
//!   small key: the dungeon's key counter in the save block ($7EF37C on,
//!       one per dungeon, Hyrule Castle and the sewers sharing the first as
//!       the game has them); when it's the dungeon Link is in, the key count
//!       the HUD shows and the doors use ($7EF36F) too.
//!   big key, map, compass: the dungeon's bit in $7EF366, $7EF368 or
//!       $7EF364 (0x8000 >> the palace index; both of the first two bits for
//!       Hyrule Castle, which z3randomizer gives the sewers' as well).
//!
//! The item's text (z3randomizer's FreeDungeonItemNotice, VT's
//! rom.freeItemText) names the dungeon: "You have found the map of Skull
//! Woods", or "this dungeon" when Link is in it. It's shown for the kinds
//! that may leave home: maps and compasses from mc on, small keys from mcs,
//! big keys with full. The rest keep the game's own text, as standard does.
//!
//! Retro (cfg.genericKeys()): every small key goes on one counter, z3r's
//! CurrentGenericKeys ($7EF38B), which the key count follows everywhere:
//! into each dungeon (keysOnEntry), out on the overworld, and back when
//! it's saved (saveKeys). A key opens any dungeon's door.
//!
//! mc and up also set VT's rom.mapOnPickup and rom.dungeonCount 'pickup':
//! the world map shows a dungeon's prize once Link has its map
//! (prizeRevealed), and the HUD counts a dungeon's checks once Link has its
//! compass (compassCount).
//!
//! The standard setting (with any mode but Retro) changes nothing: receive()
//! leaves every receipt to the game, and the texts stay the game's.
const std = @import("std");
const items = @import("items.zig");
const game = @import("game.zig");
const texts = @import("texts.zig");
const tracker_data = @import("../tracker_data.zig");
const world_mod = @import("world.zig");

const Item = items.Item;
const Config = world_mod.Config;

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's tests build without it.
extern var g_ram: [131072]u8;

fn sram() []u8 {
    return g_ram[0xf000..0xf500];
}

// Offsets into the save block.
pub const kCompassBits = 0x364;
pub const kBigKeyBits = 0x366;
pub const kMapBits = 0x368;
/// The key count of the dungeon Link is in (0xff outside one).
pub const kCurrentKeys = 0x36f;
/// Each dungeon's key count, by palace index (keySlot).
pub const kDungeonKeys = 0x37c;
/// z3randomizer's CurrentGenericKeys: Retro's keys, for any door.
pub const kGenericKeys = 0x38b;

pub const Class = enum { key, big_key, map, compass };

/// The palace indexes (cur_palace_index_x2 >> 1) of the dungeons: 0 the
/// sewers, 1 Hyrule Castle, 2 Eastern, 3 Desert, 4 Agahnim's Tower, 5 Swamp,
/// 6 Palace of Darkness, 7 Misery Mire, 8 Skull Woods, 9 Ice Palace, 10
/// Tower of Hera, 11 Thieves' Town, 12 Turtle Rock, 13 Ganon's Tower.
pub const kPalaceCount = 14;

/// Each dungeon's name, by palace index, for the item's text.
pub const kNames = [kPalaceCount][]const u8{
    "Hyrule Castle", "Hyrule Castle",      "Eastern Palace", "Desert Palace", "Agahnim's Tower",
    "Swamp Palace",  "Palace of Darkness", "Misery Mire",    "Skull Woods",   "Ice Palace",
    "Tower of Hera", "Thieves' Town",      "Turtle Rock",    "Ganon's Tower",
};

/// A dungeon item: what it is, and the palace index of the dungeon it
/// belongs to (null for Retro's key, which belongs to every one).
pub const Thing = struct { class: Class, palace: ?u8 };

/// What dungeon item `it` is, if it's one. VT's H2 is Hyrule Castle, A1
/// Agahnim's Tower, P1 to P3 the pendant dungeons, D1 to D7 the crystal
/// ones, A2 Ganon's Tower.
pub fn of(it: Item) ?Thing {
    return kThings[@backingInt(it)];
}

const kThings = blk: {
    @setEvalBranchQuota(100000);
    var t: [items.kCount]?Thing = undefined;
    for (std.enums.values(Item)) |it| t[@backingInt(it)] = work(it);
    break :blk t;
};

fn work(it: Item) ?Thing {
    const class: Class = switch (items.kind(it)) {
        .key => .key,
        .big_key => .big_key,
        .map => .map,
        .compass => .compass,
        else => return null,
    };
    const name = @tagName(it);
    if (std.mem.eql(u8, name, "key_gk")) return .{ .class = .key, .palace = null };
    const suffix = name[std.mem.lastIndexOfScalar(u8, name, '_').? + 1 ..];
    return .{ .class = class, .palace = palaceOf(suffix) orelse return null };
}

/// The palace index of VT's dungeon `name` (h2, p1, d3, ...).
fn palaceOf(name: []const u8) ?u8 {
    const table = [_]struct { []const u8, u8 }{
        .{ "h2", 1 },  .{ "p1", 2 },  .{ "p2", 3 },  .{ "a1", 4 }, .{ "d2", 5 },
        .{ "d1", 6 },  .{ "d6", 7 },  .{ "d3", 8 },  .{ "d5", 9 }, .{ "p3", 10 },
        .{ "d4", 11 }, .{ "d7", 12 }, .{ "a2", 13 },
    };
    for (table) |e| {
        if (std.mem.eql(u8, e[0], name)) return e[1];
    }
    return null;
}

/// The kind of dungeon item receipt `j` is, if it's one.
pub fn receiptClass(j: u8) ?Class {
    return switch (j) {
        0x24 => .key,
        0x32 => .big_key,
        0x33 => .map,
        0x25 => .compass,
        else => null,
    };
}

/// What the seed's settings make of dungeon items: which kinds may leave
/// home (VT's region.wild*), and the ROM switches VT's World sets with them.
pub const Rules = struct {
    /// By Class: the kind may be found outside its dungeon, so it's
    /// credited to its own dungeon wherever it's found.
    wild: [4]bool = @splat(false),
    /// By Class: the item's text names its dungeon (rom.freeItemText).
    notice: [4]bool = @splat(false),
    /// Retro's keys: one counter for every dungeon (rom.genericKeys).
    generic: bool = false,
    /// The world map shows a prize once its dungeon's map is had
    /// (rom.mapOnPickup).
    map_on_pickup: bool = false,
    /// The HUD counts a dungeon's checks once its compass is had
    /// (rom.dungeonCount 'pickup').
    compass_count: bool = false,

    pub fn isWild(r: Rules, c: Class) bool {
        return r.wild[@backingInt(c)];
    }
    pub fn hasNotice(r: Rules, c: Class) bool {
        return r.notice[@backingInt(c)];
    }
};

/// World.php's dungeonItems switch: full adds big keys to mcs, mcs small
/// keys to mc, and mc maps and compasses, each with its text.
pub fn rulesFor(cfg: Config) Rules {
    var r: Rules = .{};
    r.generic = cfg.genericKeys();
    const k = @backingInt(Class.key);
    const bk = @backingInt(Class.big_key);
    const m = @backingInt(Class.map);
    const c = @backingInt(Class.compass);
    r.wild[k] = cfg.wildKeys() and !r.generic;
    r.wild[bk] = cfg.wildBigKeys();
    r.wild[m] = cfg.wildMaps();
    r.wild[c] = cfg.wildCompasses();
    switch (cfg.dungeon_items) {
        .standard => {},
        .mc, .mcs, .full => {
            r.notice[m] = true;
            r.notice[c] = true;
            r.map_on_pickup = true;
            r.compass_count = true;
            if (cfg.dungeon_items != .mc) r.notice[k] = true;
            if (cfg.dungeon_items == .full) r.notice[bk] = true;
        },
    }
    return r;
}

/// The rules of the file being played; all off when it isn't randomized.
pub fn rules() Rules {
    if (!game.active()) return .{};
    return rulesFor(game.config());
}

/// The dungeon of the last item of each Class receipt.byteFor handed out,
/// till a receipt of that kind takes it. byteFor runs in the same breath
/// as the receipt (a chest, an NPC, a boss's drop held up), so the last one
/// noted is the one being received.
var g_pending: [4]?Thing = @splat(null);

/// Notes that dungeon item `it` is about to be received (receipt.byteFor).
pub fn noteGiving(it: Item) void {
    const t = of(it) orelse return;
    g_pending[@backingInt(t.class)] = t;
}

fn takePending(c: Class) ?Thing {
    const t = g_pending[@backingInt(c)];
    g_pending[@backingInt(c)] = null;
    return t;
}

/// The palace index of the dungeon Link is in, if he's in one.
pub fn currentPalace() ?u8 {
    if (g_ram[0x1b] == 0) return null; // player_is_indoors
    const x2 = g_ram[0x40c]; // cur_palace_index_x2's low byte
    if (x2 == 0xff or x2 / 2 >= kPalaceCount) return null;
    return x2 / 2;
}

/// Whether palace indexes `a` and `b` are one dungeon: Hyrule Castle and
/// its sewers are.
pub fn sameDungeon(a: u8, b: ?u8) bool {
    const bb = b orelse return false;
    return a == bb or (a <= 1 and bb <= 1);
}

/// Dungeon `palace`'s byte in the per-dungeon key counts, as the game
/// numbers them (SaveDungeonKeys): the sewers and the castle share one.
pub fn keySlot(palace: u8) u16 {
    return kDungeonKeys + @as(u16, if (palace <= 1) 0 else palace);
}

/// Dungeon `palace`'s bit in the big key, map and compass words.
pub fn bit(palace: u8) u16 {
    return if (palace <= 1) 0xc000 else @as(u16, 0x8000) >> @intCast(palace);
}

fn orWord(block: []u8, off: u16, mask: u16) void {
    const w = std.mem.readInt(u16, block[off..][0..2], .little);
    std.mem.writeInt(u16, block[off..][0..2], w | mask, .little);
}

fn hasBit(block: []const u8, off: u16, palace: u8) bool {
    const w = std.mem.readInt(u16, block[off..][0..2], .little);
    return w & bit(palace) != 0;
}

/// Whether Link has dungeon `palace`'s map.
pub fn hasMap(block: []const u8, palace: u8) bool {
    return hasBit(block, kMapBits, palace);
}

/// Whether Link has dungeon `palace`'s compass.
pub fn hasCompass(block: []const u8, palace: u8) bool {
    return hasBit(block, kCompassBits, palace);
}

fn plusOne(n: u8) u8 {
    return if (n == 0xff) 1 else @min(n + 1, 99);
}

/// Credits dungeon item `t` to save block `block`, with Link in dungeon
/// `cur` (null outside one), as z3randomizer's free_* item behaviors do.
pub fn credit(t: Thing, cur: ?u8, block: []u8) void {
    const palace = t.palace orelse cur orelse return;
    switch (t.class) {
        .key => {
            if (sameDungeon(palace, cur)) {
                block[kCurrentKeys] = plusOne(block[kCurrentKeys]);
                block[keySlot(palace)] = block[kCurrentKeys];
            } else {
                block[keySlot(palace)] = plusOne(block[keySlot(palace)]);
            }
        },
        .big_key => orWord(block, kBigKeyBits, bit(palace)),
        .map => orWord(block, kMapBits, bit(palace)),
        .compass => orWord(block, kCompassBits, bit(palace)),
    }
}

/// Retro's small key: one more on the counter every door takes from.
pub fn creditGeneric(block: []u8) void {
    const n = plusOne(genericCount(block));
    block[kCurrentKeys] = n;
    block[kGenericKeys] = n;
}

/// Retro's key count: the one in hand, or the saved one when the game's
/// put the key count away (0xff).
fn genericCount(block: []const u8) u8 {
    const cur = block[kCurrentKeys];
    return if (cur != 0xff) cur else block[kGenericKeys];
}

/// The text being shown for the dungeon item just received.
const Notice = struct { class: Class, palace: u8, here: bool };
var g_notice: ?Notice = null;
/// The message number the notice was given, once the receipt asked.
var g_armed: ?u16 = null;

/// While randomized, the item receipt for receipt number `j`: when it's a
/// dungeon item these settings credit to its own dungeon, does that to
/// save block `block` and says so, and the receipt leaves the game's own
/// effect out. False leaves the receipt to the game.
pub fn receive(j: u8, block: []u8) bool {
    g_notice = null;
    if (!game.active()) return false;
    const class = receiptClass(j) orelse return false;
    const r = rules();
    const pending = takePending(class);
    if (class == .key and r.generic) {
        creditGeneric(block);
        return true;
    }
    if (!r.isWild(class)) return false;
    const t = pending orelse return false;
    const cur = currentPalace();
    const palace = t.palace orelse cur orelse return false;
    credit(.{ .class = class, .palace = palace }, cur, block);
    if (r.hasNotice(class)) g_notice = .{ .class = class, .palace = palace, .here = sameDungeon(palace, cur) };
    return true;
}

/// The message numbers a notice is given as, by Class: the game's own for
/// a compass (95), map (96) and big key (108), whose lines say near enough
/// should a notice not be built; the compass's for a small key, which has
/// none. A notice is written in the US text, which messaging.zig shows it
/// in whatever the language, as alttpr.com has only that one.
const kNoticeMsg = [4]u16{ 95, 108, 96, 95 };

/// The text to show for receipt `j`, given the game's `msg` (-1 for none):
/// the notice naming the dungeon, when the item just received has one.
pub fn message(j: u8, msg: i16) i16 {
    g_armed = null;
    const n = g_notice orelse return msg;
    g_notice = null;
    if (receiptClass(j) != n.class) return msg;
    const m = kNoticeMsg[@backingInt(n.class)];
    g_armed = m;
    g_shown = n;
    return @intCast(m);
}

var g_shown: Notice = undefined;
var g_out: [256]u8 = undefined;

/// The lines of a notice, z3randomizer's itemtext.asm: what was found, and
/// of which dungeon.
fn prose(c: Class) []const u8 {
    return switch (c) {
        .map => "You have found\nthe map of\n{item}",
        .compass => "You have found\nthe compass of\n{item}",
        .big_key => "Oh look!  It's\nthe big key of\n{item}",
        .key => "This is a\nsmall key to\n{item}",
    };
}

/// The notice's name for dungeon `palace`, or "this dungeon" when Link is
/// in it.
fn noticeName(n: Notice) []const u8 {
    return if (n.here) "this dungeon" else kNames[n.palace];
}

/// Whether build() writes message `msg` as a notice the next time it's
/// opened (which it does once).
pub fn armedFor(msg: u16) bool {
    return g_armed == msg;
}

/// Message `msg` written as the notice the receipt asked for, encoded as
/// the US dialogue asset holds a message and laid out with the font's
/// `widths` (messaging.zig's Text_LoadCharacterBuffer asks); null for the
/// game's own.
pub fn build(msg: u16, widths: []const u8) ?[]const u8 {
    if (!armedFor(msg)) return null;
    const m = g_armed orelse return null;
    if (m != msg) return null;
    g_armed = null;
    return texts.layout(prose(g_shown.class), noticeName(g_shown), null, widths, &g_out);
}

/// Whether Retro's keys are in play: every key on one counter.
pub fn genericKeys() bool {
    return rules().generic;
}

/// The key count to give Link as he enters somewhere, given the game's
/// own `vanilla` (a dungeon's saved count, or 0xff for none): with Retro's
/// keys, the one counter, wherever he is.
pub fn keysOnEntry(vanilla: u8) u8 {
    if (!genericKeys()) return vanilla;
    const block = sram();
    const n = genericCount(block);
    block[kGenericKeys] = n;
    return n;
}

/// Where the game puts the key count away (SaveDungeonKeys, a death in a
/// dungeon): with Retro's keys, onto the one counter, and true so the game
/// leaves the dungeon's own count alone.
pub fn saveKeys() bool {
    if (!genericKeys()) return false;
    const block = sram();
    block[kGenericKeys] = genericCount(block);
    return true;
}

/// Whether a small key receipt (0x24) at a spot that gives the game's own
/// key without holding it up (the Tower of Hera's caged key, a dash
/// torch's) is the dungeon's own: it is unless keys roam and the key just
/// asked for (game.giveAt) belongs to another dungeon.
pub fn homeKey(j: u8) bool {
    if (j != 0x24) return false;
    const r = rules();
    if (r.generic or !r.isWild(.key)) return true;
    const t = g_pending[@backingInt(Class.key)] orelse return true;
    const palace = t.palace orelse return true;
    return sameDungeon(palace, currentPalace());
}

/// z3randomizer's MapOverlay ($7EF414): dungeons whose prizes the world
/// map shows without their maps, as Sahasrahla's and the bomb shop's
/// hints reveal them (VT's setMapRevealSahasrahla and
/// setMapRevealBombShop). The same bits as the map word.
pub const kMapOverlay = 0x414;

/// Whether the world map may show dungeon `palace`'s prize: always, unless
/// maps are found (mapOnPickup), when it takes the dungeon's map or a hint
/// that reveals it (kMapOverlay).
pub fn prizeRevealed(palace: u8) bool {
    if (!rules().map_on_pickup) return true;
    if (palace >= kPalaceCount) return true;
    const block = sram();
    return hasMap(block, palace) or hasBit(block, kMapOverlay, palace);
}

/// A dungeon's checks for the HUD (rom.dungeonCount): how many of its
/// item locations have been looked in, of how many.
pub const Count = struct { checked: u8, total: u8 };

/// Each palace index's dungeon in the tracker's table (tracker_data.zig),
/// whose room flags say which of its locations have been looked in.
const kTrackerShort = [kPalaceCount][]const u8{ "HC", "HC", "EP", "DP", "CT", "SP", "PoD", "MM", "SW", "IP", "ToH", "TT", "TR", "GT" };

/// Dungeon `palace`'s count, from the room flags in save block `block`.
pub fn countIn(block: []const u8, palace: u8) Count {
    var n: Count = .{ .checked = 0, .total = 0 };
    for (tracker_data.kDungeons) |d| {
        if (!std.mem.eql(u8, d.short, kTrackerShort[palace])) continue;
        for (d.checks) |c| {
            n.total += 1;
            if (block[c.off] & c.mask != 0) n.checked += 1;
        }
    }
    return n;
}

/// The HUD's count for the dungeon Link is in, when it shows: the seed's
/// compasses are found (dungeonCount 'pickup') and Link has this one's.
pub fn compassCount() ?Count {
    if (!rules().compass_count) return null;
    const palace = currentPalace() orelse return null;
    if (!hasCompass(sram(), palace)) return null;
    return countIn(sram(), palace);
}

/// Where the HUD's count goes (z3randomizer's DrawCompassCounts, at
/// HUDTileMapBuffer+$94): row 2 of the HUD tilemap, from column 10,
/// under the rupees and bombs.
pub const kCountRow = 2;
pub const kCountCol = 10;

/// The HUD's empty tile, a digit's, and a piece of the line beside -LIFE-,
/// which stands for z3randomizer's slash (the game's HUD has none).
const kBlankTile: u16 = 0x207f;
const kDigitTile: u16 = 0x2490;
const kDashTile: u16 = 0x288b;

/// The five HUD tiles of count `n`: checked, a dash, the total, each two
/// digits.
pub fn countTiles(n: ?Count) [5]u16 {
    const c = n orelse return @splat(kBlankTile);
    return .{
        kDigitTile + c.checked / 10 % 10, kDigitTile + c.checked % 10, kDashTile,
        kDigitTile + c.total / 10 % 10,   kDigitTile + c.total % 10,
    };
}

/// The tiles the HUD draws at kCountRow, kCountCol while the seed counts
/// a dungeon's checks (blank where it has none to show), or null to leave
/// the HUD as the game has it.
pub fn hudCount() ?[5]u16 {
    if (!rules().compass_count) return null;
    return countTiles(compassCount());
}

const testing = std.testing;

test "the HUD's count is two digits each side of the dash" {
    const t = countTiles(.{ .checked = 3, .total = 27 });
    try testing.expectEqual([5]u16{ 0x2490, 0x2493, 0x288b, 0x2492, 0x2497 }, t);
    try testing.expectEqual([5]u16{ kBlankTile, kBlankTile, kBlankTile, kBlankTile, kBlankTile }, countTiles(null));
}

test "every dungeon item names its dungeon, and Retro's key every one" {
    for (std.enums.values(Item)) |it| {
        if (!items.isDungeonItem(it)) {
            try testing.expect(of(it) == null);
            continue;
        }
        const t = of(it) orelse return error.NoDungeon;
        if (it == .key_gk) {
            try testing.expect(t.palace == null);
        } else {
            try testing.expect(t.palace.? < kPalaceCount);
        }
    }
    try testing.expectEqual(Thing{ .class = .key, .palace = 8 }, of(.key_d3).?);
    try testing.expectEqual(Thing{ .class = .big_key, .palace = 6 }, of(.big_key_d1).?);
    try testing.expectEqual(Thing{ .class = .map, .palace = 1 }, of(.map_h2).?);
    try testing.expectEqual(Thing{ .class = .compass, .palace = 13 }, of(.compass_a2).?);
    try testing.expectEqual(Thing{ .class = .key, .palace = 10 }, of(.key_p3).?);
}

test "a key for another dungeon goes on that dungeon's count, one for this one on the HUD's too" {
    var block: [0x500]u8 = @splat(0);
    block[kCurrentKeys] = 2;
    block[keySlot(8)] = 1;
    // In Skull Woods (8), a key of Swamp Palace (5).
    credit(.{ .class = .key, .palace = 5 }, 8, &block);
    try testing.expectEqual(@as(u8, 2), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 1), block[keySlot(5)]);
    // And one of Skull Woods.
    credit(.{ .class = .key, .palace = 8 }, 8, &block);
    try testing.expectEqual(@as(u8, 3), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 3), block[keySlot(8)]);
    // Outside, where the key count's put away.
    block[kCurrentKeys] = 0xff;
    credit(.{ .class = .key, .palace = 8 }, null, &block);
    try testing.expectEqual(@as(u8, 0xff), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 4), block[keySlot(8)]);
    // The castle and its sewers share one.
    block[kCurrentKeys] = 0;
    credit(.{ .class = .key, .palace = 1 }, 0, &block);
    try testing.expectEqual(@as(u8, 1), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 1), block[keySlot(0)]);
}

test "a big key, map or compass sets its dungeon's bit, the castle both of its" {
    var block: [0x500]u8 = @splat(0);
    credit(.{ .class = .big_key, .palace = 8 }, 2, &block);
    try testing.expectEqual(@as(u8, 0x80), block[kBigKeyBits]); // as tracker_data has it
    credit(.{ .class = .map, .palace = 2 }, null, &block);
    try testing.expectEqual(@as(u8, 0x20), block[kMapBits + 1]);
    credit(.{ .class = .compass, .palace = 1 }, null, &block);
    try testing.expectEqual(@as(u8, 0xc0), block[kCompassBits + 1]);
    try testing.expect(hasMap(&block, 2));
    try testing.expect(!hasMap(&block, 3));
    try testing.expect(hasCompass(&block, 0));
}

test "Retro's keys are one count, in a dungeon or out" {
    var block: [0x500]u8 = @splat(0);
    block[kCurrentKeys] = 0xff;
    creditGeneric(&block);
    try testing.expectEqual(@as(u8, 1), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 1), block[kGenericKeys]);
    block[kCurrentKeys] = 0xff;
    block[kGenericKeys] = 4;
    creditGeneric(&block);
    try testing.expectEqual(@as(u8, 5), block[kCurrentKeys]);
    try testing.expectEqual(@as(u8, 5), block[kGenericKeys]);
}

test "each setting lets out what VT's does, with its text" {
    const std_rules = rulesFor(.{});
    for (std.enums.values(Class)) |c| {
        try testing.expect(!std_rules.isWild(c));
        try testing.expect(!std_rules.hasNotice(c));
    }
    try testing.expect(!std_rules.map_on_pickup and !std_rules.compass_count and !std_rules.generic);
    const mc = rulesFor(.{ .dungeon_items = .mc });
    try testing.expect(mc.isWild(.map) and mc.isWild(.compass) and !mc.isWild(.key) and !mc.isWild(.big_key));
    try testing.expect(mc.hasNotice(.map) and !mc.hasNotice(.key));
    try testing.expect(mc.map_on_pickup and mc.compass_count);
    const mcs = rulesFor(.{ .dungeon_items = .mcs });
    try testing.expect(mcs.isWild(.key) and mcs.hasNotice(.key) and !mcs.isWild(.big_key));
    const full = rulesFor(.{ .dungeon_items = .full });
    try testing.expect(full.isWild(.big_key) and full.hasNotice(.big_key));
    const retro = rulesFor(.{ .mode = .retro });
    try testing.expect(retro.generic and !retro.isWild(.key) and !retro.hasNotice(.key));
}

test "every notice fits the text box, for every dungeon" {
    // The US font's widths, as texts.zig's tests have them.
    const widths = [99]u8{
        6, 6, 6, 6, 6, 6, 6, 6, 3, 6, 6, 6, 7, 6, 6, 6, 6, 6, 6, 7, 6, 7, 7, 7, 7,
        6, 6, 6, 6, 6, 6, 6, 6, 6, 3, 5, 6, 3, 7, 6, 6, 6, 6, 5, 6, 6, 6, 7, 7, 7,
        7, 6, 6, 4, 6, 6, 6, 6, 6, 6, 6, 6, 3, 7, 6, 4, 4, 6, 8, 6, 6, 6, 6, 6, 8,
        8, 8, 7, 7, 7, 7, 4, 8, 8, 8, 8, 8, 8, 8, 4, 8, 8, 8, 8, 8, 8, 8, 8, 4,
    };
    var out: [256]u8 = undefined;
    for (std.enums.values(Class)) |c| {
        for (kNames) |name| _ = texts.layout(prose(c), name, null, &widths, &out) orelse return error.DidNotFit;
        _ = texts.layout(prose(c), "this dungeon", null, &widths, &out) orelse return error.DidNotFit;
    }
}

test "a dungeon's count is its tracker checks" {
    var block: [0x500]u8 = @splat(0);
    const ep = countIn(&block, 2);
    try testing.expectEqual(@as(u8, 6), ep.total);
    try testing.expectEqual(@as(u8, 0), ep.checked);
    block[0x191] |= 0x08; // the Armos Knights beaten
    try testing.expectEqual(@as(u8, 1), countIn(&block, 2).checked);
    try testing.expectEqual(countIn(&block, 0), countIn(&block, 1));
    for (0..kPalaceCount) |p| try testing.expect(countIn(&block, @intCast(p)).total > 0);
}

test "a notice is asked for only with its own receipt" {
    g_notice = .{ .class = .map, .palace = 8, .here = false };
    try testing.expectEqual(@as(i16, 96), message(0x33, 96));
    try testing.expectEqual(@as(?u16, 96), g_armed);
    g_notice = .{ .class = .key, .palace = 8, .here = false };
    try testing.expectEqual(@as(i16, 95), message(0x24, -1));
    try testing.expectEqual(@as(i16, 107), message(0x3c, 107));
    try testing.expect(g_armed == null);
}
