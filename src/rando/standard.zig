//! Standard mode: the game's own start. A rainy night, Link in bed, the
//! uncle off to the castle, the escape with Zelda to the Sanctuary, as the
//! game plays it, only every spot along the way (Link's House, the uncle in
//! the secret passage, the sewers' and the castle's chests, Zelda's cell, the
//! Sanctuary) gives the seed's item, which the hooks that give items already
//! see to. VT's logic has Zelda still to rescue (no preplaced RescueZelda),
//! and its escape fill rules make sure the uncle's item, or what Link starts
//! with, can fight the way through (canKillEscapeThings).
//!
//! The new file is the game's own: VT's app/Rom.php setStandardMode puts
//! zero in z3randomizer's progress indicator, progress flags and starting
//! entrance, which is what the game's new file has already. Nothing to set.
//!
//! What z3randomizer (MIT) does differently for the escape, each gated on
//! game.active() and Standard here:
//!   - The light cone in the sewers without the lamp (LampConeSewers, which
//!     setStandardMode turns on; lampmantlecone.asm's LampCheck): VT's
//!     Standard escape doesn't ask for the lamp, so the sewers' dark rooms
//!     light up around Link as though he had it. hud.zig's
//!     Hud_RestoreTorchBackground asks sewersCone().
//!   - The escape's ammunition (VT's World.setEscapeFills, z3randomizer's
//!     events.asm OnUncleItemGet and darkworldspawn.asm RefreshRainAmmo):
//!     when the uncle's item is no sword or hammer, whatever it fights with
//!     comes with something to fight with. A magic weapon fills the magic
//!     meter, a bow 70 arrows, and otherwise 50 bombs, as he hands it over
//!     (sprite_main.zig's Uncle_InPassage calls onUncleItem); and each time a
//!     file in the rain is started again, from the uncle's passage, Zelda's
//!     cell or the throne room's mantle (death or Save and Quit), it has at
//!     least that spot's share (misc.zig's Module05_LoadFile calls
//!     onFileLoad).
//!   - The castle's tower door shuts until Zelda's rescued (castleDoorLocked,
//!     which overworld.zig's door check asks).
//!   - The uncle has no shield, nor a sword unless he gives one
//!     (uncleDrawTable, for sprite_main.zig's Uncle_Draw).
const std = @import("std");
const game = @import("game.zig");
const items = @import("items.zig");
const world_mod = @import("world.zig");

const Item = items.Item;
const Items = items.Items;
const World = world_mod.World;

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's own tests build without it.
extern var g_ram: [131072]u8;

// Save block offsets, $7EF000 on.
const kMagic = 0x36e;
const kBombs = 0x343;
const kArrows = 0x377;
const kMagicFiller = 0x373;
const kBombFiller = 0x375;
const kArrowFiller = 0x376;
const kLamp = 0x34a;
const kProgressIndicator = 0x3c5;
const kStartingPoint = 0x3c8;

/// Called with a new randomized Standard file's save block: the game's own
/// new file is Standard's already (progress, flags and starting point all
/// zero), so this is only here to say so.
pub fn applyNewFile(block: []u8) void {
    block[kProgressIndicator] = 0;
    block[0x3c6] = 0;
    block[kStartingPoint] = 0;
}

/// Whether the castle's tower door, the big door at the top of Hyrule Castle
/// (map16 0x169) Link is walking into, stays shut, in a randomized file
/// that isn't Inverted (inverted.zig has its own); null outside one, where
/// the game locks it once Agahnim's beaten. z3randomizer's LockAgahnimDoors
/// (entrances.asm) takes the game's check out, and with VT's default of
/// AgahnimDoorStyle 1, which setLockAgahnimDoorInEscape keeps for No
/// Glitches, locks it until Zelda's rescued (the progress indicator 2), and
/// only within the tower door's spot. Glitched logic leaves it open (style
/// 0), as does every other door of the kind.
pub fn castleDoorLocked() ?bool {
    if (!game.active()) return null;
    return doorLockedFor(
        game.config(),
        g_ram[kProgressIndicator + 0xf000],
        std.mem.readInt(u16, g_ram[0x22..][0..2], .little),
        std.mem.readInt(u16, g_ram[0x20..][0..2], .little),
    );
}

