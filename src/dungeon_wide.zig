//! Widescreen dungeon transitions: two rooms side by side.
//!
//! A dungeon room is 512 pixels square, and so is the SNES's tilemap. Walking
//! from one room to the next, the game loads the new room over the old one a
//! quarter at a time, the quarters coming in where the scroll needs them, so
//! the tilemap only ever holds the half of each room either side of the door.
//! A 4:3 screen never shows more; a wider one shows whatever's left over past
//! them. So while a transition runs, the PPU gets its tiles for the two rooms
//! from here instead: the new room's straight from the room buffers, which the
//! game fills in full before the first quarter goes up, and the old room's
//! from a copy of those buffers taken just before the new room is decoded
//! over them. VRAM goes back to being the source once the transition's over
//! and it holds the whole room again.
//!
//! The margins get the same treatment: during a transition they're what they
//! were in the room being left at the start, what they'll be in the room
//! being entered at the end, and in between they change as fast as the scroll
//! goes, as far as the two rooms reach. No pops at either end.

const std = @import("std");
const vars = @import("variables.zig");
const overworld = @import("overworld.zig");
const rtl = @import("zelda_rtl.zig");
const snes_pkg = @import("snes");
const Ppu = snes_pkg.ppu_types.Ppu;
const ppu_mod = snes_pkg.ppu;

const kRoomTiles = 64 * 64;
/// The side of a room in pixels, and of the tilemap.
const kRoomSize = 512;

const Origin = struct { x: i32, y: i32 };

/// The room left behind, as the room buffers had it when it was, and where
/// it is.
var g_prev_bg1: [kRoomTiles]u16 = undefined;
var g_prev_bg2: [kRoomTiles]u16 = undefined;
var g_prev: ?Origin = null;

/// Where the room the room buffers hold is, in the scroll's coordinates.
/// From the camera, which is always inside the room it's showing: a room's
/// number says where it is in the dungeon, but not where the scroll has it,
/// and a teleport door moves the scroll to make the next room seem next
/// door when it isn't.
var g_shown: ?Origin = null;
/// The room number the buffers hold, to tell a fall's room is loaded.
var g_shown_room: ?u16 = null;

/// Where the camera was and what the margins were, by the room's own rules,
/// in the room being left as the transition started, and which way it goes.
var g_start: ?struct { dir: u8, cam_x: i32, cam_y: i32, left: i32, right: i32 } = null;

/// Whether this runs at all: widescreen, with the widescreen camera on.
pub fn enabled() bool {
    return overworld.wideCameraOn();
}

/// The room the camera's in.
fn cameraRoom() Origin {
    const x: i32 = vars.BG2HOFS_copy2.*;
    const y: i32 = vars.BG2VOFS_copy2.*;
    return .{ .x = x & ~@as(i32, kRoomSize - 1), .y = y & ~@as(i32, kRoomSize - 1) };
}

/// The buffers hold the room the camera's in: coming in from outside or
/// falling in, and every frame the player walks around one (a snapshot can
/// start anywhere).
pub fn noteRoomShown() void {
    g_shown = cameraRoom();
    g_shown_room = vars.dungeon_room_index.*;
}

/// A frame of play in the room.
pub fn notePlayFrame() void {
    noteRoomShown();
    if (vars.hdr_dungeon_dark_with_lantern.* == 0) g_lantern_up = false;
    if (g_fall_frames != 0) g_fall_frames -= 1;
}

/// Keeps the room about to be loaded over, just before it is. The camera's
/// still in it.
pub fn keepRoomBeingLeft() void {
    @memcpy(&g_prev_bg1, vars.dung_bg1[0..kRoomTiles]);
    @memcpy(&g_prev_bg2, vars.dung_bg2[0..kRoomTiles]);
    g_prev = cameraRoom();
}

/// The next room's in the buffers: next to the one left, the way the
/// transition goes.
pub fn noteNextRoomLoaded() void {
    g_shown_room = vars.dungeon_room_index.*;
    const prev = g_prev orelse {
        g_shown = null;
        return;
    };
    const s = g_start orelse {
        g_shown = null;
        return;
    };
    g_shown = switch (s.dir) {
        0 => .{ .x = prev.x, .y = prev.y + kRoomSize },
        1 => .{ .x = prev.x, .y = prev.y - kRoomSize },
        2 => .{ .x = prev.x + kRoomSize, .y = prev.y },
        else => .{ .x = prev.x - kRoomSize, .y = prev.y },
    };
}

