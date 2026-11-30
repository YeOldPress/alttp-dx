//! What Link starts a randomized file with: the World's pre_collected items
//! (an assured sword, glitched logic's boots), written into the new file's
//! save block as VT's app/Support/InitialSram.php setStartingEquipment
//! writes them into z3randomizer's initial SRAM table (both MIT), with the
//! values this game's inventory keeps (rando/receipt.zig).
//!
//! VT's Randomizer pre-collects three Boss Heart Containers, a +10 bomb
//! upgrade and three +10 arrow upgrades for every world. They're the health
//! and capacity Link starts with, not more of them: three containers make
//! the three hearts a new file already has (VT counts each container from
//! nothing, and gives three hearts when there are none), and the game's
//! capacity is a level that starts at 10 bombs and 30 arrows, which is what
//! VT's upgrades add up to from z3randomizer's zero. So capacity upgrades are
//! left out, and hearts are only written when they come to something else.
//!
//! The events the logic counts as items (Zelda rescued, Agahnim beaten) are
//! the world state's to set (open_mode.zig, standard.zig), and VT has no
//! starting value for them either.
const std = @import("std");
const items = @import("items.zig");
const receipt = @import("receipt.zig");

const Item = items.Item;
const Items = items.Items;

pub const Options = struct {
    /// Retro's rupee bow: a bow comes with its quiver (one arrow, which
    /// says Link can shoot rupees), as VT's rom.rupeeBow has it.
    rupee_bow: bool = false,
};

// Save block offsets, $7EF000 on, as the game and z3randomizer's sram.asm
// have them.
const kBombs = 0x343;
const kBottleIndex = 0x34f;
const kBottles = 0x35c;
const kRupeesGoal = 0x360;
const kRupees = 0x362;
const kCompass = 0x364;
const kBigKey = 0x366;
const kMap = 0x368;
const kHeartPieces = 0x36b;
const kMaxHealth = 0x36c;
const kHealth = 0x36d;
const kMagic = 0x36e;
const kPendants = 0x374;
const kArrows = 0x377;
const kAbilities = 0x379;
const kCrystals = 0x37a;
const kMagicUse = 0x37b;
// z3randomizer's counters past the game's save data, which the tracker
// reads: the best sword, shield and mail had, and the pendants and crystals.
const kHighestSword = 0x417;
const kHighestShield = 0x422;
const kHighestMail = 0x46e;
const kPendantCount = 0x429;
const kCrystalCount = 0x476;

/// Writes the items in `have` into the new file's save block `block` (0x500
/// bytes from $7EF000), over what the game's new file holds.
pub fn apply(block: []u8, have: *const Items, opt: Options) void {
    var rupees: u32 = 0;
    // Hearts in eighths: whole containers, then pieces four to a heart.
    var containers: u32 = 0;
    for (std.enums.values(Item)) |it| {
        var n = have.count(it);
        while (n > 0) : (n -= 1) {
            switch (it) {
                .boss_heart_container, .heart_container, .heart_container_no_animation => containers += 1,
                .piece_of_heart => block[kHeartPieces] +|= 1,
                .one_rupee => rupees += 1,
                .five_rupees => rupees += 5,
                .twenty_rupees, .twenty_rupees2 => rupees += 20,
                .fifty_rupees => rupees += 50,
                .one_hundred_rupees => rupees += 100,
                .three_hundred_rupees => rupees += 300,
                else => give(block, it, opt),
            }
        }
    }

    if (containers != 0 or block[kHeartPieces] >= 4) {
        const hearts = containers + block[kHeartPieces] / 4;
        block[kHeartPieces] %= 4;
        const max: u8 = @intCast(@min(hearts * 8, 0xa0));
        block[kMaxHealth] = if (containers == 0) @min(0x18 + max, 0xa0) else max;
        block[kHealth] = block[kMaxHealth];
    }
    if (rupees != 0) {
        const r: u16 = @intCast(@min(rupees, 999));
        std.mem.writeInt(u16, block[kRupeesGoal..][0..2], r, .little);
        std.mem.writeInt(u16, block[kRupees..][0..2], r, .little);
    }

    block[kHighestSword] = if (block[receipt.kSword] == 0xff) 0 else block[receipt.kSword];
    block[kHighestShield] = block[receipt.kShield];
    block[kHighestMail] = block[receipt.kArmor];
    block[kPendantCount] = @popCount(block[kPendants] & 7);
    block[kCrystalCount] = @popCount(block[kCrystals] & 0x7f);
}

