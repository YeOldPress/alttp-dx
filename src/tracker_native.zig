//! The item tracker for the built-in randomizer (rando/game.zig): the same
//! tracker an alttpr.com seed gets in the emulator (tracker.zig), shown
//! while a randomized file is being played, in the placement [Randomizer]'s
//! Tracker setting picks and T switches: beside the game, over it, in a
//! window of its own, or off.
//!
//! The tracker reads z3randomizer's save layout, and the game keeps its save
//! data at the same $7EF000, so most of it is already there: the inventory,
//! the room and overworld flags each spot sets (rando/npcs.zig and the rest
//! use z3randomizer's own bits for the spots the game has no flag for), the
//! tracking bits for the items that share a slot (rando/receipt.zig's track),
//! pendants, crystals and the dungeon items. Two counters z3randomizer keeps
//! that the game has no use for are worked out here from those flags each
//! frame and written where z3randomizer keeps them (fillCounters): the
//! items found ($7EF423) and the small keys found in each dungeon ($7EF4E0
//! on, by palace). What the seed says about itself for the counts and the
//! prizes (seed_info.Info, read from the ROM for an alttpr.com seed) comes
//! from the placement (nativeInfo), and the tracker shows it as it would
//! for a seed: a prize only once the dungeon's map is found, unless the
//! options say otherwise, and the medallions only when asked for.
//!
//! The pictures come out of the asset file: the HUD's tiles and colors and
//! the world map, the same ones the seed ROM has.
//!
//! The panel and the overlay are drawn at twice the game's size in a
//! texture of their own, which main.zig shows beside or over the game's
//! frame (present), so the game keeps its CRT look, lighting and scaling
//! and the tracker stays crisp, as it does for a seed.
const std = @import("std");
const c = @import("sdl.zig").c;
const tracker = @import("tracker.zig");
const data = @import("tracker_data.zig");
const seed_info = @import("seed_info.zig");
const config = @import("config.zig");
const vars = @import("variables.zig");
const game = @import("rando/game.zig");
const items = @import("rando/items.zig");
const locs = @import("rando/locations.zig");
const chests = @import("rando/chests.zig");
const drops = @import("rando/drops.zig");

const Loc = locs.Loc;

/// Pixels to a tracker unit (a SNES pixel) in its texture and window, as
/// for a seed (rando.kScale).
pub const kScale = 2;
/// The tallest the game gets (ExtendY), in SNES pixels.
const kMaxGameH = 240;

pub var g_mode: tracker.Mode = .panel;
/// Whether the mode's been read from the ini since the last randomized file.
var g_mode_read = false;
/// The ini's Tracker value the mode was last read from, so a change from
/// the settings menu applies while playing.
var g_ini_mode: [16]u8 = @splat(0);
var g_ini_mode_len: usize = 0;

var g_toast: []const u8 = "";
var g_toast_frames: u32 = 0;

var g_gfx: tracker.Gfx = .{};
var g_gfx_loaded = false;

/// The save block as the tracker sees it: the game's, with the room being
/// played merged in and the counters filled.
var g_view: [0x500]u8 = @splat(0);

/// Whether the tracker belongs on screen: a randomized file is being played,
/// and the game's past the file select (where the save data in work ram
/// isn't the file's yet, or is the one just left) and isn't showing its
/// attract scenes.
pub fn shown() bool {
    if (!game.active()) return false;
    const module = vars.main_module_index.*;
    return module >= 5 and module != 0x14;
}

/// Once a frame, after the game's: keeps the mode in step with the ini and
/// the file being played, and writes z3randomizer's counters into the save
/// block. Does nothing while the file isn't randomized. The mode the ini
/// gives is read again for the next randomized file; T's choice holds until
/// then.
pub fn afterFrame() void {
    if (!game.active()) g_mode_read = false;
    if (!shown()) {
        if (g_window != null) closeWindow();
        return;
    }
    syncMode();
    if (g_mode != .window and g_window != null) closeWindow();
    fillCounters(sram(), roomMerge(), game.itemAt);
}

fn sram() *[0x500]u8 {
    return vars.g_ram[0xf000..][0..0x500];
}