/// Where the room being entered is, for the camera's end of a scroll.
pub fn shownOrigin() ?Origin {
    return g_shown;
}

/// A room-to-room scroll, once the new room's in the buffers.
fn inTransition() bool {
    return vars.main_module_index.* == 7 and vars.submodule_index.* == 2 and
        vars.subsubmodule_index.* >= 2;
}

fn prevOrigin() ?Origin {
    return g_prev;
}

/// Falling into a dungeon through a hole, once the room's loaded: the game
/// uploads the part of it a 4:3 camera would see first, and the rest while
/// Link lands, and the widescreen camera sees past that part.
fn fallingIn() bool {
    return vars.main_module_index.* == 17 and vars.subsubmodule_index.* >= 3 and
        g_shown_room != null and g_shown_room.? == vars.dungeon_room_index.*;
}

/// Frames after the fall is over that the rest of the room might still be
/// on its way up: the frame the player gets control is one.
var g_fall_frames: u8 = 0;
const kFallFrames = 2;

/// The fall's over and the room's the player's.
pub fn noteFellIn() void {
    g_fall_frames = kFallFrames;
}

/// A dark room with the lantern's light up. The light is background layer 1
/// on the subscreen: a 512 pixel map of four 256 pixel pictures of it, one
/// for each way Link can face, scrolled to put the one he's facing on him. A
/// 4:3 screen sees only that one; a wider one sees the neighbors at its
/// edges, other lights all round him. Past the picture he's in, it's dark.
fn lanternLit() bool {
    if (!g_lantern_up or vars.TS_copy.* & 1 == 0) return false;
    // Out of a dark room into a lit one, the light's on the screen until it
    // fades out, before the scroll; from the scroll on, layer 1's the rooms'.
    if (vars.main_module_index.* == 7 and vars.submodule_index.* == 2 and
        vars.subsubmodule_index.* >= 8 and vars.dung_want_lights_out.* == 0)
        return false;
    return true;
}

/// Playing in a room, or a text box or the item menu opened over one (the
/// game runs those as a module of their own, with the room's kept behind).
fn inRoomPlay() bool {
    const module = vars.main_module_index.*;
    return module == 7 or (module == 14 and vars.saved_module_for_menu.* == 7);
}

/// Whether the light's up: the game places it each frame Link walks around a
/// dark room, and it stays up through stairs and the like, which clear the
/// dark room flag as they start. Lighting the torches takes it down, and the
/// layer goes back to being the room's.
var g_lantern_up = false;

/// Whether the game has its light cone up on Link in a dark room, lantern
/// or no lantern: the cone comes with the room, and the lantern only lets him
/// light its torches.
pub fn coneUp() bool {
    return lanternLit();
}

/// Whether the lantern's light is drawn from here, so the margins can show
/// a dark room the same as a lit one.
pub fn drawsLanternLight() bool {
    return enabled() and inRoomPlay() and lanternLit();
}

/// Which of the four pictures of the light the game put on Link, by its
/// corner on the light's map: OrientLampLightCone says each frame.
var g_lantern_picture: struct { x: u32, y: u32 } = .{ .x = 0, .y = 0 };

pub fn noteLanternPicture(x: u16, y: u16) void {
    g_lantern_picture = .{ .x = x, .y = y };
    g_lantern_up = true;
}

/// The game went to place the light and found a lit room, so there's no cone
/// and layer 1 is the room's own again. Stairs and the like run for a good
/// while with no play frame to notice that for us. A room-to-room scroll is
/// the exception: the new room's header is read while the dark room being
/// left is still on the screen, light and all, and `lanternLit` has its own
/// say on when that goes.
pub fn noteNoLanternPicture() void {
    if (vars.main_module_index.* == 7 and vars.submodule_index.* == 2) return;
    g_lantern_up = false;
}

