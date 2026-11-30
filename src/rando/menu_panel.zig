//! The item menu as alttpr.com draws it in a randomized file: z3randomizer's
//! (MIT) menu hooks and pendantcrystalhud.asm.
//!
//! In every randomized file, the box under the items (the one headed DO)
//! shows no abilities: hooks.asm turns the game's "lacks this ability"
//! branch at 0x8DE6F4 into one that's always taken, and returns before the
//! gloves' Lift 1 or Lift 2. The boots, gloves, flippers and Moon Pearl move
//! up into the room (DrawBootsInMenuLocation and the rest): three rows, or
//! five with the dungeon items panel below them.
//!
//! The panel (DrawHUDDungeonItems) is VT's rom.freeItemMenu, which World.php
//! sets from the dungeon items setting: maps and compasses from mc on, small
//! keys from mcs, big keys with full, and bosses beaten under glitched logic
//! (HybridMajorGlitches and up, VT's canOneFrameClipUW). A row of dungeons
//! (HC, AT, L1 to L3 for the pendants', D1 to D7 for the crystals', GT),
//! then up to three rows under them, each with its icon at the left: each
//! dungeon's small keys, its big key and its boss, or its map and its
//! compass, which take the panel when nothing else is shown, or while
//! Select is held (z3randomizer's HudFlag 0x20; SelectHold, since a tap of
//! Select opens the save menu here).
//!
//! Its letters and icons are z3randomizer's own tiles (kGlyphs, from its HUD
//! graphics as an alttpr.com seed has them in video memory), patched into
//! the HUD's tiles at kTileBase while the menu's open: 0x1e0 on is the text
//! box's room, blank and unused while there's no message, and the text draws
//! its own letters there again when there is one.
const std = @import("std");
const game = @import("game.zig");
const world_mod = @import("world.zig");

const Config = world_mod.Config;

/// rom.freeItemMenu's bits.
pub const kSmallKeys: u8 = 0x01;
pub const kBigKeys: u8 = 0x02;
pub const kMaps: u8 = 0x04;
pub const kCompasses: u8 = 0x08;
pub const kBosses: u8 = 0x10;

/// What the panel shows for settings `cfg`, as World.php works it out.
pub fn flagsFor(cfg: Config) u8 {
    var f: u8 = switch (cfg.dungeon_items) {
        .standard => 0,
        .mc => kMaps | kCompasses,
        .mcs => kMaps | kCompasses | kSmallKeys,
        .full => kMaps | kCompasses | kSmallKeys | kBigKeys,
    };
    if (cfg.canOneFrameClipUW()) f |= kBosses;
    return f;
}

/// The panel's bits in the file being played, or null when it isn't a
/// randomized one (the game's own menu, abilities and all).
pub fn flags() ?u8 {
    if (!game.active()) return null;
    return flagsFor(game.config());
}

/// The row the boots, gloves, flippers and Moon Pearl are drawn on, where
/// the game has them on row 27.
pub fn equipmentRow(f: u8) i32 {
    return if (f != 0) 22 else 24;
}

/// Where the panel's glyphs go in the HUD's tiles.
pub const kTileBase: u16 = 0x1e0;
const kSkull = kTileBase + 13;
const kSmallKey = kTileBase + 14;
const kBigKey = kTileBase + 15;
const kCompass = kTileBase + 16;
const kMap = kTileBase + 17;
const kCheck = kTileBase + 18;
const kDigits = kTileBase + 19; // 1 to 9