/// One more of `it`.
fn give(block: []u8, it: Item, opt: Options) void {
    const T = receipt.kInventoryTracking;
    const B = receipt.kBowTracking;
    switch (it) {
        .l1_sword => block[receipt.kSword] = 1,
        .l1_sword_and_shield => {
            block[receipt.kSword] = 1;
            block[receipt.kShield] = @max(block[receipt.kShield], 1);
        },
        .l2_sword, .master_sword => block[receipt.kSword] = 2,
        .l3_sword => block[receipt.kSword] = 3,
        .l4_sword => block[receipt.kSword] = 4,
        .progressive_sword, .uncle_sword => block[receipt.kSword] = @min(block[receipt.kSword] +| 1, 4),
        .blue_shield => block[receipt.kShield] = 1,
        .red_shield => block[receipt.kShield] = 2,
        .mirror_shield => block[receipt.kShield] = 3,
        .progressive_shield => block[receipt.kShield] = @min(block[receipt.kShield] + 1, 3),
        .blue_mail => block[receipt.kArmor] = 1,
        .red_mail => block[receipt.kArmor] = 2,
        .progressive_armor => block[receipt.kArmor] = @min(block[receipt.kArmor] + 1, 2),
        // The bow: 1, and 3 with the silvers, which the HUD raises by one
        // once there are arrows to shoot (receipt.zig).
        .bow, .bow_and_arrows, .progressive_bow, .progressive_bow_alternate => {
            if (block[receipt.kBow] == 0) {
                block[receipt.kBow] = 1;
            } else if (it == .progressive_bow or it == .progressive_bow_alternate) {
                block[receipt.kBow] = 3;
                block[B] |= 0x40;
            }
            block[B] |= 0x80;
            if (opt.rupee_bow) block[kArrows] = @max(block[kArrows], 1);
        },
        .bow_and_silver_arrows => {
            block[receipt.kBow] = 3;
            block[B] |= 0xc0;
            if (opt.rupee_bow) block[kArrows] = @max(block[kArrows], 1);
        },
        .silver_arrow_upgrade => {
            if (block[receipt.kBow] == 1) block[receipt.kBow] = 3;
            block[B] |= 0x40;
            if (opt.rupee_bow) block[kArrows] = @max(block[kArrows], 1);
        },
        .boomerang => {
            block[receipt.kBoomerang] = @max(block[receipt.kBoomerang], 1);
            block[T] |= 0x80;
        },
        .red_boomerang => {
            block[receipt.kBoomerang] = 2;
            block[T] |= 0x40;
        },
        .mushroom => {
            if (block[receipt.kMushroom] == 0) block[receipt.kMushroom] = 1;
            block[T] |= 0x28;
        },
        .powder => {
            block[receipt.kMushroom] = 2;
            block[T] |= 0x10;
        },
        .shovel => {
            if (block[receipt.kFlute] == 0) block[receipt.kFlute] = 1;
            block[T] |= 0x04;
        },
        // Either flute comes awake, as the receipt has it.
        .ocarina_inactive, .ocarina_active => {
            block[receipt.kFlute] = 3;
            block[T] |= 0x01;
        },
        .fire_rod => block[0x345] = 1,
        .ice_rod => block[0x346] = 1,
        .bombos => block[0x347] = 1,
        .ether => block[0x348] = 1,
        .quake => block[0x349] = 1,
        .lamp => block[0x34a] = 1,
        .hammer => block[0x34b] = 1,
        .hookshot => block[0x342] = 1,
        .bug_catching_net => block[0x34d] = 1,
        .book_of_mudora => block[0x34e] = 1,
        .cane_of_somaria => block[0x350] = 1,
        .cane_of_byrna => block[0x351] = 1,
        .cape => block[0x352] = 1,
        .magic_mirror => block[receipt.kMirror] = 2,
        .power_glove => block[receipt.kGloves] = @max(block[receipt.kGloves], 1),
        .titans_mitt => block[receipt.kGloves] = 2,
        .progressive_glove => block[receipt.kGloves] = @min(block[receipt.kGloves] + 1, 2),
        .pegasus_boots => {
            block[0x355] = 1;
            block[kAbilities] |= 0x04;
        },
        .flippers => {
            block[0x356] = 1;
            block[kAbilities] |= 0x02;
        },
        .moon_pearl => block[0x357] = 1,
        .half_magic => block[kMagicUse] = @max(block[kMagicUse], 1),
        .quarter_magic => block[kMagicUse] = 2,
        .bottle => bottle(block, 2),
        .bottle_with_red_potion => bottle(block, 3),
        .bottle_with_green_potion => bottle(block, 4),
        .bottle_with_blue_potion => bottle(block, 5),
        .bottle_with_fairy => bottle(block, 6),
        .bottle_with_bee => bottle(block, 7),
        .bottle_with_gold_bee => bottle(block, 8),
        .bomb => block[kBombs] = @min(block[kBombs] + 1, 99),
        .three_bombs => block[kBombs] = @min(block[kBombs] + 3, 99),
        .ten_bombs => block[kBombs] = @min(block[kBombs] + 10, 99),
        .arrow, .shop_arrow => block[kArrows] = @min(block[kArrows] + 1, 99),
        .ten_arrows => block[kArrows] = @min(block[kArrows] + 10, 99),
        .heart => block[kHealth] = @min(block[kHealth] + 8, 0xa0),
        .small_magic => block[kMagic] = @min(block[kMagic] + 0x10, 0x80),
        .pendant_of_courage => block[kPendants] |= 0x04,
        .pendant_of_wisdom => block[kPendants] |= 0x01,
        .pendant_of_power => block[kPendants] |= 0x02,
        .crystal1 => block[kCrystals] |= 0x02,
        .crystal2 => block[kCrystals] |= 0x10,
        .crystal3 => block[kCrystals] |= 0x40,
        .crystal4 => block[kCrystals] |= 0x20,
        .crystal5 => block[kCrystals] |= 0x04,
        .crystal6 => block[kCrystals] |= 0x01,
        .crystal7 => block[kCrystals] |= 0x08,
        .map_h2 => block[kMap + 1] |= 0xc0,
        .map_p1 => block[kMap + 1] |= 0x20,
        .map_p2 => block[kMap + 1] |= 0x10,
        .map_d2 => block[kMap + 1] |= 0x04,
        .map_d1 => block[kMap + 1] |= 0x02,
        .map_d6 => block[kMap + 1] |= 0x01,
        .map_d3 => block[kMap] |= 0x80,
        .map_d5 => block[kMap] |= 0x40,
        .map_p3 => block[kMap] |= 0x20,
        .map_d4 => block[kMap] |= 0x10,
        .map_d7 => block[kMap] |= 0x08,
        .map_a2 => block[kMap] |= 0x04,
        .compass_p1 => block[kCompass + 1] |= 0x20,
        .compass_p2 => block[kCompass + 1] |= 0x10,
        .compass_d2 => block[kCompass + 1] |= 0x04,
        .compass_d1 => block[kCompass + 1] |= 0x02,
        .compass_d6 => block[kCompass + 1] |= 0x01,
        .compass_d3 => block[kCompass] |= 0x80,
        .compass_d5 => block[kCompass] |= 0x40,
        .compass_p3 => block[kCompass] |= 0x20,
        .compass_d4 => block[kCompass] |= 0x10,
        .compass_d7 => block[kCompass] |= 0x08,
        .compass_a2 => block[kCompass] |= 0x04,
        .big_key_p1 => block[kBigKey + 1] |= 0x20,
        .big_key_p2 => block[kBigKey + 1] |= 0x10,
        .big_key_d2 => block[kBigKey + 1] |= 0x04,
        .big_key_d1 => block[kBigKey + 1] |= 0x02,
        .big_key_d6 => block[kBigKey + 1] |= 0x01,
        .big_key_d3 => block[kBigKey] |= 0x80,
        .big_key_d5 => block[kBigKey] |= 0x40,
        .big_key_p3 => block[kBigKey] |= 0x20,
        .big_key_d4 => block[kBigKey] |= 0x10,
        .big_key_d7 => block[kBigKey] |= 0x08,
        .big_key_a2 => block[kBigKey] |= 0x04,
        // Each dungeon's keys, by z3randomizer's DungeonKeys order; the
        // sewers and the castle share theirs.
        .key_h2 => {
            block[0x37c] +|= 1;
            block[0x37d] +|= 1;
        },
        .key_p2 => block[0x37f] +|= 1,
        .key_a1 => block[0x380] +|= 1,
        .key_d2 => block[0x381] +|= 1,
        .key_d1 => block[0x382] +|= 1,
        .key_d6 => block[0x383] +|= 1,
        .key_d3 => block[0x384] +|= 1,
        .key_d5 => block[0x385] +|= 1,
        .key_p3 => block[0x386] +|= 1,
        .key_d4 => block[0x387] +|= 1,
        .key_d7 => block[0x388] +|= 1,
        .key_a2 => block[0x389] +|= 1,
        // Capacity is the game's level, already where VT's upgrades put it
        // (see above). The rest VT doesn't start Link with, or are events.
        else => {},
    }
}

