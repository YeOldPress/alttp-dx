//! A new randomized file, set up for its seed's world state and what Link
//! starts with: VT's World.writeToRom as far as z3randomizer's initial SRAM
//! table goes (Rom.setGameState, then InitialSram.setStartingEquipment).
//!
//!   open, retro   open_mode.zig: Zelda rescued, the castle open, daylight.
//!   standard      standard.zig: the game's own start, the rainy night.
//!   inverted      inverted.zig: Open mode's start (VT's setInvertedMode
//!                 builds on setOpenMode), in the Dark World.
//!
//! Then the goal's openings (goals.zig) and the World's pre_collected items
//! (starting_items.zig).
const game = @import("game.zig");
const open_mode = @import("open_mode.zig");
const standard = @import("standard.zig");
const starting_items = @import("starting_items.zig");
const goals = @import("goals.zig");

/// Sets up save block `block` (0x500 bytes from $7EF000), just made by the
/// game, for world `w`. Its checksum is the caller's to fix.
pub fn apply(block: []u8, w: *const game.World) void {
    switch (w.cfg.mode) {
        .open, .retro => open_mode.applyNewFile(block),
        .standard => standard.applyNewFile(block),
        .inverted => @import("inverted.zig").applyNewFile(block),
    }
    // The goal's pyramid and Ganon's Tower, open from the start for some.
    goals.applyNewFile(block, w.cfg);
    starting_items.apply(block, &w.pre_collected, .{ .rupee_bow = w.cfg.rupeeBow() });
    // Swordless: no sword (0xff) and the curtains cut.
    @import("functionality.zig").applyNewFile(block, w.cfg);
    // Entrance shuffle: Turtle Rock's bombable ways out, open (rando/er).
    @import("er/er.zig").applyNewFile(block, w.cfg);
}

const std = @import("std");
const testing = std.testing;

test "each world state's new file" {
    const plain = blk: {
        var b: [0x500]u8 = @splat(0);
        b[0x36c] = 0x18;
        b[0x36d] = 0x18;
        b[0x379] = 0xf8;
        break :blk b;
    };
    inline for (.{ .open, .retro, .inverted }) |mode| {
        var block = plain;
        var w = game.World.init(.{ .mode = mode });
        for (0..3) |_| w.pre_collected.add(.boss_heart_container);
        w.pre_collected.add(.rescue_zelda);
        apply(&block, &w);
        try testing.expectEqual(@as(u8, 2), block[open_mode.kProgressIndicator]);
        try testing.expectEqual(@as(u8, 0x18), block[0x36c]);
    }
    var block = plain;
    var w = game.World.init(.{ .mode = .standard, .weapons = .assured });
    for (0..3) |_| w.pre_collected.add(.boss_heart_container);
    w.pre_collected.add(.uncle_sword);
    apply(&block, &w);
    try testing.expectEqual(@as(u8, 0), block[open_mode.kProgressIndicator]);
    try testing.expectEqual(@as(u8, 0), block[open_mode.kProgressFlags]);
    try testing.expectEqual(@as(u8, 0), block[open_mode.kCastleGate]);
    try testing.expectEqual(@as(u8, 1), block[0x359]);
}
