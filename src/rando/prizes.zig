//! Which pendant or crystal each dungeon gives, for the game's own code to
//! ask wherever it hands a prize over or checks whether one's been taken,
//! and which medallion opens Misery Mire and Turtle Rock. The game keys the
//! prizes on the dungeon (cur_palace_index_x2 >> 1, the "palace index");
//! while a randomized file is being played these follow the placement's
//! prize locations instead, and otherwise they give the game's own answers.
//!
//! A seed can put any of the ten prizes in any of the ten dungeons (VT's
//! default; v1 files kept pendants and crystals to their own kind). A
//! dungeon's prize then goes the way of the prize, as z3randomizer has it
//! (dungeondrops.asm's CrystalOrPendantBehavior): a pendant held up and
//! Link out of the dungeon with the pendant's fanfare, a crystal rising
//! into its cutscene and Link out of the dungeon, whichever world the
//! dungeon's in, with no maiden (maidencrystals.asm). The dungeon's music
//! follows its prize too, as VT writes it.
//!
//! A pendant's bit is the one the game sets in $7EF374 when its item is
//! received (Courage 4, Wisdom 1, Power 2), and a crystal's the one VT
//! gives it in $7EF37A, so the award, every later check of the bit, and the
//! pause menu all agree on which prize it is.
const std = @import("std");
const game = @import("game.zig");
const items = @import("items.zig");
const locs = @import("locations.zig");
const dungeon_items = @import("dungeon_items.zig");

const Item = items.Item;
const Loc = locs.Loc;

/// The game's own prize bit per palace index (rtl.kDungeonCrystalPendantBit):
/// a pendant's bit for the pendant dungeons, a crystal's for the crystal
/// ones, and 0 for the dungeons without a prize.
pub const kVanillaBit = [13]u8{ 0, 0, 4, 2, 0, 16, 2, 1, 64, 4, 1, 32, 8 };

/// The game's own falling item per palace index (kBossFinishedFallingItem
/// in RoomTag_GetHeartForPrize): 1 the Pendant of Courage, 2 Power, 3
/// Wisdom, 6 a crystal.
pub const kVanillaFalling = [13]u8{ 0, 0, 1, 2, 0, 6, 6, 6, 6, 6, 3, 6, 6 };

/// The randomizer's prize location for each palace index, where it has one.
/// Palace indexes: 0 sewers, 1 Hyrule Castle, 2 Eastern, 3 Desert, 4
/// Agahnim's Tower, 5 Swamp, 6 Palace of Darkness, 7 Misery Mire, 8 Skull
/// Woods, 9 Ice Palace, 10 Tower of Hera, 11 Thieves' Town, 12 Turtle Rock,
/// 13 Ganon's Tower.
const kPrizeLoc = [13]?Loc{
    null,               null,                .eastern_palace_prize,     .desert_palace_prize,
    null,               .swamp_palace_prize, .palace_of_darkness_prize, .misery_mire_prize,
    .skull_woods_prize, .ice_palace_prize,   .tower_of_hera_prize,      .thieves_town_prize,
    .turtle_rock_prize,
};

/// Whether palace index `palace` is one of the game's pendant dungeons.
fn lightWorld(palace: u8) bool {
    return palace == 2 or palace == 3 or palace == 10;
}

/// The bit a prize item sets: in $7EF374 for a pendant, $7EF37A for a
/// crystal. 0 for anything else.
pub fn itemBit(it: Item) u8 {
    return switch (it) {
        .pendant_of_courage => 0x04,
        .pendant_of_power => 0x02,
        .pendant_of_wisdom => 0x01,
        .crystal1 => 0x02,
        .crystal2 => 0x10,
        .crystal3 => 0x40,
        .crystal4 => 0x20,
        .crystal5 => 0x04,
        .crystal6 => 0x01,
        .crystal7 => 0x08,
        else => 0,
    };
}

/// The prize item placed at palace index `palace`, while randomized and if
/// it's a pendant or crystal (anything else falls back to the game's own
/// prize).
fn placed(palace: u8) ?Item {
    if (palace >= kPrizeLoc.len) return null;
    const loc = kPrizeLoc[palace] orelse return null;
    const it = game.itemAt(loc) orelse return null;
    return switch (items.kind(it)) {
        .pendant, .crystal => it,
        else => null,
    };
}