/// Reads the mode from the ini when a randomized file starts, or when the
/// settings menu changes it.
fn syncMode() void {
    const ini = config.g_tracker;
    const same = std.mem.eql(u8, ini, g_ini_mode[0..g_ini_mode_len]);
    if (g_mode_read and same) return;
    const n = @min(ini.len, g_ini_mode.len);
    @memcpy(g_ini_mode[0..n], ini[0..n]);
    g_ini_mode_len = n;
    setMode(tracker.Mode.fromName(ini) orelse .panel);
    g_mode_read = true;
}

pub fn cycleMode() void {
    setMode(g_mode.next());
}

fn setMode(mode: tracker.Mode) void {
    if (g_mode == .window and mode != .window) closeWindow();
    g_mode = mode;
    toast(mode.label());
}

fn toast(msg: []const u8) void {
    g_toast = msg;
    g_toast_frames = 120;
}

// ---------------------------------------------------------------- state

/// The room being played, whose flags the game keeps apart from the save
/// block until Link leaves it: a chest opened there shows at once. Only in
/// a room at rest (not between rooms, when the flags are the last room's).
const RoomMerge = ?struct { room: u16, bits: u16 };

fn roomMerge() RoomMerge {
    if (vars.player_is_indoors.* == 0 or vars.main_module_index.* != 7 or vars.submodule_index.* != 0) return null;
    // The save word holds the room's flags four bits down (Dung_SaveDataForCurrentRoom):
    // the chests, the key or item, and the heart container.
    return .{ .room = vars.dungeon_room_index.*, .bits = (vars.dung_savegame_state_bits.* >> 4) & 0x0ff0 };
}

/// A location that can hold a small key, and the flag that says it's been
/// searched.
const Spot = struct { loc: Loc, check: data.Check };

fn roomCheck(room: u16, bit: u16) data.Check {
    return if (bit >= 0x100)
        .{ .off = room * 2 + 1, .mask = @intCast(bit >> 8) }
    else
        .{ .off = room * 2, .mask = @intCast(bit) };
}

fn sameCheck(a: data.Check, b: data.Check) bool {
    return a.off == b.off and a.mask == b.mask;
}

/// Every location that can hold a small key, with the flag that says it's
/// been searched: the chests (bit 4 on of the room's save word, one a chest
/// in the order the game's chest table has them), the heart container each
/// boss leaves (the room's 0x800), the Tower of Hera's caged key and the
/// torches' keys (the room's 0x400). Those in a dungeon are all of its own
/// unless its keys are shuffled, and then the chests elsewhere can hold one.
const kKeySpots = blk: {
    @setEvalBranchQuota(400000);
    var out: []const Spot = &.{};
    for (chests.kSlots) |s| out = out ++ [_]Spot{.{ .loc = s.loc, .check = roomCheck(s.room, @as(u16, 0x10) << @intCast(s.nth)) }};
    for (data.kDungeons) |d| {
        const b = d.boss orelse continue;
        if (drops.bossLoc((b.off - 1) / 2)) |loc| out = out ++ [_]Spot{.{ .loc = loc, .check = b }};
    }
    for ([_]struct { Loc, u16 }{
        .{ .tower_of_hera_basement_cage, 0x87 },
        .{ .desert_palace_torch, 0x73 },
        .{ .ganons_tower_bobs_torch, 0x8c },
    }) |e| out = out ++ [_]Spot{.{ .loc = e[0], .check = roomCheck(e[1], 0x400) }};
    const arr = out[0..out.len].*;
    break :blk arr;
};

/// The tracker dungeon (data.kDungeons' order) a small key opens doors in.
fn keyDungeon(it: items.Item) ?usize {
    return switch (it) {
        .key_p2 => 1,
        .key_p3 => 2,
        .key_d1 => 3,
        .key_d2 => 4,
        .key_d3 => 5,
        .key_d4 => 6,
        .key_d5 => 7,
        .key_d6 => 8,
        .key_d7 => 9,
        .key_a2 => 10,
        .key_h2 => 11,
        .key_a1 => 12,
        else => null,
    };
}

/// Save block `block` with the flags of the room `merge` says is being
/// played.
fn merged(block: *const [0x500]u8, merge: RoomMerge) [0x500]u8 {
    var view = block.*;
    const m = merge orelse return view;
    const at = @as(usize, m.room) * 2;
    if (at + 1 < view.len) {
        view[at] |= @truncate(m.bits);
        view[at + 1] |= @truncate(m.bits >> 8);
    }
    return view;
}