/// z3randomizer's tiles, by the numbers its HUD has them at: the 13 names
/// (0x150 on), the skull (0x0f), small key (0x10), big key (0x11), compass
/// (0x20), map (0x21), check (0x26) and the digits 1 to 9 (0x17 on), each
/// as video memory holds a 2bpp tile.
const kGlyphs = [_][8]u16{
    .{ 0xffff, 0xffac, 0xffab, 0xffab, 0xff8b, 0xffab, 0xffac, 0xffff }, // HC
    .{ 0xffff, 0xffbd, 0xffb9, 0xffbd, 0xffbd, 0xffbd, 0xff88, 0xffff }, // L1 (Eastern)
    .{ 0xffff, 0xffbd, 0xffba, 0xffbe, 0xffbd, 0xffbb, 0xff88, 0xffff }, // L2 (Desert)
    .{ 0xffff, 0xffbd, 0xffba, 0xffbe, 0xffbd, 0xffbe, 0xff89, 0xffff }, // L3 (Hera)
    .{ 0xffff, 0xffd8, 0xff8d, 0xffad, 0xff8d, 0xffad, 0xffad, 0xffff }, // AT
    .{ 0xffff, 0xff9d, 0xffa9, 0xffad, 0xffad, 0xffad, 0xff98, 0xffff }, // D1 (Palace of Darkness)
    .{ 0xffff, 0xff9d, 0xffaa, 0xffae, 0xffad, 0xffab, 0xff98, 0xffff }, // D2 (Swamp)
    .{ 0xffff, 0xff9d, 0xffaa, 0xffae, 0xffad, 0xffae, 0xff99, 0xffff }, // D3 (Skull Woods)
    .{ 0xffff, 0xff9d, 0xffa9, 0xffa5, 0xffa0, 0xffad, 0xff9d, 0xffff }, // D4 (Thieves' Town)
    .{ 0xffff, 0xff98, 0xffab, 0xffad, 0xffae, 0xffaa, 0xff9d, 0xffff }, // D5 (Ice)
    .{ 0xffff, 0xff9c, 0xffab, 0xffa9, 0xffaa, 0xffaa, 0xff9d, 0xffff }, // D6 (Mire)
    .{ 0xffff, 0xff98, 0xffaa, 0xffae, 0xffad, 0xffad, 0xff9d, 0xffff }, // D7 (Turtle Rock)
    .{ 0xffff, 0xffc8, 0xffbd, 0xffbd, 0xffad, 0xffb5, 0xffcd, 0xffff }, // GT
    .{ 0xffff, 0xc3ff, 0xa5ff, 0xa5ff, 0x81ff, 0xc3ff, 0xc3ff, 0xffff }, // skull
    .{ 0xffff, 0xe1ff, 0xedff, 0xedff, 0xc1ff, 0x9fff, 0x9fff, 0xffff }, // small key
    .{ 0xffff, 0x45ff, 0x01ff, 0xabff, 0xc7ff, 0xcfff, 0xc7ff, 0xdfff }, // big key
    .{ 0xffff, 0xe7ff, 0xdbff, 0xa5ff, 0xbde7, 0xdbff, 0xe7ff, 0xffff }, // compass
    .{ 0xffff, 0xe7ff, 0xcbf7, 0xd5ef, 0x95ef, 0xa9df, 0xc3ff, 0xffff }, // map
    .{ 0xffff, 0xfffe, 0xfffc, 0xfff9, 0xff93, 0xffc7, 0xffe7, 0xffff }, // check
    .{ 0xffff, 0xffc7, 0xffe7, 0xffe7, 0xffe7, 0xffe7, 0xffc3, 0xffff }, // 1
    .{ 0xffff, 0xffc7, 0xffb3, 0xfff3, 0xffe7, 0xffcf, 0xff83, 0xffff }, // 2
    .{ 0xffff, 0xff87, 0xfff3, 0xff87, 0xfff3, 0xffb3, 0xff87, 0xffff }, // 3
    .{ 0xffff, 0xffb3, 0xffb3, 0xffb7, 0xff83, 0xffe7, 0xffc7, 0xffff }, // 4
    .{ 0xffff, 0xffc3, 0xff9f, 0xff87, 0xfff3, 0xfff3, 0xff87, 0xffff }, // 5
    .{ 0xffff, 0xffe3, 0xffcf, 0xff87, 0xffb3, 0xffb3, 0xff87, 0xffff }, // 6
    .{ 0xffff, 0xffc3, 0xff93, 0xffbb, 0xfff3, 0xffe7, 0xffcf, 0xffff }, // 7
    .{ 0xffff, 0xffc7, 0xffb3, 0xff83, 0xffb3, 0xffb3, 0xffc7, 0xffff }, // 8
    .{ 0xffff, 0xffc7, 0xffb3, 0xffb3, 0xff83, 0xfff3, 0xffc7, 0xffff }, // 9
};