/// Whether palace index `palace` gives a crystal: the placed prize's kind,
/// or the game's own (its Dark World dungeons).
pub fn givesCrystal(palace: u8) bool {
    if (placed(palace)) |it| return items.kind(it) == .crystal;
    return palace < kVanillaBit.len and kVanillaBit[palace] != 0 and !lightWorld(palace);
}

/// The bit for palace index `palace`'s prize, for testing or setting in
/// $7EF374 (a pendant) or $7EF37A (a crystal), as givesCrystal says: what
/// rtl.kDungeonCrystalPendantBit gives, following the placement.
pub fn prizeBit(palace: u8) u8 {
    if (palace >= kVanillaBit.len) return 0;
    const it = placed(palace) orelse return kVanillaBit[palace];
    return itemBit(it);
}

/// Whether Link has palace index `palace`'s prize, with `pendants` and
/// `crystals` ($7EF374 and $7EF37A) as he has them. The game tests the
/// pendants in the Light World and the crystals in the Dark; a randomized
/// file tests whichever its prize is.
pub fn taken(palace: u8, pendants: u8, crystals: u8, dark_world: bool) bool {
    const have = if (placed(palace)) |it|
        (if (items.kind(it) == .crystal) crystals else pendants)
    else if (dark_world) crystals else pendants;
    return have & prizeBit(palace) != 0;
}

/// What palace index `palace`'s boss drops, as Ancilla_SpawnFallingPrize's
/// item (an index into kFallingItem_Type): the placed pendant, or a crystal.
pub fn fallingItem(palace: u8) u8 {
    if (palace >= kVanillaFalling.len) return 0;
    const it = placed(palace) orelse return kVanillaFalling[palace];
    return switch (it) {
        .pendant_of_courage => 1,
        .pendant_of_power => 2,
        .pendant_of_wisdom => 3,
        else => 6,
    };
}

/// Whether leaving palace index `palace` after its boss goes the way a
/// crystal dungeon's does (PrepareDungeonExitFromBossFight's module 0x16:
/// the fade out after the maiden), or a pendant dungeon's (0x13, the
/// spotlight). `vanilla` is the game's own answer, by the boss's room.
pub fn crystalExit(palace: u8, vanilla: bool) bool {
    if (!game.active() or placed(palace) == null) return vanilla;
    return givesCrystal(palace);
}

/// Where in the room's tilemap (a word offset into dung_bg1) the crystal
/// cutscene draws its backdrop for a boss room the game has no place for
/// (kCrystal_Tab0 has the Dark World's): the middle of the quarter of the
/// room Link's in, as the game's own are.
pub fn crystalBackdrop(link_x: u16, link_y: u16) usize {
    const qx: usize = (link_x >> 8) & 1;
    const qy: usize = (link_y >> 8) & 1;
    return (12 + 32 * qy) * 64 + 12 + 32 * qx;
}

// ------------------------------------------------------------- the music

/// The pendant dungeons' music and the crystal dungeons'.
pub const kPendantMusic: u8 = 0x11;
pub const kCrystalMusic: u8 = 0x16;

/// The music VT gives palace index `palace` by its prize (Prize.php's
/// writeItem): the pendant dungeons' for a pendant, the crystal dungeons'
/// for a crystal, or with maps to find (mapOnPickup), either, at random, so
/// the music doesn't give the prize away. Null for the game's own.
pub fn dungeonMusic(palace: u8) ?u8 {
    if (!game.active()) return null;
    const it = placed(palace) orelse return null;
    if (dungeon_items.rules().map_on_pickup) {
        var h = std.hash.Wyhash.init(game.seed());
        h.update(&.{ 'm', palace });
        return if (h.final() & 1 == 0) kPendantMusic else kCrystalMusic;
    }
    return if (items.kind(it) == .crystal) kCrystalMusic else kPendantMusic;
}

/// The entrances whose music VT writes with dungeonMusic (each Region's
/// music_addresses, as places in the game's kEntranceData_musicTrack, which
/// starts at 0x15592 of the Japanese ROM).
const kMusicEntrances = [_]struct { palace: u8, entrances: []const u8 }{
    .{ .palace = 2, .entrances = &.{0x08} },
    .{ .palace = 3, .entrances = &.{ 0x09, 0x0a, 0x0b, 0x0c } },
    .{ .palace = 10, .entrances = &.{0x33} },
    .{ .palace = 6, .entrances = &.{0x26} },
    .{ .palace = 5, .entrances = &.{0x25} },
    .{ .palace = 8, .entrances = &.{ 0x28, 0x29, 0x2a, 0x2b, 0x76, 0x77, 0x78, 0x79 } },
    .{ .palace = 11, .entrances = &.{0x34} },
    .{ .palace = 9, .entrances = &.{0x2d} },
    .{ .palace = 7, .entrances = &.{0x27} },
    .{ .palace = 12, .entrances = &.{ 0x35, 0x15, 0x18, 0x19 } },
};

