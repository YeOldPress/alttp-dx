//! Entrance shuffle in the running game: the doors and exits the Entrance
//! Randomizer writes into the ROM, as this game's tables.
//!
//! ER's Rom.py (github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d,
//! MIT) writes, for every entrance the shuffle connected:
//!
//!   - an overworld door's entrance number into the door table at 0xDBB73
//!     (kOverworld_Entrance_Id here), so the door leads where it's
//!     connected;
//!   - a drop's entrance number into the hole table at 0xDB84C
//!     (kFallHole_Entrances);
//!   - an exit's row of the exit table (0x15B8C on: kExitData_*, all but
//!     the room each row's looked up by), from the door it comes out of,
//!     so leaving a cave or dungeon by that exit puts Link outside that
//!     door. A few dungeon doors have Link's spot moved down off their
//!     ledges (fix_skullwoods_exit and the rest).
//!
//! Single-entrance caves and houses (rooms 0x100 to 0x17f) already go back
//! out the door they were come in by, from where the game saved it on the
//! way in, so they need nothing more.
//!
//! Here those tables are copies of the game's with ER's rows written,
//! swapped in while a file made with entrance shuffle is played, the way
//! rando/inverted.zig swaps its own (syncTables, which does both, in that
//! order: ER's on top of Inverted's, as Rom.py writes the shuffle's rows
//! before its inverted ones aren't hers).
//!
//! The rest is z3randomizer's (MIT) code that ER turns on:
//!
//!   - FixFakeWorld (0x180174): back outdoors, the world is the area's, so a
//!     cave that crosses from one world to the other leaves Link in the
//!     right one, and as a bunny or not by it (FixBunnyOnExitToLightWorld).
//!   - TurtleRockAutoOpenFix (0x180089): coming out at Turtle Rock's door,
//!     it stays open.
//!   - SmithTravelsFreely (0x18004C, for restricted and up): the frog and
//!     the smith may follow Link into a cave with more than one way out.
//!   - FixFrogSmith: the frog turns into the smith in the Light World and
//!     back in the Dark, wherever a cave lets them out.
//!   - The GanonPyramidRespawn flag (0x180171), which sends Link back to
//!     the pyramid after dying to Ganon only while the pyramid's hole still
//!     leads to him (rando/bugfixes.zig and rando/inverted.zig ask it).
const std = @import("std");
const data = @import("data.zig");
const logic = @import("logic.zig");
const er = @import("er.zig");
const game = @import("../game.zig");
const world_mod = @import("../world.zig");

extern var g_asset_ptrs: [165]?[*]const u8;
extern var g_asset_sizes: [165]u32;

const Ent = data.Ent;
const Links = logic.Links;
const none = logic.none;

/// The game's tables ER writes, by asset number (as rando/inverted.zig has
/// them).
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
    entrance_id = 126,
    hole_entrance = 129,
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

    fn size(a: Asset) u32 {
        return switch (a) {
            .sp_rooms, .sp_scroll_x, .sp_scroll_y, .sp_player_x, .sp_player_y, .sp_camera_x, .sp_camera_y, .sp_door_settings => 14,
            .sp_relative_coords => 56,
            .sp_blockset, .sp_floor, .sp_palace, .sp_starting_bg, .sp_quadrant1, .sp_quadrant2, .sp_entrance, .sp_music => 7,
            .entrance_id => 129,
            .hole_entrance => 19,
            .exit_screen, .exit_unk1, .exit_unk3 => 79,
            else => 158,
        };
    }

    fn words(a: Asset) bool {
        return switch (a) {
            .sp_relative_coords, .sp_blockset, .sp_floor, .sp_palace, .sp_starting_bg, .sp_quadrant1, .sp_quadrant2, .sp_entrance, .sp_music => false,
            .entrance_id, .hole_entrance, .exit_screen, .exit_unk1, .exit_unk3 => false,
            else => true,
        };
    }

    fn isExitRow(a: Asset) bool {
        return @intFromEnum(a) >= 130 and @intFromEnum(a) <= 142;
    }

    fn isStartRow(a: Asset) bool {
        return @intFromEnum(a) <= 45;
    }
};

const kAssets = std.enums.values(Asset);
const kHoleTable: u32 = 0xDB84C;