/// A tile of the panel: z3randomizer's tile map words, priority and palette
/// with one of kGlyphs.
fn pal2(tile: u16) u16 {
    return 0x2800 | tile;
}
fn pal3(tile: u16) u16 {
    return 0x2c00 | tile;
}
/// The menu's black.
const kBlank: u16 = 0x24f5;

/// The dungeons, in z3randomizer's order: the column each is drawn in, its
/// small key count's place in the save block, its bit in the big key, map
/// and compass words, and its boss's room.
const Dungeon = struct { col: u8, keys: u16, mask: u16, boss_room: u16 };
const kDungeons = [13]Dungeon{
    .{ .col = 3, .keys = 0x37d, .mask = 0xc000, .boss_room = 0x80 }, // Hyrule Castle
    .{ .col = 6, .keys = 0x37e, .mask = 0x2000, .boss_room = 0xc8 }, // Eastern
    .{ .col = 7, .keys = 0x37f, .mask = 0x1000, .boss_room = 0x33 }, // Desert
    .{ .col = 8, .keys = 0x386, .mask = 0x0020, .boss_room = 0x07 }, // Hera
    .{ .col = 4, .keys = 0x380, .mask = 0x0800, .boss_room = 0x20 }, // Agahnim's Tower
    .{ .col = 10, .keys = 0x382, .mask = 0x0200, .boss_room = 0x5a }, // Palace of Darkness
    .{ .col = 11, .keys = 0x381, .mask = 0x0400, .boss_room = 0x06 }, // Swamp
    .{ .col = 12, .keys = 0x384, .mask = 0x0080, .boss_room = 0x29 }, // Skull Woods
    .{ .col = 13, .keys = 0x387, .mask = 0x0010, .boss_room = 0xac }, // Thieves' Town
    .{ .col = 14, .keys = 0x385, .mask = 0x0040, .boss_room = 0xde }, // Ice
    .{ .col = 15, .keys = 0x383, .mask = 0x0100, .boss_room = 0x90 }, // Mire
    .{ .col = 16, .keys = 0x388, .mask = 0x0008, .boss_room = 0xa4 }, // Turtle Rock
    .{ .col = 18, .keys = 0x389, .mask = 0x0004, .boss_room = 0x0d }, // Ganon's Tower
};

/// The panel's place in the menu: its rows 25 to 28, columns 2 to 18.
pub const kTop = 25;
pub const kLeft = 2;
pub const kRows = 4;
pub const kCols = 17;
/// What goes in each of the panel's cells, null to leave it as the box has it.
pub const Cells = [kRows][kCols]?u16;

fn word(block: []const u8, at: u16) u16 {
    return std.mem.readInt(u16, block[at..][0..2], .little);
}