/// How far past the 4:3 screen the lantern's light may reach on each side:
/// as far as the margins go into the room. A scroll has already moved the
/// bounds on to the room being entered while the light still belongs to the
/// one being left, so there it's what they were when it started.
pub fn lanternMargins() Margins {
    if (vars.main_module_index.* == 7 and vars.submodule_index.* == 2) {
        if (g_start) |s| return .{ .left = @intCast(s.left), .right = @intCast(s.right) };
    }
    const qm: usize = vars.quadrant_fullsize_x.* >> 1;
    const cam: i32 = vars.BG2HOFS_copy2.*;
    return .{
        .left = @max(cam - @as(i32, vars.room_bounds_x.v[qm]), 0),
        .right = @max(@as(i32, vars.room_bounds_x.v[qm + 2]) - cam, 0),
    };
}

/// Layer 1 in a dark room: the picture of the light Link's facing comes from
/// VRAM, and anything past it is the dark from that picture's corner.
fn lanternTile(ppu: *const Ppu, x: u32, y: u32) ?u16 {
    const qx = g_lantern_picture.x;
    const qy = g_lantern_picture.y;
    if ((x & 0x100) == qx and (y & 0x100) == qy) return null;
    return ppu_mod.bgTilemapWord(ppu, 0, qx, qy);
}

// ------------------------------------------------------- plain-colored sides

/// A room a screen wide whose sides are one flat color: a cave's dark
/// ground past its walls, the sky round Agahnim's room at the top of the
/// castle tower. The margins had nothing of the room to show and stayed
/// black; here they carry that color on. A side counts when its outermost
/// column is one tile all the way down and the tile is a single color, every
/// pixel the same. Patterned floors and walls don't, so a room like that
/// keeps the black sides a 4:3 room should. Layer 1 has to be one tile all
/// over as well, since it's drawn into the margins as it is.
///
/// Past a side that counts, layer 2 carries on that side's edge column, row
/// for row. It has to be the room's own tiles rather than what's behind
/// them: the warp out after Agahnim turns the backdrop white at once and
/// fades the room's colors after it, and the margins fade with the room this
/// way. A room the margins already reach into keeps those parts as they are.
pub const Sides = struct { left: bool = false, right: bool = false };
var g_plain: Sides = .{};

/// A room on the screen and nothing else going on: no scroll between rooms,
/// no fall, no lantern. Playing in it, the item menu over it, dying in it
/// (until the world's layers go off for the game over screen, which fills
/// the width by itself), and Agahnim beaten in it, until the pyramid comes:
/// the warp to it from the castle tower's top, and Ganon coming out of him
/// in Ganon's Tower.
fn inRoom() bool {
    const module = vars.main_module_index.*;
    const in_room = switch (module) {
        7 => vars.submodule_index.* != 1 and vars.submodule_index.* != 2,
        14 => vars.saved_module_for_menu.* == 7,
        18 => vars.player_is_indoors.* != 0 and (vars.TM_copy.* | vars.TS_copy.*) & 3 != 0,
        21 => vars.player_is_indoors.* != 0,
        24 => vars.overworld_map_state.* < 3,
        else => false,
    };
    return in_room and !lanternLit() and transitionLayers() == 0;
}

fn roomLeft() i32 {
    return vars.room_bounds_x.v[vars.quadrant_fullsize_x.* >> 1];
}

fn roomRight() i32 {
    return @as(i32, vars.room_bounds_x.v[(vars.quadrant_fullsize_x.* >> 1) + 2]) + 256;
}

/// Which sides of the room on screen are one flat color, to carry on into
/// the margins.
pub fn plainSides(ppu: *const Ppu) Sides {
    if (!enabled()) return .{};
    if (verticalScroll()) return scrollPlainSides(ppu);
    if (!inRoom() or !layerIsOneTile(ppu, 0)) return .{};
    return .{
        .left = columnIsPlain(ppu, roomLeft()),
        .right = columnIsPlain(ppu, roomRight() - 8),
    };
}

/// The plain sides of the room being left as a scroll up or down started,
/// and where its edges were. Two caves one above the other, say, both a
/// screen wide with the same flat ground past their walls: the margins keep
/// that ground all the way through the scroll instead of going black for
/// it, as long as the room being entered has its edges in the same places
/// and its own edge columns plain too.
var g_scroll_plain: Sides = .{};
var g_scroll_edges: struct { left: i32 = 0, right: i32 = 0 } = .{};