/// The tables as ER leaves them: `tables[i]` is kAssets[i]'s, the game's
/// (or Inverted's) to start with.
pub const Tables = struct {
    bytes: [kAssets.len][158]u8 = undefined,

    fn put(t: *Tables, a: Asset, at: usize, v: u16) void {
        const i = std.mem.indexOfScalar(Asset, kAssets, a).?;
        if (a.words()) {
            std.mem.writeInt(u16, t.bytes[i][at * 2 ..][0..2], v, .little);
        } else {
            t.bytes[i][at] = @truncate(v);
        }
    }

    pub fn get(t: *const Tables, a: Asset, at: usize) u16 {
        const i = std.mem.indexOfScalar(Asset, kAssets, a).?;
        if (a.words()) return std.mem.readInt(u16, t.bytes[i][at * 2 ..][0..2], .little);
        return t.bytes[i][at];
    }
};

/// The exits whose Link spot is never moved off a ledge, because nothing
/// else can come out there (Rom.py's list, outside insanity).
const kNoFixExits = [_]Ent{ .@"Eastern Palace Exit", .@"Tower of Hera Exit", .@"Thieves Town Exit", .@"Skull Woods Final Section Exit", .@"Ice Palace Exit", .@"Misery Mire Exit", .@"Palace of Darkness Exit", .@"Swamp Palace Exit", .@"Ganons Tower Exit", .@"Desert Palace Exit (North)", .@"Agahnims Tower Exit", .@"Spiral Cave Exit (Top)", .@"Superbunny Cave Exit (Bottom)", .@"Turtle Rock Ledge Exit (East)" };

/// Rom.py's patch_rom entrance loop: `t` starts as the game's tables and
/// gets every connected entrance's row.
pub fn write(t: *Tables, links: *const Links, cfg: world_mod.Config) void {
    const shuffle = cfg.entrance_shuffle;
    const insanity = shuffle == .insanity;
    // BaseClasses.py: the dungeon ledge fixes outside vanilla, simple and
    // restricted; Ganon's Tower's with shuffle_ganon, which VT leaves on.
    const fix_ledges = shuffle != .simple and shuffle != .restricted;
    for (0..logic.kEnts) |ei| {
        const target = links.target[ei];
        if (target == 0xff) continue;
        const e: Ent = @enumFromInt(ei);
        if (data.kExitIdEnt[ei] != null and links.via[ei] != none and isExit(e, cfg)) {
            // An exit: its row, from the door it comes out of.
            const door: Ent = @enumFromInt(links.via[ei]);
            const ed = switch (data.kDoorAddr[@intFromEnum(door)]) {
                .door => |d| d.exit,
                else => continue,
            };
            const row = target;
            t.put(.exit_screen, row, ed.area);
            t.put(.exit_map16, row, ed.vram);
            t.put(.exit_scroll_y, row, ed.scroll_y);
            t.put(.exit_scroll_x, row, ed.scroll_x);
            var y = ed.link_y;
            if (!insanity and std.mem.indexOfScalar(Ent, &kNoFixExits, e) != null) {
                y = ed.link_y;
            } else if (ed.room == 0x59 and fix_ledges) {
                y = 0x00f8;
            } else if (ed.room == 0x4a and fix_ledges) {
                y = 0x0640;
            } else if (ed.room == 0xd6 and fix_ledges) {
                y = 0x0134;
            } else if (ed.room == 0x0c) {
                y = 0x00a4;
            }
            t.put(.exit_y, row, y);
            t.put(.exit_x, row, ed.link_x);
            t.put(.exit_camera_y, row, ed.camera_y);
            t.put(.exit_camera_x, row, ed.camera_x);
            t.put(.exit_unk1, row, ed.unk1);
            t.put(.exit_unk3, row, ed.unk2);
            t.put(.exit_normal_door, row, ed.door1);
            t.put(.exit_fancy_door, row, ed.door2);
            continue;
        }
        switch (data.kDoorAddr[ei]) {
            .door => |d| t.put(.entrance_id, d.index, target),
            .hole => |addrs| for (addrs) |a| {
                if (a >= kHoleTable and a < kHoleTable + Asset.hole_entrance.size()) t.put(.hole_entrance, a - kHoleTable, target);
            },
            .none => {},
        }
    }
}

