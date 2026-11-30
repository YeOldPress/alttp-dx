//! What the game hands over for a randomizer item, and the little the item
//! receipt (misc.zig's AncillaAdd_ItemReceipt and the tables it reads) does
//! differently while a randomized file is being played.
//!
//! An item's receipt number is the index into the game's item receipt
//! tables: what it sets in Link's inventory, the graphic that rises out of
//! the chest, the text that follows. The game has 0x00 to 0x4b. The tables
//! carry on past them with z3randomizer's numbers (its tables.asm) for the
//! few the randomizer needs and the game never had: 0x4e half magic, 0x50
//! a master sword with no pedestal cutscene, and their neighbors (see
//! kReceiptCount).
//!
//! Progressive items are worked out from what Link has when the item's
//! handed over, as z3randomizer does (its ProgressiveSword and friends in
//! itemdowngrade.asm and newitems.asm):
//!
//!   progressive or uncle's sword: none (0 or 0xff) -> 0x49 Fighter's
//!       Sword, Fighter's -> 0x50 Master Sword, Master -> 0x02 Tempered,
//!       Tempered or Golden -> 0x03 Golden Sword.
//!   progressive shield: none -> 0x04 Fighter's Shield, Fighter's -> 0x05
//!       Fire Shield, Fire or Mirror -> 0x06 Mirror Shield.
//!   progressive armor: green -> 0x22 Blue Mail, blue or red -> 0x23 Red.
//!   progressive glove: none -> 0x1b Power Glove, either -> 0x1c Titan's
//!       Mitt.
//!   progressive bow: none -> 0x0b the Bow, any bow -> 0x3b the Bow with
//!       Silver Arrows. The game keeps both in link_item_bow: 1 a bow, 3
//!       a silver bow, each one higher once there are arrows to shoot (the
//!       HUD sees to that), so 0x0b sets 1 and 0x3b sets 3. Neither gives
//!       arrows, as neither does in VT; 0x3a, "bow and arrows", sets the
//!       same 1 as 0x0b, only with no text, so 0x0b it is. VT's alternate
//!       progressive bow (0x65, game.altBow) is the same; it only marks
//!       z3randomizer's BowTracking differently (track).
//!
//! Past the top level each gives the top level again, as z3randomizer does
//! with no progressive limit set: the text and the jingle, and nothing
//! changes.
//!
//! The Item Pool setting works the way VT has it: hard and expert keep the
//! normal pool, and the game swaps what's past each limit for twenty rupees
//! as it's handed over (limited, from Config.overflow): VT's
//! setLimitProgressiveSword and friends, and its setSubstitutions for the
//! boss hearts, pieces of heart and a second lamp, which z3randomizer's
//! newitems.asm counts in ItemLimitCounts. The normal pool never reaches a
//! limit, so it plays as before.
//!
//! The flute: VT's OcarinaInactive is the flute as the haunted grove's
//! digging spot gives it, the one that has to be played at Kakariko's
//! weathervane before the bird will come. The logic's canFly takes either
//! flute in Open mode, so it's handed over as 0x4a, the flute that's been
//! woken (link_item_flute 3): the bird comes the first time it's played,
//! from anywhere the game lets it. The weathervane just stays standing.
//!
//! While randomized, the receipt also: never lowers an inventory slot that
//! holds a level (keepsBetter), notes the items that share a slot in
//! z3randomizer's tracking bytes (track), chooses a first bottle for the
//! item menu (afterReceive), and fixes the few texts that would be wrong
//! (message). player.zig's Link_PerformOpenChest skips the game's chest
//! substitutions (a second lamp as rupees, a boomerang as arrows or
//! rupees), since a randomized chest gives what was placed in it.
//!
//! The game keeps the boomerangs, the mushroom and powder, and the shovel
//! and flute each in one slot, so the receipt keeps the better of a pair
//! and notes both in the tracking bits; the item menu's Y button swaps
//! between them once both have been found (hud.zig), as z3randomizer's
//! does.
const std = @import("std");
const items = @import("items.zig");
const dungeon_items = @import("dungeon_items.zig");

const Item = items.Item;

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's own tests build without it.
extern var g_ram: [131072]u8;

