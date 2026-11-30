//! Boss shuffle in the running game: each arena gets the boss the seed put
//! there. A port of what Enemizer (github.com/Ijwu/Enemizer, the tool VT
//! has make the swap on alttpr.com) does to the ROM: BossRandomizer.WriteRom
//! and the boss parts of its base patch (bosses_hooks.asm, bosses_moved.asm,
//! blindboss.asm, bossdrop.asm, vitreous_fixes.asm, NMI.asm's shell upload).
//!
//! - An arena's sprite list is its boss's, written for the top-left quarter
//!   of a room and moved to where the arena is once it's loaded (boss_move).
//!   Ganon's Tower's three keep their fairies, bunny beam and Medusa.
//! - Its header's sprite set is the boss's; Kholdstare and Trinexx away from
//!   home also get their shell, drawn on BG2 as their own rooms have it,
//!   with that room's tiles for it, and the BG2 settings they want. It's in
//!   the arena's colors: Enemizer leaves a room's palette as it is. Their
//!   own rooms lose the shell when someone else is there.
//! - Swamp Palace's arena loses its water and Arrghus can stand on dry land.
//! - Blind fights straight away wherever he is, and the maiden stays put in
//!   her cell, out of reach.
//! - Skull Woods' arena always has its moving floor; Mothula elsewhere none.
//! - A boss's heart container lands mid-screen (at Link in Tower of Hera),
//!   so it can't fall in a pit or a wall.
//! - Vitreous's small eyes don't drop a key a sprite left in their slot.
//!
//! Everything here is only while a randomized file with boss shuffle is
//! being played; otherwise the game is as it comes.
const std = @import("std");
const game = @import("game.zig");
const world = @import("world.zig");
const vars = @import("../variables.zig");
const gfx_tables = @import("../load_gfx_tables.zig");
const rtl_types = @import("../zelda_rtl_types.zig");

const Boss = world.Boss;
const BossSlot = world.BossSlot;

extern fn Sprite_ResetAll() void;
extern fn Dungeon_ResetSprites() void;
extern fn GetRoomHeaderPtr(room: c_int) [*]const u8;
extern fn Decomp_bg(dst: [*]u8, gfx: c_int) c_int;
extern fn Do3To4Low(vram_ptr: [*]u16, decomp_addr: [*]const u8) void;

/// Whether the arenas are the seed's: a randomized file with boss shuffle.
pub fn on() bool {
    return game.active() and game.config().boss_shuffle != .none;
}

/// Where boss_move puts an arena's sprites, from the top-left quarter.
const Move = enum { middle, top_right, bottom_right, bottom_left };

const Arena = struct {
    slot: BossSlot,
    room: u16,
    move: Move,
    /// Where a Kholdstare or Trinexx shell goes, in 8-pixel tiles.
    shell_x: u8,
    shell_y: u8,
    /// Its BG2 objects go to make room for a shell.
    clear_layer2: bool = false,
};

/// Enemizer's Dungeons/*.cs and bosses_moved.asm.
const kArenas = [_]Arena{
    .{ .slot = .eastern_palace, .room = 200, .move = .bottom_right, .shell_x = 0x2b, .shell_y = 0x28 },
    .{ .slot = .desert_palace, .room = 51, .move = .bottom_left, .shell_x = 0x0b, .shell_y = 0x28 },
    .{ .slot = .tower_of_hera, .room = 7, .move = .middle, .shell_x = 0x18, .shell_y = 0x16 },
    .{ .slot = .palace_of_darkness, .room = 90, .move = .bottom_right, .shell_x = 0x2b, .shell_y = 0x28 },
    .{ .slot = .swamp_palace, .room = 6, .move = .bottom_left, .shell_x = 0x0b, .shell_y = 0x28 },
    .{ .slot = .skull_woods, .room = 41, .move = .bottom_right, .shell_x = 0x2b, .shell_y = 0x28 },
    .{ .slot = .thieves_town, .room = 172, .move = .bottom_right, .shell_x = 0x2b, .shell_y = 0x28, .clear_layer2 = true },
    .{ .slot = .ice_palace, .room = 222, .move = .top_right, .shell_x = 0x2b, .shell_y = 0x08, .clear_layer2 = true },
    .{ .slot = .misery_mire, .room = 144, .move = .bottom_left, .shell_x = 0x0b, .shell_y = 0x28, .clear_layer2 = true },
    .{ .slot = .turtle_rock, .room = 164, .move = .bottom_left, .shell_x = 0x0b, .shell_y = 0x28, .clear_layer2 = true },
    .{ .slot = .gt_bottom, .room = 28, .move = .bottom_right, .shell_x = 0x2b, .shell_y = 0x28 },
    .{ .slot = .gt_middle, .room = 108, .move = .bottom_left, .shell_x = 0x0b, .shell_y = 0x28 },
    .{ .slot = .gt_top, .room = 77, .move = .middle, .shell_x = 0x18, .shell_y = 0x16 },
};