/// Whether `e` is one of the world's exits (a cave's or dungeon's way
/// out), rather than a door into one.
fn isExit(e: Ent, cfg: world_mod.Config) bool {
    const defs = if (cfg.inverted()) &data.kInvertedRegions else &data.kOpenRegions;
    for (defs) |maybe| {
        const def = maybe orelse continue;
        if (def.kind != .cave and def.kind != .dungeon) continue;
        if (std.mem.indexOfScalar(Ent, def.exits, e) != null) return true;
    }
    return false;
}

// ------------------------------------------------------------ swapping in

var g_tables: Tables = .{};
var g_original: [kAssets.len]?[*]const u8 = @splat(null);
/// The game's own tables, from before anything's swapped in.
var g_game: [kAssets.len]?[*]const u8 = @splat(null);
var g_game_seen = false;
/// The connections swapped in (their key), or 0.
var g_key: u64 = 0;

fn active() ?*const world_mod.World {
    if (!game.active()) return null;
    const w = game.world();
    if (!er.on(w.cfg)) return null;
    return w;
}

/// Puts the shuffled tables in while a file made with entrance shuffle is
/// played (over Inverted's, rando/inverted.zig, which this syncs first), and
/// the game's back otherwise. Cheap when nothing's changed, so it's called
/// every frame, where inverted.sync was.
pub fn syncTables() void {
    if (!g_game_seen) {
        for (kAssets, 0..) |a, i| g_game[i] = g_asset_ptrs[@intFromEnum(a)];
        g_game_seen = true;
    }
    const w = active();
    const want: u64 = if (w) |x| x.er.key else 0;
    if (g_key != 0 and g_key != want) restore();
    @import("../inverted.zig").sync();
    if (want != 0 and g_key != want) apply(w.?);
}

fn restore() void {
    for (kAssets, 0..) |a, i| {
        const at = @intFromEnum(a);
        // Only where the copy's still ours.
        if (g_asset_ptrs[at] == @as(?[*]const u8, &g_tables.bytes[i])) g_asset_ptrs[at] = g_original[i];
    }
    g_key = 0;
}

fn apply(w: *const world_mod.World) void {
    for (kAssets, 0..) |a, i| {
        const at = @intFromEnum(a);
        const p = g_asset_ptrs[at] orelse return;
        if (g_asset_sizes[at] != a.size()) return;
        @memcpy(g_tables.bytes[i][0..a.size()], p[0..a.size()]);
    }
    if (w.cfg.inverted()) {
        var game_tables: Tables = .{};
        for (kAssets, 0..) |a, i| {
            const p = g_game[i] orelse return;
            @memcpy(game_tables.bytes[i][0..a.size()], p[0..a.size()]);
        }
        invertedUnderShuffle(&g_tables, &game_tables, &w.er, w.cfg);
    } else {
        write(&g_tables, &w.er, w.cfg);
    }
    for (kAssets, 0..) |a, i| {
        const at = @intFromEnum(a);
        g_original[i] = g_asset_ptrs[at];
        g_asset_ptrs[at] = &g_tables.bytes[i];
    }
    g_key = w.er.key;
}

/// Inverted's tables (`t`, as rando/inverted.zig makes them) with the
/// shuffle's rows, as ER's set_inverted_mode leaves them: the rows it writes
/// only without entrance shuffle are the game's own (`game`) again (the
/// Agahnim's and Ganon's Towers swap's, the bomb shop's and the old man's
/// rooms, the pyramid's exit by the castle, the start at the end of the old
/// man's cave), then the shuffle's are written, then the rows it writes
/// after them whatever the shuffle (Chris Houlihan's room and the pyramid's
/// top, 0x3D, and the castle's ledge after Agahnim, 0x06).
pub fn invertedUnderShuffle(t: *Tables, game_t: *const Tables, links: *const Links, cfg: world_mod.Config) void {
    for ([_]u8{ 0x38, 0x25, 0x17, 0x07, 0x2f, 0x08, 0x18, 0x37 }) |row| t.put(.exit_room, row, game_t.get(.exit_room, row));
    for (kAssets) |a| {
        if (!a.isStartRow()) continue;
        const n: usize = if (a == .sp_relative_coords) 8 else 1;
        for (0..n) |k| t.put(a, 6 * n + k, game_t.get(a, 6 * n + k));
    }
    var kept: [2]Tables = undefined;
    kept[0] = t.*;
    write(t, links, cfg);
    for ([_]u8{ 0x3d, 0x06 }) |row| {
        for (kAssets) |a| {
            if (!a.isExitRow()) continue;
            t.put(a, row, kept[0].get(a, row));
        }
    }
}