/// The save block (0x500 bytes, $7EF000 on), where Link's inventory lives.
fn sram() []u8 {
    return g_ram[0xf000..0xf500];
}

// Offsets into the save block.
pub const kBow = 0x340;
pub const kBoomerang = 0x341;
pub const kMushroom = 0x344;
pub const kFlute = 0x34c;
pub const kBottleIndex = 0x34f;
pub const kMirror = 0x353;
pub const kGloves = 0x354;
pub const kSword = 0x359;
pub const kShield = 0x35a;
pub const kArmor = 0x35b;
pub const kBottles = 0x35c;
/// z3randomizer's InventoryTracking (sram.asm), which the tracker reads:
/// which of the items that share an inventory slot have been found.
pub const kInventoryTracking = 0x38c;
/// z3randomizer's BowTracking: 0x80 the bow, 0x40 silver arrows, 0x10 a
/// progressive bow, 0x20 the alternate progressive bow.
pub const kBowTracking = 0x38e;
/// z3randomizer's ItemLimitCounts ($7EF390): how many of each item with a
/// substitution rule have been received, one byte a rule (kSubstitutions'
/// order).
pub const kItemLimitCounts = 0x390;

// The receipt numbers past the game's own, in z3randomizer's numbering.
pub const kBombCapacity50 = 0x4c;
pub const kArrowCapacity70 = 0x4d;
pub const kHalfMagic = 0x4e;
pub const kQuarterMagic = 0x4f;
pub const kMasterSword = 0x50;
/// The goal items (goals.zig): the Triforce, a power star, a Triforce piece.
pub const kTriforce = 0x6a;
pub const kPowerStar = 0x6b;
pub const kTriforcePiece = 0x6c;
/// How many receipt numbers the game's tables have: its own 0x4c, the five
/// above, and z3randomizer's on up to the goal items, of which only those
/// three are given (covered).
pub const kReceiptCount = 0x6d;

/// Whether receipt number `b` is one the tables give as itself.
pub fn covered(b: u8) bool {
    return b <= kMasterSword or (b >= kTriforce and b <= kTriforcePiece);
}

/// What's given for an item the game has no receipt for (VT's capacity
/// upgrades, the lone silver arrows, "nothing"), none of which
/// v1's pool has: a green rupee, rather than an index past the tables.
pub const kFallback = 0x34;

/// The receipt number to hand over for `item` right now, from what Link has.
/// A dungeon item's dungeon is noted for the receipt to credit
/// (dungeon_items.zig), since its receipt number is the plain key, big key,
/// map or compass.
pub fn byteFor(item: Item) u8 {
    dungeon_items.noteGiving(item);
    g_bow_pending = 0;
    const game = @import("game.zig");
    if (game.active()) {
        if (limited(item, sram(), game.config().overflow())) |b| return b;
    }
    g_bow_pending = bowBits(item);
    return byteIn(item, sram());
}

/// z3randomizer's HandleBowTracking bit for a progressive bow, picked up:
/// 0x10 for 0x64, 0x20 for 0x64's alternate, 0x65 (game.altBow), which
/// DialogGanon2 reads.
fn bowBits(item: Item) u8 {
    return switch (item) {
        .progressive_bow => 0x10,
        .progressive_bow_alternate => 0x20,
        else => 0,
    };
}

/// The bit of the progressive bow byteFor last handed out, for the receipt
/// that follows in the same breath to note (track): z3randomizer sets it
/// as the bow's received, from its own item number, before working out
/// which bow that is.
var g_bow_pending: u8 = 0;

/// What's given in place of an item past its limit.
pub const kOverflowByte = 0x47;

/// VT's setSubstitutions rules that this game can reach: receipt number,
/// how many may be received, and (in limited) the replacement. Their
/// counts are kept at kItemLimitCounts, in this order.
const Substitution = enum(u8) {
    lamp = 0x12,
    boss_heart_container = 0x3e,
    piece_of_heart = 0x17,
};
const kSubstitutions = [_]Substitution{ .lamp, .boss_heart_container, .piece_of_heart };

fn substitutionIndex(j: u8) ?usize {
    for (kSubstitutions, 0..) |r, i| {
        if (@backingInt(r) == j) return i;
    }
    return null;
}