/// A bottle holding `contents` (the game's 2 empty to 8 golden bee), in the
/// next empty spot of four, chosen in the item menu if it's the first.
fn bottle(block: []u8, contents: u8) void {
    for (0..4) |i| {
        if (block[kBottles + i] == 0) {
            block[kBottles + i] = contents;
            if (block[kBottleIndex] == 0) block[kBottleIndex] = @intCast(i + 1);
            return;
        }
    }
}

const testing = std.testing;

/// A new file as the game makes one (select_file.zig's kSramInit_Normal).
fn newFile() [0x500]u8 {
    var block: [0x500]u8 = @splat(0);
    block[kMaxHealth] = 0x18;
    block[kHealth] = 0x18;
    block[kAbilities] = 0xf8;
    return block;
}

test "VT's three starting heart containers are the three hearts there already are" {
    var block = newFile();
    var have = Items{};
    for (0..3) |_| have.add(.boss_heart_container);
    have.add(.rescue_zelda);
    apply(&block, &have, .{});
    const plain = newFile();
    try testing.expectEqualSlices(u8, &plain, &block);
}

test "an assured sword and boots, and no capacity on top of the game's" {
    var block = newFile();
    var have = Items{};
    for (0..3) |_| have.add(.boss_heart_container);
    have.add(.uncle_sword);
    have.add(.pegasus_boots);
    have.add(.bomb_upgrade10);
    for (0..3) |_| have.add(.arrow_upgrade10);
    apply(&block, &have, .{});
    try testing.expectEqual(@as(u8, 1), block[receipt.kSword]);
    try testing.expectEqual(@as(u8, 1), block[kHighestSword]);
    try testing.expectEqual(@as(u8, 1), block[0x355]);
    try testing.expectEqual(@as(u8, 0xfc), block[kAbilities]);
    try testing.expectEqual(@as(u8, 0x18), block[kMaxHealth]);
    try testing.expectEqual(@as(u8, 0), block[0x370]);
    try testing.expectEqual(@as(u8, 0), block[0x371]);
}

test "more hearts, rupees, a bottle and the rupee bow's quiver" {
    var block = newFile();
    var have = Items{};
    for (0..5) |_| have.add(.heart_container);
    for (0..6) |_| have.add(.piece_of_heart);
    have.add(.three_hundred_rupees);
    have.add(.fifty_rupees);
    have.add(.bottle_with_bee);
    have.add(.progressive_bow);
    apply(&block, &have, .{ .rupee_bow = true });
    try testing.expectEqual(@as(u8, 6 * 8), block[kMaxHealth]);
    try testing.expectEqual(@as(u8, 6 * 8), block[kHealth]);
    try testing.expectEqual(@as(u8, 2), block[kHeartPieces]);
    try testing.expectEqual(@as(u16, 350), std.mem.readInt(u16, block[kRupees..][0..2], .little));
    try testing.expectEqual(@as(u8, 7), block[kBottles]);
    try testing.expectEqual(@as(u8, 1), block[kBottleIndex]);
    try testing.expectEqual(@as(u8, 1), block[receipt.kBow]);
    try testing.expectEqual(@as(u8, 1), block[kArrows]);
    try testing.expectEqual(@as(u8, 0x80), block[receipt.kBowTracking]);
}