/// Inverted's extra hole into the castle (z3randomizer's ExtraHole table,
/// 0x180340), where the shuffle sends the pyramid's hole: the entrance it
/// leads to, or null when entrance shuffle's off.
pub fn extraHoleEntrance() ?u8 {
    const w = active() orelse return null;
    const t = w.er.target[@intFromEnum(Ent.@"Inverted Pyramid Hole")];
    return if (t == 0xff) null else t;
}

/// The door the Dark Sanctuary is behind, for the start there (Rom.py's
/// patch_shuffled_dark_sanc): its index and the exit data that comes out at
/// it. Null when entrance shuffle's off.
pub fn darkSanctuaryDoor() ?struct { index: u8, exit: data.ExitData } {
    const w = active() orelse return null;
    if (!w.cfg.inverted()) return null;
    const plan = logic.planFor(w);
    const e = plan.entranceInto(.@"Inverted Dark Sanctuary") orelse return null;
    return switch (data.kDoorAddr[@intFromEnum(e)]) {
        .door => |d| .{ .index = d.index, .exit = d.exit },
        else => null,
    };
}

/// Whether the start menu's third place is the old man's house, as the
/// game has it, rather than outside the old man's cave: with entrance
/// shuffle ER leaves it where the game does.
pub fn oldManHouseStart() bool {
    return active() != null;
}

// ------------------------------------------------------------- z3r's code

const vars = @import("../../variables.zig");

/// Back on the overworld from inside (inventory.asm's ClearOWKeys hook, the
/// open world's half: rando/inverted.zig does Inverted's): the world is the
/// area's (FakeWorldFix), the bunny's gone where Link isn't one
/// (FixBunnyOnExitToLightWorld), and Turtle Rock's door stays open behind
/// him (TurtleRockEntranceFix).
pub fn onOverworldFromInside() void {
    const w = active() orelse return;
    if (w.cfg.inverted()) return;
    const area: u8 = @truncate(vars.overworld_screen_index.*);
    if (area == 0x47) vars.save_ow_event_info[0x47] |= 0x20;
    vars.savegame_is_darkworld.* = area & 0x40;
    if (vars.link_is_bunny_mirror.* != 0 and (vars.link_item_moon_pearl.* != 0 or area & 0x40 == 0)) {
        vars.link_player_handler_state.* = 0;
        vars.link_is_bunny_mirror.* = 0;
        vars.link_is_bunny.* = 0;
    }
}

/// Whether dying to Ganon puts Link back at the pyramid (the castle's ledge
/// in Inverted): Rom.py's GanonPyramidRespawn (0x180171), on only while the
/// pyramid's hole still drops into Ganon's room (EntranceShuffle.py's
/// ganon_at_pyramid). True when entrance shuffle's off, as z3randomizer's
/// default has it.
pub fn ganonPyramidRespawn() bool {
    const w = active() orelse return true;
    return w.er.ganon_at_pyramid;
}

/// SmithDoorCheck: with SmithTravelsFreely (restricted, full, crossed and
/// insanity, and simple in Inverted), the frog and the smith may follow Link
/// through any door; null to leave it to the game.
pub fn smithTravelsFreely() bool {
    const w = active() orelse return false;
    return switch (w.cfg.entrance_shuffle) {
        .none => false,
        .simple => w.cfg.inverted(),
        else => true,
    };
}

/// FixFrogSmith: the frog is the smith in the Light World and the smith the
/// frog in the Dark, whichever a cave lets them out into. True when it
/// changed, for the follower's graphics to be loaded again.
pub fn fixFrogSmith() bool {
    _ = active() orelse return false;
    const f = vars.follower_indicator;
    if (vars.savegame_is_darkworld.* == 0) {
        if (f.* != 7) return false;
        f.* = 8;
    } else {
        if (f.* != 8) return false;
        f.* = 7;
    }
    return true;
}

/// Rom.py's powder patch (0x02F539 NOPed when the potion shop's door has
/// moved): the witch's assistant puts the powder out without Link having
/// left the area first, which a potion shop behind the race game's door
/// (whose man clears that flag) would never see.
pub fn powderPatch() bool {
    const w = active() orelse return false;
    return w.er.powder_patch;
}