/// The receipt for `item` when it's past its limit under `o` with Link's
/// inventory in `block`, or null when it isn't: a progressive sword,
/// shield, mail or bow past the pool's levels, a bottle past the bottles,
/// a second lamp, or a boss heart or piece of heart past the pool's count
/// (VT's setLimitProgressive*, setLimitBottle and setSubstitutions; the
/// lamp's replacement is five rupees).
pub fn limited(item: Item, block: []const u8, o: @import("world.zig").Config.Overflow) ?u8 {
    const past = switch (item) {
        .progressive_sword => (if (block[kSword] == 0xff) 0 else block[kSword]) >= o.sword,
        .progressive_shield => block[kShield] >= o.shield,
        .progressive_armor => block[kArmor] >= o.armor,
        .progressive_bow, .progressive_bow_alternate => @as(u8, switch (block[kBow]) {
            0 => 0,
            1, 2 => 1,
            else => 2,
        }) >= o.bow,
        else => blk: {
            if (items.kind(item) == .bottle) {
                var n: u8 = 0;
                for (0..4) |i| n += @intFromBool(block[kBottles + i] != 0);
                break :blk n >= o.bottle;
            }
            const i = substitutionIndex(items.byte(item)) orelse return null;
            const limit: u8 = switch (kSubstitutions[i]) {
                .lamp => 1,
                .boss_heart_container => o.boss_heart_container,
                .piece_of_heart => o.piece_of_heart,
            };
            if (block[kItemLimitCounts + i] < limit) return null;
            return if (kSubstitutions[i] == .lamp) 0x35 else kOverflowByte;
        },
    };
    return if (past) kOverflowByte else null;
}

/// byteFor, with Link's inventory read from save block `block`.
pub fn byteIn(item: Item, block: []const u8) u8 {
    return switch (item) {
        .progressive_sword, .uncle_sword => switch (block[kSword]) {
            1 => kMasterSword,
            2 => 0x02,
            3, 4 => 0x03,
            else => 0x49,
        },
        .progressive_shield => switch (block[kShield]) {
            0 => 0x04,
            1 => 0x05,
            else => 0x06,
        },
        .progressive_armor => if (block[kArmor] == 0) 0x22 else 0x23,
        .progressive_glove => if (block[kGloves] == 0) 0x1b else 0x1c,
        .progressive_bow, .progressive_bow_alternate => if (block[kBow] == 0) 0x0b else 0x3b,
        .ocarina_inactive => 0x4a,
        // Retro's key for any door is a small key (dungeon_items.zig puts
        // it on the one counter), as z3randomizer's 0xaf is.
        .key_gk => 0x24,
        else => {
            const b = items.byte(item);
            return if (covered(b)) b else kFallback;
        },
    };
}

/// The inventory slots that hold a level, where a higher value is a better
/// item: the bow, the boomerang, mushroom or powder, shovel or flute, the
/// mirror, gloves, sword, shield and mail.
fn holdsLevel(slot: u16) bool {
    return switch (slot) {
        kBow, kBoomerang, kMushroom, kFlute, kMirror, kGloves, kSword, kShield, kArmor => true,
        else => false,
    };
}

/// Whether the receipt should leave inventory byte `slot` (an offset into
/// the save block) as it is rather than set it to `value`: it holds a level
/// and Link already has a better one. In the game each slot's items come in
/// order (the mushroom's traded for the powder, the shovel's put down for
/// the flute); placed at random, a blue boomerang after the red one, or the
/// shovel after the flute, would take the better one away. A sword of 0xff
/// is no sword.
pub fn keepsBetter(slot: u16, value: u8, block: []const u8) bool {
    if (!holdsLevel(slot)) return false;
    const cur = block[slot];
    if (slot == kSword and cur == 0xff) return false;
    return value < cur;
}

