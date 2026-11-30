//! Inverted mode in the running game: Link's home is the Dark World. He
//! starts there, the Light World is where he's a bunny without the Moon
//! Pearl, the mirror takes him from the Light World to the Dark, and the
//! two worlds' ways in and out are swapped about to match (Agahnim's Tower
//! and Ganon's Tower trade doors, Link's house and the bomb shop trade
//! places, the old man's caves lead from Death Mountain to the Dark World).
//! All of it while a randomized file whose mode is Inverted is played, and
//! none of it otherwise.
//!
//! It's what VT's app/Rom.php setInvertedMode writes into the ROM and what
//! z3randomizer's inverted.asm, invertedmaps.asm, darkworldspawn.asm,
//! entrances.asm, flute.asm and bugfixes.asm do under InvertedMode (both
//! MIT), ported to the game's own code:
//!
//!   - The game's tables: VT rewrites rows of the overworld entrance, exit,
//!     starting point, flute and hole tables, the overworld secrets (the
//!     warps under bushes and rocks move from the Light World to the Dark)
//!     and two of the map16 tile definitions (the castle's hole). Here those
//!     are copies of the assets with the same rows changed, swapped in for
//!     the game's while an Inverted file is played (sync(), from
//!     misc.zig's Module_MainRouting every frame). The rows are the ROM's
//!     own indexes; the map16 numbers are moved from the Japanese ROM's,
//!     which z3randomizer and VT write, to the US ROM's this game is built
//!     from, which has six more tiles (usTile).
//!   - The overworld's tile edits (invertedmaps.asm), made after an area's
//!     map is decompressed (loadNewTiles, from overworld.zig): ledges,
//!     stairs, the castle's tower door, the pyramid's warp, rocks over the
//!     new warps. inverted_maps.zig has them, made from the asm.
//!   - The game's code where it asks which world is which (homeWorld): the
//!     bunny, the mirror, the mirror's portal, the flute and its bird, the
//!     music without the Moon Pearl, the respawn after a save in the "other"
//!     world, and the world Link is put back in on loading a file or dying
//!     before Agahnim (z3randomizer's DoWorldFix_Inverted and
//!     SetDeathWorldChecked_Inverted).
//!   - The starts: the Dark Chapel, whose exit is a single-entrance cave's
//!     and so is told where it leads (AllowStartFromSingleEntranceCave),
//!     and Dark Death Mountain, which starts outside the old man's cave
//!     (AllowStartFromExit).
//!   - Odds and ends: Agahnim's barrier is gone, the castle's tower door is
//!     Ganon's Tower's and opens with the crystals, the pyramid hole is the
//!     castle's, the Turtle Rock pegs count as hit and its tail's tiles
//!     behave as z3randomizer's table says, the flute's weathervane is in the
//!     Light World village, the rocks the game hard-codes in the Light World
//!     aren't put there, and the places the mirror would leave Link inside a
//!     wall in the Dark World bounce him back (MirrorBonk).
const std = @import("std");
const game = @import("game.zig");
const open_mode = @import("open_mode.zig");
const maps = @import("inverted_maps.zig");
const vars = @import("../variables.zig");

extern var g_asset_ptrs: [165]?[*]const u8;
extern var g_asset_sizes: [165]u32;

/// Whether an Inverted file is being played.
pub fn on() bool {
    return game.active() and game.config().inverted();
}

/// Whether the world `dark` (the Dark World, or not) is the one Link
/// belongs in: no bunny there without the Moon Pearl, the flute's bird
/// flies there, the mirror's no use there outdoors and its portal waits
/// there. The Light World in the game, the Dark World in Inverted.
pub fn homeWorld(dark: bool) bool {
    return dark == on();
}

/// The save block's world byte (savegame_is_darkworld, 0x3ca): 0x40 for the
/// Dark World.
pub const kWorldAt = 0x3ca;

/// A new Inverted file's save block: Open mode's, in the Dark World.
pub fn applyNewFile(block: []u8) void {
    open_mode.applyNewFile(block);
    block[kWorldAt] = 0x40;
}

// ---------------------------------------------------------------------------
// The game's tables, as VT rewrites them.

/// The assets VT's writes land in, by their index in the asset file
/// (main.zig's g_asset_ptrs) and the size that index has to have.
const Asset = enum(u8) {
    sp_rooms = 28,
    sp_relative_coords = 29,
    sp_scroll_x = 30,
    sp_scroll_y = 31,
    sp_player_x = 32,
    sp_player_y = 33,
    sp_camera_x = 34,
    sp_camera_y = 35,
    sp_blockset = 36,
    sp_floor = 37,
    sp_palace = 38,
    sp_starting_bg = 40,
    sp_quadrant1 = 41,
    sp_quadrant2 = 42,
    sp_door_settings = 43,
    sp_entrance = 44,
    sp_music = 45,
    map16_to_map8 = 70,
    palette_ow_aux12 = 88,
    bird_screen = 113,
    bird_map16 = 114,
    bird_scroll_x = 115,
    bird_scroll_y = 116,
    bird_link_x = 117,
    bird_link_y = 118,
    bird_camera_x = 119,
    bird_camera_y = 120,
    bird_unk1 = 121,
    bird_unk3 = 122,
    entrance_area = 124,
    entrance_pos = 125,
    entrance_id = 126,
    hole_area = 127,
    hole_pos = 128,
    exit_screen = 130,
    exit_room = 131,
    exit_map16 = 132,
    exit_scroll_x = 133,
    exit_scroll_y = 134,
    exit_x = 135,
    exit_y = 136,
    exit_camera_x = 137,
    exit_camera_y = 138,
    exit_normal_door = 139,
    exit_fancy_door = 140,
    exit_unk1 = 141,
    exit_unk3 = 142,
    secrets_offs = 157,
    secrets = 158,

    fn size(a: Asset) u32 {
        return switch (a) {
            .sp_rooms, .sp_scroll_x, .sp_scroll_y, .sp_player_x, .sp_player_y, .sp_camera_x, .sp_camera_y, .sp_door_settings => 14,
            .sp_relative_coords => 56,
            .sp_blockset, .sp_floor, .sp_palace, .sp_starting_bg, .sp_quadrant1, .sp_quadrant2, .sp_entrance, .sp_music => 7,
            .map16_to_map8 => 30016,
            .palette_ow_aux12 => 840,
            .bird_screen, .bird_map16, .bird_scroll_x, .bird_scroll_y, .bird_link_x, .bird_link_y, .bird_camera_x, .bird_camera_y => 34,
            .bird_unk1, .bird_unk3 => 17,
            .entrance_area, .entrance_pos => 258,
            .entrance_id => 129,
            .hole_area, .hole_pos => 38,
            .exit_screen, .exit_unk1, .exit_unk3 => 79,
            .exit_room, .exit_map16, .exit_scroll_x, .exit_scroll_y, .exit_x, .exit_y, .exit_camera_x, .exit_camera_y, .exit_normal_door, .exit_fancy_door => 158,
            .secrets_offs => 256,
            .secrets => 1187,
        };
    }

    /// Whether the asset's entries are words.
    fn words(a: Asset) bool {
        return switch (a) {
            .sp_relative_coords, .sp_blockset, .sp_floor, .sp_palace, .sp_starting_bg, .sp_quadrant1, .sp_quadrant2, .sp_entrance, .sp_music => false,
            .bird_unk1, .bird_unk3, .entrance_id, .exit_screen, .exit_unk1, .exit_unk3, .secrets => false,
            else => true,
        };
    }
};