/// Overworld door `door` (its index plus one), as Retro's take-anys and
/// shops know doors: the door that led, in the unshuffled game, to the room
/// it leads to now. Doors leading to no single-entrance cave stay as
/// they are.
pub fn vanillaDoorFor(door: u8) u8 {
    const w = active() orelse return door;
    if (door == 0) return door;
    const idx = door - 1;
    const plan = logic.planFor(w);
    // The door's entrance in this world, and where it leads.
    var here: ?Ent = null;
    for (0..logic.kEnts) |ei| {
        if (plan.parent[ei] == none) continue;
        switch (data.kDoorAddr[ei]) {
            .door => |d| if (d.index == idx) {
                here = @enumFromInt(ei);
                break;
            },
            else => {},
        }
    }
    const e = here orelse return door;
    const to = w.er.connected(e) orelse return door;
    // The door that leads there unshuffled.
    const defaults = if (w.cfg.inverted()) &data.inverted_default_connections else &data.default_connections;
    for (defaults) |c| {
        if (c[1] != to) continue;
        switch (data.kDoorAddr[@intFromEnum(c[0])]) {
            .door => |d| return d.index + 1,
            else => {},
        }
    }
    return door;
}

// ------------------------------------------------------------------- tests

const testing = std.testing;

test "the shuffled tables lead each door where the shuffle says, and each exit out its door" {
    const fill = @import("../fill.zig");
    for ([_]@FieldType(world_mod.Config, "entrance_shuffle"){ .simple, .full, .insanity }) |m| {
        const cfg: world_mod.Config = .{ .entrance_shuffle = m };
        const w = try fill.generate(5, cfg);
        var t: Tables = .{};
        for (&t.bytes) |*b| b.* = @splat(0xee);
        write(&t, &w.er, cfg);
        for (w.er.spoiler()) |sp| {
            const ei = @intFromEnum(sp.ent);
            switch (sp.dir) {
                .entrance, .both => switch (data.kDoorAddr[ei]) {
                    .door => |d| try testing.expectEqual(@as(u16, w.er.target[ei]), t.get(.entrance_id, d.index)),
                    // A drop: each of its spots in the hole table.
                    .hole => |addrs| for (addrs) |a| {
                        try testing.expectEqual(@as(u16, w.er.target[ei]), t.get(.hole_entrance, a - kHoleTable));
                    },
                    .none => {},
                },
                .exit => {},
            }
            if (sp.dir == .both or sp.dir == .exit) {
                if (sp.to_region) continue;
                const exit: Ent = @enumFromInt(sp.to);
                const row = data.kExitIdEnt[@intFromEnum(exit)].?.exit;
                const ed = data.kDoorAddr[ei].door.exit;
                try testing.expectEqual(@as(u16, ed.area), t.get(.exit_screen, row));
                try testing.expectEqual(ed.link_x, t.get(.exit_x, row));
            }
        }
    }
}

test "Inverted's tables under the shuffle: its vanilla-only rows undone, its later rows kept" {
    const fill = @import("../fill.zig");
    const cfg: world_mod.Config = .{ .mode = .inverted, .entrance_shuffle = .full };
    const w = try fill.generate(6, cfg);
    var game_t: Tables = .{};
    for (&game_t.bytes, 0..) |*b, i| b.* = @splat(@intCast(i));
    var t = game_t;
    // As rando/inverted.zig would have them: the towers' rooms swapped and
    // rows 0x3D and 0x06 rewritten.
    t.put(.exit_room, 0x38, 0x00e0);
    t.put(.exit_room, 0x25, 0x000c);
    t.put(.exit_screen, 0x3d, 0x5b);
    t.put(.exit_x, 0x06, 0x07f8);
    invertedUnderShuffle(&t, &game_t, &w.er, cfg);
    try testing.expectEqual(game_t.get(.exit_room, 0x38), t.get(.exit_room, 0x38));
    try testing.expectEqual(game_t.get(.exit_room, 0x25), t.get(.exit_room, 0x25));
    try testing.expectEqual(@as(u16, 0x5b), t.get(.exit_screen, 0x3d));
    try testing.expectEqual(@as(u16, 0x07f8), t.get(.exit_x, 0x06));
    // The shuffle's own rows went in: Link's house's exit comes out at its
    // door.
    const lh = w.er.via[@intFromEnum(Ent.@"Inverted Links House Exit")];
    const ed = data.kDoorAddr[lh].door.exit;
    try testing.expectEqual(@as(u16, ed.area), t.get(.exit_screen, 0x00));
}
