//! z3randomizer's switchable bug fixes, as alttpr.com's ROM sets them for a
//! randomized file: the Bugfix_* switches at 0x1800A0 to 0x1800A3 and
//! PermitSQFromBosses (0x180042), with z3randomizer's code (MIT) that reads
//! them, ported to the game's own.
//!
//! z3randomizer's tables.asm turns all four Bugfix_* switches on, and VT's
//! app/World.php (writeToRom) turns some off for the glitched logics and
//! PermitSQFromBosses on for every one:
//!
//!   switch                         None   OWG   HMG, MG, No Logic
//!   MirrorlessSQToLW (0x1800A0)     on     on    on
//!   SwampWaterLevel  (0x1800A1)     on     on    off
//!   PreAgaDWDungeonDeathToFakeDW    on     off   off
//!   SetWorldOnAgahnimDeath          on     off   off
//!   PermitSQFromBosses              on     on    on
//!
//! A seed with entrance shuffle is the Entrance Randomizer's ROM, whose
//! Rom.py turns every one of them on whatever the logic. (Bugfix_PodEG,
//! 0x1800A4, is kept_glitches.zig's.)
//!
//! What they do:
//!
//!   - The world Link's put back in (darkworldspawn.asm's DoWorldFix, on
//!     loading a file, and SetDeathWorldChecked, on dying): the Light World
//!     before Agahnim's beaten, and with MirrorlessSQToLW also with the old
//!     man in tow or without the Magic Mirror to get back from the Dark; a
//!     death in a dungeon leaves the world as it was with
//!     PreAgaDWDungeonDeathToFakeDW (unless it was mid-mirror); dying to
//!     Ganon goes back to the pyramid's Dark World (GanonPyramidRespawn,
//!     which entrance shuffle can turn off: rando/er/engine.zig). Inverted's
//!     own versions are rando/inverted.zig's, which read the same switches.
//!   - SwampWaterLevel (floodgatesoftlock.asm's FloodGateResetInner, on
//!     leaving a dungeon, a screen transition and the flute): the water in
//!     Swamp Palace's first two flooded rooms drains again where it could
//!     strand Link, unless its key's been taken (and, in the outer room, he
//!     has the flippers).
//!   - SetWorldOnAgahnimDeath (glitched.asm's GetAgahnimDeath): beating
//!     Agahnim in Ganon's Tower sets the world to the Dark (the Light in
//!     Inverted), and anywhere else to the Light (the Dark), for the warp
//!     that follows. Which Agahnim it is goes by the room (his room in
//!     Ganon's Tower, 13, is the second) and not by the world, for his
//!     palette, his first move and his death alike (GetAgahnimPalette,
//!     GetAgahnimType, GetAgahnimDeath, whatever the switch).
//!   - PermitSQFromBosses (glitched.asm's AllowJoypadInput): once a boss's
//!     heart container is taken, the menu (and Save and Quit) opens in its
//!     room though the fight's lock on it is still there.
//!
//! Files made before the settings existed (save version 1, Config's
//! legacy_v1) keep the game's own behavior, as they always had.
const std = @import("std");
const game = @import("game.zig");
const world_mod = @import("world.zig");
const vars = @import("../variables.zig");

const Config = world_mod.Config;

pub const Switches = struct {
    mirrorless_sq_to_lw: bool = true,
    swamp_water_level: bool = true,
    pre_aga_dw_dungeon_death: bool = true,
    set_world_on_agahnim_death: bool = true,
    permit_sq_from_bosses: bool = true,
};

/// The switches a file made with `cfg` gets.
pub fn switchesFor(cfg: Config) Switches {
    // The Entrance Randomizer's Rom.py: all on.
    if (cfg.entrance_shuffle != .none) return .{};
    return switch (cfg.glitches) {
        .none => .{},
        .overworld => .{ .pre_aga_dw_dungeon_death = false, .set_world_on_agahnim_death = false },
        .hybrid_major, .major, .no_logic => .{ .swamp_water_level = false, .pre_aga_dw_dungeon_death = false, .set_world_on_agahnim_death = false },
    };
}

/// The switches of the randomized file being played, or null outside one
/// (and for a save version 1 file).
pub fn current() ?Switches {
    if (!game.active()) return null;
    const cfg = game.config();
    if (cfg.legacy_v1) return null;
    return switchesFor(cfg);
}

// ------------------------------------------------------------ the world

/// DoWorldFix (the open world's): back in the Light World before Agahnim's
/// beaten, and with MirrorlessSQToLW with the old man along or without the
/// mirror, the frog turned into the smith there. True when it put Link in
/// the Light World.
fn worldFix(s: Switches, check_mirror: bool) bool {
    if (check_mirror and s.mirrorless_sq_to_lw and (vars.follower_indicator.* == 4 or vars.link_item_mirror.* == 0)) {
        // .setLightWorld, and .noMirror's store of the mirror's 0.
    } else if (vars.sram_progress_indicator.* >= 3) {
        return false;
    }
    vars.savegame_is_darkworld.* = 0;
    if (vars.follower_indicator.* == 7) vars.follower_indicator.* = 8;
    return true;
}