/// Entries `at` on of an asset set to `vals`.
const Write = struct { asset: Asset, at: u16, vals: []const u16 };

/// An exit table row (the ROM's 0x15aee on), as VT writes them.
fn exitRow(comptime i: u16, room: u16, screen: u16, map16: u16, scroll_y: u16, scroll_x: u16, y: u16, x: u16, cam_y: u16, cam_x: u16, unk1: u16, unk3: u16) [13]Write {
    return .{
        .{ .asset = .exit_room, .at = i, .vals = &.{room} },
        .{ .asset = .exit_screen, .at = i, .vals = &.{screen} },
        .{ .asset = .exit_map16, .at = i, .vals = &.{map16} },
        .{ .asset = .exit_scroll_y, .at = i, .vals = &.{scroll_y} },
        .{ .asset = .exit_scroll_x, .at = i, .vals = &.{scroll_x} },
        .{ .asset = .exit_y, .at = i, .vals = &.{y} },
        .{ .asset = .exit_x, .at = i, .vals = &.{x} },
        .{ .asset = .exit_camera_y, .at = i, .vals = &.{cam_y} },
        .{ .asset = .exit_camera_x, .at = i, .vals = &.{cam_x} },
        .{ .asset = .exit_unk1, .at = i, .vals = &.{unk1} },
        .{ .asset = .exit_unk3, .at = i, .vals = &.{unk3} },
        .{ .asset = .exit_normal_door, .at = i, .vals = &.{0} },
        .{ .asset = .exit_fancy_door, .at = i, .vals = &.{0} },
    };
}

/// A starting point (the ROM's 0x2d8d2 on), as VT writes them.
fn startRow(comptime i: u16, room: u16, rel: []const u16, scroll_x: u16, scroll_y: u16, y: u16, x: u16, cam_y: u16, cam_x: u16, blockset: u16, q1: u16, q2: u16, entrance: u16, music: u16) [17]Write {
    return .{
        .{ .asset = .sp_rooms, .at = i, .vals = &.{room} },
        .{ .asset = .sp_relative_coords, .at = i * 8, .vals = rel },
        .{ .asset = .sp_scroll_x, .at = i, .vals = &.{scroll_x} },
        .{ .asset = .sp_scroll_y, .at = i, .vals = &.{scroll_y} },
        .{ .asset = .sp_player_y, .at = i, .vals = &.{y} },
        .{ .asset = .sp_player_x, .at = i, .vals = &.{x} },
        .{ .asset = .sp_camera_y, .at = i, .vals = &.{cam_y} },
        .{ .asset = .sp_camera_x, .at = i, .vals = &.{cam_x} },
        .{ .asset = .sp_blockset, .at = i, .vals = &.{blockset} },
        .{ .asset = .sp_floor, .at = i, .vals = &.{0} },
        .{ .asset = .sp_palace, .at = i, .vals = &.{0xff} },
        .{ .asset = .sp_starting_bg, .at = i, .vals = &.{0} },
        .{ .asset = .sp_quadrant1, .at = i, .vals = &.{q1} },
        .{ .asset = .sp_quadrant2, .at = i, .vals = &.{q2} },
        .{ .asset = .sp_door_settings, .at = i, .vals = &.{0} },
        .{ .asset = .sp_entrance, .at = i, .vals = &.{entrance} },
        .{ .asset = .sp_music, .at = i, .vals = &.{music} },
    };
}

/// A JP ROM map16 tile's number in the US ROM, which has six more: its
/// 0x23f, 0x393, 0x398, 0x885, 0x892 and 0x894 (found by lining the two
/// ROMs' map16 tables up; inverted_maps.zig's tiles are moved the same way).
pub fn usTile(jp: u16) u16 {
    const steps = [_]struct { below: u16, add: u16 }{
        .{ .below = 0x23f, .add = 0 },
        .{ .below = 0x392, .add = 1 },
        .{ .below = 0x396, .add = 2 },
        .{ .below = 0x882, .add = 3 },
        .{ .below = 0x88e, .add = 4 },
        .{ .below = 0x88f, .add = 5 },
    };
    for (steps) |s| if (jp < s.below) return jp + s.add;
    return jp + 6;
}

/// The castle hole's map16 tiles as VT defines them (0x0ff1c8 and 0x0fa480
/// of the JP ROM: tiles 0xe39 to 0xe41 and 0x490 to 0x491 there).
const kCastleHoleTiles = [_]u16{
    0x190F, 0x190F, 0x190F, 0x194C, 0x190F, 0x194B, 0x190F, 0x195C, 0x594B,
    0x194C, 0x19EE, 0x19EE, 0x194B, 0x19EE, 0x19EE, 0x19EE, 0x594B, 0x190F,
    0x595C, 0x190F, 0x190F, 0x195B, 0x190F, 0x190F, 0x19EE, 0x19EE, 0x195C,
    0x19EE, 0x19EE, 0x19EE, 0x19EE, 0x595C, 0x595B, 0x190F, 0x190F, 0x190F,
};
const kCastleHoleTiles2 = [_]u16{ 0x190F, 0x196B, 0x9D04, 0x9D04, 0x196B, 0x190F, 0x9D04, 0x9D04 };