/// Notes receipt `j` in z3randomizer's tracking bytes, so what's been found
/// of the items that share a slot is known even when the slot shows another
/// one: kInventoryTracking's 0x80 blue boomerang, 0x40 red, 0x20 mushroom
/// (with 0x08, "had the mushroom", which stays once the witch takes it, as
/// z3randomizer and the tracker have it), 0x10 powder, 0x04 shovel, 0x02 the flute asleep, 0x01 awake; and
/// kBowTracking's 0x80 bow, 0x40 silver arrows, and with a progressive bow
/// 0x10, or 0x20 for VT's alternate (HandleBowTracking). The items with a
/// substitution rule are counted at kItemLimitCounts.
pub fn track(j: u8, block: []u8) void {
    if (substitutionIndex(j)) |i| block[kItemLimitCounts + i] +|= 1;
    const bow_bits = g_bow_pending;
    g_bow_pending = 0;
    if (j == 0x0b or j == 0x3b) block[kBowTracking] |= bow_bits;
    switch (j) {
        0x0c => block[kInventoryTracking] |= 0x80,
        0x2a => block[kInventoryTracking] |= 0x40,
        0x29 => block[kInventoryTracking] |= 0x28,
        0x0d => block[kInventoryTracking] |= 0x10,
        0x13 => block[kInventoryTracking] |= 0x04,
        0x14 => block[kInventoryTracking] |= 0x02,
        0x4a => block[kInventoryTracking] |= 0x01,
        0x0b, 0x3a => block[kBowTracking] |= 0x80,
        0x3b => block[kBowTracking] |= 0xc0,
        else => {},
    }
}

/// After a receipt: when Link has a bottle and none is chosen for the
/// item menu, choose the first, as the menu would once it's opened. A
/// bottle can be a randomized file's first item, and with nothing chosen
/// the menu thinks there's nothing to show.
pub fn afterReceive(block: []u8) void {
    if (block[kBottleIndex] != 0) return;
    for (0..4) |i| {
        if (block[kBottles + i] != 0) {
            block[kBottleIndex] = @intCast(i + 1);
            return;
        }
    }
}

/// The text to show for receipt `j`, given the game's own `msg` (-1 for
/// none). The game's text follows how it gives each item, and a few given
/// from a chest would say the wrong thing: the Golden Sword's says "You got
/// the Boomerang!" (the fairy gives it without), the Fire Shield's is the
/// Mirror Shield's, and the Fighter's Sword's is the smiths' "we can't make
/// it any stronger". The silver arrows and a boss's heart container have
/// none, since the fairy and the boss fight do the talking, and neither do
/// the bottles that come with a bee, a fairy or a golden bee, which the
/// game only ever fills once Link has the bottle. Each gets the nearest the
/// game has (message numbers as the game counts them, one less than
/// dialogue.txt's): 119 "Your sword is stronger!" for the Golden Sword and
/// the Fighter's Sword, as the Tempered and Master Swords have, 144 "Your
/// shield is improved!", 145 "These are the Silver Arrows", 345 "You found
/// a Heart Container!", 107 "This is a Magic Bottle!". The Fighter's Shield
/// keeps having none: the game has no line for it, and the Fire Shield's
/// talks of fireballs.
pub fn message(j: u8, msg: i16) i16 {
    return switch (j) {
        0x03, 0x49 => 119,
        0x05 => 144,
        0x3b => 145,
        0x3e => 345,
        0x3c, 0x3d, 0x48 => 107,
        else => msg,
    };
}

test "every sword says a sword's text, and every filled bottle a bottle's" {
    // The Tempered and Master Swords have it in the game's own table.
    var block: [0x500]u8 = @splat(0);
    try testing.expectEqual(@as(i16, 119), message(byteIn(.progressive_sword, &block), -1));
    block[kSword] = 3;
    try testing.expectEqual(@as(i16, 119), message(byteIn(.progressive_sword, &block), 82));
    for ([_]u8{ 0x3c, 0x3d, 0x48 }) |j| try testing.expectEqual(@as(i16, 107), message(j, -1));
    try testing.expectEqual(@as(i16, 98), message(0x07, 98));
    try testing.expectEqual(@as(i16, -1), message(0x04, -1));
}

const testing = std.testing;

fn blockWith(pokes: []const [2]u16) [0x500]u8 {
    var block: [0x500]u8 = @splat(0);
    for (pokes) |p| block[p[0]] = @intCast(p[1]);
    return block;
}