/// Link's died in a randomized file in the open world (SetDeathWorldChecked,
/// in place of the game's "back to the Light World before Agahnim"): in a
/// dungeon the world stays as it is with PreAgaDWDungeonDeathToFakeDW,
/// unless it was mid-mirror; in Ganon's room he goes back to the pyramid's
/// Dark World while its hole leads there, the smith turned back into the
/// frog; anywhere else, DoWorldFix. Null outside a randomized file, for
/// Inverted (rando/inverted.zig's) and for a save version 1 file, for the
/// game's own; otherwise whether he's been put back in the Light World.
pub fn setWorldAfterDeath() ?bool {
    const s = current() orelse return null;
    if (game.config().inverted()) return null;
    if (vars.player_is_indoors.* != 0) {
        if (@as(u8, @truncate(vars.cur_palace_index_x2.*)) != 0xff) {
            if (vars.mosaic_level.* == 0 and s.pre_aga_dw_dungeon_death) return false;
            return worldFix(s, false);
        }
        if (vars.dungeon_room_index.* == 0 and @import("er/engine.zig").ganonPyramidRespawn()) {
            vars.savegame_is_darkworld.* = 0x40;
            if (vars.follower_indicator.* == 8) vars.follower_indicator.* = 7;
            return false;
        }
    }
    return worldFix(s, true);
}

/// A randomized file's just been loaded, in the open world (events.asm's
/// OnFileLoad): DoWorldFix, unless it's a continue after dying or a save
/// made mid-mirror. Inverted's is rando/inverted.zig's.
pub fn onFileLoad() void {
    const s = current() orelse return;
    if (game.config().inverted()) return;
    if (vars.death_var5.* != 0 or vars.mosaic_level.* != 0) return;
    _ = worldFix(s, true);
}

// ------------------------------------------------------- the swamp water

/// FloodGateResetInner on save block `block` (from $7EF000), with Link's
/// flippers `flippers`: the water drains from Swamp Palace's outer flooded
/// room (55) unless its key's taken and Link has the flippers, and from the
/// inner one (53) unless its key's taken.
pub fn drainSwamp(block: []u8, flippers: u8) void {
    const outer = 0x37 * 2;
    const inner = 0x35 * 2;
    if (!(block[outer] & 0x04 != 0 and flippers & 1 != 0)) block[outer] &= 0x7f;
    if (block[inner + 1] & 0x04 == 0) block[inner] &= 0x7f;
}

/// Leaving a dungeon, a screen transition or the flute, in a randomized file
/// with SwampWaterLevel (FloodGateResetInner).
pub fn swampWaterReset() void {
    const s = current() orelse return;
    if (!s.swamp_water_level) return;
    drainSwamp(vars.g_ram[0xf000..0xf500], vars.link_item_flippers.*);
}

// ------------------------------------------------------------- Agahnim

/// Which Agahnim this is in a randomized file (0 the first, 1 the second),
/// by the room (GetAgahnimPalette, GetAgahnimType, GetAgahnimDeath: his
/// room in Ganon's Tower is 13), or null for the game's own choice (by the
/// world).
pub fn agahnimIndex() ?u8 {
    _ = current() orelse return null;
    return @intFromBool(vars.dungeon_room_index.* == 13);
}

/// Agahnim's beaten, in a randomized file with SetWorldOnAgahnimDeath
/// (GetAgahnimDeath): the world's set for where he sends Link, the Dark
/// after the second (the Light in Inverted) and the Light after the first
/// (the Dark).
pub fn onAgahnimDeath() void {
    const s = current() orelse return;
    if (!s.set_world_on_agahnim_death) return;
    const second = vars.dungeon_room_index.* == 13;
    const dark = second != game.config().inverted();
    vars.savegame_is_darkworld.* = if (dark) 0x40 else 0;
}

// ----------------------------------------------------- Save and Quit

/// Whether the menu may open in a boss's room despite the fight's lock on
/// it (PermitSQFromBosses): its heart container's been taken.
pub fn menuAfterBoss() bool {
    const s = current() orelse return false;
    return s.permit_sq_from_bosses and vars.dung_savegame_state_bits.* & 0x8000 != 0;
}

// ---------------------------------------------------------------- tests

const testing = std.testing;

test "the switches by logic, as VT's World.php writes them, and all on for entrance shuffle" {
    const none = switchesFor(.{});
    try testing.expect(none.mirrorless_sq_to_lw and none.swamp_water_level and none.pre_aga_dw_dungeon_death and none.set_world_on_agahnim_death and none.permit_sq_from_bosses);
    const owg = switchesFor(.{ .glitches = .overworld });
    try testing.expect(owg.swamp_water_level and !owg.pre_aga_dw_dungeon_death and !owg.set_world_on_agahnim_death and owg.permit_sq_from_bosses and owg.mirrorless_sq_to_lw);
    for ([_]Config.Glitches{ .hybrid_major, .major, .no_logic }) |g| {
        const s = switchesFor(.{ .glitches = g });
        try testing.expect(!s.swamp_water_level and !s.pre_aga_dw_dungeon_death and !s.set_world_on_agahnim_death and s.permit_sq_from_bosses);
    }
    const er = switchesFor(.{ .glitches = .major, .entrance_shuffle = .simple });
    try testing.expect(er.swamp_water_level and er.pre_aga_dw_dungeon_death and er.set_world_on_agahnim_death);
}

test "the swamp's water drains unless its key's taken (and the flippers had, outside)" {
    var block: [0x500]u8 = @splat(0);
    block[0x37 * 2] = 0x80;
    block[0x35 * 2] = 0x80;
    drainSwamp(&block, 0);
    try testing.expectEqual(@as(u8, 0), block[0x37 * 2]);
    try testing.expectEqual(@as(u8, 0), block[0x35 * 2]);
    // Keys taken: the outer room keeps its water only with the flippers.
    block[0x37 * 2] = 0x84;
    block[0x35 * 2] = 0x80;
    block[0x35 * 2 + 1] = 0x04;
    drainSwamp(&block, 0);
    try testing.expectEqual(@as(u8, 0x04), block[0x37 * 2]);
    try testing.expectEqual(@as(u8, 0x80), block[0x35 * 2]);
    block[0x37 * 2] = 0x84;
    drainSwamp(&block, 1);
    try testing.expectEqual(@as(u8, 0x84), block[0x37 * 2]);
}