fn doorLockedFor(cfg: world_mod.Config, progress: u8, x: u16, y: u16) bool {
    if (cfg.glitches != .none) return false;
    if (progress & 0xf >= 2) return false;
    return x >= 1992 and x < 2088 and y < 1720;
}

const Dmd = @import("../sprite_main_tables.zig").DrawMultipleData;
const kUncleDraw = @import("../sprite_main_tables.zig").kUncleDraw_Table;

/// One of VT's rewrites of the uncle's drawing (kUncleDraw_Table, at
/// 0x6D1F3, eight bytes a part): part `i` moves to `x`, `y` and draws
/// `char_flags`, his head's tile, keeping its size.
const Part = struct { i: u8, x: i8, y: i8, char_flags: u16 };

/// VT's removeUnclesShield: his shield's parts, onto his head.
const kNoShield = [_]Part{
    .{ .i = 12, .x = 0, .y = -10, .char_flags = 0x0e00 }, .{ .i = 13, .x = 0, .y = -10, .char_flags = 0x0e00 },
    .{ .i = 18, .x = 0, .y = -10, .char_flags = 0x0e00 }, .{ .i = 19, .x = 0, .y = -9, .char_flags = 0x0e00 },
    .{ .i = 27, .x = 0, .y = -10, .char_flags = 0x0e02 }, .{ .i = 33, .x = 0, .y = -9, .char_flags = 0x0e02 },
    .{ .i = 36, .x = 0, .y = -28, .char_flags = 0x0e08 },
};

/// VT's removeUnclesSword: his sword's parts, onto his head.
const kNoSword = [_]Part{
    .{ .i = 14, .x = 0, .y = -10, .char_flags = 0x0e00 }, .{ .i = 15, .x = 0, .y = -10, .char_flags = 0x0e00 },
    .{ .i = 20, .x = 0, .y = -10, .char_flags = 0x0e00 }, .{ .i = 21, .x = 0, .y = -9, .char_flags = 0x0e00 },
    .{ .i = 24, .x = 0, .y = -10, .char_flags = 0x0e02 }, .{ .i = 25, .x = 0, .y = -10, .char_flags = 0x0e02 },
    .{ .i = 30, .x = 0, .y = -9, .char_flags = 0x0e02 },  .{ .i = 31, .x = 0, .y = -9, .char_flags = 0x0e02 },
    .{ .i = 37, .x = 0, .y = -28, .char_flags = 0x0e08 }, .{ .i = 38, .x = 0, .y = -28, .char_flags = 0x0e08 },
};

fn uncleWithout(comptime sword: bool) [kUncleDraw.len]Dmd {
    var t = kUncleDraw;
    const parts: []const Part = if (sword) &(kNoShield ++ kNoSword) else &kNoShield;
    for (parts) |p| {
        t[p.i].x = p.x;
        t[p.i].y = p.y;
        t[p.i].char_flags = p.char_flags;
    }
    return t;
}

const kUncleNoShield = uncleWithout(false);
const kUncleNoShieldOrSword = uncleWithout(true);

/// How the uncle's drawn: as the game has him, or in a randomized file
/// without his shield, and his sword unless he gives one (VT's World.php
/// calls removeUnclesShield unless his item is a Shield that's also
/// L1SwordAndShield, a Sword, so always).
pub fn uncleDrawTable() *const [kUncleDraw.len]Dmd {
    const it = game.itemAt(.links_uncle) orelse return &kUncleDraw;
    return if (items.kind(it) == .sword) &kUncleNoShield else &kUncleNoShieldOrSword;
}

/// Magic (0x80 a full meter), bombs and arrows.
pub const Ammo = struct {
    magic: u8 = 0,
    bombs: u8 = 0,
    arrows: u8 = 0,
};