fn has(block: *const [0x500]u8, ck: data.Check) bool {
    return block[ck.off] & ck.mask != 0;
}

/// How many of the tracker's checks `block` has, which is how many of the
/// seed's items have been found.
fn foundCount(block: *const [0x500]u8) u16 {
    var n: u16 = 0;
    for (data.kDungeons) |d| {
        for (d.checks) |ck| n += @intFromBool(has(block, ck));
    }
    for (data.kLocations) |l| {
        for (l.checks) |ck| n += @intFromBool(has(block, ck));
    }
    return n;
}

/// Writes z3randomizer's counters into save block `block`, from its flags
/// and the room `merge` says is being played: the items found, at 0x423
/// as a word, and the small keys found in each dungeon, at its byte from
/// 0x4e0 on. `itemAt` says what was placed at a spot, and is asked only
/// about spots already searched, so the counts give nothing away.
pub fn fillCounters(block: *[0x500]u8, merge: RoomMerge, itemAt: *const fn (Loc) ?items.Item) void {
    const view = merged(block, merge);
    std.mem.writeInt(u16, block[0x423..][0..2], foundCount(&view), .little);
    var keys: [data.kDungeons.len]u8 = @splat(0);
    for (kKeySpots) |s| {
        if (!has(&view, s.check)) continue;
        const d = keyDungeon(itemAt(s.loc) orelse continue) orelse continue;
        keys[d] +|= 1;
    }
    for (data.kDungeons, keys) |d, k| block[d.keys_found] = k;
}

/// What a seed would say about itself, from the placement being played:
/// the item count, the crystals Ganon's Tower and Ganon want, and the
/// prizes and medallions, which the tracker shows only as it would for a
/// seed (a prize once its dungeon's map is found, the medallions when the
/// options ask).
pub fn nativeInfo(itemAt: *const fn (Loc) ?items.Item, cfg: game.Config) seed_info.Info {
    var info = seed_info.Info{};
    info.total_items = kItemLocations;
    info.tower_crystals = cfg.crystals_tower;
    info.ganon_crystals = cfg.crystals_ganon;
    info.misery_mire = medallion(itemAt(.misery_mire_medallion));
    info.turtle_rock = medallion(itemAt(.turtle_rock_medallion));
    const prize_locs = [10]Loc{
        .eastern_palace_prize, .desert_palace_prize, .tower_of_hera_prize, .palace_of_darkness_prize,
        .swamp_palace_prize,   .skull_woods_prize,   .thieves_town_prize,  .ice_palace_prize,
        .misery_mire_prize,    .turtle_rock_prize,
    };
    for (&info.prizes, prize_locs) |*p, loc| p.* = prize(itemAt(loc));
    return info;
}

/// How many locations hold one of the seed's items: every one but the
/// prizes, the events, the medallion requirements and the fairies' trades.
const kItemLocations: u16 = blk: {
    var n: u16 = 0;
    for (locs.kLocs) |l| switch (l.kind) {
        .prize_crystal, .prize_pendant, .prize_event, .medallion, .fountain, .trade => {},
        else => n += 1,
    };
    break :blk n;
};

fn medallion(it: ?items.Item) seed_info.Medallion {
    return switch (it orelse return .unknown) {
        .bombos => .bombos,
        .ether => .ether,
        .quake => .quake,
        else => .unknown,
    };
}

fn prize(it: ?items.Item) seed_info.Prize {
    return switch (it orelse return .unknown) {
        .pendant_of_courage => .green_pendant,
        .pendant_of_power => .blue_pendant,
        .pendant_of_wisdom => .red_pendant,
        .crystal1 => .crystal1,
        .crystal2 => .crystal2,
        .crystal3 => .crystal3,
        .crystal4 => .crystal4,
        .crystal5 => .crystal5,
        .crystal6 => .crystal6,
        .crystal7 => .crystal7,
        else => .unknown,
    };
}

var g_info: seed_info.Info = .{};

/// What the tracker draws from this frame.
fn context() tracker.Context {
    if (!g_gfx_loaded) loadGfx();
    g_view = merged(sram(), roomMerge());
    fillCounters(&g_view, null, game.itemAt);
    g_info = nativeInfo(game.itemAt, game.config());
    return .{ .gfx = &g_gfx, .st = .{ .save = &g_view }, .opts = config.g_tracker_opts, .info = &g_info };
}

// ------------------------------------------------------------- graphics