const kWrites = [_]Write{
    // Link's house's exit comes out in the Dark World (where the bomb shop
    // is), its door in the Light World leads to the bomb shop, and the bomb
    // shop's door to Link's house.
    .{ .asset = .exit_screen, .at = 0x00, .vals = &.{0x6c} },
    .{ .asset = .entrance_id, .at = 0x00, .vals = &.{0x53} },
    .{ .asset = .entrance_id, .at = 0x52, .vals = &.{0x01} },
    // Agahnim's Tower's door leads into Ganon's Tower and the other way
    // round, and each one's exit comes out at the other's door.
    .{ .asset = .entrance_id, .at = 0x23, .vals = &.{0x37} },
    .{ .asset = .entrance_id, .at = 0x36, .vals = &.{0x24} },
    .{ .asset = .exit_room, .at = 0x38, .vals = &.{0x00e0} },
    .{ .asset = .exit_room, .at = 0x25, .vals = &.{0x000c} },
    // Bumper Cave (bottom) leads into the old man's cave (west), and the
    // other way round.
    .{ .asset = .entrance_id, .at = 0x15, .vals = &.{0x06} },
    .{ .asset = .exit_room, .at = 0x17, .vals = &.{0x00f0} },
    .{ .asset = .entrance_id, .at = 0x05, .vals = &.{0x16} },
    .{ .asset = .exit_room, .at = 0x07, .vals = &.{0x00fb} },
    // Death Mountain's return cave (west) leads into Bumper Cave (top), the
    // old man's cave (east) into the return cave (west), Bumper Cave (top)
    // into Dark Death Mountain's fairy cave, and that fairy's door into the
    // old man's cave (east), which comes out at it.
    .{ .asset = .entrance_id, .at = 0x2d, .vals = &.{0x17} },
    .{ .asset = .exit_room, .at = 0x2f, .vals = &.{0x00eb} },
    .{ .asset = .entrance_id, .at = 0x06, .vals = &.{0x2e} },
    .{ .asset = .exit_room, .at = 0x08, .vals = &.{0x00e6} },
    .{ .asset = .entrance_id, .at = 0x16, .vals = &.{0x5e} },
    .{ .asset = .entrance_id, .at = 0x6f, .vals = &.{0x07} },
} ++ exitRow(0x18, 0x00f1, 0x43, 0x1400, 0x0294, 0x0600, 0x02e8, 0x0678, 0x0303, 0x0685, 0x0a, 0xf6) ++
    // Chris Houlihan's room comes out at the pyramid.
    exitRow(0x3d, 0x0003, 0x5b, 0x0b0e, 0x075a, 0x0674, 0x07a8, 0x06e8, 0x07c7, 0x06f3, 0x06, 0xfa) ++
    // Agahnim's Tower's top (the pyramid after Agahnim, and the start in
    // the "other" world) comes out on Hyrule Castle's ledge.
    exitRow(0x06, 0x0020, 0x1b, 0x00ae, 0x0610, 0x077e, 0x0672, 0x07f8, 0x067d, 0x0803, 0x00, 0xf2) ++
    // The pyramid's exit is the castle's, by the hole it's in now.
    exitRow(0x37, 0x0010, 0x1b, 0x0418, 0x0679, 0x06b4, 0x06c6, 0x0728, 0x06e6, 0x0733, 0x07, 0xf9) ++ [_]Write{
    // ...and its door's moved there.
    .{ .asset = .entrance_area, .at = 0x35, .vals = &.{0x001b} },
    .{ .asset = .entrance_pos, .at = 0x35, .vals = &.{0x06a4} },
    .{ .asset = .entrance_id, .at = 0x35, .vals = &.{0x36} },
    // The pyramid's hole is Hyrule Castle's.
    .{ .asset = .hole_pos, .at = 8, .vals = &.{ 0x00be, 0x00c0, 0x013e } },
    .{ .asset = .hole_area, .at = 8, .vals = &.{ 0x1b, 0x1b, 0x1b } },
    // The flute's spots are in the Dark World, the third nudged off the
    // gargoyle statue, and the ninth is the castle's ledge.
    .{ .asset = .bird_screen, .at = 0, .vals = &.{ 0x43, 0x56, 0x58, 0x6c, 0x6f, 0x70, 0x7b, 0x7f, 0x1b } },
    .{ .asset = .bird_link_y, .at = 2, .vals = &.{0x07c8} },
    .{ .asset = .bird_link_x, .at = 2, .vals = &.{0x01f8} },
    .{ .asset = .bird_map16, .at = 8, .vals = &.{0x00ae} },
    .{ .asset = .bird_scroll_y, .at = 8, .vals = &.{0x0610} },
    .{ .asset = .bird_scroll_x, .at = 8, .vals = &.{0x077e} },
    .{ .asset = .bird_link_y, .at = 8, .vals = &.{0x0672} },
    .{ .asset = .bird_link_x, .at = 8, .vals = &.{0x07f8} },
    .{ .asset = .bird_camera_y, .at = 8, .vals = &.{0x067d} },
    .{ .asset = .bird_camera_x, .at = 8, .vals = &.{0x0803} },
    .{ .asset = .bird_unk1, .at = 8, .vals = &.{0x00} },
    .{ .asset = .bird_unk3, .at = 8, .vals = &.{0xf2} },
    // The castle hole's tiles.
    .{ .asset = .map16_to_map8, .at = 0xe3f * 4, .vals = &kCastleHoleTiles },
    .{ .asset = .map16_to_map8, .at = 0x493 * 4, .vals = &kCastleHoleTiles2 },
    // ...and a color to shade it with (0x1be8da).
    .{ .asset = .palette_ow_aux12, .at = 55, .vals = &.{0x39ad} },
} ++
    // The Sanctuary's start is the Dark Chapel's...
    startRow(1, 0x0112, &.{ 0x22, 0x22, 0x22, 0x23, 0x04, 0x04, 0x04, 0x05 }, 0x0400, 0x222e, 0x229a, 0x0480, 0x00a5, 0x007f, 0x14, 0x02, 0x00, 0x5a, 0x12) ++
    // ...and the mountain cave's is the end of the old man's cave.
    startRow(6, 0x00f1, &.{ 0x1f, 0x1e, 0x1f, 0x1f, 0x03, 0x02, 0x03, 0x03 }, 0x0300, 0x1f10, 0x1fc0, 0x0378, 0x0187, 0x017f, 0x06, 0x22, 0x12, 0x07, 0x12);