/// The panel with bits `f` for save block `block` ($7EF000 on), on its
/// maps and compasses page when `maps_page`.
pub fn cells(f: u8, block: []const u8, maps_page: bool) Cells {
    var c: Cells = @splat(@splat(null));
    if (f == 0) return c;
    const set = struct {
        fn at(cc: *Cells, row: i32, col: i32, w: u16) void {
            cc[@intCast(row - kTop)][@intCast(col - kLeft)] = w;
        }
    }.at;
    for (kDungeons, 0..) |d, i| set(&c, kTop, d.col, pal3(kTileBase + @as(u16, @intCast(i))));
    for (kTop + 1..kTop + kRows) |row| for (3..19) |col| set(&c, @intCast(row), @intCast(col), kBlank);

    if (!maps_page) {
        if (f & kSmallKeys != 0) {
            set(&c, 26, 2, pal2(kSmallKey));
            for (kDungeons) |d| {
                const n = @min(block[d.keys], 9);
                set(&c, 26, d.col, if (n == 0) kBlank else pal2(kDigits + n - 1));
            }
        } else set(&c, 26, 2, kBlank);
        if (f & kBigKeys != 0) {
            set(&c, 27, 2, pal2(kBigKey));
            for (kDungeons) |d| if (word(block, 0x366) & d.mask != 0) set(&c, 27, d.col, pal2(kCheck));
        } else set(&c, 27, 2, kBlank);
        if (f & kBosses != 0) {
            set(&c, 28, 2, pal2(kSkull));
            for (kDungeons) |d| if (word(block, d.boss_room * 2) & 0x0800 != 0) set(&c, 28, d.col, pal2(kCheck));
        } else set(&c, 28, 2, kBlank);
        if (f & (kSmallKeys | kBigKeys | kBosses) != 0) return c;
    }

    set(&c, 28, 2, kBlank);
    if (f & kMaps != 0) {
        set(&c, 26, 2, pal2(kMap));
        for (kDungeons) |d| if (word(block, 0x368) & d.mask != 0) set(&c, 26, d.col, pal2(kCheck));
    } else set(&c, 26, 2, kBlank);
    if (f & kCompasses != 0) {
        set(&c, 27, 2, pal3(kCompass));
        for (kDungeons) |d| if (word(block, 0x364) & d.mask != 0) set(&c, 27, d.col, pal2(kCheck));
    } else set(&c, 27, 2, kBlank);
    return c;
}

/// Whether the panel with bits `f` has a second page: maps and compasses,
/// behind small keys, big keys or bosses.
pub fn hasMapsPage(f: u8) bool {
    return f & (kSmallKeys | kBigKeys | kBosses) != 0 and f & (kMaps | kCompasses) != 0;
}

/// How long Select is held, in frames, before the maps page shows.
pub const kHoldFrames = 15;

/// Select in the item menu while the panel has a maps page: held, it shows
/// the page for as long as it's held (z3randomizer's HudFlag 0x20); tapped,
/// it opens the save menu as it always has, once it's let go of.
pub const SelectHold = struct {
    frames: u8 = 0,
    shown: bool = false,

    pub const Event = enum { none, show, hide, tap };

    pub fn step(self: *SelectHold, held: bool) Event {
        if (held) {
            self.frames +|= 1;
            if (!self.shown and self.frames >= kHoldFrames) {
                self.shown = true;
                return .show;
            }
            return .none;
        }
        defer self.* = .{};
        if (self.shown) return .hide;
        if (self.frames > 0) return .tap;
        return .none;
    }
};

/// Puts the glyphs in the HUD's tiles of video memory `vram` (words; the
/// HUD's tiles start at 0x7000).
pub fn patchTiles(vram: [*]u16) void {
    for (kGlyphs, 0..) |g, i| @memcpy(vram[0x7000 + (kTileBase + i) * 8 ..][0..8], &g);
}

const testing = std.testing;

test "the panel shows what World.php's freeItemMenu says" {
    try testing.expectEqual(@as(u8, 0), flagsFor(.{}));
    try testing.expectEqual(@as(u8, 0x0c), flagsFor(.{ .dungeon_items = .mc }));
    try testing.expectEqual(@as(u8, 0x0d), flagsFor(.{ .dungeon_items = .mcs }));
    try testing.expectEqual(@as(u8, 0x0f), flagsFor(.{ .dungeon_items = .full }));
    try testing.expectEqual(@as(u8, 0x10), flagsFor(.{ .glitches = .major }));
    try testing.expectEqual(@as(u8, 0), flagsFor(.{ .glitches = .overworld }));
    try testing.expectEqual(@as(i32, 24), equipmentRow(0));
    try testing.expectEqual(@as(i32, 22), equipmentRow(0x0c));
}