/// The music entrance `entrance` plays, the game's own being `vanilla`.
pub fn entranceMusic(entrance: u8, vanilla: u8) u8 {
    if (!game.active()) return vanilla;
    for (kMusicEntrances) |m| {
        if (std.mem.indexOfScalar(u8, m.entrances, entrance) != null) return dungeonMusic(m.palace) orelse vanilla;
    }
    return vanilla;
}

/// The Tower of Hera's music, which the game's code names outright where it
/// starts it again after the boss's floor (VT writes it at 0x10B8C and
/// 0x1107A as well).
pub fn heraMusic() u8 {
    return dungeonMusic(10) orelse kPendantMusic;
}

// ---------------------------------------------------------- the world map

/// A world map marker: the dungeon it stands on and where.
const Slot = struct { palace: u8, x: u16, y: u16 };

/// The Light World's dungeon markers, in z3randomizer's order and where it
/// puts them (WorldMapIcon_posx_vanilla and _posy_vanilla, the game's own
/// kOwMapCrystal0..2 at map icon stage 3): Eastern, Hera, Desert.
const kLightSlots = [_]Slot{
    .{ .palace = 2, .x = 3889, .y = 1568 },
    .{ .palace = 10, .x = 2256, .y = 128 },
    .{ .palace = 3, .x = 264, .y = 3440 },
};

/// The Dark World's (the game's kOwMapCrystal0..6 at stage 7): Darkness,
/// Skull Woods, Turtle Rock, Thieves' Town, Misery Mire, Ice, Swamp.
const kDarkSlots = [_]Slot{
    .{ .palace = 6, .x = 3904, .y = 1568 },
    .{ .palace = 8, .x = 130, .y = 176 },
    .{ .palace = 12, .x = 3857, .y = 259 },
    .{ .palace = 11, .x = 464, .y = 1920 },
    .{ .palace = 7, .x = 256, .y = 3232 },
    .{ .palace = 9, .x = 3232, .y = 3488 },
    .{ .palace = 5, .x = 1881, .y = 3792 },
};

/// A world map marker's sprite word for prize `it` (character in the high
/// byte, attributes in the low), as VT writes it to z3randomizer's
/// WorldMapIcon_tile (the third and fourth of each prize Item's bytes in
/// Item.php): a pendant in its color (Courage green, Power blue, Wisdom
/// red), Crystals 5 and 6 red, and the other crystals blue.
fn markerSprite(it: Item) u16 {
    return switch (it) {
        .pendant_of_courage => 0x6238,
        .pendant_of_power => 0x6034,
        .pendant_of_wisdom => 0x6032,
        .crystal5, .crystal6 => 0x6432,
        else => 0x6434,
    };
}

/// The number a crystal's marker blinks with (CrystalNumberTable, the sixth
/// of its Item bytes): the crystal's own, as the font's character.
fn markerNumber(it: Item) u8 {
    return switch (it) {
        .crystal1 => 0x7f,
        .crystal2 => 0x79,
        .crystal3 => 0x6c,
        .crystal4 => 0x6d,
        .crystal5 => 0x6e,
        .crystal6 => 0x6f,
        .crystal7 => 0x7c,
        else => 0x69,
    };
}

/// The map icon stage the game's code goes by (savegame_map_icons_indicator,
/// `stage`). While randomized it's the pendants' (3) in the Light World and
/// the crystals' (7) in the Dark, by the world Link's in (`dark_world`,
/// $7EF3CA), whatever's been done: z3randomizer answers every read of
/// $7EF3C7 with its GetMapMode (pendantcrystalhud.asm), so the world map
/// shows its prizes from the start and the people who ask the stage hear
/// the same.
pub fn mapIconStage(stage: u8, dark_world: bool) u8 {
    if (!game.active()) return stage;
    return if (dark_world) 7 else 3;
}