/// One overworld secret (what's under a bush or rock), the `nth` of area
/// `area`'s list, made a warp (0x82), or nothing where it was one. VT's
/// writes at 0x1bc428 on, by the list each lands in.
const Secret = struct { area: u8, nth: u8, pos: ?u16 = null, item: u8 };

const kSecrets = [_]Secret{
    // The Light World's warps under bushes and rocks are gone...
    .{ .area = 0x05, .nth = 0, .item = 0 },
    .{ .area = 0x10, .nth = 1, .item = 0 },
    .{ .area = 0x2f, .nth = 0, .item = 0 },
    .{ .area = 0x30, .nth = 3, .item = 0 },
    .{ .area = 0x33, .nth = 0, .item = 0 },
    .{ .area = 0x35, .nth = 2, .item = 0 },
    // ...and the Dark World has them in the same places, over a rupee, a
    // heart and a bomb that were there.
    .{ .area = 0x50, .nth = 5, .pos = 0x0b2e, .item = 0x82 },
    .{ .area = 0x70, .nth = 1, .pos = 0x1d94, .item = 0x82 },
    .{ .area = 0x45, .nth = 2, .pos = 0x1d4a, .item = 0x82 },
    .{ .area = 0x6f, .nth = 0, .pos = 0x0bb2, .item = 0x82 },
    .{ .area = 0x75, .nth = 1, .pos = 0x0f50, .item = 0x82 },
};

/// Areas that had no secrets and get some (a new list each, past the end).
const kNewSecrets = [_]struct { area: u8, list: []const u8 }{
    .{ .area = 0x73, .list = &.{ 0xa8, 0x02, 0x82, 0xff, 0xff } },
    .{ .area = 0x47, .list = &.{ 0xa4, 0x06, 0x82, 0x9e, 0x06, 0x82, 0xff, 0xff } },
};
const kNewSecretsLen = blk: {
    var n = 0;
    for (kNewSecrets) |s| n += s.list.len;
    break :blk n;
};

/// The copies swapped in, one per asset written.
const kPatched = blk: {
    @setEvalBranchQuota(100000);
    var list: []const Asset = &.{ .secrets_offs, .secrets };
    for (kWrites) |w| {
        if (std.mem.indexOfScalar(Asset, list, w.asset) == null) list = list ++ [_]Asset{w.asset};
    }
    var out: [list.len]Asset = undefined;
    @memcpy(&out, list);
    break :blk out;
};

fn bufferSize(a: Asset) usize {
    return if (a == .secrets) a.size() + kNewSecretsLen else a.size();
}

const kBufferTotal = blk: {
    var n = 0;
    for (kPatched) |a| n += bufferSize(a);
    break :blk n;
};

var g_buffer: [kBufferTotal]u8 align(4) = undefined;
var g_original: [kPatched.len]?[*]const u8 = @splat(null);
var g_swapped = false;

fn putEntry(buf: []u8, a: Asset, at: usize, v: u16) void {
    if (a.words()) {
        std.mem.writeInt(u16, buf[at * 2 ..][0..2], v, .little);
    } else {
        buf[at] = @truncate(v);
    }
}

/// Builds the copies from the game's assets in `bufs` (one per kPatched,
/// each bufferSize long), each the game's with VT's writes made. False when
/// an asset isn't the size it should be, so nothing's swapped.
fn build(src: []const []const u8, bufs: [][]u8) bool {
    for (kPatched, src, bufs) |a, s, b| {
        if (s.len != a.size()) return false;
        @memcpy(b[0..s.len], s);
    }
    for (kWrites) |w| {
        const k = std.mem.indexOfScalar(Asset, &kPatched, w.asset).?;
        for (w.vals, 0..) |v, j| putEntry(bufs[k], w.asset, w.at + j, v);
    }
    // The secrets: each list starts at its area's offset, 3 bytes a secret.
    const offs = bufs[std.mem.indexOfScalar(Asset, &kPatched, .secrets_offs).?];
    const secrets = bufs[std.mem.indexOfScalar(Asset, &kPatched, .secrets).?];
    for (kSecrets) |s| {
        const at = @as(usize, std.mem.readInt(u16, offs[@as(usize, s.area) * 2 ..][0..2], .little)) + @as(usize, s.nth) * 3;
        if (s.pos) |p| std.mem.writeInt(u16, secrets[at..][0..2], p, .little);
        secrets[at + 2] = s.item;
    }
    var end: usize = Asset.secrets.size();
    for (kNewSecrets) |n| {
        std.mem.writeInt(u16, offs[@as(usize, n.area) * 2 ..][0..2], @intCast(end), .little);
        @memcpy(secrets[end..][0..n.list.len], n.list);
        end += n.list.len;
    }
    return true;
}

/// Puts the Inverted tables in while an Inverted file is played, and the
/// game's back otherwise. Cheap when nothing changes, so it's called every
/// frame (and wherever a file's just been loaded).
pub fn sync() void {
    const want = on();
    if (want == g_swapped) return;
    if (want) {
        var src: [kPatched.len][]const u8 = undefined;
        var bufs: [kPatched.len][]u8 = undefined;
        var at: usize = 0;
        for (kPatched, 0..) |a, k| {
            const i = @backingInt(a);
            const p = g_asset_ptrs[i] orelse return;
            src[k] = p[0..g_asset_sizes[i]];
            bufs[k] = g_buffer[at..][0..bufferSize(a)];
            at += bufferSize(a);
        }
        if (!build(&src, &bufs)) return;
        for (kPatched, 0..) |a, k| {
            g_original[k] = g_asset_ptrs[@backingInt(a)];
            g_asset_ptrs[@backingInt(a)] = bufs[k].ptr;
            if (a == .secrets) g_asset_sizes[@backingInt(a)] = @intCast(bufferSize(a));
        }
    } else {
        for (kPatched, 0..) |a, k| {
            g_asset_ptrs[@backingInt(a)] = g_original[k];
            if (a == .secrets) g_asset_sizes[@backingInt(a)] = a.size();
        }
    }
    g_swapped = want;
}