extern fn Decomp_spr(dst: [*]u8, gfx: c_int) c_int;

/// The pictures, from the asset file: the HUD's tiles from the same three
/// packs the game loads them from (load_gfx.zig's InitializeTilesets), its
/// colors, and the world map's tiles, tilemaps and colors.
fn loadGfx() void {
    g_gfx_loaded = true;
    const main_mod = @import("main.zig");
    const ptrs = &main_mod.g_asset_ptrs;
    const sizes = &main_mod.g_asset_sizes;
    var chr: [384 * 16]u8 = undefined;
    // Decompression can run past the 2K each pack is cut to, so it gets room.
    var scratch: [0x4000]u8 = undefined;
    for ([3]c_int{ 0x6a, 0x6b, 0x69 }, 0..) |pack, i| {
        _ = Decomp_spr(&scratch, pack);
        @memcpy(chr[i * 0x800 ..][0..0x800], scratch[0..0x800]);
    }
    var parts = tracker.Parts{ .hud_chr = &chr, .hud_pal = undefined, .map = null };
    const kHudPal = 92;
    const kMapGfx = 66;
    const kLightMap = 67;
    const kDarkMap = 68;
    const kMapPal = 93;
    const hud_pal = ptrs[kHudPal] orelse {
        tracker.loadGfxFrom(&g_gfx, .{ .hud_chr = null, .hud_pal = @splat(0), .map = null });
        return;
    };
    for (&parts.hud_pal, 0..) |*p, i| p.* = std.mem.readInt(u16, hud_pal[i * 2 ..][0..2], .little);
    if (sizes[kMapGfx] >= 0x4000 and sizes[kLightMap] >= 0x1000 and sizes[kDarkMap] >= 0x400 and sizes[kMapPal] >= 0x200) {
        parts.map = .{
            .chr = ptrs[kMapGfx].?[0..0x4000],
            .light = ptrs[kLightMap].?[0..0x1000],
            .dark = ptrs[kDarkMap].?[0..0x400],
            .pal = undefined,
        };
        const pal = ptrs[kMapPal].?;
        for (0..2) |w| {
            for (&parts.map.?.pal[w], 0..) |*p, i| p.* = std.mem.readInt(u16, pal[(w * 128 + i) * 2 ..][0..2], .little);
        }
    }
    tracker.loadGfxFrom(&g_gfx, parts);
}

// --------------------------------------------------------------- layout

/// The panel's width beside the game, in SNES pixels: 0 unless it's shown.
pub fn panelWidth() c_int {
    if (!shown() or g_mode != .panel) return 0;
    return @intCast(tracker.size(config.g_tracker_opts, true).w);
}

/// A part of the picture, in SNES pixels.
pub const Rect = struct { x: f32, y: f32, w: f32, h: f32 };

/// Where things go in a picture whose game part is `game_w` by `game_h`
/// SNES pixels: the game, the panel beside it, the tracker over it, and how
/// many texture pixels the tracker takes to a unit.
pub const Layout = struct { game: Rect, panel: ?Rect = null, overlay: ?Rect = null, overlay_scale: usize = kScale };

pub fn layout(game_w: c_int, game_h: c_int) Layout {
    const gw: usize = @intCast(game_w);
    const gh: usize = @intCast(game_h);
    const opts = config.g_tracker_opts;
    const pw: usize = @intCast(panelWidth());
    const game_x: usize = if (opts.side == .left) pw else 0;
    var out = Layout{ .game = .{ .x = f(game_x), .y = 0, .w = f(gw), .h = f(gh) } };
    if (!shown()) return out;
    switch (g_mode) {
        .panel => out.panel = .{ .x = if (opts.side == .left) 0 else f(gw), .y = 0, .w = f(pw), .h = f(gh) },
        .overlay => {
            // In texture pixels, as a seed's is in its frame's.
            const sz = tracker.size(opts, false);
            const s: usize = if (opts.overlay_size == .large) kScale else 1;
            const w = @min(sz.w * s, gw * kScale - 8);
            const h = @min(sz.h * s, gh * kScale - 8);
            const x = switch (opts.corner) {
                .bottom_right, .top_right => gw * kScale - w - 4,
                .bottom_left, .top_left => 4,
            };
            const y = switch (opts.corner) {
                .bottom_right, .bottom_left => gh * kScale - h - 4,
                .top_right, .top_left => 4,
            };
            out.overlay = .{ .x = f(game_x) + f(x) / kScale, .y = f(y) / kScale, .w = f(w) / kScale, .h = f(h) / kScale };
            out.overlay_scale = s;
        },
        .off, .window => {},
    }
    return out;
}