/// The uncompressed sprite sheet the world map takes its markers from (the
/// second half of sheet 5, at 0x89100 of the ROM), and z3randomizer's own
/// half (data/map_icons.gfx, MIT, Equilateral IT, written there by its
/// LTTP_RND_GeneralBugfixes.asm), with the green pendant VT's Courage
/// marker asks for (character 0x62, the game's Master Sword marker).
pub const kMapIconSheet = 5;
const kMapIcons = @embedFile("map_icons.gfx");
var g_map_icon_sheet: [0x600]u8 = undefined;

/// Uncompressed sprite sheet `sheet` as z3randomizer's ROM has it, given
/// the game's own `vanilla`, or null for the game's own.
pub fn spriteSheet(sheet: c_int, vanilla: []const u8) ?[*]const u8 {
    if (sheet != kMapIconSheet or !game.active() or vanilla.len < g_map_icon_sheet.len) return null;
    @memcpy(g_map_icon_sheet[0..0x300], vanilla[0..0x300]);
    @memcpy(g_map_icon_sheet[0x300..], kMapIcons);
    return &g_map_icon_sheet;
}

pub const Marker = struct {
    x: u16,
    y: u16,
    /// The sprite word, character in the high byte.
    word: u16,
    /// For a crystal, the character it blinks with.
    number: u8,
};

/// While randomized, world map marker `idx` (0 to 2 on the Light World's
/// map, 0 to 6 on the Dark's), as z3randomizer draws them (overworldmap.asm's
/// DrawPrizesOverride and OverworldMap_CheckForPrize, with VT's MapMode and
/// no compass positions): each world's map marks its own dungeons, in the
/// color of the prize each holds, until the dungeon's done (its prize
/// taken); with maps to find (mapOnPickup), only once its map's found or
/// Sahasrahla or the bomb shop has revealed it. Null for no marker.
pub fn marker(dark: bool, idx: usize, pendants: u8, crystals: u8) ?Marker {
    if (!game.active()) return null;
    const slots: []const Slot = if (dark) &kDarkSlots else &kLightSlots;
    if (idx >= slots.len) return null;
    const s = slots[idx];
    const it = placed(s.palace) orelse return null;
    if (taken(s.palace, pendants, crystals, dark)) return null;
    if (!dungeon_items.prizeRevealed(s.palace)) return null;
    return .{ .x = s.x, .y = s.y, .word = markerSprite(it), .number = markerNumber(it) };
}

// ----------------------------------------------------------- medallions

/// The medallions, as the game's medallion spells end: 0 Bombos, 1 Ether,
/// 2 Quake (z3randomizer's MireRequiredMedallion numbering).
pub const Medallion = enum(u8) { bombos, ether, quake };

/// The medallion that opens Misery Mire (`turtle_rock` false) or Turtle
/// Rock: the one placed at its medallion location while randomized, or
/// the game's own, Ether and Quake.
pub fn entranceMedallion(turtle_rock: bool) Medallion {
    const vanilla: Medallion = if (turtle_rock) .quake else .ether;
    const it = game.itemAt(if (turtle_rock) .turtle_rock_medallion else .misery_mire_medallion) orelse return vanilla;
    return switch (it) {
        .bombos => .bombos,
        .ether => .ether,
        .quake => .quake,
        else => vanilla,
    };
}

// ---------------------------------------------------------------- tests

test "inactive, every answer is the game's own" {
    game.stop();
    try std.testing.expectEqual(@as(u8, 0x11), entranceMusic(8, 0x11));
    try std.testing.expectEqual(@as(?u8, null), dungeonMusic(2));
    for (0..13) |p| {
        const pal: u8 = @intCast(p);
        try std.testing.expectEqual(kVanillaBit[p], prizeBit(pal));
        try std.testing.expectEqual(kVanillaFalling[p], fallingItem(pal));
        try std.testing.expectEqual(kVanillaFalling[p] == 6, givesCrystal(pal));
        try std.testing.expect(crystalExit(pal, true) and !crystalExit(pal, false));
    }
    try std.testing.expectEqual(@as(?Marker, null), marker(false, 0, 0, 0));
    try std.testing.expectEqual(@as(u8, 3), mapIconStage(3, true));
    try std.testing.expectEqual(Medallion.ether, entranceMedallion(false));
    try std.testing.expectEqual(Medallion.quake, entranceMedallion(true));
    // The Light World tests the pendants, the Dark the crystals.
    try std.testing.expect(taken(2, 4, 0, false) and !taken(2, 0, 4, false));
    try std.testing.expect(taken(9, 0, 4, true) and !taken(9, 4, 0, true));
}