const kKholdstareRoom = 222;
const kTrinexxRoom = 164;
const kSwampRoom = 6;
const kSkullRoom = 41;
const kHeraRoom = 7;
/// Thieves' Town's cell, where the maiden waits.
const kMaidenRoom = 0x45;

/// Subtype-3 object ids of the two shells.
const kKholdstareShell: u16 = 0xf95;
const kTrinexxShell: u16 = 0xff2;

fn arenaIn(room: u16) ?Arena {
    for (kArenas) |a| if (a.room == room) return a;
    return null;
}

/// Each boss's sprites (Boss/*.cs, as bosses_hooks.asm rewrites its room's
/// list): y, x, type, in a room's top-left quarter.
fn bossSprites(boss: Boss) []const u8 {
    return switch (boss) {
        .armos_knights => &.{
            0x05, 0x04, 0x53, 0x05, 0x07, 0x53, 0x05, 0x0a, 0x53,
            0x08, 0x0a, 0x53, 0x08, 0x07, 0x53, 0x08, 0x04, 0x53,
            0x08, 0xe7, 0x19, // the overlord that brings them in
        },
        .lanmolas => &.{ 0x07, 0x06, 0x54, 0x07, 0x09, 0x54, 0x09, 0x07, 0x54 },
        .moldorm => &.{ 0x09, 0x09, 0x09 },
        .helmasaur_king => &.{ 0x06, 0x07, 0x92 },
        .arrghus => &kArrghus,
        .mothula => &.{ 0x06, 0x08, 0x88 },
        .blind => &.{ 0x05, 0x09, 0xce },
        // Shell, falling ice, Kholdstare.
        .kholdstare => &.{ 0x05, 0x07, 0xa3, 0x05, 0x07, 0xa4, 0x05, 0x07, 0xa2 },
        .vitreous => &.{ 0x05, 0x07, 0xbd },
        .trinexx => &.{ 0x05, 0x07, 0xcb, 0x05, 0x07, 0xcc, 0x05, 0x07, 0xcd },
        .agahnim, .agahnim2 => &.{},
    };
}

/// Arrghus and his thirteen puffs.
const kArrghus = blk: {
    var t: [3 * 14]u8 = undefined;
    for (0..14) |i| t[i * 3 ..][0..3].* = .{ 0x07, 0x07, if (i == 0) 0x8c else 0x8d };
    break :blk t;
};

/// The sprite set (room header byte 3) each boss wants.
pub fn bossGraphics(boss: Boss) u8 {
    return switch (boss) {
        .armos_knights => 9,
        .lanmolas => 11,
        .moldorm => 12,
        .helmasaur_king => 21,
        .arrghus => 20,
        .mothula => 26,
        .blind => 32,
        .kholdstare, .vitreous => 22,
        .trinexx => 23,
        .agahnim, .agahnim2 => 0,
    };
}

/// What else Ganon's Tower's arenas have: fairies with Armos (only two of
/// them with Arrghus, who takes the room), the bunny beam and a Medusa
/// with Lanmolas.
fn extraSprites(slot: BossSlot, boss: Boss) []const u8 {
    const fairies = [_]u8{ 0x07, 0x07, 0xe3, 0x07, 0x08, 0xe3, 0x08, 0x07, 0xe3, 0x08, 0x08, 0xe3 };
    return switch (slot) {
        .gt_bottom => if (boss == .arrghus) fairies[0..6] else &fairies,
        .gt_middle => &.{ 0x18, 0x17, 0xd1, 0x1c, 0x03, 0xc5 },
        else => &.{},
    };
}

var g_sprites: [1 + 3 * 24 + 1]u8 = undefined;
var g_header: [14]u8 = undefined;