fn f(v: usize) f32 {
    return @floatFromInt(v);
}

// ------------------------------------------------------------- drawing

/// The panel or the overlay, in texture pixels.
var g_px: [tracker.kMaxWidth * kScale * kMaxGameH * kScale]u32 = @splat(0);
var g_texture: ?*c.SDL_Texture = null;
var g_texture_renderer: ?*c.SDL_Renderer = null;

/// Draws the panel or the overlay into g_px, `w` by `h` texture pixels.
fn drawInto(w: usize, h: usize, scale: usize, with_maps: bool) void {
    const cv = tracker.Canvas{ .px = &g_px, .pitch = w, .w = w, .h = h, .scale = scale };
    const ctx = context();
    @memset(g_px[0 .. w * h], tracker.background(ctx.opts));
    tracker.draw(cv, ctx, with_maps);
}

/// Shows the panel or the overlay on `r`, over the game's frame already
/// drawn there. `k` is the renderer's units to a SNES pixel in x and y.
pub fn present(r: *c.SDL_Renderer, game_w: c_int, game_h: c_int, k: [2]f32) void {
    const lay = layout(game_w, game_h);
    const over = lay.panel == null;
    const rect = lay.panel orelse lay.overlay orelse return;
    const s: usize = if (over) lay.overlay_scale else kScale;
    const w: usize = @intFromFloat(rect.w * kScale);
    const h: usize = @intFromFloat(rect.h * kScale);
    if (w == 0 or h == 0) return;
    if (g_texture == null or g_texture_renderer != r) {
        g_texture = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, tracker.kMaxWidth * kScale, kMaxGameH * kScale) orelse return;
        g_texture_renderer = r;
        _ = c.SDL_SetTextureScaleMode(g_texture, c.SDL_SCALEMODE_NEAREST);
    }
    const tex = g_texture.?;
    drawInto(w, h, s, !over);
    const area = c.SDL_Rect{ .x = 0, .y = 0, .w = @intCast(w), .h = @intCast(h) };
    _ = c.SDL_UpdateTexture(tex, &area, &g_px, @intCast(w * 4));
    const opts = config.g_tracker_opts;
    if (over) {
        _ = c.SDL_SetTextureBlendMode(tex, c.SDL_BLENDMODE_BLEND);
        _ = c.SDL_SetTextureAlphaMod(tex, @intCast(@as(u32, @max(opts.opacity, 10)) * 255 / 100));
    } else {
        _ = c.SDL_SetTextureBlendMode(tex, c.SDL_BLENDMODE_NONE);
        _ = c.SDL_SetTextureAlphaMod(tex, 255);
    }
    const from = c.SDL_FRect{ .x = 0, .y = 0, .w = @floatFromInt(w), .h = @floatFromInt(h) };
    const to = c.SDL_FRect{ .x = rect.x * k[0], .y = rect.y * k[1], .w = rect.w * k[0], .h = rect.h * k[1] };
    _ = c.SDL_RenderTexture(r, tex, &from, &to);
}

/// The mode's name for a moment after it changes, in the game's top left
/// corner: onto the game's frame, `width` by `height` SNES pixels at
/// `scale` pixels each. Call once a drawn frame.
pub fn drawToast(pixels: [*]u8, pitch_bytes: usize, width: usize, height: usize, scale: usize) void {
    if (g_toast_frames == 0 or !shown()) return;
    g_toast_frames -= 1;
    const cv = tracker.Canvas{ .px = @ptrCast(@alignCast(pixels)), .pitch = pitch_bytes / 4, .w = width * scale, .h = height * scale, .scale = scale, .alpha = 220 };
    const w = g_toast.len * 4 + 4;
    for (2..9) |yy| {
        for (2..2 + w) |xx| cv.put2(xx, yy, 0x000000);
    }
    tracker.text(cv, 4, 3, g_toast, 0xffffff);
}