/// A scroll up or down under way, between rooms or between the halves of a
/// tall one.
fn verticalScroll() bool {
    if (vars.main_module_index.* != 7) return false;
    if (vars.submodule_index.* != 1 and vars.submodule_index.* != 2) return false;
    const s = g_start orelse return false;
    return s.dir < 2;
}

fn scrollPlainSides(ppu: *const Ppu) Sides {
    var sides = g_scroll_plain;
    if (!sides.left and !sides.right) return .{};
    if (!layerIsOneTile(ppu, 0)) return .{};
    // The bounds are the room being entered's from the start of the scroll.
    if (roomLeft() != g_scroll_edges.left) sides.left = false;
    if (roomRight() != g_scroll_edges.right) sides.right = false;
    // Once the next room's drawn from its buffers, its edge columns have to
    // be as plain as the room's being left, the same tile all down the part
    // of it the camera can show.
    if (transitionLayers() != 0) {
        const so = g_shown orelse return .{};
        const po = g_prev orelse return .{};
        if (sides.left and !sameColumnTile(so, po, roomLeft())) sides.left = false;
        if (sides.right and !sameColumnTile(so, po, roomRight() - 8)) sides.right = false;
    }
    return sides;
}

/// Whether the room at `so` (in the room buffers) has the room at `po`'s
/// edge tile (as kept when it was left, at the row the camera started on)
/// all down its column at `wx`, over the rows its camera bounds can show.
fn sameColumnTile(so: Origin, po: Origin, wx: i32) bool {
    const s = g_start orelse return false;
    const want = g_prev_bg2[tileIn(po, wx, s.cam_y) orelse return false];
    const qy: usize = vars.quadrant_fullsize_y.* >> 1;
    var y: i32 = vars.room_bounds_y.v[qy];
    const bottom: i32 = @as(i32, vars.room_bounds_y.v[qy + 2]) + 224;
    while (y < bottom) : (y += 8) {
        const i = tileIn(so, wx, y) orelse continue;
        if (vars.dung_bg2[i] != want) return false;
    }
    return true;
}

/// Whether layer 2's column at x, in the scroll's coordinates, is one tile
/// of a single color all the way down the screen.
fn columnIsPlain(ppu: *const Ppu, wx: i32) bool {
    const bg = &ppu.bgLayer[1];
    const tx: u32 = @bitCast(@as(i32, bg.hScroll) + (wx - @as(i32, vars.BG2HOFS_copy2.*)));
    // The rows on the screen's 224 lines: 28, or 29 when the scroll's
    // partway into one.
    const top: u32 = bg.vScroll & ~@as(u32, 7);
    const rows: u32 = ((bg.vScroll + 223) >> 3) - (bg.vScroll >> 3) + 1;
    const first = ppu_mod.bgTilemapWord(ppu, 1, tx, top);
    var row: u32 = 1;
    while (row < rows) : (row += 1) {
        if (ppu_mod.bgTilemapWord(ppu, 1, tx, top +% row * 8) != first) return false;
    }
    return tileIsOneColor(ppu, 1, first);
}

/// Whether every pixel of a 4-bits-a-pixel tile, `word` a tilemap entry for
/// it, shows the same color. By what's in its palette, not just its pixels'
/// numbers: Link's house's floor past its walls is one brown, specked here
/// and there with a second entry that's the same brown. A see-through pixel
/// is never the same as a solid one.
fn tileIsOneColor(ppu: *const Ppu, layer: usize, word: u16) bool {
    const base: usize = ppu.bgLayer[layer].tileAdr + @as(usize, word & 0x3ff) * 16;
    const pal: usize = @as(usize, (word >> 10) & 7) * 16;
    var first: ?u32 = null;
    for (0..8) |r| {
        // Each pair of bitplanes is one word a row, its planes in the low
        // and high bytes.
        const lo = ppu.vram[(base + r) & 0x7fff];
        const hi = ppu.vram[(base + r + 8) & 0x7fff];
        for (0..8) |c| {
            const bit: u4 = @intCast(7 - c);
            const index = (lo >> bit & 1) | (lo >> (bit + 8) & 1) << 1 | (hi >> bit & 1) << 2 | (hi >> (bit + 8) & 1) << 3;
            const color: u32 = if (index == 0) 0x10000 else ppu.cgram[pal + index] & 0x7fff;
            if (first) |f| {
                if (color != f) return false;
            } else first = color;
        }
    }
    return true;
}