/// Room `room`'s sprite list, for Dungeon_LoadSprites: the arena's boss's,
/// or `orig`, the game's.
pub fn spriteList(room: u16, orig: [*]const u8) [*]const u8 {
    if (!on()) return orig;
    if (room == kMaidenRoom) {
        // RemoveMaidenFromThievesTown: her y to 0, up in the cell's wall.
        var n: usize = 1;
        while (orig[n] != 0xff) n += 3;
        if (n + 1 > g_sprites.len) return orig;
        @memcpy(g_sprites[0 .. n + 1], orig[0 .. n + 1]);
        if (n > 1 and g_sprites[3] == 0xb7) g_sprites[1] = 0;
        return &g_sprites;
    }
    const arena = arenaIn(room) orelse return orig;
    const boss = game.bossIn(arena.slot);
    const list = bossSprites(boss);
    const extra = extraSprites(arena.slot, boss);
    g_sprites[0] = 0; // sort sprites: off
    @memcpy(g_sprites[1..][0..list.len], list);
    @memcpy(g_sprites[1 + list.len ..][0..extra.len], extra);
    g_sprites[1 + list.len + extra.len] = 0xff;
    return &g_sprites;
}

/// Room `room`'s header, for Dungeon_LoadHeader: `orig` with the arena
/// boss's sprite set, and BG2 set up for a shell that's away from home.
pub fn header(room: u16, orig: [*]const u8) [*]const u8 {
    if (!on()) return orig;
    const arena = arenaIn(room) orelse return orig;
    const boss = game.bossIn(arena.slot);
    @memcpy(&g_header, orig[0..14]);
    g_header[3] = bossGraphics(boss);
    if (boss == .trinexx and room != kTrinexxRoom) {
        g_header[0] = 0x60; // BG2 3
        g_header[4] = 0x04; // the Trinexx shell effect
    }
    if (boss == .kholdstare and room != kKholdstareRoom) {
        g_header[0] = 0xe0; // BG2 7
        g_header[4] = 0x01;
    }
    return &g_header;
}

// ---------------------------------------------------------------------------
// Room objects
// ---------------------------------------------------------------------------

/// A room's object data split up the way Enemizer's DungeonObjectDataTable
/// reads it: two header bytes, then three layers, each a list of 3-byte
/// objects ended by FF FF, with an F0 FF before any 2-byte doors.
const Layout = struct {
    head: [2]u8,
    layers: [3]Layer,

    const Layer = struct {
        objs: [256][3]u8 = undefined,
        n_objs: usize = 0,
        doors: [64][2]u8 = undefined,
        n_doors: usize = 0,
        had_doors: bool = false,
    };

    fn parse(p: [*]const u8) ?Layout {
        var l = Layout{ .head = .{ p[0], p[1] }, .layers = .{ .{}, .{}, .{} } };
        var i: usize = 2;
        for (&l.layers) |*layer| {
            var door = false;
            while (true) {
                if (p[i] == 0xf0 and p[i + 1] == 0xff) {
                    door = true;
                    layer.had_doors = true;
                    i += 2;
                }
                if (p[i] == 0xff and p[i + 1] == 0xff) {
                    i += 2;
                    break;
                }
                if (door) {
                    if (layer.n_doors == layer.doors.len) return null;
                    layer.doors[layer.n_doors] = .{ p[i], p[i + 1] };
                    layer.n_doors += 1;
                    i += 2;
                } else {
                    if (layer.n_objs == layer.objs.len) return null;
                    layer.objs[layer.n_objs] = .{ p[i], p[i + 1], p[i + 2] };
                    layer.n_objs += 1;
                    i += 3;
                }
            }
        }
        return l;
    }

    /// DungeonObjectDataTable.WriteRom: the last layer always has its F0 FF.
    fn write(l: *const Layout, out: []u8) ?[]const u8 {
        var n: usize = 0;
        const put = struct {
            fn f(o: []u8, at: *usize, b: []const u8) bool {
                if (at.* + b.len > o.len) return false;
                @memcpy(o[at.*..][0..b.len], b);
                at.* += b.len;
                return true;
            }
        }.f;
        if (!put(out, &n, &l.head)) return null;
        for (&l.layers, 0..) |*layer, li| {
            for (layer.objs[0..layer.n_objs]) |*o| if (!put(out, &n, o)) return null;
            if (li == 2 or layer.n_doors > 0) {
                if (!put(out, &n, &.{ 0xf0, 0xff })) return null;
                for (layer.doors[0..layer.n_doors]) |*d| if (!put(out, &n, d)) return null;
            }
            if (!put(out, &n, &.{ 0xff, 0xff })) return null;
        }
        return out[0..n];
    }

    fn removeObject(layer: *Layer, id: u16) void {
        var j: usize = 0;
        for (layer.objs[0..layer.n_objs]) |o| {
            if (objectId(o) != id) {
                layer.objs[j] = o;
                j += 1;
            }
        }
        layer.n_objs = j;
    }
};