// ---------------------------------------------------------------------------
// The overworld's tiles.

/// invertedmaps.asm's Overworld_LoadNewTiles: the area's tile edits, into
/// the map16 buffer the area's just been decompressed into.
pub fn loadNewTiles() void {
    if (!on()) return;
    const area = vars.overworld_screen_index.*;
    if (area >= 0x80) return;
    const writes = maps.kAreas[area];
    var i: usize = 0;
    while (i < writes.len) : (i += 1) {
        const w = writes[i];
        if (w.at == maps.kSkipUnlessHole) {
            if (vars.save_ow_event_info[0x5b] & 0x20 == 0) i += w.tile;
        } else if (w.at == maps.kPickWarp) {
            vars.dung_bg2[w.tile] = if (vars.sram_progress_indicator.* >= 3) 0x212 else 0x34;
        } else {
            vars.dung_bg2[w.at] = w.tile;
        }
    }
}

/// The castle's hole as Ganon's bat makes it (inverted.asm's
/// Overworld_CreatePyramidHoleModified): positions and US map16 tiles.
pub const kCastleHole = [_]struct { pos: u16, tile: u16 }{
    .{ .pos = 0x440, .tile = 0xe3f },
    .{ .pos = 0x4bc, .tile = 0xe40 },
    .{ .pos = 0x4be, .tile = 0xe41 },
    .{ .pos = 0x4c0, .tile = 0xe42 },
    .{ .pos = 0x4c2, .tile = 0xe43 },
    .{ .pos = 0x53c, .tile = 0xe44 },
    .{ .pos = 0x53e, .tile = 0xe45 },
    .{ .pos = 0x540, .tile = 0xe46 },
    .{ .pos = 0x542, .tile = 0xe47 },
    .{ .pos = 0x5be, .tile = 0x493 },
    .{ .pos = 0x5c0, .tile = 0x494 },
};

/// The hole VT adds to the castle beside the three moved from the pyramid
/// (z3randomizer's ExtraHole tables): the entrance at map16 offset `pos` of
/// area `area`, if it's that one.
pub fn extraHole(pos: u16, area: u16) ?u8 {
    if (!on()) return null;
    if (pos != 0x140 or area != 0x1b) return null;
    // Entrance shuffle sends it where the pyramid's hole goes (rando/er).
    return @import("er/engine.zig").extraHoleEntrance() orelse 0x7b;
}

/// Turtle Rock's tail in Inverted (inverted.asm's
/// Inverted_TR_TileAttributes): the map8 tiles' behaviors for area 0x47.
pub fn tileAttributes() ?[*]const u8 {
    if (!on() or vars.overworld_screen_index.* != 0x47) return null;
    return &kTurtleRockTileAttributes;
}

const kTurtleRockTileAttributes = [512]u8{
    0x27, 0x27, 0x27, 0x27, 0x27, 0x27, 0x02, 0x02, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x27, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x27, 0x27, 0x27, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x27, 0x01, 0x01, 0x01, 0x20, 0x01, 0x02, 0x02, 0x27, 0x27, 0x27, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x27, 0x01, 0x01, 0x01, 0x01, 0x20, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x01, 0x1A, 0x01, 0x12, 0x01, 0x01, 0x02, 0x01, 0x01, 0x28, 0x2E, 0x2A, 0x2B,
    0x01, 0x01, 0x18, 0x18, 0x1A, 0x01, 0x12, 0x01, 0x01, 0x2C, 0x02, 0x2D, 0x29, 0x2F, 0x02, 0x02,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x01, 0x02, 0x2E, 0x00, 0x00, 0x2C, 0x00, 0x4E, 0x4F,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x01, 0x02, 0x00, 0x2E, 0x00, 0x00, 0x00, 0x02, 0x22,
    0x01, 0x01, 0x02, 0x00, 0x00, 0x00, 0x18, 0x12, 0x02, 0x02, 0x00, 0x48, 0x00, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x02, 0x00, 0x01, 0x01, 0x10, 0x1A, 0x02, 0x00, 0x00, 0x48, 0x00, 0x00, 0x00, 0x00,
    0x10, 0x10, 0x02, 0x00, 0x01, 0x01, 0x01, 0x01, 0x00, 0x00, 0x48, 0x00, 0x00, 0x09, 0x00, 0x00,
    0x02, 0x02, 0x02, 0x00, 0x01, 0x01, 0x2B, 0x00, 0x00, 0x09, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x46, 0x01, 0x01, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00,
    0x02, 0x02, 0x42, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x29, 0x22, 0x00, 0x00, 0x00, 0x00,
    0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x29, 0x22, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x02, 0x02, 0x02, 0x00, 0x00, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x02, 0x02, 0x02, 0x02, 0x29, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x02, 0x44,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x02, 0x44,
    0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x01, 0x01, 0x43, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x50, 0x02, 0x54, 0x51, 0x57, 0x57, 0x56, 0x56, 0x27, 0x27, 0x27, 0x00, 0x40, 0x40, 0x48, 0x48,
    0x50, 0x02, 0x54, 0x51, 0x57, 0x2A, 0x56, 0x56, 0x27, 0x27, 0x27, 0x00, 0x40, 0x40, 0x57, 0x48,
    0x27, 0x02, 0x52, 0x53, 0x02, 0x01, 0x12, 0x18, 0x55, 0x55, 0x00, 0x00, 0x48, 0x02, 0x02, 0x00,
    0x27, 0x02, 0x52, 0x53, 0x09, 0x01, 0x1A, 0x10, 0x55, 0x55, 0x00, 0x00, 0x48, 0x02, 0x02, 0x00,
    0x02, 0x02, 0x18, 0x08, 0x08, 0x08, 0x09, 0x09, 0x08, 0x08, 0x29, 0x02, 0x02, 0x02, 0x1A, 0x02,
    0x08, 0x08, 0x10, 0x08, 0x12, 0x00, 0x09, 0x09, 0x09, 0x09, 0x09, 0x48, 0x09, 0x29, 0x00, 0x4B,
    0x02, 0x02, 0x02, 0x00, 0x08, 0x02, 0x02, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x20, 0x00,
    0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x02, 0x00, 0x00, 0x01, 0x01, 0x01, 0x02, 0x00, 0x08, 0x00,
};