/// Whether a layer's map is one tile, the same word, all over: a backdrop
/// rather than anything with a shape.
fn layerIsOneTile(ppu: *const Ppu, layer: u32) bool {
    const first = ppu_mod.bgTilemapWord(ppu, layer, 0, 0);
    var y: u32 = 0;
    while (y < 64) : (y += 1) {
        var x: u32 = 0;
        while (x < 64) : (x += 1) {
            if (ppu_mod.bgTilemapWord(ppu, layer, x * 8, y * 8) != first) return false;
        }
    }
    return true;
}

/// Which background layers the PPU should ask `tileSource` for this frame.
pub fn sourceLayers(ppu: *const Ppu) u8 {
    if (!enabled()) return 0;
    g_plain = plainSides(ppu);
    if (g_plain.left or g_plain.right) return 0b10 | transitionLayers();
    return transitionLayers();
}

/// The layers drawn from here for a dark room's light, a fall into a room,
/// or a scroll between rooms.
fn transitionLayers() u8 {
    if (!enabled()) return 0;
    if (drawsLanternLight()) return 0b01;
    if (fallingIn()) return 0b11;
    if (g_fall_frames != 0 and g_shown_room != null and g_shown_room.? == vars.dungeon_room_index.*)
        return 0b11;
    if (!inTransition()) return 0;
    if (g_shown == null or g_prev == null) return 0;
    return 0b11;
}

/// The PPU's question: which tile is at (x, y) of this layer's scrolled
/// tilemap space. The answer comes from the room there, the one being
/// entered or the one left, or from VRAM (null) past both.
pub fn tileSource(ppu: *const Ppu, layer: u32, x: u32, y: u32) ?u16 {
    if (layer > 1) return null;
    if (layer == 0 and drawsLanternLight()) return lanternTile(ppu, x, y);
    const bg = &ppu.bgLayer[layer];
    // The PPU's scroll is the game's cut to 10 bits; its x and y are that
    // plus where on the line it is, so the game's scroll plus the same.
    const full_x: i32 = if (layer == 0) vars.BG1HOFS_copy2.* else vars.BG2HOFS_copy2.*;
    const full_y: i32 = if (layer == 0) vars.BG1VOFS_copy2.* else vars.BG2VOFS_copy2.*;
    const wx = full_x + @as(i32, @as(i16, @bitCast(@as(u16, @truncate(x -% bg.hScroll)))));
    const wy = full_y + @as(i32, @as(i16, @bitCast(@as(u16, @truncate(y -% bg.vScroll)))));
    if (layer == 1 and (g_plain.left or g_plain.right)) {
        // Past a plain side, that side's edge column; anything else, VRAM.
        const from: ?i32 = if (wx < roomLeft() and g_plain.left)
            roomLeft()
        else if (wx >= roomRight() and g_plain.right)
            roomRight() - 8
        else
            null;
        if (from) |fx| {
            if (transitionLayers() == 0)
                return ppu_mod.bgTilemapWord(ppu, 1, x +% @as(u32, @bitCast(fx - wx)), y);
            // Mid-scroll: the edge of whichever room this row's in.
            if (g_shown) |so| {
                if (tileIn(so, fx, wy)) |i| return vars.dung_bg2[i];
            }
            if (prevOrigin()) |po| {
                if (tileIn(po, fx, wy)) |i| return g_prev_bg2[i];
            }
            return null;
        }
        if (transitionLayers() == 0) return null;
    }
    if (g_shown) |so| {
        if (tileIn(so, wx, wy)) |i|
            return (if (layer == 0) vars.dung_bg1 else vars.dung_bg2)[i];
    }
    if (prevOrigin()) |po| {
        if (tileIn(po, wx, wy)) |i|
            return (if (layer == 0) &g_prev_bg1 else &g_prev_bg2)[i];
    }
    return null;
}