/// A subtype-3 object's id (0xf80 and up), or 0.
fn objectId(o: [3]u8) u16 {
    if (o[2] < 0xf8) return 0;
    return 0xf00 | (@as(u16, o[2] & 0x0f) << 4) | (@as(u16, o[1] & 3) << 2) | (o[0] & 3);
}

/// SubType3Object(x, y, id): the bytes of object `id` at tile (x, y).
fn subtype3(x: u8, y: u8, id: u16) [3]u8 {
    return .{
        (x << 2) | @as(u8, @truncate(id & 3)),
        (y << 2) | @as(u8, @truncate((id >> 2) & 3)),
        0xf0 | @as(u8, @truncate((id >> 4) & 0x0f)),
    };
}

var g_layout: [2048]u8 = undefined;

/// Room `room`'s objects, for Dungeon_LoadRoom: `orig` with a shell added
/// or taken away for the arena's boss, and Swamp Palace's arena without
/// its water (both as Enemizer has them).
pub fn roomLayout(room: u16, orig: [*]const u8) [*]const u8 {
    if (!on()) return orig;
    const arena = arenaIn(room) orelse return orig;
    const boss = game.bossIn(arena.slot);
    var l = Layout.parse(orig) orelse return orig;
    var changed = false;

    if (room == kSwampRoom) {
        // The base patch's "water tiles removed in arrghus room": nothing
        // left but its door.
        l.layers[0].n_objs = 0;
        l.layers[1].n_objs = 0;
        changed = true;
    }

    const shell: ?u16 = switch (boss) {
        .trinexx => if (room != kTrinexxRoom) kTrinexxShell else null,
        .kholdstare => if (room != kKholdstareRoom) kKholdstareShell else null,
        else => null,
    };
    if (shell) |id| {
        // AddShell (DungeonObjectPointerCollection.cs): floors to F0 in
        // every arena, and the shell on layer 2 (two tiles up for Trinexx,
        // where his own room has it). In Tower of Hera that takes the lower
        // floor out from under the pits, which go black, and turns the floor
        // outside the walls to floor 0's tiles. Link still walks there: he
        // comes up the stairs from the floor below on the upper plane (that
        // room's header has plane 0 for them), and the upper plane's floor
        // is the arena's own objects. Skull Woods keeps its layer 2, the
        // moving floor's squares, as Enemizer leaves it (ClearLayer2 is off
        // there), so the shell's rectangle cuts a dark square out of them.
        l.head[0] = 0xf0;
        if (arena.clear_layer2) l.layers[1].n_objs = 0;
        if (l.layers[1].n_objs < l.layers[1].objs.len) {
            const y = if (id == kTrinexxShell) arena.shell_y - 2 else arena.shell_y;
            l.layers[1].objs[l.layers[1].n_objs] = subtype3(arena.shell_x, y, id);
            l.layers[1].n_objs += 1;
        }
        changed = true;
    }
    if (room == kTrinexxRoom and boss != .trinexx) {
        // RemoveShell: the shell object goes and nothing else, so the room
        // keeps its floors (E1), and with them its rock walls and spike
        // blocks round a plain floor.
        Layout.removeObject(&l.layers[1], kTrinexxShell);
        changed = true;
    }
    if (room == kKholdstareRoom and boss != .kholdstare) {
        Layout.removeObject(&l.layers[1], kKholdstareShell);
        changed = true;
    }
    if (!changed) return orig;
    const out = l.write(&g_layout) orelse return orig;
    return out.ptr;
}

// ---------------------------------------------------------------------------
// The running fight
// ---------------------------------------------------------------------------

var g_moving = false;