test "a progressive sword climbs a level from what Link holds, and stays golden" {
    const want = [_][2]u8{ .{ 0, 0x49 }, .{ 0xff, 0x49 }, .{ 1, 0x50 }, .{ 2, 0x02 }, .{ 3, 0x03 }, .{ 4, 0x03 } };
    for (want) |w| {
        const block = blockWith(&.{.{ kSword, w[0] }});
        try testing.expectEqual(w[1], byteIn(.progressive_sword, &block));
        try testing.expectEqual(w[1], byteIn(.uncle_sword, &block));
    }
}

test "shield, mail, gloves and bow climb the same way" {
    const Case = struct { item: Item, slot: u16, have: u8, want: u8 };
    const cases = [_]Case{
        .{ .item = .progressive_shield, .slot = kShield, .have = 0, .want = 0x04 },
        .{ .item = .progressive_shield, .slot = kShield, .have = 1, .want = 0x05 },
        .{ .item = .progressive_shield, .slot = kShield, .have = 2, .want = 0x06 },
        .{ .item = .progressive_shield, .slot = kShield, .have = 3, .want = 0x06 },
        .{ .item = .progressive_armor, .slot = kArmor, .have = 0, .want = 0x22 },
        .{ .item = .progressive_armor, .slot = kArmor, .have = 1, .want = 0x23 },
        .{ .item = .progressive_armor, .slot = kArmor, .have = 2, .want = 0x23 },
        .{ .item = .progressive_glove, .slot = kGloves, .have = 0, .want = 0x1b },
        .{ .item = .progressive_glove, .slot = kGloves, .have = 1, .want = 0x1c },
        .{ .item = .progressive_glove, .slot = kGloves, .have = 2, .want = 0x1c },
        .{ .item = .progressive_bow, .slot = kBow, .have = 0, .want = 0x0b },
        .{ .item = .progressive_bow, .slot = kBow, .have = 1, .want = 0x3b },
        .{ .item = .progressive_bow, .slot = kBow, .have = 2, .want = 0x3b },
        .{ .item = .progressive_bow, .slot = kBow, .have = 4, .want = 0x3b },
    };
    for (cases) |c| {
        const block = blockWith(&.{.{ c.slot, c.have }});
        try testing.expectEqual(c.want, byteIn(c.item, &block));
    }
}

test "every item in a seed's pool has a receipt the tables cover" {
    const fill = @import("fill.zig");
    const w = try fill.generate(11, .{});
    const block: [0x500]u8 = @splat(0);
    for (w.placed) |maybe| {
        const it = maybe orelse continue;
        if (items.kind(it) == .event) continue;
        const b = byteIn(it, &block);
        try testing.expect(b < kReceiptCount);
        try testing.expect(b != kFallback or it == .one_rupee);
    }
}

test "the flute comes awake, everything else as items.byte has it" {
    const block: [0x500]u8 = @splat(0);
    try testing.expectEqual(@as(u8, 0x4a), byteIn(.ocarina_inactive, &block));
    try testing.expectEqual(@as(u8, 0x4e), byteIn(.half_magic, &block));
    try testing.expectEqual(@as(u8, 0x46), byteIn(.three_hundred_rupees, &block));
    try testing.expectEqual(kFallback, byteIn(.bomb_upgrade5, &block));
    try testing.expectEqual(@as(u8, kTriforce), byteIn(.triforce, &block));
    try testing.expectEqual(@as(u8, kTriforcePiece), byteIn(.triforce_piece, &block));
    try testing.expectEqual(@as(u8, 0x24), byteIn(.key_gk, &block));
}

test "a shared slot keeps the better item, and the tracking bytes say what was found" {
    var block = blockWith(&.{ .{ kBoomerang, 2 }, .{ kFlute, 3 }, .{ kSword, 0xff } });
    try testing.expect(keepsBetter(kBoomerang, 1, &block));
    try testing.expect(keepsBetter(kFlute, 1, &block));
    try testing.expect(!keepsBetter(kSword, 1, &block));
    try testing.expect(!keepsBetter(0x345, 0, &block)); // the fire rod's no level
    track(0x2a, &block);
    track(0x0c, &block);
    track(0x13, &block);
    track(0x3b, &block);
    try testing.expectEqual(@as(u8, 0xc4), block[kInventoryTracking]);
    try testing.expectEqual(@as(u8, 0xc0), block[kBowTracking]);
}