/// What the escape gives to fight with: VT's setEscapeFills, with
/// z3randomizer's amounts.
pub const EscapeFills = struct {
    /// Filled as the uncle hands over his item (UncleRefill).
    uncle_gift: Ammo = .{},
    /// At least this much on starting again from the uncle's passage,
    /// Zelda's cell or the mantle (RainDeathRefillTable).
    uncle: Ammo = .{},
    cell: Ammo = .{},
    mantle: Ammo = .{},
};

/// The fills for world `w`: what the uncle gives decides, along with what
/// Link starts with when that's nothing to fight with.
pub fn escapeFills(w: *const World) EscapeFills {
    var have = Items{};
    if (w.itemAt(.links_uncle)) |it| have.add(it);
    if (!have.canKillEscapeThings()) have.merge(&w.pre_collected);
    if (have.hasSword(1) or have.has(.hammer)) return .{};
    // Byrna fights the escape only with enemies' health as it is (VT's
    // World.php, enemizer.enemyHealth).
    const byrna = have.has(.cane_of_byrna) and w.cfg.enemy_health == .default;
    if (have.has(.fire_rod) or have.has(.cane_of_somaria) or byrna) return .{
        .uncle_gift = .{ .magic = 0x80 },
        .uncle = .{ .magic = 0x80 },
        .cell = .{ .magic = 0x20 },
        .mantle = .{ .magic = 0x20 },
    };
    if (have.canShootArrows(1)) return .{
        .uncle_gift = .{ .arrows = 70 },
        .uncle = .{ .arrows = 70 },
        .cell = .{ .arrows = 10 },
        .mantle = .{ .arrows = 10 },
    };
    // Ten bombs, or anything else outside No Logic: bombs it is.
    if (have.has(.ten_bombs) or !w.cfg.noLogic()) return .{
        .uncle_gift = .{ .bombs = 50 },
        .uncle = .{ .bombs = 50 },
        .cell = .{ .bombs = 3 },
        .mantle = .{ .bombs = 3 },
    };
    return .{};
}

fn standard() bool {
    return game.active() and game.config().mode == .standard;
}

fn sram() []u8 {
    return g_ram[0xf000..0xf500];
}

/// Right after the uncle's handed his item over.
pub fn onUncleItem() void {
    if (!standard()) return;
    giveFill(sram(), escapeFills(game.world()).uncle_gift);
}

/// As a file starts again (from the file select, or after dying): in the
/// rain, at least the escape's share of ammunition for where it starts.
pub fn onFileLoad() void {
    if (!standard()) return;
    refreshRainAmmo(sram(), escapeFills(game.world()));
}

/// The fillers top the meters up over the next frames, as an item would.
fn giveFill(block: []u8, a: Ammo) void {
    if (a.magic != 0) block[kMagicFiller] = a.magic;
    if (a.bombs != 0) block[kBombFiller] = a.bombs;
    if (a.arrows != 0) block[kArrowFiller] = a.arrows;
}

/// RefreshRainAmmo: in the rain (progress indicator 1), what's short of the
/// starting point's minimum is filled.
pub fn refreshRainAmmo(block: []u8, fills: EscapeFills) void {
    if (block[kProgressIndicator] != 1) return;
    const min = switch (block[kStartingPoint]) {
        3 => fills.uncle,
        2 => fills.cell,
        4 => fills.mantle,
        else => return,
    };
    if (min.magic > block[kMagic]) block[kMagicFiller] = min.magic - block[kMagic];
    if (min.bombs > block[kBombs]) block[kBombFiller] = min.bombs - block[kBombs];
    if (min.arrows > block[kArrows]) block[kArrowFiller] = min.arrows - block[kArrows];
}

/// Whether a dark room should show the lamp's cone of light though Link has
/// no lamp: in Standard, in the sewers (dungeon 0).
pub fn sewersCone() bool {
    if (!standard()) return false;
    return g_ram[0x40c] == 0 and g_ram[0xf000 + kLamp] == 0;
}

const testing = std.testing;

fn worldWithUncle(it: Item) World {
    var w = World.init(.{ .mode = .standard });
    w.placed[@backingInt(game.Loc.links_uncle)] = it;
    return w;
}