/// After Dungeon_ResetSprites: boss_move. In an arena the sprites are
/// loaded again from scratch (Enemizer's fix for Kholdstare), Skull Woods
/// gets its moving floor, and everything but the fairies, the bunny beam
/// and Medusa moves to the arena's quarter.
pub fn afterResetSprites() void {
    if (!on() or g_moving) return;
    const room = vars.dungeon_room_index.*;
    const arena = arenaIn(room) orelse return;
    g_moving = true;
    defer g_moving = false;
    Sprite_ResetAll();
    Dungeon_ResetSprites();
    if (room == kSkullRoom) {
        vars.overlord_type[0] = 7;
        vars.overlord_gen1[0] = 0;
        vars.overlord_x_lo[0] +%= 1;
    }
    for (0..16) |k| {
        switch (vars.sprite_type[k]) {
            0xe3, 0xd1, 0xc5 => continue,
            else => {},
        }
        switch (arena.move) {
            .middle => {
                vars.sprite_x_lo[k] +%= 0x68;
                vars.sprite_y_lo[k] +%= 0x68;
            },
            .top_right => vars.sprite_x_hi[k] +%= 1,
            .bottom_right => {
                vars.sprite_y_hi[k] +%= 1;
                vars.sprite_x_hi[k] +%= 1;
            },
            .bottom_left => vars.sprite_y_hi[k] +%= 1,
        }
    }
    for (0..8) |k| {
        switch (arena.move) {
            .middle => {
                vars.overlord_x_lo[k] +%= 0x68;
                vars.overlord_y_lo[k] +%= 0x68;
            },
            .top_right => vars.overlord_x_hi[k] +%= 1,
            .bottom_right => {
                vars.overlord_x_hi[k] +%= 1;
                vars.overlord_y_hi[k] +%= 1;
            },
            .bottom_left => vars.overlord_y_hi[k] +%= 1,
        }
    }
}

/// Whether Kholdstare's shell `k` is really up against Link. The game
/// measures it in bytes, which in a room's own quarter is right, but from
/// Tower of Hera's or Ganon's Tower's middle it sees Link at the stairs, a
/// screen away, as touching, and holds him there for good. With boss
/// shuffle it's measured in full.
pub fn shellTouchesLink(k: c_int) bool {
    if (!on()) return true;
    const i: usize = @intCast(k);
    const sx = @as(u16, vars.sprite_x_hi[i]) << 8 | vars.sprite_x_lo[i];
    const sy = @as(u16, vars.sprite_y_hi[i]) << 8 | vars.sprite_y_lo[i];
    const dx: i16 = @bitCast(vars.link_x_coord.* -% sx);
    const dy: i16 = @bitCast(vars.link_y_coord.* +% 8 -% sy);
    return @abs(dx) < 32 and @abs(dy) < 32;
}

/// Blind skips waiting for the maiden (check_blind_boss_room, with the
/// maiden taken out of her cell).
pub fn blindFightsAtOnce() bool {
    return on();
}

/// The sprite flags5 (SpritePrep_LoadProperties) for `stype`: Arrghus can
/// stand on dry land.
pub fn flags5(stype: u8, value: u8) u8 {
    if (stype == 0x8c and on()) return 0;
    return value;
}

/// Vitreous's small eyes don't keep a key drop from their slot's last
/// sprite (VitreousKeyReset).
pub fn vitreousEye(k: usize) void {
    if (on()) vars.sprite_die_action[k] = 0;
}

/// change_heartcontainer_position: a heart container that's just come
/// lands in the middle of the screen Link's in, or at Link in Tower of
/// Hera's arena.
pub fn placeHeartContainer(k: usize) void {
    if (!on()) return;
    vars.sprite_x_lo[k] = 0x78;
    vars.sprite_y_lo[k] = 0x78;
    vars.sprite_x_hi[k] = @truncate(vars.link_x_coord.* >> 8);
    vars.sprite_y_hi[k] = @truncate(vars.link_y_coord.* >> 8);
    if (vars.dungeon_room_index.* == kHeraRoom) {
        vars.sprite_x_lo[k] = @truncate(vars.link_x_coord.*);
        vars.sprite_y_lo[k] = @truncate(vars.link_y_coord.*);
    }
}