/// For --render: the game's frame, `width` by `height`, at twice its size
/// with the tracker beside it or over it as the mode has it, the way a
/// seed's --emu-render draws. The caller frees what comes back.
pub fn compose(alloc: std.mem.Allocator, pixels: []const u32, width: usize, height: usize) !struct { px: []u32, w: usize, h: usize } {
    const lay = layout(@intCast(width), @intCast(height));
    const pw: usize = @intCast(panelWidth());
    const out_w = (width + pw) * kScale;
    const out_h = height * kScale;
    const out = try alloc.alloc(u32, out_w * out_h);
    const gx: usize = @intFromFloat(lay.game.x * kScale);
    for (0..out_h) |y| {
        for (0..width * kScale) |x| out[y * out_w + gx + x] = pixels[(y / kScale) * width + x / kScale];
    }
    if (lay.panel) |p| {
        const x0: usize = @intFromFloat(p.x * kScale);
        const cv = tracker.Canvas{ .px = out.ptr + x0, .pitch = out_w, .w = pw * kScale, .h = out_h, .scale = kScale };
        const ctx = context();
        for (0..out_h) |y| @memset(out[y * out_w + x0 ..][0 .. pw * kScale], tracker.background(ctx.opts));
        tracker.draw(cv, ctx, true);
    }
    if (lay.overlay) |o| {
        const opts = config.g_tracker_opts;
        const x0: usize = @intFromFloat(o.x * kScale);
        const y0: usize = @intFromFloat(o.y * kScale);
        const alpha: u32 = @as(u32, @max(opts.opacity, 10)) * 256 / 100;
        const cv = tracker.Canvas{ .px = out.ptr + y0 * out_w + x0, .pitch = out_w, .w = @intFromFloat(o.w * kScale), .h = @intFromFloat(o.h * kScale), .scale = lay.overlay_scale, .alpha = alpha };
        tracker.draw(cv, context(), false);
    }
    return .{ .px = out, .w = out_w, .h = out_h };
}

// ------------------------------------------------------ its own window

var g_window: ?*c.SDL_Window = null;
var g_renderer: ?*c.SDL_Renderer = null;
var g_window_texture: ?*c.SDL_Texture = null;
/// The width the window was opened at, which the options fix until it's
/// opened again.
var g_window_w: c_int = 0;

fn closeWindow() void {
    if (g_window_texture) |t| c.SDL_DestroyTexture(t);
    if (g_renderer) |r| c.SDL_DestroyRenderer(r);
    if (g_window) |w| c.SDL_DestroyWindow(w);
    g_window_texture = null;
    g_renderer = null;
    g_window = null;
}

fn openWindow() bool {
    if (g_window != null) return true;
    const h = tracker.kHeight * kScale;
    g_window_w = @intCast(tracker.size(config.g_tracker_opts, true).w * kScale);
    const w = c.SDL_CreateWindow("ALTTP-DX tracker", g_window_w, h, c.SDL_WINDOW_RESIZABLE) orelse return false;
    const r = c.SDL_CreateRenderer(w, null) orelse {
        c.SDL_DestroyWindow(w);
        return false;
    };
    _ = c.SDL_SetRenderLogicalPresentation(r, g_window_w, h, c.SDL_LOGICAL_PRESENTATION_LETTERBOX);
    g_window_texture = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, g_window_w, h);
    _ = c.SDL_SetTextureScaleMode(g_window_texture, c.SDL_SCALEMODE_NEAREST);
    g_window = w;
    g_renderer = r;
    return true;
}

/// Draws the tracker's window, when that's the mode. Call once a frame.
pub fn presentWindow() void {
    if (!shown() or g_mode != .window) return;
    if (!openWindow()) {
        setMode(.panel);
        return;
    }
    const w: usize = @intCast(g_window_w);
    drawInto(w, tracker.kHeight * kScale, kScale, true);
    _ = c.SDL_UpdateTexture(g_window_texture, null, &g_px, g_window_w * 4);
    _ = c.SDL_RenderClear(g_renderer);
    _ = c.SDL_RenderTexture(g_renderer, g_window_texture, null, null);
    _ = c.SDL_RenderPresent(g_renderer);
}

/// Handles events meant for the tracker's window. True when it took the
/// event: closing the window puts the tracker back beside the game.
pub fn handleEvent(ev: *const c.SDL_Event) bool {
    const win = g_window orelse return false;
    if (ev.type == c.SDL_EVENT_WINDOW_CLOSE_REQUESTED and ev.window.windowID == c.SDL_GetWindowID(win)) {
        setMode(.panel);
        return true;
    }
    return false;
}