test "the vanilla tables are the vanilla prizes' bits" {
    // Eastern Courage, Desert Power, Hera Wisdom; PoD Crystal1 and so on.
    try std.testing.expectEqual(itemBit(.pendant_of_courage), kVanillaBit[2]);
    try std.testing.expectEqual(itemBit(.pendant_of_power), kVanillaBit[3]);
    try std.testing.expectEqual(itemBit(.pendant_of_wisdom), kVanillaBit[10]);
    try std.testing.expectEqual(itemBit(.crystal1), kVanillaBit[6]);
    try std.testing.expectEqual(itemBit(.crystal2), kVanillaBit[5]);
    try std.testing.expectEqual(itemBit(.crystal3), kVanillaBit[8]);
    try std.testing.expectEqual(itemBit(.crystal4), kVanillaBit[11]);
    try std.testing.expectEqual(itemBit(.crystal5), kVanillaBit[9]);
    try std.testing.expectEqual(itemBit(.crystal6), kVanillaBit[7]);
    try std.testing.expectEqual(itemBit(.crystal7), kVanillaBit[12]);
    // The markers stand on the dungeons the game marks them on, in the
    // order of its own bit masks (messaging_tables.zig's kPendantBitMask
    // and kCrystalBitMask).
    for (kLightSlots, [_]u8{ 4, 1, 2 }) |s, bit| try std.testing.expectEqual(bit, kVanillaBit[s.palace]);
    for (kDarkSlots, [_]u8{ 2, 64, 8, 32, 1, 4, 16 }) |s, bit| try std.testing.expectEqual(bit, kVanillaBit[s.palace]);
}

test "a seed's prizes cover each pendant and crystal bit once, each falling as itself" {
    var s: u64 = 1;
    var mixed = false;
    while (s <= 20) : (s += 1) {
        try std.testing.expect(game.start(s, .{}));
        defer game.stop();
        var pendants: u8 = 0;
        var crystals: u8 = 0;
        for (kLightSlots ++ kDarkSlots) |slot| {
            const p = slot.palace;
            const b = prizeBit(p);
            try std.testing.expect(@popCount(b) == 1);
            const f = fallingItem(p);
            if (givesCrystal(p)) {
                try std.testing.expect(crystals & b == 0);
                crystals |= b;
                try std.testing.expectEqual(@as(u8, 6), f);
                try std.testing.expect(taken(p, 0, b, false) and !taken(p, b, 0, true));
            } else {
                try std.testing.expect(pendants & b == 0);
                pendants |= b;
                try std.testing.expect(f >= 1 and f <= 3);
                try std.testing.expect(taken(p, b, 0, true) and !taken(p, 0, b, false));
            }
            if (givesCrystal(p) == lightWorld(p)) mixed = true;
            try std.testing.expectEqual(givesCrystal(p), crystalExit(p, !givesCrystal(p)));
        }
        try std.testing.expectEqual(@as(u8, 7), pendants);
        try std.testing.expectEqual(@as(u8, 0x7f), crystals);
    }
    // Some seed puts a pendant in a crystal's dungeon.
    try std.testing.expect(mixed);
}

test "a dungeon's music is its prize's" {
    var s: u64 = 1;
    while (s <= 10) : (s += 1) {
        try std.testing.expect(game.start(s, .{}));
        defer game.stop();
        for (kMusicEntrances) |m| {
            const want: u8 = if (givesCrystal(m.palace)) kCrystalMusic else kPendantMusic;
            for (m.entrances) |e| try std.testing.expectEqual(want, entranceMusic(e, 0));
        }
        try std.testing.expectEqual(@as(u8, 0x12), entranceMusic(0x04, 0x12));
        try std.testing.expectEqual(if (givesCrystal(10)) kCrystalMusic else kPendantMusic, heraMusic());
    }
}

test "a v1 file keeps its prizes to their kind" {
    var s: u64 = 1;
    while (s <= 10) : (s += 1) {
        try std.testing.expect(game.start(s, .{ .legacy_v1 = true }));
        defer game.stop();
        for (kLightSlots) |slot| try std.testing.expect(!givesCrystal(slot.palace));
        for (kDarkSlots) |slot| try std.testing.expect(givesCrystal(slot.palace));
    }
}