test "the castle's tower door: shut through the escape under No Glitches, open after and elsewhere" {
    // The tower door, during the escape.
    try testing.expect(doorLockedFor(.{ .mode = .standard }, 1, 2040, 1700));
    try testing.expect(doorLockedFor(.{ .mode = .standard }, 0, 1992, 1719));
    // Zelda rescued, or Agahnim beaten: open, where the game would lock it.
    try testing.expect(!doorLockedFor(.{ .mode = .standard }, 2, 2040, 1700));
    try testing.expect(!doorLockedFor(.{}, 3, 2040, 1700));
    // Glitched logic never locks it.
    try testing.expect(!doorLockedFor(.{ .mode = .standard, .glitches = .overworld }, 1, 2040, 1700));
    // Another such door.
    try testing.expect(!doorLockedFor(.{ .mode = .standard }, 1, 2088, 1700));
    try testing.expect(!doorLockedFor(.{ .mode = .standard }, 1, 2040, 1720));
}

test "the uncle's shield and sword, where VT moves them, were his shield and sword" {
    for (kNoShield) |p| try testing.expectEqual(@as(u16, 0x0d07), kUncleDraw[p.i].char_flags & 0x3fff);
    for (kNoSword) |p| {
        const ch = kUncleDraw[p.i].char_flags & 0xff;
        try testing.expect(ch == 0x05 or ch == 0x06 or ch == 0x15);
    }
    // Nothing else moves, and what moved draws his head.
    for (kUncleNoShieldOrSword, kUncleDraw, 0..) |now, was, i| {
        const moved = for (kNoShield ++ kNoSword) |p| {
            if (p.i == i) break true;
        } else false;
        if (!moved) try testing.expectEqual(was, now) else {
            try testing.expectEqual(was.ext, now.ext);
            try testing.expectEqual(@as(u16, 0x0e00), now.char_flags & 0xff00);
        }
    }
}

test "a sword or the hammer fights the escape as it is" {
    for ([_]Item{ .uncle_sword, .progressive_sword, .hammer }) |it| {
        const w = worldWithUncle(it);
        try testing.expect(std.meta.eql(EscapeFills{}, escapeFills(&w)));
    }
}

test "the uncle's other weapons come with what they shoot" {
    var w = worldWithUncle(.fire_rod);
    try testing.expectEqual(@as(u8, 0x80), escapeFills(&w).uncle_gift.magic);
    try testing.expectEqual(@as(u8, 0x20), escapeFills(&w).cell.magic);
    w = worldWithUncle(.progressive_bow);
    try testing.expectEqual(@as(u8, 70), escapeFills(&w).uncle_gift.arrows);
    try testing.expectEqual(@as(u8, 10), escapeFills(&w).mantle.arrows);
    w = worldWithUncle(.ten_bombs);
    try testing.expectEqual(@as(u8, 50), escapeFills(&w).uncle_gift.bombs);
    // Nothing to fight with, but a sword to start with: as good as a sword.
    w = worldWithUncle(.five_rupees);
    w.pre_collected.add(.uncle_sword);
    try testing.expect(std.meta.eql(EscapeFills{}, escapeFills(&w)));
}

test "starting again in the rain tops the ammunition up to the spot's share" {
    const w = worldWithUncle(.progressive_bow);
    const fills = escapeFills(&w);
    var block: [0x500]u8 = @splat(0);
    block[kProgressIndicator] = 1;
    block[kStartingPoint] = 2;
    block[kArrows] = 4;
    refreshRainAmmo(&block, fills);
    try testing.expectEqual(@as(u8, 6), block[kArrowFiller]);
    // Enough already, or out of the rain: nothing.
    block[kArrowFiller] = 0;
    block[kArrows] = 40;
    refreshRainAmmo(&block, fills);
    try testing.expectEqual(@as(u8, 0), block[kArrowFiller]);
    block[kArrows] = 0;
    block[kProgressIndicator] = 2;
    refreshRainAmmo(&block, fills);
    try testing.expectEqual(@as(u8, 0), block[kArrowFiller]);
}