// ---------------------------------------------------------------- tests

const testing = std.testing;

test "every chest the randomizer has is one of the tracker's checks, once" {
    for (chests.kSlots) |s| {
        const ck = roomCheck(s.room, @as(u16, 0x10) << @intCast(s.nth));
        var n: usize = 0;
        for (data.kDungeons) |d| {
            for (d.checks) |x| n += @intFromBool(sameCheck(x, ck));
        }
        for (data.kLocations) |l| {
            for (l.checks) |x| n += @intFromBool(sameCheck(x, ck));
        }
        try testing.expectEqual(@as(usize, 1), n);
    }
}

test "the tracker has a check for every item location, and no more" {
    var all: [0x500]u8 = @splat(0xff);
    try testing.expectEqual(kItemLocations, foundCount(&all));
    try testing.expectEqual(@as(u16, 216), kItemLocations);
}

var g_test_world: ?*const @import("rando/world.zig").World = null;

fn testItemAt(loc: Loc) ?items.Item {
    return g_test_world.?.placed[@backingInt(loc)];
}

test "with everything searched, each dungeon's keys found are the keys placed there" {
    const fill = @import("rando/fill.zig");
    const w = try fill.generate(5, .{});
    g_test_world = &w;
    defer g_test_world = null;
    var block: [0x500]u8 = @splat(0);
    fillCounters(&block, null, testItemAt);
    for (data.kDungeons) |d| try testing.expectEqual(@as(u8, 0), block[d.keys_found]);
    try testing.expectEqual(@as(u16, 0), std.mem.readInt(u16, block[0x423..][0..2], .little));

    var full: [0x500]u8 = @splat(0xff);
    fillCounters(&full, null, testItemAt);
    var placed: usize = 0;
    for (w.placed) |maybe| {
        if (maybe) |it| placed += @intFromBool(items.kind(it) == .key);
    }
    var found: usize = 0;
    for (data.kDungeons) |d| found += full[d.keys_found];
    try testing.expectEqual(placed, found);
    // Each dungeon's own: none in Eastern Palace, as VT has it.
    const own = [data.kDungeons.len]?items.Item{ null, .key_p2, .key_p3, .key_d1, .key_d2, .key_d3, .key_d4, .key_d5, .key_d6, .key_d7, .key_a2, .key_h2, .key_a1 };
    for (data.kDungeons, own) |d, key| {
        var n: u8 = 0;
        for (w.placed) |maybe| n += @intFromBool(key != null and maybe == key);
        try testing.expectEqual(n, full[d.keys_found]);
    }
    try testing.expectEqual(@as(u16, 216), std.mem.readInt(u16, full[0x423..][0..2], .little));
}

test "every small key opens doors in one of the tracker's dungeons" {
    for (std.enums.values(items.Item)) |it| {
        if (items.kind(it) == .key) try testing.expect(keyDungeon(it) != null);
    }
}

test "a chest opened in the room being played counts before Link leaves it" {
    var block: [0x500]u8 = @splat(0);
    // Eastern Palace's big chest, room 0xa9's first chest.
    fillCounters(&block, .{ .room = 0xa9, .bits = 0x0010 }, testNothing);
    try testing.expectEqual(@as(u16, 1), std.mem.readInt(u16, block[0x423..][0..2], .little));
    try testing.expectEqual(@as(u8, 0), block[0xa9 * 2]);
}

fn testNothing(_: Loc) ?items.Item {
    return null;
}

test "a seed's prizes and medallions are the placement's" {
    const fill = @import("rando/fill.zig");
    const w = try fill.generate(9, .{});
    g_test_world = &w;
    defer g_test_world = null;
    const info = nativeInfo(testItemAt, .{});
    try testing.expectEqual(@as(u16, 216), info.total_items);
    try testing.expectEqual(@as(u8, 7), info.tower_crystals);
    try testing.expectEqual(seed_info.Medallion.ether, info.misery_mire);
    try testing.expectEqual(seed_info.Medallion.quake, info.turtle_rock);
    var pendants: usize = 0;
    for (info.prizes) |p| {
        try testing.expect(p != .unknown);
        pendants += @intFromBool(p == .green_pendant or p == .blue_pendant or p == .red_pendant);
    }
    try testing.expectEqual(@as(usize, 3), pendants);
}