test "VT's alternate progressive bow is a progressive bow, noted as 0x65 is" {
    const Config = @import("world.zig").Config;
    // Handed over as the progressive bow is, and limited the same.
    for ([_]u8{ 0, 1, 3 }) |level| {
        const block = blockWith(&.{.{ kBow, level }});
        try testing.expectEqual(byteIn(.progressive_bow, &block), byteIn(.progressive_bow_alternate, &block));
        const hard = (Config{ .item_pool = .hard }).overflow();
        try testing.expectEqual(limited(.progressive_bow, &block, hard), limited(.progressive_bow_alternate, &block, hard));
    }
    // HandleBowTracking: 0x20 for the alternate as it's received, 0x10
    // for the other, and nothing for a bow that isn't progressive.
    var block = blockWith(&.{});
    g_bow_pending = bowBits(.progressive_bow_alternate);
    track(0x0b, &block);
    try testing.expectEqual(@as(u8, 0xa0), block[kBowTracking]);
    g_bow_pending = bowBits(.progressive_bow);
    track(0x3b, &block);
    try testing.expectEqual(@as(u8, 0xf0), block[kBowTracking]);
    block = blockWith(&.{});
    g_bow_pending = bowBits(.bow);
    track(0x0b, &block);
    try testing.expectEqual(@as(u8, 0x80), block[kBowTracking]);
    // A bit noted is taken by the next receipt, whatever it is.
    g_bow_pending = bowBits(.progressive_bow_alternate);
    track(0x2a, &block);
    track(0x0b, &block);
    try testing.expectEqual(@as(u8, 0x80), block[kBowTracking]);
}

test "the first bottle found is chosen for the item menu" {
    var block = blockWith(&.{.{ kBottles + 2, 3 }});
    afterReceive(&block);
    try testing.expectEqual(@as(u8, 3), block[kBottleIndex]);
    block[kBottles] = 2;
    afterReceive(&block);
    try testing.expectEqual(@as(u8, 3), block[kBottleIndex]);
}

test "the hard and expert pools swap what's past each limit for rupees" {
    const Config = @import("world.zig").Config;
    const normal = (Config{}).overflow();
    const hard = (Config{ .item_pool = .hard }).overflow();
    const expert = (Config{ .item_pool = .expert }).overflow();
    // A third sword: normal and hard give it, expert's limit is two.
    var block = blockWith(&.{.{ kSword, 2 }});
    try testing.expectEqual(@as(?u8, null), limited(.progressive_sword, &block, normal));
    try testing.expectEqual(@as(?u8, null), limited(.progressive_sword, &block, hard));
    try testing.expectEqual(@as(?u8, kOverflowByte), limited(.progressive_sword, &block, expert));
    // Mail: none past green in hard.
    block = blockWith(&.{});
    try testing.expectEqual(@as(?u8, null), limited(.progressive_armor, &block, normal));
    try testing.expectEqual(@as(?u8, kOverflowByte), limited(.progressive_armor, &block, hard));
    // The seventh boss heart in hard, counted as they're handed over.
    for (0..6) |_| track(0x3e, &block);
    try testing.expectEqual(@as(?u8, null), limited(.boss_heart_container, &block, normal));
    try testing.expectEqual(@as(?u8, kOverflowByte), limited(.boss_heart_container, &block, hard));
    // A second lamp is five rupees whatever the pool.
    try testing.expectEqual(@as(?u8, null), limited(.lamp, &block, normal));
    track(0x12, &block);
    try testing.expectEqual(@as(?u8, 0x35), limited(.lamp, &block, normal));
    // Anything else is never limited.
    try testing.expectEqual(@as(?u8, null), limited(.hookshot, &block, expert));
}

test "the normal pool never reaches a limit" {
    const Config = @import("world.zig").Config;
    const o = (Config{}).overflow();
    var block = blockWith(&.{});
    for (0..4) |level| {
        block[kSword] = @intCast(level);
        try testing.expectEqual(level >= 4, limited(.progressive_sword, &block, o) != null);
    }
    for (0..10) |_| {
        try testing.expectEqual(@as(?u8, null), limited(.boss_heart_container, &block, o));
        track(0x3e, &block);
    }
    for (0..24) |_| {
        try testing.expectEqual(@as(?u8, null), limited(.piece_of_heart, &block, o));
        track(0x17, &block);
    }
}