// ---------------------------------------------------------------------------
// Which world Link's put in.

/// darkworldspawn.asm's DoWorldFix_Inverted: back home in the Dark World
/// before Agahnim's beaten, or with the old man in tow, or without the
/// mirror to get back. True when it put Link there.
fn worldFix(check_mirror: bool) bool {
    const old_man = vars.follower_indicator.* == 4;
    const no_mirror = vars.link_item_mirror.* == 0;
    // Bugfix_MirrorlessSQToLW, which every randomized file has on
    // (rando/bugfixes.zig).
    const mirrorless = switches().mirrorless_sq_to_lw;
    if (!(check_mirror and mirrorless and (old_man or no_mirror)) and vars.sram_progress_indicator.* >= 3) return false;
    vars.savegame_is_darkworld.* = 0x40;
    // The frog and the smith don't come along to the Dark World.
    if (vars.follower_indicator.* == 7 or vars.follower_indicator.* == 8) vars.follower_indicator.* = 0;
    return true;
}

/// z3randomizer's switches for the file being played (rando/bugfixes.zig);
/// a save version 1 file keeps them all on, as it always had them.
fn switches() @import("bugfixes.zig").Switches {
    return @import("bugfixes.zig").current() orelse .{};
}

/// A file's just been loaded (events.asm's OnFileLoad): its world, unless
/// it's a continue after dying or a save made mid-mirror.
pub fn onFileLoad() void {
    sync();
    if (!on()) return;
    if (vars.death_var5.* != 0 or vars.mosaic_level.* != 0) return;
    _ = worldFix(true);
}

/// Link's died (SetDeathWorldChecked_Inverted), in place of the game's
/// "back to the Light World before Agahnim". True when he's been put back
/// in the Dark World, where he's no bunny.
pub fn setWorldAfterDeath() bool {
    if (vars.player_is_indoors.* != 0) {
        if (@as(u8, @truncate(vars.cur_palace_index_x2.*)) != 0xff) {
            // In a dungeon: as he was (Bugfix_PreAgaDWDungeonDeathToFakeDW,
            // off for the glitched logics), unless it was mid-mirror.
            if (vars.mosaic_level.* == 0 and switches().pre_aga_dw_dungeon_death) return false;
            return worldFix(false);
        }
        if (vars.dungeon_room_index.* == 0 and @import("er/engine.zig").ganonPyramidRespawn()) {
            // Ganon's room: back on the castle's ledge, while the pyramid's
            // hole still leads to him (GanonPyramidRespawn, which entrance
            // shuffle turns off when it doesn't).
            vars.savegame_is_darkworld.* = 0;
            if (vars.follower_indicator.* == 7) vars.follower_indicator.* = 8;
            return false;
        }
    }
    return worldFix(true);
}

/// Whether a file saved outdoors in the world `dark` starts again where
/// Agahnim's Tower's top comes out (the pyramid in the game, the castle's
/// ledge in Inverted) instead of at the menu of places to start.
pub fn startsOnLedge(dark: bool) bool {
    return !homeWorld(dark);
}

/// Back on the overworld from inside (inventory.asm's ClearOWKeys hook):
/// the world is the one the area's in (FixFakeWorld), the bunny goes where
/// he isn't one (FixBunnyOnExitToLightWorld), and Turtle Rock's door stays
/// open behind him (TurtleRockEntranceFix).
pub fn onOverworldFromInside() void {
    if (!on()) return;
    const area: u8 = @truncate(vars.overworld_screen_index.*);
    if (area == 0x47) vars.save_ow_event_info[0x47] |= 0x20;
    vars.savegame_is_darkworld.* = area & 0x40;
    if (vars.link_is_bunny_mirror.* != 0 and (vars.link_item_moon_pearl.* != 0 or homeWorld(area & 0x40 != 0))) {
        vars.link_player_handler_state.* = 0;
        vars.link_is_bunny_mirror.* = 0;
        vars.link_is_bunny.* = 0;
    }
}

/// The Dark Chapel's exit (z3randomizer's StartingAreaExitTable row, as VT
/// writes it): where it comes out, for a start there.
pub fn cacheStartingCaveExit(starting_point: u8) void {
    if (!on() or starting_point != 1) return;
    // Entrance shuffle: wherever the Dark Sanctuary's door is now.
    if (@import("er/engine.zig").darkSanctuaryDoor()) |d| return cacheExit(d.exit);
    vars.overworld_area_index_exit.* = 0x53;
    vars.overworld_screen_index_exit.* = 0x53;
    vars.TM_copy_exit.* = 0x16;
    vars.BG2VOFS_copy2_exit.* = 0x0400;
    vars.BG2HOFS_copy2_exit.* = 0x06e2;
    vars.link_y_coord_exit.* = 0x0446 + 0x10;
    vars.link_x_coord_exit.* = 0x0758;
    vars.camera_y_coord_scroll_low_exit.* = 0x046d;
    vars.camera_x_coord_scroll_low_exit.* = 0x075f;
    vars.map16_load_src_off_exit.* = 0x001e;
    vars.overworld_unk1_exit.* = 0;
    vars.overworld_unk3_exit.* = 0;
    vars.overworld_unk1_neg_exit.* = 0;
    vars.overworld_unk3_neg_exit.* = 0;
    vars.big_rock_starting_address.* = 0;
}

/// AllowStartFromSingleEntranceCave with a StartingAreaExitTable row that's
/// a door's exit data (Rom.py's patch_shuffled_dark_sanc writes the door the
/// shuffle put the Dark Sanctuary behind).
fn cacheExit(e: @import("er/data.zig").ExitData) void {
    vars.overworld_area_index_exit.* = e.area;
    vars.overworld_screen_index_exit.* = e.area;
    vars.TM_copy_exit.* = 0x16;
    vars.BG2VOFS_copy2_exit.* = e.scroll_y;
    vars.BG2HOFS_copy2_exit.* = e.scroll_x;
    vars.link_y_coord_exit.* = e.link_y + 0x10;
    vars.link_x_coord_exit.* = e.link_x;
    vars.camera_y_coord_scroll_low_exit.* = e.camera_y;
    vars.camera_x_coord_scroll_low_exit.* = e.camera_x;
    vars.map16_load_src_off_exit.* = e.vram;
    const unk1: u16 = @bitCast(@as(i16, @as(i8, @bitCast(e.unk1))));
    const unk3: u16 = @bitCast(@as(i16, @as(i8, @bitCast(e.unk2))));
    vars.overworld_unk1_exit.* = unk1;
    vars.overworld_unk3_exit.* = unk3;
    vars.overworld_unk1_neg_exit.* = 0 -% unk1;
    vars.overworld_unk3_neg_exit.* = 0 -% unk3;
    vars.big_rock_starting_address.* = 0;
}