test "Select: a tap opens the save menu on release, a hold shows the maps page until let go" {
    var h: SelectHold = .{};
    try testing.expectEqual(SelectHold.Event.none, h.step(false));
    try testing.expectEqual(SelectHold.Event.none, h.step(true));
    try testing.expectEqual(SelectHold.Event.tap, h.step(false));
    try testing.expectEqual(SelectHold.Event.none, h.step(false));
    for (1..kHoldFrames) |_| try testing.expectEqual(SelectHold.Event.none, h.step(true));
    try testing.expectEqual(SelectHold.Event.show, h.step(true));
    for (0..300) |_| try testing.expectEqual(SelectHold.Event.none, h.step(true));
    try testing.expectEqual(SelectHold.Event.hide, h.step(false));
    try testing.expectEqual(SelectHold.Event.none, h.step(false));
    try testing.expect(hasMapsPage(0x0d) and hasMapsPage(0x0f) and hasMapsPage(0x1c));
    try testing.expect(!hasMapsPage(0x0c) and !hasMapsPage(0x10) and !hasMapsPage(0));
}

test "keys, big keys and bosses; maps and compasses on their page, or alone" {
    var block: [0x500]u8 = @splat(0);
    block[0x37e] = 3; // Eastern
    block[0x385] = 5; // Ice
    std.mem.writeInt(u16, block[0x366..][0..2], 0x1024, .little); // Desert, Hera, GT
    std.mem.writeInt(u16, block[0x368..][0..2], 0x2000, .little); // Eastern's map
    const c = cells(0x0f, &block, false);
    const row = struct {
        fn at(cc: Cells, r: i32, col: i32) ?u16 {
            return cc[@intCast(r - kTop)][@intCast(col - kLeft)];
        }
    }.at;
    try testing.expectEqual(@as(?u16, 0x2c00 | kTileBase), row(c, 25, 3));
    try testing.expectEqual(@as(?u16, 0x2c00 | (kTileBase + 12)), row(c, 25, 18));
    try testing.expectEqual(@as(?u16, pal2(kSmallKey)), row(c, 26, 2));
    try testing.expectEqual(@as(?u16, pal2(kDigits + 2)), row(c, 26, 6));
    try testing.expectEqual(@as(?u16, pal2(kDigits + 4)), row(c, 26, 14));
    try testing.expectEqual(@as(?u16, kBlank), row(c, 26, 7));
    try testing.expectEqual(@as(?u16, pal2(kCheck)), row(c, 27, 7));
    try testing.expectEqual(@as(?u16, pal2(kCheck)), row(c, 27, 8));
    try testing.expectEqual(@as(?u16, pal2(kCheck)), row(c, 27, 18));
    try testing.expectEqual(@as(?u16, kBlank), row(c, 27, 6));
    try testing.expectEqual(@as(?u16, kBlank), row(c, 28, 2));
    // The maps page.
    const m = cells(0x0f, &block, true);
    try testing.expectEqual(@as(?u16, pal2(kMap)), row(m, 26, 2));
    try testing.expectEqual(@as(?u16, pal2(kCheck)), row(m, 26, 6));
    try testing.expectEqual(@as(?u16, pal3(kCompass)), row(m, 27, 2));
    // Maps and compasses alone take the panel.
    const mc = cells(0x0c, &block, false);
    try testing.expectEqual(@as(?u16, pal2(kMap)), row(mc, 26, 2));
    // Nothing at all without the panel.
    try testing.expectEqual(@as(?u16, null), cells(0, &block, false)[0][1]);
    try testing.expectEqual(@as(usize, 28), kGlyphs.len);
}
