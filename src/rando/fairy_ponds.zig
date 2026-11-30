//! The wishing ponds' fairies in a randomized file: they take only bottles.
//! VT turns z3randomizer's Restrict_Ponds on for every ROM it makes
//! (app/World.php's setRestrictFairyPonds, 0x18017E), and its
//! FairyPond_Init (fairyfixes.asm, MIT) runs where the pond would ask
//! whether Link will throw something in (sprite_main.zig's
//! Sprite_WishPond3): touching the pond, the first empty bottle goes in at
//! once, no question asked and no item menu, as though it had been chosen;
//! with none, the fairy says "Come back with bottles!" (VT's
//! pond_of_wishing_bad_luck) and the pond waits a while before it'll
//! listen again.
//!
//! Files from save version 1 keep the game's ponds, as they always had.
const std = @import("std");
const game = @import("game.zig");

/// The game's ram, as variables.zig declares it. Only the functions that run
/// in the game reach it, so the randomizer's own tests build without it.
extern var g_ram: [131072]u8;

/// The bottles' contents in the save block (link_bottle_info): 0 none, 2
/// an empty bottle.
const kBottles = 0x35c;
const kEmpty = 2;

/// The message for Link without an empty bottle (z3randomizer's 0x151,
/// the US game's 0x153).
pub const kMsgNoBottle: u16 = 0x153;

/// Whether the ponds take only bottles: in a randomized file from save
/// version 2 on.
pub fn restricted() bool {
    return game.active() and !game.config().legacy_v1;
}

/// The item menu's place for Link's first empty bottle in save block
/// `block` (0x1c to 0x1f, as the pond's toss reads them from the bow on),
/// or null for none.
pub fn emptyBottleIn(block: []const u8) ?u8 {
    for (0..4) |n| {
        if (block[kBottles + n] == kEmpty) return @intCast(0x1c + n);
    }
    return null;
}

/// emptyBottleIn, for Link's save block.
pub fn emptyBottle() ?u8 {
    return emptyBottleIn(g_ram[0xf000..0xf500]);
}

test "the first empty bottle goes in, and a full one never" {
    var block: [0x500]u8 = @splat(0);
    try std.testing.expectEqual(@as(?u8, null), emptyBottleIn(&block));
    // A red potion and a fairy: nothing to give.
    block[kBottles] = 3;
    block[kBottles + 2] = 6;
    try std.testing.expectEqual(@as(?u8, null), emptyBottleIn(&block));
    block[kBottles + 3] = kEmpty;
    try std.testing.expectEqual(@as(?u8, 0x1f), emptyBottleIn(&block));
    block[kBottles + 1] = kEmpty;
    try std.testing.expectEqual(@as(?u8, 0x1d), emptyBottleIn(&block));
}