/// The start menu's third place, Dark Death Mountain, starts outside: the
/// overworld where the end of the old man's cave comes out (VT's
/// ShouldStartatExit). The room whose exit that is, for `choice` on the
/// menu, or null to start as the game does.
pub fn startOutside(choice: u8) ?u16 {
    if (!on() or choice != 2) return null;
    // Entrance shuffle keeps the game's start in the old man's house
    // (rando/er/engine.zig).
    if (@import("er/engine.zig").oldManHouseStart()) return null;
    return 0x00f1;
}

// ---------------------------------------------------------------------------
// Getting about.

/// flute.asm's FreeDuckCheck: the flute's played before it's been woken.
/// The weathervane's in the Light World village, where the flute's no use in
/// Inverted, so it's checked first. True when it's to blow up.
pub fn weathervane() bool {
    if (!on() or vars.link_item_flute.* == 3) return false;
    if (vars.overworld_screen_index.* != 0x18) return false;
    const y = vars.link_y_coord.*;
    const x = vars.link_x_coord.*;
    return y >= 0x760 and y < 0x7e0 and x >= 0x1cf and x < 0x230;
}

/// Places in the Dark World the mirror would leave Link stuck in, which
/// bounce him back (inverted.asm's MirrorBonk): x1, x2, y1, y2.
const kMirrorBonks = [_][4]u16{
    .{ 0x0290, 0x02C8, 0x0CA8, 0x0CF8 }, // Desert's checkerboard cave
    .{ 0x05F8, 0x0A00, 0x0600, 0x0660 }, // the castle's top
    .{ 0x05B0, 0x06A0, 0x0660, 0x0830 },
    .{ 0x06A0, 0x0770, 0x0660, 0x0680 },
    .{ 0x0880, 0x0950, 0x0660, 0x0688 },
    .{ 0x0950, 0x0A00, 0x0660, 0x0830 },
    .{ 0x07B8, 0x0848, 0x08E0, 0x0970 }, // the castle's bridge
    .{ 0x02EF, 0x0321, 0x0C16, 0x0CA2 }, // Desert's maze block cave
    .{ 0x0048, 0x008F, 0x0B10, 0x0B48 },
    .{ 0x0358, 0x0440, 0x0E08, 0x0ED0 },
    .{ 0x03B8, 0x0420, 0x0ED0, 0x0FE8 },
    .{ 0x0360, 0x03C8, 0x0EC0, 0x0F20 },
    .{ 0x0C68, 0x0D00, 0x0D78, 0x0DC8 },
    .{ 0x0F40, 0x0F70, 0x0618, 0x0640 }, // Palace of Darkness's / Eastern's entrance
    .{ 0x0E28, 0x0E78, 0x0298, 0x02E8 },
    .{ 0x0F10, 0x0F80, 0x01F8, 0x0238 },
    .{ 0x0AA8, 0x0B90, 0x02C8, 0x0320 },
    .{ 0x0D18, 0x0D80, 0x0040, 0x0070 },
    .{ 0x0EF0, 0x0F30, 0x0120, 0x0160 },
    .{ 0x0AD0, 0x0B00, 0x0B50, 0x0B70 }, // the bridge, left
    .{ 0x0B30, 0x0B60, 0x0B50, 0x0B70 }, // the bridge, right
    .{ 0x0678, 0x06F0, 0x0010, 0x0040 }, // Ether's island
    .{ 0x02A8, 0x02E8, 0x0C90, 0x0CC0 }, // Desert's checkerboard cave
};

/// Whether Link's just been mirrored into one of kMirrorBonks.
pub fn forceMirrorBonk() bool {
    if (!on() or vars.overworld_screen_index.* & 0x40 == 0) return false;
    const x = vars.link_x_coord.*;
    const y = vars.link_y_coord.*;
    for (kMirrorBonks) |r| {
        if (x > r[0] and x < r[1] and y > r[2] and y < r[3]) return true;
    }
    return false;
}

/// entrances.asm's PreventEnterOnBonk: mid-mirror and bouncing back, no door
/// is gone into.
pub fn blockEntrance() bool {
    if (!on() or vars.link_player_handler_state.* != 20) return false;
    return @as(u8, @truncate(vars.overworld_screen_index.*)) & 0x40 != vars.last_light_vs_dark_world.*;
}

/// What the castle's tower door does when Link walks into it (entrances.asm's
/// LockAgahnimDoors with VT's style 2): it's Ganon's Tower's door, which
/// opens once its seal's broken, and the seal breaks when Link comes to it
/// with the crystals the tower wants.
pub const CastleDoor = enum { open, locked, break_seal };

pub fn castleDoor() ?CastleDoor {
    if (!on()) return null;
    const x = vars.link_x_coord.*;
    const y = vars.link_y_coord.*;
    // Another door of the kind (there are none in Inverted): it opens.
    if (!(x >= 1992 and x < 2088 and y < 1720)) return .open;
    if (!towerOpen()) return .locked;
    if (vars.save_ow_event_info[0x43] & 0x20 != 0) return .open;
    // Not while holding something up.
    if (vars.link_state_bits.* & 0x80 != 0) return .locked;
    return .break_seal;
}

/// Whether Link has the crystals Ganon's Tower wants (goals.zig).
fn towerOpen() bool {
    return @import("goals.zig").towerOpens();
}

/// The seal's broken (FlagAgahnimDoor): the castle's door is open from now
/// on.
pub fn sealBroken() void {
    if (on()) vars.save_ow_event_info[0x43] |= 0x20;
}

const testing = std.testing;