/// A shell's tiles: what its own room has in VRAM at 0x3400 on.
const ShellGfx = struct {
    words: [0x800]u16 = undefined,
    made: bool = false,
};
var g_kholdstare_gfx: ShellGfx = .{};
var g_trinexx_gfx: ShellGfx = .{};

/// The two BG sheets room `room` has at VRAM 0x3400 and 0x3800: its aux
/// tile set's third and fourth, 3bpp turned 4bpp as a dungeon's are there.
fn makeShellGfx(g: *ShellGfx, room: u16) void {
    if (g.made) return;
    const at = &gfx_tables.kAuxTilesets[GetRoomHeaderPtr(room)[2]];
    var tmp: [0x600]u8 = undefined;
    for (0..2) |i| {
        const sheet = at[2 + i];
        if (sheet == 0) {
            @memset(g.words[i * 0x400 ..][0..0x400], 0);
            continue;
        }
        _ = Decomp_bg(&tmp, sheet);
        Do3To4Low(g.words[i * 0x400 ..].ptr, &tmp);
    }
    g.made = true;
}

fn inArenaAway(home: u16) bool {
    if (!on()) return false;
    const room = vars.dungeon_room_index.*;
    if (room == home or arenaIn(room) == null) return false;
    // Not while a room's still coming in: its own tiles are on their way.
    return vars.submodule_index.* == 0;
}

/// Kholdstare's shell tiles, while he's away from Ice Palace (NMI.asm's
/// DMAKholdstare: 0x1000 bytes at VRAM 0x3400). Kholdstare calls this
/// each frame he's drawn.
pub fn kholdstareShellGfx() void {
    if (!inArenaAway(kKholdstareRoom)) return;
    makeShellGfx(&g_kholdstare_gfx, kKholdstareRoom);
    const vram = rtl_types.g_zenv.vram orelse return;
    @memcpy(vram[0x3400..0x3c00], &g_kholdstare_gfx.words);
}

/// Trinexx's shell tiles, while he's away from Turtle Rock (DMATrinexx:
/// 0x800 bytes at VRAM 0x3400 and 0xc0 at 0x3aa0). Trinexx calls this
/// each frame his rock head runs.
pub fn trinexxShellGfx() void {
    if (!inArenaAway(kTrinexxRoom)) return;
    makeShellGfx(&g_trinexx_gfx, kTrinexxRoom);
    const vram = rtl_types.g_zenv.vram orelse return;
    @memcpy(vram[0x3400..0x3800], g_trinexx_gfx.words[0..0x400]);
    @memcpy(vram[0x3aa0..0x3b00], g_trinexx_gfx.words[0x6a0..0x700]);
}

const testing = std.testing;

test "a shell object's bytes are the ones the game's rooms have" {
    // Ice Palace's Kholdstare shell and Turtle Rock's Trinexx shell.
    try testing.expectEqual([3]u8{ 0xad, 0x21, 0xf9 }, subtype3(0x2b, 0x08, kKholdstareShell));
    try testing.expectEqual([3]u8{ 0x2e, 0x98, 0xff }, subtype3(0x0b, 0x26, kTrinexxShell));
    try testing.expectEqual(kKholdstareShell, objectId(.{ 0xad, 0x21, 0xf9 }));
    try testing.expectEqual(kTrinexxShell, objectId(.{ 0x2e, 0x98, 0xff }));
}

test "a room's objects come back as they went in" {
    // Turtle Rock's arena, as the game has it.
    const room = [_]u8{
        0xe1, 0x00, 0xfc, 0x08, 0x00, 0x13, 0x80, 0x01, 0xff, 0xff,
        0x2e, 0x98, 0xff, 0xff, 0xff, 0xf0, 0xff, 0x61, 0x18, 0xff,
        0xff,
    };
    const l = Layout.parse(&room).?;
    var buf: [64]u8 = undefined;
    try testing.expectEqualSlices(u8, &room, l.write(&buf).?);
    var l2 = l;
    Layout.removeObject(&l2.layers[1], kTrinexxShell);
    try testing.expectEqual(0, l2.layers[1].n_objs);
}

test "every boss's sprites fit, Ganon's Tower's extras too" {
    for (kArenas) |a| for (std.enums.values(Boss)) |b| {
        try testing.expect(1 + bossSprites(b).len + extraSprites(a.slot, b).len + 1 <= g_sprites.len);
    };
}