/// The tile index of (wx, wy) in the room at `o`, if it's in the room.
fn tileIn(o: Origin, wx: i32, wy: i32) ?usize {
    const lx = wx - o.x;
    const ly = wy - o.y;
    if (lx < 0 or ly < 0 or lx >= kRoomSize or ly >= kRoomSize) return null;
    return @intCast((ly >> 3) * 64 + (lx >> 3));
}

pub const Margins = struct { left: c_int, right: c_int };

/// Which way the transition under way goes, as overworld_screen_transition
/// has it as it starts (0 down, 1 up, 2 right, 3 left); the game sets that
/// back to 0 before the transition's over.
pub fn transitionDir() ?u8 {
    const s = g_start orelse return null;
    return s.dir;
}

/// Notes the room, camera and margins as a transition starts, and which way
/// it goes, before it changes the room bounds to the next room's. The margins are the room's
/// rules: as far as the camera's range lets the screen reach past it.
pub fn noteTransitionStart(dir: u8) void {
    const qm: usize = vars.quadrant_fullsize_x.* >> 1;
    const cam: i32 = vars.BG2HOFS_copy2.*;
    const dark = vars.hdr_dungeon_dark_with_lantern.* != 0 and vars.TS_copy.* != 0;
    // The bounds are still this room's here, and VRAM holds it.
    g_scroll_plain = if (dir < 2 and !dark) plainSides(rtl.zenvPpu()) else .{};
    g_scroll_edges = .{ .left = roomLeft(), .right = roomRight() };
    g_start = .{
        .dir = dir,
        .cam_x = cam,
        .cam_y = vars.BG2VOFS_copy2.*,
        .left = if (dark) 0 else @max(cam - @as(i32, vars.room_bounds_x.v[qm]), 0),
        .right = if (dark) 0 else @max(@as(i32, vars.room_bounds_x.v[qm + 2]) - cam, 0),
    };
}

/// The margins during a transition, given the room being entered's rules at
/// where the camera will stop: see the top of the file.
pub fn transitionMargins(max: c_int, end_left: c_int, end_right: c_int, end_cam_x: i32, end_cam_y: i32) ?Margins {
    if (vars.main_module_index.* != 7) return null;
    // Between two parts of one room too (submodule 1): the whole room's in
    // VRAM then, so there's nothing to draw from here, but the margins still
    // go from what they were to what they'll be a step at a time.
    const within_room = vars.submodule_index.* == 1;
    if (!within_room and vars.submodule_index.* != 2) return null;
    const s = g_start orelse return null;
    const cap = struct {
        fn f(v: i32, m: c_int) c_int {
            return @intCast(@min(@max(v, 0), m));
        }
    }.f;
    // Until the next room's in its buffers, the room being left is all
    // there is, and its margins stay as they were.
    if (!within_room and transitionLayers() == 0) {
        // Not yet: the room being left is still the one in the buffers.
        if (vars.subsubmodule_index.* >= 2) return null;
        return .{ .left = cap(s.left, max), .right = cap(s.right, max) };
    }
    const po = if (within_room) cameraRoom() else prevOrigin() orelse return null;
    const co = if (within_room) cameraRoom() else g_shown orelse return null;
    const cam_x: i32 = vars.BG2HOFS_copy2.*;
    const cam_y: i32 = vars.BG2VOFS_copy2.*;
    // How far along the scroll is, along its own axis only: a teleport door
    // moves the camera a long way on the other one as it starts.
    const horizontal = s.dir >= 2;
    const done: i32 = @intCast(if (horizontal) @abs(cam_x - s.cam_x) else @abs(cam_y - s.cam_y));
    const to_go: i32 = @intCast(if (horizontal) @abs(end_cam_x - cam_x) else @abs(end_cam_y - cam_y));
    // As far as the two rooms reach.
    const lo = @min(po.x, co.x);
    const hi = @max(po.x, co.x) + kRoomSize;
    // Never wider than at either end: between two 4:3 rooms, say, the
    // margins stay shut all the way rather than opening in the middle.
    const left = @min(@min(s.left + done, end_left + to_go), @max(@min(s.left, max), end_left));
    const right = @min(@min(s.right + done, end_right + to_go), @max(@min(s.right, max), end_right));
    return .{
        .left = cap(@min(cam_x - lo, left), max),
        .right = cap(@min(hi - (cam_x + 256), right), max),
    };
}