test "JP map16 tiles move to the US numbering" {
    try testing.expectEqual(@as(u16, 0x20f), usTile(0x20f));
    try testing.expectEqual(@as(u16, 0x240), usTile(0x23f));
    try testing.expectEqual(@as(u16, 0x399), usTile(0x396));
    try testing.expectEqual(@as(u16, 0xe3f), usTile(0xe39));
    try testing.expectEqual(@as(u16, 0x493), usTile(0x490));
}

test "the tables build from the game's, with VT's rows changed" {
    var src_bufs: [kPatched.len][]u8 = undefined;
    var src: [kPatched.len][]const u8 = undefined;
    var bufs: [kPatched.len][]u8 = undefined;
    var store: [kBufferTotal * 2]u8 = @splat(0);
    var at: usize = 0;
    for (kPatched, 0..) |a, k| {
        src_bufs[k] = store[at..][0..a.size()];
        at += a.size();
        src[k] = src_bufs[k];
    }
    for (kPatched, 0..) |a, k| {
        bufs[k] = store[at..][0..bufferSize(a)];
        at += bufferSize(a);
    }
    // Every area's secrets list at 0, as if empty, for the build to land in.
    try testing.expect(build(&src, &bufs));
    const ids = bufs[std.mem.indexOfScalar(Asset, &kPatched, .entrance_id).?];
    try testing.expectEqual(@as(u8, 0x53), ids[0]);
    try testing.expectEqual(@as(u8, 0x01), ids[0x52]);
    const rooms = bufs[std.mem.indexOfScalar(Asset, &kPatched, .exit_room).?];
    try testing.expectEqual(@as(u16, 0x00f1), std.mem.readInt(u16, rooms[0x18 * 2 ..][0..2], .little));
    const sp = bufs[std.mem.indexOfScalar(Asset, &kPatched, .sp_rooms).?];
    try testing.expectEqual(@as(u16, 0x0112), std.mem.readInt(u16, sp[2..4], .little));
    const offs = bufs[std.mem.indexOfScalar(Asset, &kPatched, .secrets_offs).?];
    try testing.expectEqual(@as(u16, 1187), std.mem.readInt(u16, offs[0x73 * 2 ..][0..2], .little));
    // A wrong-sized asset swaps nothing.
    src[0] = src[0][0 .. src[0].len - 1];
    try testing.expect(!build(&src, &bufs));
}

test "the map edits are inside the map16 buffer" {
    for (maps.kAreas) |writes| {
        var i: usize = 0;
        while (i < writes.len) : (i += 1) {
            const w = writes[i];
            if (w.at == maps.kSkipUnlessHole) {
                try testing.expect(i + w.tile < writes.len);
            } else {
                try testing.expect(w.at < 0x1000 and w.tile < 0x1000 or w.at == maps.kPickWarp);
            }
        }
    }
}

test "a new Inverted file starts in the Dark World with Open mode's world" {
    var block: [0x500]u8 = @splat(0);
    applyNewFile(&block);
    try testing.expectEqual(@as(u8, 0x40), block[kWorldAt]);
    try testing.expectEqual(@as(u8, 0x02), block[open_mode.kProgressIndicator]);
}

// ---------------------------------------------------------------------------
// What's said: VT's setInvertedMode strings (the signs by the two houses, the
// way to Death Mountain, the Dark World's healers, Kiki, the menu of places
// to start and the title's story) are script.zig's, from vt_text.zig.

/// After Agahnim's second fall the bird drops Link where flute spot nine
/// is: the castle's ledge in Inverted, in the Light World, where he's a
/// bunny without the Moon Pearl (bugfixes.asm's FixAga2Bunny). The music
/// to play, or null for the game's.
pub fn afterAgahnim2() ?u8 {
    if (!on()) return null;
    vars.savegame_is_darkworld.* = 0;
    if (vars.link_item_moon_pearl.* != 0) return 9;
    vars.link_player_handler_state.* = 23;
    vars.link_is_bunny_mirror.* = 1;
    vars.link_is_bunny.* = 1;
    return 4;
}

/// The bat's crash into the castle (VT's writes at 0x1af696 on): where it
/// comes down, how long it falls, and the OAM that hides the hole until
/// it's made (four bytes a sprite: x, y, tile, flags).
pub const kBatCrashX: u8 = 0xf0;
pub const kBatCrashFall: u8 = 0x33;
pub const kBatCrashMask = [32]u8{
    0x6A, 0x9E, 0x0C, 0x00, 0x7A, 0x9E, 0x0C, 0x00, 0x8A, 0x9E, 0x0C, 0x00, 0x6A, 0xAE, 0x0C, 0x00,
    0x7A, 0xAE, 0x0C, 0x00, 0x8A, 0xAE, 0x0C, 0x00, 0x67, 0x97, 0x0C, 0x00, 0x8D, 0x97, 0x0C, 0x00,
};

/// Turtle Rock's two bombable walls that the Light World side's ways in
/// come through are open already (VT's writes at 0xfed31 and 0xfee41: the
/// first door of rooms 0x23 and 0xd5 made 0x0e). `doors` is the room's
/// door list as the game has it; the list to use instead, or null.
pub fn roomDoors(room: u16, doors: [*]const u8) ?[*]const u8 {
    if (!on()) return null;
    const buf = switch (room) {
        0x23 => &g_doors[0],
        0xd5 => &g_doors[1],
        else => return null,
    };
    // A door is two bytes, and 0xffff ends the list.
    var n: usize = 0;
    while (n + 2 <= buf.len) : (n += 2) {
        buf[n] = doors[n];
        buf[n + 1] = doors[n + 1];
        if (doors[n] == 0xff and doors[n + 1] == 0xff) break;
    }
    if (buf[1] == 0x2a) buf[1] = 0x0e;
    return buf;
}

var g_doors: [2][64]u8 = undefined;

/// Background graphics sheet 73 with the castle hole's tiles in it
/// (z3randomizer's data/sheet73.gfx, compressed as the game's sheets are),
/// which VT points the sheet at. Null for the game's own.
pub fn bgSheet(sheet: c_int) ?[*]const u8 {
    if (sheet != 73 or !on()) return null;
    return kSheet73;
}

const kSheet73 = @embedFile("inverted_sheet73.gfx");