test "each map marks its own dungeons' prizes from the start, until they're taken" {
    var s: u64 = 1;
    while (s <= 10) : (s += 1) {
        try std.testing.expect(game.start(s, .{}));
        defer game.stop();
        var pendants: usize = 0;
        for ([_]bool{ false, true }) |dark| {
            const slots: []const Slot = if (dark) &kDarkSlots else &kLightSlots;
            for (0..7) |idx| {
                const m = marker(dark, idx, 0, 0) orelse {
                    try std.testing.expect(idx >= slots.len);
                    continue;
                };
                const slot = slots[idx];
                try std.testing.expectEqual(slot.x, m.x);
                // A crystal's marker is the crystal's, numbered.
                try std.testing.expectEqual(givesCrystal(slot.palace), m.word >> 8 == 0x64);
                if (!givesCrystal(slot.palace)) pendants += 1 else try std.testing.expect(m.number != 0x69);
                // Gone once Link has it.
                try std.testing.expectEqual(@as(?Marker, null), marker(dark, idx, 0x7, 0x7f));
            }
        }
        try std.testing.expectEqual(@as(usize, 3), pendants);
        // The stage is the world's, whatever the file's.
        try std.testing.expectEqual(@as(u8, 3), mapIconStage(0, false));
        try std.testing.expectEqual(@as(u8, 7), mapIconStage(4, true));
    }
    try std.testing.expectEqual(@as(u8, 5), mapIconStage(5, true));
    try std.testing.expectEqual(@as(?Marker, null), marker(false, 0, 0, 0));
}

test "the map's markers are z3randomizer's half of sheet 5, only while randomized" {
    try std.testing.expectEqual(@as(usize, 0x300), kMapIcons.len);
    var vanilla: [0x600]u8 = @splat(0xaa);
    game.stop();
    try std.testing.expect(spriteSheet(kMapIconSheet, &vanilla) == null);
    try std.testing.expect(game.start(1, .{}));
    defer game.stop();
    try std.testing.expect(spriteSheet(kMapIconSheet + 1, &vanilla) == null);
    const sheet = spriteSheet(kMapIconSheet, &vanilla).?;
    try std.testing.expectEqualSlices(u8, vanilla[0..0x300], sheet[0..0x300]);
    try std.testing.expectEqualSlices(u8, kMapIcons, sheet[0x300..0x600]);
}

test "a prize's marker is VT's" {
    try std.testing.expectEqual(@as(u16, 0x6238), markerSprite(.pendant_of_courage));
    try std.testing.expectEqual(@as(u16, 0x6432), markerSprite(.crystal5));
    try std.testing.expectEqual(@as(u16, 0x6434), markerSprite(.crystal7));
    try std.testing.expectEqual(@as(u8, 0x7f), markerNumber(.crystal1));
    try std.testing.expectEqual(@as(u8, 0x6f), markerNumber(.crystal6));
}

test "the medallions are the placement's" {
    var seen: [3]bool = @splat(false);
    var s: u64 = 1;
    while (s <= 30) : (s += 1) {
        try std.testing.expect(game.start(s, .{}));
        defer game.stop();
        seen[@backingInt(entranceMedallion(false))] = true;
        seen[@backingInt(entranceMedallion(true))] = true;
    }
    try std.testing.expect(seen[0] and seen[1] and seen[2]);
    try std.testing.expect(game.start(1, .{ .legacy_v1 = true }));
    defer game.stop();
    try std.testing.expectEqual(Medallion.ether, entranceMedallion(false));
    try std.testing.expectEqual(Medallion.quake, entranceMedallion(true));
}

test "a crystal's backdrop goes in the middle of Link's quarter of the room" {
    // The game's own: kCrystal_Tab0's 0x1618 (bottom left), 0x1658 (bottom
    // right) and 0x658 (top right), in bytes.
    try std.testing.expectEqual(@as(usize, 0x1618 >> 1), crystalBackdrop(0x0c78, 0x1d80));
    try std.testing.expectEqual(@as(usize, 0x1658 >> 1), crystalBackdrop(0x0d78, 0x1d80));
    try std.testing.expectEqual(@as(usize, 0x658 >> 1), crystalBackdrop(0x1d78, 0x1c80));
}
