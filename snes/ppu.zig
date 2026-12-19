//! Port of snes/ppu.c: the picture processing unit, both the original
//! per-pixel renderer and the faster whole-line one.
//!
//! The renderer leans hard on pointer arithmetic and macro-unrolled bit
//! twiddling. The structure is kept as-is, with the macros turned into inline
//! functions, because the exact ordering of the priority comparisons is what
//! decides which layer wins a pixel.
const std = @import("std");
const snes_types = @import("snes_types.zig");
const ppu_types = @import("ppu_types.zig");

const SaveLoadFunc = snes_types.SaveLoadFunc;
const Ppu = ppu_types.Ppu;
const BgLayer = ppu_types.BgLayer;
const PpuZbufType = ppu_types.PpuZbufType;
const PpuPixelPrioBufs = ppu_types.PpuPixelPrioBufs;
const kPpuExtraLeftRight = ppu_types.kPpuExtraLeftRight;
const kPpuRenderFlags_NewRenderer = ppu_types.kPpuRenderFlags_NewRenderer;
const kPpuRenderFlags_4x4Mode7 = ppu_types.kPpuRenderFlags_4x4Mode7;
const kPpuRenderFlags_NoSpriteLimits = ppu_types.kPpuRenderFlags_NoSpriteLimits;

extern fn malloc(size: usize) ?*anyopaque;
extern fn free(ptr: ?*anyopaque) void;

const kSpriteSizes = [8][2]u8{
    .{ 8, 16 }, .{ 8, 32 }, .{ 8, 64 }, .{ 16, 32 },
    .{ 16, 64 }, .{ 32, 64 }, .{ 16, 32 }, .{ 16, 32 },
};

const kWindow1Inversed: u32 = 1;
const kWindow1Enabled: u32 = 2;
const kWindow2Inversed: u32 = 4;
const kWindow2Enabled: u32 = 8;

fn isScreenEnabled(ppu: *Ppu, sub: u1, layer: u32) bool {
    return ppu.screenEnabled[sub] & (@as(u32, 1) << @intCast(layer)) != 0;
}

fn isScreenWindowed(ppu: *Ppu, sub: u1, layer: u32) bool {
    return ppu.screenWindowed[sub] & (@as(u32, 1) << @intCast(layer)) != 0;
}

fn isMosaicEnabled(ppu: *Ppu, layer: u32) bool {
    return ppu.mosaicEnabled & (@as(u32, 1) << @intCast(layer)) != 0;
}

fn getWindowFlags(ppu: *Ppu, layer: u32) u32 {
    return ppu.windowsel >> @intCast(layer * 4);
}

/// Window 1's edges past the 4:3 screen, for the line being drawn. The
/// registers are 8 bits, so a window the game means to run off the screen's
/// edge stops at 0 or 255, and in widescreen the margins beyond get the
/// outside's treatment: the closing circle leaves them black while it's still
/// wide open. The game can say where it really meant the edges to go here.
/// It only counts while the registers still hold what these clamp to, so a
/// line whose window was changed since is drawn as the registers say.
pub const WideWindow = struct { left: i16, right: i16 };
pub var g_wide_window1: ?WideWindow = null;

/// Window 1's edges for `layer`, from `g_wide_window1` where it applies.
fn window1Edges(ppu: *const Ppu, layer: u32) WideWindow {
    // BG3 is the HUD, and stays 4:3, apart from a split HUD's moved pieces.
    return window1EdgesWide(ppu, layer != 2);
}

fn window1EdgesWide(ppu: *const Ppu, wide: bool) WideWindow {
    const narrow: WideWindow = .{ .left = ppu.window1left, .right = ppu.window1right };
    if (!wide) return narrow;
    const w = g_wide_window1 orelse return narrow;
    if (std.math.clamp(w.left, 0, 255) != narrow.left or
        std.math.clamp(w.right, 0, 255) != narrow.right) return narrow;
    return .{
        .left = @max(w.left, -@as(i16, ppu.extraLeftCur)),
        .right = @min(w.right, 255 + @as(i16, ppu.extraRightCur)),
    };
}

/// level6 should be set if it's from palette 0xc0 which means color math is not applied
fn spritePrioToPrio(prio: u32, level6: bool) u32 {
    return ((prio * 4 + 2) * 16 + 4 + (if (level6) @as(u32, 2) else 0));
}

fn spritePrioToPrioHi(prio: u32) u32 {
    return prio * 4 + 2;
}

fn intMin(a: i32, b: i32) i32 {
    return if (a < b) a else b;
}

fn intMax(a: i32, b: i32) i32 {
    return if (a > b) a else b;
}

fn uintMin(a: u32, b: u32) u32 {
    return if (a < b) a else b;
}

pub export fn ppu_init() callconv(.c) *Ppu {
    const ppu: *Ppu = @ptrCast(@alignCast(malloc(@sizeOf(Ppu)).?));
    ppu.extraLeftRight = kPpuExtraLeftRight;
    return ppu;
}

pub export fn ppu_free(ppu: *Ppu) callconv(.c) void {
    free(ppu);
}

pub export fn ppu_reset(ppu: *Ppu) callconv(.c) void {
    @memset(&ppu.vram, 0);
    ppu.lastBrightnessMult = 0xff;
    ppu.lastMosaicModulo = 0xff;
    ppu.extraLeftCur = 0;
    ppu.extraRightCur = 0;
    ppu.extraBottomCur = 0;
    ppu.vramPointer = 0;
    ppu.vramIncrementOnHigh = false;
    ppu.vramIncrement = 1;
    @memset(&ppu.cgram, 0);
    ppu.cgramPointer = 0;
    ppu.cgramSecondWrite = false;
    ppu.cgramBuffer = 0;
    @memset(&ppu.oam, 0);
    ppu.oamAdr = 0;
    ppu.oamSecondWrite = false;
    ppu.oamBuffer = 0;
    ppu.objTileAdr1 = 0x4000;
    ppu.objTileAdr2 = 0x5000;
    ppu.objSize = 0;
    @memset(&ppu.objBuffer.data, 0);
    for (&ppu.bgLayer) |*bg| {
        bg.hScroll = 0;
        bg.vScroll = 0;
        bg.tilemapWider = false;
        bg.tilemapHigher = false;
        bg.tilemapAdr = 0;
        bg.tileAdr = 0;
    }
    ppu.scrollPrev = 0;
    ppu.scrollPrev2 = 0;
    ppu.mosaicSize = 1;
    ppu.screenEnabled[0] = 0;
    ppu.screenEnabled[1] = 0;
    ppu.screenWindowed[0] = 0;
    ppu.screenWindowed[1] = 0;
    @memset(&ppu.m7matrix, 0);
    ppu.m7prev = 0;
    ppu.m7largeField = true;
    ppu.m7charFill = false;
    ppu.m7xFlip = false;
    ppu.m7yFlip = false;
    ppu.m7extBg_always_zero = false;
    ppu.m7startX = 0;
    ppu.m7startY = 0;
    ppu.windowsel = 0;
    ppu.window1left = 0;
    ppu.window1right = 0;
    ppu.window2left = 0;
    ppu.window2right = 0;
    ppu.clipMode = 0;
    ppu.preventMathMode = 0;
    ppu.addSubscreen = false;
    ppu.subtractColor = false;
    ppu.halfColor = false;
    ppu.mathEnabled = 0;
    ppu.fixedColorR = 0;
    ppu.fixedColorG = 0;
    ppu.fixedColorB = 0;
    ppu.forcedBlank = true;
    ppu.brightness = 0;
    ppu.mode = 0;
}

pub export fn ppu_saveload(ppu: *Ppu, func: *const SaveLoadFunc, ctx: ?*anyopaque) callconv(.c) void {
    var tmp: [556]u8 = @splat(0);

    func(ctx, &ppu.vram, 0x8000 * 2);
    func(ctx, &tmp, 10);
    func(ctx, &ppu.cgram, 512);
    func(ctx, &tmp, 556);
    func(ctx, &tmp, 520);
    for (&ppu.bgLayer) |*bg| {
        func(ctx, &tmp, 4);
        func(ctx, &bg.tilemapWider, 4);
        func(ctx, &tmp, 4);
    }
    func(ctx, &tmp, 123);
}

pub export fn PpuGetCurrentRenderScale(ppu: *Ppu, render_flags: u32) callconv(.c) c_int {
    const both = kPpuRenderFlags_4x4Mode7 | kPpuRenderFlags_NewRenderer;
    const hq = ppu.mode == 7 and !ppu.forcedBlank and (render_flags & both) == both;
    return if (hq) 4 else 1;
}

pub export fn PpuBeginDrawing(ppu: *Ppu, pixels: [*]u8, pitch: usize, render_flags: u32) callconv(.c) void {
    ppu.renderFlags = @truncate(render_flags);
    ppu.renderPitch = @truncate(pitch);
    ppu.renderBuffer = pixels;

    updateBrightness(ppu);

    if (PpuGetCurrentRenderScale(ppu, ppu.renderFlags) == 4) {
        for (0..256) |i| {
            const color: u32 = ppu.cgram[i];
            ppu.colorMapRgb[i] = @as(u32, ppu.brightnessMult[color & 0x1f]) << 16 |
                @as(u32, ppu.brightnessMult[(color >> 5) & 0x1f]) << 8 |
                ppu.brightnessMult[(color >> 10) & 0x1f];
        }
    }
}

/// The C writes four entries at a time through a uint64; every entry ends up
/// as 0x0500 either way.
fn clearBackdrop(buf: *PpuPixelPrioBufs) void {
    @memset(&buf.data, 0x0500);
}

/// Start of the mosaic block containing `x`, for the horizontal mosaic step.
///
/// ppu.mosaicModulo only covers 0..kPpuXPixels-1. With the widescreen
/// enhancement a window edge starts at -extraLeftCur, and the C indexes the
/// array with that negative value, reading off the front of the struct. Masking
/// it into range instead - as this port did - lands on entry 416..511, which
/// either runs past the end of the array (a panic for x of -1..-64) or quietly
/// picks a block from the far right of the line. Neither is the mosaic grid, so
/// continue the grid arithmetically outside the table.
fn mosaicBlockStart(ppu: *const Ppu, x: i32) i32 {
    if (x >= 0 and x < ppu.mosaicModulo.len)
        return @as(i32, ppu.mosaicModulo[@intCast(x)]);
    const m: i32 = if (ppu.mosaicSize == 0) 1 else @as(i32, ppu.mosaicSize);
    return @divFloor(x, m) * m;
}

/// Caches the brightness computation, when it has changed.
fn updateBrightness(ppu: *Ppu) void {
    if (ppu.brightness == ppu.lastBrightnessMult) return;
    const ppu_brightness: u32 = ppu.brightness;
    ppu.lastBrightnessMult = ppu.brightness;
    for (0..32) |i| {
        const v: u8 = @intCast(((i << 3) | (i >> 2)) * ppu_brightness / 15);
        ppu.brightnessMult[i] = v;
        ppu.brightnessMultHalf[i * 2] = v;
        ppu.brightnessMultHalf[i * 2 + 1] = v;
    }
    // Store 31 extra entries to remove the need for clamping to 31.
    @memset(ppu.brightnessMult[32..63], ppu.brightnessMult[31]);
}

pub export fn ppu_runLine(ppu: *Ppu, line: c_int) callconv(.c) void {
    if (line != 0) {
        // Brightness can change partway down the screen - a game whose vblank
        // code runs past the end of vblank turns the screen on a few lines in,
        // as randomizer seeds do on an empty file select - and the lines after
        // that have to use it, not what it was when the frame began.
        updateBrightness(ppu);
        if (ppu.mosaicSize != ppu.lastMosaicModulo) {
            const mod = ppu.mosaicSize;
            ppu.lastMosaicModulo = mod;
            var j: u8 = 0;
            for (&ppu.mosaicModulo, 0..) |*m, i| {
                m.* = @truncate(i -% j);
                j = if (j + 1 == mod) 0 else j + 1;
            }
        }
        // evaluate sprites
        clearBackdrop(&ppu.objBuffer);
        ppu.lineHasSprites = !ppu.forcedBlank and ppu_evaluateSprites(ppu, line - 1);

        const row: usize = @intCast(line - 1);
        const width = 256 + @as(usize, ppu.extraLeftRight) * 2;

        // outside of visible range?
        if (line >= 225 + @as(c_int, ppu.extraBottomCur)) {
            @memset(ppu.renderBuffer.?[row * ppu.renderPitch ..][0 .. 4 * width], 0);
            return;
        }

        if (ppu.renderFlags & kPpuRenderFlags_NewRenderer != 0) {
            PpuDrawWholeLine(ppu, @intCast(line));
        } else {
            if (ppu.mode == 7)
                ppu_calculateMode7Starts(ppu, line);
            var x: c_int = 0;
            while (x < 256) : (x += 1)
                ppu_handlePixel(ppu, x, line);

            const dst = ppu.renderBuffer.? + row * ppu.renderPitch;
            if (ppu.extraLeftRight != 0) {
                const n = 4 * @as(usize, ppu.extraLeftRight);
                @memset(dst[0..n], 0);
                @memset((dst + 4 * (256 + @as(usize, ppu.extraLeftRight)))[0..n], 0);
            }
        }
    }
}

const PpuWindows = struct {
    edges: [6]i16,
    nr: u32,
    bits: u8,
};

fn PpuWindows_Clear(win: *PpuWindows, ppu: *Ppu, layer: u32) void {
    win.edges[0] = -@as(i16, if (layer != 2) ppu.extraLeftCur else 0);
    win.edges[1] = 256 + @as(i16, if (layer != 2) ppu.extraRightCur else 0);
    win.nr = 1;
    win.bits = 0;
}

/// Evaluate which spans to render based on the window settings.
/// There are at most 5 windows. Algorithm from Snes9x.
fn PpuWindows_Calc(win: *PpuWindows, ppu: *Ppu, layer: u32) void {
    const winflags = getWindowFlags(ppu, layer);
    var nr: u32 = 1;
    const window_right: i16 = 256 + @as(i16, if (layer != 2) ppu.extraRightCur else 0);
    win.edges[0] = -@as(i16, if (layer != 2) ppu.extraLeftCur else 0);
    win.edges[1] = window_right;

    const w1 = window1Edges(ppu, layer);
    const w1_ena = (winflags & kWindow1Enabled) != 0 and w1.left <= w1.right;
    if (w1_ena) {
        if (w1.left > win.edges[0]) {
            win.edges[nr] = w1.left;
            nr += 1;
            win.edges[nr] = window_right;
        }
        if (w1.right + 1 < window_right) {
            win.edges[nr] = w1.right + 1;
            nr += 1;
            win.edges[nr] = window_right;
        }
    }
    const w2_ena = (winflags & kWindow2Enabled) != 0 and ppu.window2left <= ppu.window2right;
    var i: u32 = 0;
    if (w2_ena) {
        var t: i16 = ppu.window2left;
        while (i <= nr and t != win.edges[i]) : (i += 1) {
            if (t < win.edges[i]) {
                var j: u32 = nr;
                nr += 1;
                while (true) : (j -= 1) {
                    win.edges[j + 1] = win.edges[j];
                    if (j == i) break;
                }
                win.edges[i] = t;
                break;
            }
        }
        t = @as(i16, ppu.window2right) + 1;
        while (i <= nr and t != win.edges[i]) : (i += 1) {
            if (t < win.edges[i]) {
                var j: u32 = nr;
                nr += 1;
                while (true) : (j -= 1) {
                    win.edges[j + 1] = win.edges[j];
                    if (j == i) break;
                }
                win.edges[i] = t;
                break;
            }
        }
    }
    win.nr = nr;
    // get a bitmap of how regions map to windows
    var w1_bits: u8 = 0;
    var w2_bits: u8 = 0;
    if (w1_ena) {
        var a: u32 = 0;
        while (win.edges[a] != @max(w1.left, win.edges[0])) a += 1;
        var b: u32 = a;
        while (win.edges[b] != @min(w1.right + 1, window_right)) b += 1;
        w1_bits = @truncate(((@as(u32, 1) << @intCast(b - a)) - 1) << @intCast(a));
    }
    if ((winflags & (kWindow1Enabled | kWindow1Inversed)) == (kWindow1Enabled | kWindow1Inversed))
        w1_bits = ~w1_bits;
    if (w2_ena) {
        var a: u32 = 0;
        while (win.edges[a] != ppu.window2left) a += 1;
        var b: u32 = a;
        while (win.edges[b] != @as(i16, ppu.window2right) + 1) b += 1;
        w2_bits = @truncate(((@as(u32, 1) << @intCast(b - a)) - 1) << @intCast(a));
    }
    if ((winflags & (kWindow2Enabled | kWindow2Inversed)) == (kWindow2Enabled | kWindow2Inversed))
        w2_bits = ~w2_bits;
    win.bits = w1_bits | w2_bits;
}

/// vram is 0x8000 words; the C masks only the base of a tile fetch and lets
/// the +8 ride along, which never leaves the array for real tile addresses.
fn vramAt(ppu: *Ppu, index: u32) u16 {
    return ppu.vram[index & 0x7fff];
}

fn read4bppBits(ppu: *Ppu, ta: i32, tile: u32) u32 {
    const base: u32 = @bitCast(ta +% @as(i32, @bitCast(tile *% 16)));
    return vramAt(ppu, base) | @as(u32, vramAt(ppu, base +% 8)) << 16;
}

fn read2bppBits(ppu: *Ppu, ta: i32, tile: u32) u32 {
    const base: u32 = @bitCast(ta +% @as(i32, @bitCast(tile *% 8)));
    return vramAt(ppu, base);
}

inline fn doPixel4bpp(comptime i: u5, bits: u32, z: PpuZbufType, dstz: [*]PpuZbufType) void {
    const pixel = ((bits >> i) & 1) | ((bits >> (7 + i)) & 2) | ((bits >> (14 + i)) & 4) | ((bits >> (21 + i)) & 8);
    if ((bits & (@as(u32, 0x01010101) << i)) != 0 and z > dstz[i])
        dstz[i] = z +% @as(PpuZbufType, @truncate(pixel));
}

inline fn doPixel4bppHflip(comptime i: u5, bits: u32, z: PpuZbufType, dstz: [*]PpuZbufType) void {
    const pixel = ((bits >> (7 - i)) & 1) | ((bits >> (14 - i)) & 2) | ((bits >> (21 - i)) & 4) | ((bits >> (28 - i)) & 8);
    if ((bits & (@as(u32, 0x80808080) >> i)) != 0 and z > dstz[i])
        dstz[i] = z +% @as(PpuZbufType, @truncate(pixel));
}

/// A bitplane's byte spread over a tile's eight pixels, 1 in each one it's
/// set for, the leftmost pixel first: as drawn, and flipped.
const kSpread = blk: {
    @setEvalBranchQuota(10000);
    var t: [2][256]@Vector(8, u8) = undefined;
    for (0..256) |byte| {
        var plain: [8]u8 = undefined;
        for (0..8) |i| plain[i] = (byte >> (7 - i)) & 1;
        var flipped: [8]u8 = undefined;
        for (0..8) |i| flipped[i] = (byte >> i) & 1;
        t[0][byte] = plain;
        t[1][byte] = flipped;
    }
    break :blk t;
};

/// A whole tile's eight pixels at once: each that isn't clear goes in where
/// `z` is over what's there, as doPixel4bpp and the rest do one at a time.
inline fn doTile(comptime planes: usize, flip: bool, bits: u32, z: PpuZbufType, dstz: [*]PpuZbufType) void {
    const t = &kSpread[@intFromBool(flip)];
    var pixels: @Vector(8, u8) = t[bits & 0xff];
    inline for (1..planes) |p|
        pixels |= t[(bits >> (8 * p)) & 0xff] << @as(@Vector(8, u3), @splat(p));
    const wide: @Vector(8, PpuZbufType) = pixels;
    const zs: @Vector(8, PpuZbufType) = @splat(z);
    const old: @Vector(8, PpuZbufType) = dstz[0..8].*;
    const there = @select(PpuZbufType, zs > old, zs +% wide, old);
    dstz[0..8].* = @select(PpuZbufType, wide != @as(@Vector(8, PpuZbufType), @splat(0)), there, old);
}

inline fn doPixel2bpp(comptime i: u5, bits: u32, z: PpuZbufType, dstz: [*]PpuZbufType) void {
    const pixel = ((bits >> i) & 1) | ((bits >> (7 + i)) & 2);
    if (pixel != 0 and z > dstz[i])
        dstz[i] = z +% @as(PpuZbufType, @truncate(pixel));
}

inline fn doPixel2bppHflip(comptime i: u5, bits: u32, z: PpuZbufType, dstz: [*]PpuZbufType) void {
    const pixel = ((bits >> (7 - i)) & 1) | ((bits >> (14 - i)) & 2);
    if (pixel != 0 and z > dstz[i])
        dstz[i] = z +% @as(PpuZbufType, @truncate(pixel));
}

/// Where a window span starts inside a z-buffer, which is offset by the extra
/// widescreen columns.
fn bufIndex(edge: i16) usize {
    return @intCast(@as(i32, edge) + kPpuExtraLeftRight);
}

/// The tilemap cursor walks 32 entries then flips to the other screen half.
const TileCursor = struct {
    tp: [*]const u16,
    tp_last: [*]const u16,
    tp_next: [*]const u16,

    fn init(tps: [2][*]const u16, x: u32) TileCursor {
        const half = (x >> 8) & 1;
        return .{
            .tp = tps[half] + ((x >> 3) & 0x1f),
            .tp_last = tps[half] + 31,
            .tp_next = tps[half ^ 1],
        };
    }

    fn cur(self: TileCursor) u32 {
        return self.tp[0];
    }

    fn next(self: *TileCursor) void {
        if (self.tp != self.tp_last) {
            self.tp += 1;
        } else {
            self.tp = self.tp_next;
            self.tp_next = self.tp_last - 31;
            self.tp_last = self.tp + 31;
        }
    }
};

/// A game's own source for background tilemap words, for layers it knows
/// better than VRAM does. Given a layer and a position in its scrolled
/// tilemap space (x and y as the PPU walks them, before the tilemap wraps),
/// it answers the word for the tile there, or null to leave it to VRAM.
/// Zelda uses it in widescreen to draw two dungeon rooms side by side while
/// VRAM, 512 pixels of map, holds half of each.
pub const BgTileSource = *const fn (ppu: *const Ppu, layer: u32, x: u32, y: u32) ?u16;
pub var g_bg_tile_source: ?BgTileSource = null;

/// Whether `g_bg_tile_source` wants to supply this line of this layer.
pub var g_bg_tile_source_layers: u8 = 0;

var g_bg_row: [4][64]u16 = undefined;

/// Dynamic lighting's hold on the frame: a mask, a byte a pixel, saying what
/// each one is, for a light pass to lay its own light over afterwards. Only
/// the whole-line renderer knows about it.
///
/// In a dark room (`dark`), a line drawn with subtractive color math, which
/// is how a dark room is darkened, skips the math and is drawn at full
/// brightness instead; the pixels the math would have darkened are marked
/// 1, the rest of the scene 2 (sprites the game leaves lit), and the HUD 0.
/// Anywhere else the picture's drawn as it always is, and the whole scene is
/// marked 1, the HUD 0.
/// `layers`, when there, gets which layer each pixel of the frame came
/// from, as the line's compositing sees it: 0 to 3 the backgrounds, 4 a
/// sprite, 5 the backdrop; and in the high four bits, the same for the
/// subscreen the color math blends in, 15 when there isn't one.
pub const LightMask = struct { mask: [*]u8, pitch: usize, dark: bool, layers: ?[*]u8 = null };
pub var g_light_mask: ?LightMask = null;

/// The mask's row for the line being drawn, while there is one.
var g_light_row: ?[*]u8 = null;

/// Something painted on after the line's compositing at x in the frame,
/// the HUD: it isn't the room, so the light leaves it be.
fn unlight(x: usize) void {
    if (g_light_row) |row| row[x] = 0;
}

fn tilemapPointers(ppu: *Ppu, bglayer: *BgLayer, layer: u32, y: u32) [2][*]const u16 {
    const vram = tilemapPointersVram(ppu, bglayer, y);
    const src = g_bg_tile_source orelse return vram;
    if (g_bg_tile_source_layers & (@as(u8, 1) << @intCast(layer)) == 0) return vram;
    // One row of 64 words, laid out as the PPU walks them: slot k is the
    // tile whose x in the tilemap is k*8 mod 512. Each is the tile the
    // source says goes at the x it's drawn at on this line, which is
    // within 512 pixels of the scroll, as all of a line is.
    const row = &g_bg_row[layer];
    const x0: u32 = bglayer.hScroll -% kPpuExtraLeftRight;
    for (0..64) |i| {
        const x = x0 +% @as(u32, @intCast(i)) * 8;
        const k = (x >> 3) & 63;
        const vram_word = (if (k < 32) vram[0] else vram[1])[k & 31];
        row[k] = src(ppu, layer, x, y) orelse vram_word;
    }
    return .{ @ptrCast(&row[0]), @ptrCast(&row[32]) };
}

/// The tilemap word VRAM has for (x, y) of a layer's scrolled tilemap space,
/// 8x8 tiles.
pub fn bgTilemapWord(ppu: *const Ppu, layer: u32, x: u32, y: u32) u16 {
    const bg = &ppu.bgLayer[layer];
    var adr: u32 = @as(u32, bg.tilemapAdr) +% (((y >> 3) & 0x1f) << 5) +% ((x >> 3) & 0x1f);
    if (x & 0x100 != 0 and bg.tilemapWider) adr +%= 0x400;
    if (y & 0x100 != 0 and bg.tilemapHigher) adr +%= if (bg.tilemapWider) 0x800 else 0x400;
    return ppu.vram[adr & 0x7fff];
}

fn tilemapPointersVram(ppu: *Ppu, bglayer: *BgLayer, y: u32) [2][*]const u16 {
    var sc_offs: u32 = @as(u32, bglayer.tilemapAdr) +% (((y >> 3) & 0x1f) << 5);
    if ((y & 0x100) != 0 and bglayer.tilemapHigher)
        sc_offs +%= if (bglayer.tilemapWider) 0x800 else 0x400;
    const wide: u32 = if (bglayer.tilemapWider) 0x400 else 0;
    return .{
        @ptrCast(&ppu.vram[sc_offs & 0x7fff]),
        @ptrCast(&ppu.vram[(sc_offs +% wide) & 0x7fff]),
    };
}

/// Draw a whole line of a 4bpp background layer into bgBuffers
fn PpuDrawBackground_4bpp(ppu: *Ppu, y_in: u32, sub: u1, layer: u32, zhi: PpuZbufType, zlo: PpuZbufType) void {
    const kPaletteShift = 6;
    if (!isScreenEnabled(ppu, sub, layer))
        return; // layer is completely hidden
    var win: PpuWindows = undefined;
    if (isScreenWindowed(ppu, sub, layer)) PpuWindows_Calc(&win, ppu, layer) else PpuWindows_Clear(&win, ppu, layer);
    const bglayer = &ppu.bgLayer[layer];
    const y = y_in +% bglayer.vScroll;
    const tps = tilemapPointers(ppu, bglayer, layer, y);
    const tileadr: i32 = bglayer.tileAdr;
    const tileadr1: i32 = tileadr + 7 - @as(i32, @intCast(y & 0x7));
    const tileadr0: i32 = tileadr + @as(i32, @intCast(y & 0x7));

    var windex: u32 = 0;
    while (windex < win.nr) : (windex += 1) {
        if (win.bits & (@as(u32, 1) << @intCast(windex)) != 0)
            continue; // layer is disabled for this window part
        var x: u32 = @bitCast(@as(i32, win.edges[windex]) +% @as(i32, bglayer.hScroll));
        var w: u32 = @bitCast(@as(i32, win.edges[windex + 1]) - @as(i32, win.edges[windex]));
        var dstz: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(win.edges[windex])..].ptr;
        var cursor = TileCursor.init(tps, x);

        // Handle clipped pixels on left side
        if (x & 7 != 0) {
            var curw: u32 = @intCast(intMin(@as(i32, @intCast(8 - (x & 7))), @bitCast(w)));
            w -= curw;
            const tile = cursor.cur();
            cursor.next();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            var bits = read4bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                if (tile & 0x4000 != 0) {
                    bits >>= @intCast(x & 7);
                    x +%= curw;
                    while (true) {
                        doPixel4bpp(0, bits, z, dstz);
                        bits >>= 1;
                        dstz += 1;
                        curw -= 1;
                        if (curw == 0) break;
                    }
                } else {
                    bits <<= @intCast(x & 7);
                    x +%= curw;
                    while (true) {
                        doPixel4bppHflip(0, bits, z, dstz);
                        bits <<= 1;
                        dstz += 1;
                        curw -= 1;
                        if (curw == 0) break;
                    }
                }
            } else {
                dstz += curw;
            }
        }
        // Handle full tiles in the middle
        while (w >= 8) {
            const tile = cursor.cur();
            cursor.next();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            const bits = read4bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                doTile(4, tile & 0x4000 != 0, bits, z, dstz);
            }
            dstz += 8;
            w -= 8;
        }
        // Handle remaining clipped part
        if (w != 0) {
            const tile = cursor.cur();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            var bits = read4bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                if (tile & 0x4000 != 0) {
                    while (true) {
                        doPixel4bpp(0, bits, z, dstz);
                        bits >>= 1;
                        dstz += 1;
                        w -= 1;
                        if (w == 0) break;
                    }
                } else {
                    while (true) {
                        doPixel4bppHflip(0, bits, z, dstz);
                        bits <<= 1;
                        dstz += 1;
                        w -= 1;
                        if (w == 0) break;
                    }
                }
            }
        }
    }
}

/// Draw a whole line of a 2bpp background layer into bgBuffers
fn PpuDrawBackground_2bpp(ppu: *Ppu, y_in: u32, sub: u1, layer: u32, zhi: PpuZbufType, zlo: PpuZbufType) void {
    const kPaletteShift = 8;
    if (!isScreenEnabled(ppu, sub, layer))
        return; // layer is completely hidden
    var win: PpuWindows = undefined;
    if (isScreenWindowed(ppu, sub, layer)) PpuWindows_Calc(&win, ppu, layer) else PpuWindows_Clear(&win, ppu, layer);
    const bglayer = &ppu.bgLayer[layer];
    const y = y_in +% bglayer.vScroll;
    const tps = tilemapPointers(ppu, bglayer, layer, y);
    const tileadr: i32 = bglayer.tileAdr;
    const tileadr1: i32 = tileadr + 7 - @as(i32, @intCast(y & 0x7));
    const tileadr0: i32 = tileadr + @as(i32, @intCast(y & 0x7));

    var windex: u32 = 0;
    while (windex < win.nr) : (windex += 1) {
        if (win.bits & (@as(u32, 1) << @intCast(windex)) != 0)
            continue; // layer is disabled for this window part
        var x: u32 = @bitCast(@as(i32, win.edges[windex]) +% @as(i32, bglayer.hScroll));
        var w: u32 = @bitCast(@as(i32, win.edges[windex + 1]) - @as(i32, win.edges[windex]));
        var dstz: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(win.edges[windex])..].ptr;
        var cursor = TileCursor.init(tps, x);

        // Handle clipped pixels on left side
        if (x & 7 != 0) {
            var curw: u32 = @intCast(intMin(@as(i32, @intCast(8 - (x & 7))), @bitCast(w)));
            w -= curw;
            const tile = cursor.cur();
            cursor.next();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            var bits = read2bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                if (tile & 0x4000 != 0) {
                    bits >>= @intCast(x & 7);
                    x +%= curw;
                    while (true) {
                        doPixel2bpp(0, bits, z, dstz);
                        bits >>= 1;
                        dstz += 1;
                        curw -= 1;
                        if (curw == 0) break;
                    }
                } else {
                    bits <<= @intCast(x & 7);
                    x +%= curw;
                    while (true) {
                        doPixel2bppHflip(0, bits, z, dstz);
                        bits <<= 1;
                        dstz += 1;
                        curw -= 1;
                        if (curw == 0) break;
                    }
                }
            } else {
                dstz += curw;
            }
        }
        // Handle full tiles in the middle
        while (w >= 8) {
            const tile = cursor.cur();
            cursor.next();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            const bits = read2bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                doTile(2, tile & 0x4000 != 0, bits, z, dstz);
            }
            dstz += 8;
            w -= 8;
        }
        // Handle remaining clipped part
        if (w != 0) {
            const tile = cursor.cur();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            var z = if (tile & 0x2000 != 0) zhi else zlo;
            var bits = read2bppBits(ppu, ta, tile & 0x3ff);
            if (bits != 0) {
                z +%= @truncate((tile & 0x1c00) >> kPaletteShift);
                if (tile & 0x4000 != 0) {
                    while (true) {
                        doPixel2bpp(0, bits, z, dstz);
                        bits >>= 1;
                        dstz += 1;
                        w -= 1;
                        if (w == 0) break;
                    }
                } else {
                    while (true) {
                        doPixel2bppHflip(0, bits, z, dstz);
                        bits <<= 1;
                        dstz += 1;
                        w -= 1;
                        if (w == 0) break;
                    }
                }
            }
        }
    }
    if (layer == 2) drawHudExtra(ppu, y_in, sub, &win, zhi, zlo);
}

/// Draw a whole line of a background layer into bgBuffers, with mosaic applied.
/// bpp picks the tile format; the two share everything but the bit extraction.
fn drawBackgroundMosaic(
    ppu: *Ppu,
    comptime bpp: u3,
    y_in: u32,
    sub: u1,
    layer: u32,
    zhi: PpuZbufType,
    zlo: PpuZbufType,
) void {
    const kPaletteShift = if (bpp == 4) 6 else 8;
    if (!isScreenEnabled(ppu, sub, layer))
        return; // layer is completely hidden
    var win: PpuWindows = undefined;
    if (isScreenWindowed(ppu, sub, layer)) PpuWindows_Calc(&win, ppu, layer) else PpuWindows_Clear(&win, ppu, layer);
    const bglayer = &ppu.bgLayer[layer];
    const y = @as(u32, ppu.mosaicModulo[y_in & 0x1ff]) +% bglayer.vScroll;
    const tps = tilemapPointers(ppu, bglayer, layer, y);
    const tileadr: i32 = bglayer.tileAdr;
    const tileadr1: i32 = tileadr + 7 - @as(i32, @intCast(y & 0x7));
    const tileadr0: i32 = tileadr + @as(i32, @intCast(y & 0x7));

    var windex: u32 = 0;
    while (windex < win.nr) : (windex += 1) {
        if (win.bits & (@as(u32, 1) << @intCast(windex)) != 0)
            continue; // layer is disabled for this window part
        const sx = win.edges[windex];
        var dstz: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(sx)..].ptr;
        const dstz_end: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(win.edges[windex + 1])..].ptr;
        var x: u32 = @bitCast(@as(i32, sx) +% @as(i32, bglayer.hScroll));
        var cursor = TileCursor.init(tps, x);
        x &= 7;
        var w: i32 = @as(i32, ppu.mosaicSize) - (@as(i32, sx) - mosaicBlockStart(ppu, @as(i32, sx)));
        while (true) {
            const remaining: i32 = @intCast((@intFromPtr(dstz_end) - @intFromPtr(dstz)) / 2);
            w = intMin(w, remaining);
            const tile = cursor.cur();
            const ta = if (tile & 0x8000 != 0) tileadr1 else tileadr0;
            const z = if (tile & 0x2000 != 0) zhi else zlo;
            var bits = if (bpp == 4) read4bppBits(ppu, ta, tile & 0x3ff) else read2bppBits(ppu, ta, tile & 0x3ff);
            var pixel: u32 = undefined;
            if (tile & 0x4000 != 0) {
                bits >>= @intCast(x);
                pixel = if (bpp == 4)
                    ((bits & 1) | ((bits >> 7) & 2) | ((bits >> 14) & 4) | ((bits >> 21) & 8))
                else
                    ((bits & 1) | ((bits >> 7) & 2));
            } else {
                bits <<= @intCast(x);
                pixel = if (bpp == 4)
                    (((bits >> 7) & 1) | ((bits >> 14) & 2) | ((bits >> 21) & 4) | ((bits >> 28) & 8))
                else
                    (((bits >> 7) & 1) | ((bits >> 14) & 2));
            }
            if (pixel != 0) {
                pixel += (tile & 0x1c00) >> kPaletteShift;
                var i: i32 = 0;
                while (i != w) : (i += 1) {
                    const at: usize = @intCast(i);
                    if (z > dstz[at])
                        dstz[at] = @as(PpuZbufType, @truncate(pixel)) +% z;
                }
            }
            dstz += @intCast(w);
            x +%= @intCast(w);
            while (x >= 8) : (x -= 8)
                cursor.next();
            w = ppu.mosaicSize;
            if (dstz == dstz_end) break;
        }
    }
}

fn PpuDrawSprites(ppu: *Ppu, y: u32, sub: u1, clear_backdrop: bool) void {
    _ = y;
    const layer = 4;
    if (!isScreenEnabled(ppu, sub, layer))
        return; // layer is completely hidden
    var win: PpuWindows = undefined;
    if (isScreenWindowed(ppu, sub, layer)) PpuWindows_Calc(&win, ppu, layer) else PpuWindows_Clear(&win, ppu, layer);
    var windex: u32 = 0;
    while (windex < win.nr) : (windex += 1) {
        if (win.bits & (@as(u32, 1) << @intCast(windex)) != 0)
            continue; // layer is disabled for this window part
        const left = win.edges[windex];
        const width: usize = @intCast(@as(i32, win.edges[windex + 1]) - @as(i32, left));
        const src = ppu.objBuffer.data[bufIndex(left)..];
        const dst = ppu.bgBuffers[sub].data[bufIndex(left)..];
        if (clear_backdrop) {
            @memcpy(dst[0..width], src[0..width]);
        } else {
            for (0..width) |i| {
                if (src[i] > dst[i])
                    dst[i] = src[i];
            }
        }
    }
}

/// expand 13-bit values to signed values
fn expand13(v: i16) i32 {
    return @as(i32, @as(i16, @bitCast(@as(u16, @bitCast(v)) << 3))) >> 3;
}

/// Assumes it's drawn on an empty backdrop
fn PpuDrawBackground_mode7(ppu: *Ppu, y_in: u32, sub: u1, z: PpuZbufType) void {
    const layer = 0;
    if (!isScreenEnabled(ppu, sub, layer))
        return; // layer is completely hidden
    var win: PpuWindows = undefined;
    if (isScreenWindowed(ppu, sub, layer)) PpuWindows_Calc(&win, ppu, layer) else PpuWindows_Clear(&win, ppu, layer);

    const hScroll = expand13(ppu.m7matrix[6]);
    const vScroll = expand13(ppu.m7matrix[7]);
    const xCenter = expand13(ppu.m7matrix[4]);
    const yCenter = expand13(ppu.m7matrix[5]);
    var clippedH = hScroll - xCenter;
    var clippedV = vScroll - yCenter;
    clippedH = if (clippedH & 0x2000 != 0) (clippedH | ~@as(i32, 1023)) else (clippedH & 1023);
    clippedV = if (clippedV & 0x2000 != 0) (clippedV | ~@as(i32, 1023)) else (clippedV & 1023);
    const mosaic_enabled = isMosaicEnabled(ppu, 0);
    const y: u32 = if (mosaic_enabled) ppu.mosaicModulo[y_in & 0x1ff] else y_in;
    const ry: i32 = if (ppu.m7yFlip) 255 - @as(i32, @intCast(y)) else @intCast(y);
    const m7startX: u32 = @bitCast((@as(i32, ppu.m7matrix[0]) * clippedH & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[1]) * ry & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[1]) * clippedV & ~@as(i32, 63)) + (xCenter << 8));
    const m7startY: u32 = @bitCast((@as(i32, ppu.m7matrix[2]) * clippedH & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[3]) * ry & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[3]) * clippedV & ~@as(i32, 63)) + (yCenter << 8));

    var windex: u32 = 0;
    while (windex < win.nr) : (windex += 1) {
        if (win.bits & (@as(u32, 1) << @intCast(windex)) != 0)
            continue; // layer is disabled for this window part
        const x = win.edges[windex];
        var dstz: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(x)..].ptr;
        const dstz_end: [*]PpuZbufType = ppu.bgBuffers[sub].data[bufIndex(win.edges[windex + 1])..].ptr;
        const rx: i32 = if (ppu.m7xFlip) 255 - @as(i32, x) else @as(i32, x);
        var xpos: u32 = m7startX +% @as(u32, @bitCast(@as(i32, ppu.m7matrix[0]) * rx));
        var ypos: u32 = m7startY +% @as(u32, @bitCast(@as(i32, ppu.m7matrix[2]) * rx));
        const dx: u32 = if (ppu.m7xFlip)
            @bitCast(-@as(i32, ppu.m7matrix[0]))
        else
            @bitCast(@as(i32, ppu.m7matrix[0]));
        const dy: u32 = if (ppu.m7xFlip)
            @bitCast(-@as(i32, ppu.m7matrix[2]))
        else
            @bitCast(@as(i32, ppu.m7matrix[2]));
        const outside_value: u32 = if (ppu.m7largeField) 0x3ffff else 0xffffffff;
        const char_fill = ppu.m7charFill;
        if (mosaic_enabled) {
            var w: i32 = @as(i32, ppu.mosaicSize) - (@as(i32, x) - mosaicBlockStart(ppu, @as(i32, x)));
            while (true) {
                const remaining: i32 = @intCast((@intFromPtr(dstz_end) - @intFromPtr(dstz)) / 2);
                w = intMin(w, remaining);
                skip: {
                    var tile: u32 = 0;
                    if ((xpos | ypos) > outside_value) {
                        if (!char_fill) break :skip;
                    } else {
                        tile = vramAt(ppu, (ypos >> 11 & 0x7f) * 128 + (xpos >> 11 & 0x7f)) & 0xff;
                    }
                    const pixel: u8 = @truncate(vramAt(ppu, tile * 64 + (ypos >> 8 & 7) * 8 + (xpos >> 8 & 7)) >> 8);
                    if (pixel != 0) {
                        var i: i32 = 0;
                        while (i != w) : (i += 1)
                            dstz[@intCast(i)] = @as(PpuZbufType, pixel) +% z;
                    }
                }
                xpos +%= dx *% @as(u32, @bitCast(w));
                ypos +%= dy *% @as(u32, @bitCast(w));
                dstz += @intCast(w);
                w = ppu.mosaicSize;
                if (dstz == dstz_end) break;
            }
        } else {
            while (true) {
                skip: {
                    var tile: u32 = 0;
                    if ((xpos | ypos) > outside_value) {
                        if (!char_fill) break :skip;
                    } else {
                        tile = vramAt(ppu, (ypos >> 11 & 0x7f) * 128 + (xpos >> 11 & 0x7f)) & 0xff;
                    }
                    const pixel: u8 = @truncate(vramAt(ppu, tile * 64 + (ypos >> 8 & 7) * 8 + (xpos >> 8 & 7)) >> 8);
                    if (pixel != 0)
                        dstz[0] = @as(PpuZbufType, pixel) +% z;
                }
                xpos +%= dx;
                ypos +%= dy;
                dstz += 1;
                if (dstz == dstz_end) break;
            }
        }
    }
}

pub export fn PpuSetMode7PerspectiveCorrection(ppu: *Ppu, low: c_int, high: c_int) callconv(.c) void {
    ppu.mode7PerspectiveLow = if (low != 0) 1.0 / @as(f32, @floatFromInt(low)) else 0.0;
    ppu.mode7PerspectiveHigh = 1.0 / @as(f32, @floatFromInt(high));
}

pub export fn PpuSetExtraSideSpace(ppu: *Ppu, left: c_int, right: c_int, bottom: c_int) callconv(.c) void {
    ppu.extraLeftCur = @truncate(uintMin(@bitCast(left), ppu.extraLeftRight));
    ppu.extraRightCur = @truncate(uintMin(@bitCast(right), ppu.extraLeftRight));
    ppu.extraBottomCur = @truncate(uintMin(@bitCast(bottom), 16));
}

fn floatInterpolate(x: f32, xmin: f32, xmax: f32, ymin: f32, ymax: f32) f32 {
    return ymin + (ymax - ymin) * (x - xmin) * (1.0 / (xmax - xmin));
}

fn writePixel32(dst: [*]u8, value: u32) void {
    @as(*align(1) u32, @ptrCast(dst)).* = value;
}

/// Upsampled version of mode7 rendering. Draws everything in 4x the normal
/// resolution. Draws directly to the pixel buffer and bypasses any math, and
/// supports only a subset of the normal features (all that zelda needs)
fn PpuDrawMode7Upsampled(ppu: *Ppu, y: u32) void {
    const xCenter: u32 = @bitCast(expand13(ppu.m7matrix[4]));
    const yCenter: u32 = @bitCast(expand13(ppu.m7matrix[5]));
    const clippedH: u32 = @bitCast(expand13(ppu.m7matrix[6]) - @as(i32, @bitCast(xCenter)));
    const clippedV: u32 = @bitCast(expand13(ppu.m7matrix[7]) - @as(i32, @bitCast(yCenter)));
    var m0v: [4]i32 = undefined;
    if (@as(u32, @bitCast(ppu.mode7PerspectiveLow)) == 0) {
        m0v = @splat(@as(i32, ppu.m7matrix[0]) << 12);
    } else {
        const kInterpolateOffsets = [4]f32{ -1, -1 + 0.25, -1 + 0.5, -1 + 0.75 };
        for (0..4) |i| {
            const at = @as(f32, @floatFromInt(y)) + kInterpolateOffsets[i];
            m0v[i] = @intFromFloat(4096.0 / floatInterpolate(at, 0, 223, ppu.mode7PerspectiveLow, ppu.mode7PerspectiveHigh));
        }
    }
    const pitch = ppu.renderPitch;
    const render_buffer_ptr = ppu.renderBuffer.? + (y - 1) * 4 * pitch;
    const dst_start = render_buffer_ptr + @as(usize, ppu.extraLeftRight - ppu.extraLeftCur) * 16;
    const draw_width: usize = 256 + @as(usize, ppu.extraLeftCur) + @as(usize, ppu.extraRightCur);
    var dst_curline = dst_start;
    const m1: u32 = @bitCast(@as(i32, ppu.m7matrix[1]) << 12); // xpos increment per vert movement
    const m2: u32 = @bitCast(@as(i32, ppu.m7matrix[2]) << 12); // ypos increment per horiz movement
    for (0..4) |j| {
        const m0: u32 = @bitCast(m0v[j]);
        const m3: u32 = m0;
        var xpos: u32 = m0 *% clippedH +% m1 *% (clippedV +% y) +% (xCenter << 20);
        var ypos: u32 = m2 *% clippedH +% m3 *% (clippedV +% y) +% (yCenter << 20);

        xpos -%= (m0 +% m1) >> 1;
        ypos -%= (m2 +% m3) >> 1;
        var xcur: u32 = (xpos << 2) +% @as(u32, @intCast(j)) *% m1;
        var ycur: u32 = (ypos << 2) +% @as(u32, @intCast(j)) *% m3;

        xcur -%= @as(u32, ppu.extraLeftCur) *% 4 *% m0;
        ycur -%= @as(u32, ppu.extraLeftCur) *% 4 *% m2;

        var dst = dst_curline;
        const dst_end = dst_curline + draw_width * 16;

        while (dst != dst_end) {
            inline for (0..4) |_| {
                const tile: u32 = vramAt(ppu, (ycur >> 25 & 0x7f) * 128 + (xcur >> 25 & 0x7f)) & 0xff;
                var pixel: u32 = vramAt(ppu, tile * 64 + (ycur >> 22 & 7) * 8 + (xcur >> 22 & 7)) >> 8;
                pixel = if (xcur & 0x80000000 != 0) 0 else pixel;
                const color = ppu.colorMapRgb[pixel];
                writePixel32(dst, if (ppu.halfColor) (color & 0xfefefe) >> 1 else color);
                xcur +%= m0;
                ycur +%= m2;
                dst += 4;
            }
        }

        dst_curline += pitch;
    }

    if (ppu.lineHasSprites) {
        var dst = dst_start;
        const pixels = ppu.objBuffer.data[kPpuExtraLeftRight - @as(usize, ppu.extraLeftCur) ..];
        for (0..draw_width) |i| {
            const pixel: u32 = pixels[i] & 0xff;
            if (pixel != 0) {
                const color = ppu.colorMapRgb[pixel];
                inline for (0..4) |row| {
                    const line_dst = dst + pitch * row;
                    inline for (0..4) |col|
                        writePixel32(line_dst + col * 4, color);
                }
            }
            dst += 16;
        }
    }

    if (ppu.extraLeftRight - ppu.extraLeftCur != 0) {
        const n = 4 * 4 * @as(usize, ppu.extraLeftRight - ppu.extraLeftCur);
        for (0..4) |i|
            @memset((render_buffer_ptr + pitch * i)[0..n], 0);
    }
    if (ppu.extraLeftRight - ppu.extraRightCur != 0) {
        const n = 4 * 4 * @as(usize, ppu.extraLeftRight - ppu.extraRightCur);
        const off = (256 + @as(usize, ppu.extraLeftRight) * 2 - @as(usize, ppu.extraLeftRight - ppu.extraRightCur)) * 4 * 4;
        for (0..4) |i|
            @memset((render_buffer_ptr + pitch * i + off)[0..n], 0);
    }
}

// Top 4 bits contain the prio level, and bottom 4 bits the layer type.
// spritePrioToPrio can be used to convert from obj prio to this prio.
//  15: BG3 tiles with priority 1 if bit 3 of $2105 is set
//  14: Sprites with priority 3 (4 * sprite_prio + 2)
//  12: BG1 tiles with priority 1
//  11: BG2 tiles with priority 1
//  10: Sprites with priority 2 (4 * sprite_prio + 2)
//  8: BG1 tiles with priority 0
//  7: BG2 tiles with priority 0
//  6: Sprites with priority 1 (4 * sprite_prio + 2)
//  3: BG3 tiles with priority 1 if bit 3 of $2105 is clear
//  2: Sprites with priority 0 (4 * sprite_prio + 2)
//  1: BG3 tiles with priority 0
//  0: backdrop
// ------------------------------------------------------------ widescreen HUD

/// The HUD spread out to a widescreen frame's edges. BG3 carries the HUD in
/// its top rows, and it's only 256 pixels wide, so in widescreen it sits in
/// the middle with the margins empty on both sides. While this is on for a
/// PPU, the HUD's lines leave BG3 out of the picture and paint it back on
/// afterwards split in two: everything left of `split` moved left by
/// `shift`, the rest moved right by it. The game's own state is never
/// touched, only the pixels, so nothing about how it plays changes.
///
/// It lives here rather than in the Ppu struct, whose layout is pinned, and
/// names the PPU it's for, so a separate console (a whole ROM run on its
/// own) never sees it. The game turns it on each frame only while the HUD is on screen.
pub const HudSplit = struct {
    ppu: ?*const Ppu = null,
    /// The BG3 lines the HUD covers (tilemap rows 2 to 7), top inclusive,
    /// bottom exclusive, in the tilemap rather than on screen: the item
    /// menu scrolls BG3 to slide in from above, and the HUD slides down the
    /// screen ahead of it, still split. With no scroll, line N is on screen
    /// row N - 1: the SNES starts drawing at line 1.
    top: u32 = 16,
    bottom: u32 = 64,
    split: i32 = 160,
    shift: i32 = 0,
    /// Room made inside the left half: from `gap_at` to `split` moves
    /// `gap` pixels less far left, so something can sit between. The second
    /// item's box goes there, between the item box and the counters.
    gap_at: i32 = 64,
    gap: i32 = 0,
};

pub var g_hud_split: HudSplit = .{};

/// Extra BG3 tiles the game adds to the HUD, placed to the pixel rather than
/// on the tilemap's grid: the second item's box. Drawn as part of BG3, with
/// its priority, windows and scroll, so everything that hides or dims the HUD
/// - fades, the closing circle, windows, brightness - does the same to them.
/// `y` is the BG3 line of the tile's top; `x` is the screen x, or with
/// `beside`, where it goes in a split HUD's frame, left of the counters.
pub const HudTile = struct { x: i16, y: i16, word: u16, beside: bool = false };

pub const HudExtra = struct {
    ppu: ?*const Ppu = null,
    tiles: [32]HudTile = undefined,
    n: usize = 0,

    pub fn add(self: *HudExtra, t: HudTile) void {
        if (self.n < self.tiles.len) {
            self.tiles[self.n] = t;
            self.n += 1;
        }
    }
};

pub var g_hud_extra: HudExtra = .{};

/// One of an extra tile's pixels on a BG3 line, as a z-buffer value (its
/// priority, palette and color), or null where it's see-through.
fn hudTilePixel(ppu: *Ppu, t: HudTile, bg_line: u32, col: u32, zhi: PpuZbufType, zlo: PpuZbufType) ?PpuZbufType {
    const r: i32 = @as(i32, @intCast(bg_line)) - t.y;
    if (r < 0 or r > 7) return null;
    const row: i32 = if (t.word & 0x8000 != 0) 7 - r else r;
    const bits = read2bppBits(ppu, @as(i32, ppu.bgLayer[2].tileAdr) + row, t.word & 0x3ff);
    const i: u5 = @intCast(if (t.word & 0x4000 != 0) col else 7 - col);
    const pixel = ((bits >> i) & 1) | ((bits >> (7 + i)) & 2);
    if (pixel == 0) return null;
    const z: PpuZbufType = (if (t.word & 0x2000 != 0) zhi else zlo) +% @as(PpuZbufType, @truncate((t.word & 0x1c00) >> 8));
    return z +% @as(PpuZbufType, @truncate(pixel));
}

/// Whether BG3's windows let it show at screen x.
fn bg3WindowAllows(win: *const PpuWindows, x: i32) bool {
    var i: u32 = 0;
    while (i < win.nr) : (i += 1) {
        if (x >= win.edges[i] and x < win.edges[i + 1]) return win.bits & (@as(u32, 1) << @intCast(i)) == 0;
    }
    return false;
}

fn hudBgLine(ppu: *const Ppu, line: u32) u32 {
    const bg = &ppu.bgLayer[2];
    const mask: u32 = if (bg.tilemapHigher) 0x1ff else 0xff;
    return (line +% bg.vScroll) & mask;
}

/// The extra tiles in place on the tilemap's grid, drawn into BG3's line
/// with everything else of BG3's.
fn drawHudExtra(ppu: *Ppu, line: u32, sub: u1, win: *const PpuWindows, zhi: PpuZbufType, zlo: PpuZbufType) void {
    const e = &g_hud_extra;
    if (e.ppu != ppu or e.n == 0 or ppu.bgLayer[2].hScroll != 0) return;
    const bg_line = hudBgLine(ppu, line);
    for (e.tiles[0..e.n]) |t| {
        if (t.beside) continue;
        for (0..8) |c| {
            const x: i32 = t.x + @as(i32, @intCast(c));
            if (x < 0 or x >= 256 or !bg3WindowAllows(win, x)) continue;
            const v = hudTilePixel(ppu, t, bg_line, @intCast(c), zhi, zlo) orelse continue;
            const dst = &ppu.bgBuffers[sub].data[bufIndex(@intCast(x))];
            if (v & 0xff00 >= dst.* & 0xff00) dst.* = v;
        }
    }
}

/// The extra tiles that go beside the item box in a split HUD, painted
/// straight onto the finished line in the frame's own coordinates.
fn drawHudExtraBeside(ppu: *Ppu, line: u32, dst_org: [*]u8) void {
    const e = &g_hud_extra;
    if (e.ppu != ppu or e.n == 0 or !isScreenEnabled(ppu, 0, 2)) return;
    const bg_line = hudBgLine(ppu, line);
    const width: i32 = 256 + 2 * @as(i32, ppu.extraLeftRight);
    for (e.tiles[0..e.n]) |t| {
        if (!t.beside) continue;
        for (0..8) |c| {
            const x: i32 = t.x + @as(i32, @intCast(c));
            if (x < 0 or x >= width or hudSplitHidden(ppu, x - @as(i32, ppu.extraLeftRight))) continue;
            const v = hudTilePixel(ppu, t, bg_line, @intCast(c), 0xf200, 0x1200) orelse continue;
            const color: u32 = ppu.cgram[v & 0xff];
            unlight(@intCast(x));
            writePixel32(dst_org + @as(usize, @intCast(x)) * 4, @as(u32, ppu.brightnessMult[color & 0x1f]) << 16 |
                @as(u32, ppu.brightnessMult[(color >> 5) & 0x1f]) << 8 |
                ppu.brightnessMult[(color >> 10) & 0x1f]);
        }
    }
}

/// Whether the line being drawn (1-based, as ppu_runLine counts them) is a
/// HUD line to split.
fn hudSplitLine(ppu: *const Ppu, line: u32) bool {
    const s = g_hud_split;
    if (s.ppu != ppu or s.shift == 0 or ppu.mode != 1) return false;
    // Sideways scroll means BG3 is showing something other than the HUD.
    const bg = &ppu.bgLayer[2];
    if (bg.hScroll != 0) return false;
    const mask: u32 = if (bg.tilemapHigher) 0x1ff else 0xff;
    const bg_line = (line +% bg.vScroll) & mask;
    return bg_line >= s.top and bg_line < s.bottom;
}

/// Paints the line's BG3 onto the finished line, split and moved out.
fn drawHudSplit(ppu: *Ppu, y: u32, dst_org: [*]u8) void {
    const s = g_hud_split;
    clearBackdrop(&ppu.bgBuffers[0]);
    // Drawn without BG3's windows, which are tested where each piece lands.
    const windowed = ppu.screenWindowed[0];
    ppu.screenWindowed[0] &= ~@as(u8, 1 << 2);
    PpuDrawBackground_2bpp(ppu, y, 0, 2, 0xf200, 0x1200);
    ppu.screenWindowed[0] = windowed;
    const width: i32 = 256 + 2 * @as(i32, ppu.extraLeftRight);
    var x: i32 = 0;
    while (x < 256) : (x += 1) {
        const v = ppu.bgBuffers[0].data[bufIndex(@intCast(x))];
        if (v & 0xff == 0) continue; // see-through
        const color: u32 = ppu.cgram[v & 0xff];
        const move = if (x >= s.split) s.shift else if (x >= s.gap_at) s.gap - s.shift else -s.shift;
        const out = x + @as(i32, ppu.extraLeftRight) + move;
        if (out < 0 or out >= width or hudSplitHidden(ppu, x + move)) continue;
        unlight(@intCast(out));
        writePixel32(dst_org + @as(usize, @intCast(out)) * 4, @as(u32, ppu.brightnessMult[color & 0x1f]) << 16 |
            @as(u32, ppu.brightnessMult[(color >> 5) & 0x1f]) << 8 |
            ppu.brightnessMult[(color >> 10) & 0x1f]);
    }
    drawHudExtraBeside(ppu, y, dst_org);
}

fn PpuDrawBackgrounds(ppu: *Ppu, y: u32, sub: u1) void {
    // On a HUD line being split, BG3 is painted on at the end instead.
    const skip_bg3 = hudSplitLine(ppu, y);
    if (ppu.mode == 1) {
        if (ppu.lineHasSprites)
            PpuDrawSprites(ppu, y, sub, true);

        if (isMosaicEnabled(ppu, 0))
            drawBackgroundMosaic(ppu, 4, y, sub, 0, 0xc000, 0x8000)
        else
            PpuDrawBackground_4bpp(ppu, y, sub, 0, 0xc000, 0x8000);

        if (isMosaicEnabled(ppu, 1))
            drawBackgroundMosaic(ppu, 4, y, sub, 1, 0xb100, 0x7100)
        else
            PpuDrawBackground_4bpp(ppu, y, sub, 1, 0xb100, 0x7100);

        if (skip_bg3) {} else if (isMosaicEnabled(ppu, 2))
            drawBackgroundMosaic(ppu, 2, y, sub, 2, 0xf200, 0x1200)
        else
            PpuDrawBackground_2bpp(ppu, y, sub, 2, 0xf200, 0x1200);
    } else {
        // mode 7
        PpuDrawBackground_mode7(ppu, y, sub, 0xc000);
        if (ppu.lineHasSprites)
            PpuDrawSprites(ppu, y, sub, false);
    }
}

const kCwBitsMod = [8]u8{
    0x00, 0xff, 0xff, 0x00,
    0xff, 0x00, 0xff, 0x00,
};

const MathHow = struct { layers: u8, sub: bool, subtract: bool, half: bool, clip: u16, fixed: u16 };

/// Eight pixels of a line with color math, at full brightness: what the
/// loop in PpuDrawWholeLine makes of each, all at once.
inline fn mathTile(how: MathHow, cgram: *const [0x100]u16, main: *const [8]PpuZbufType, sub: *const [8]PpuZbufType) [8]u32 {
    const V = @Vector(8, u16);
    const all = struct {
        inline fn f(v: u16) V {
            return @splat(v);
        }
    }.f;
    var c0: [8]u16 = undefined;
    for (&c0, main) |*c, v| c.* = cgram[v & 0xff];
    const m: V = main.*;
    const color: V = c0;
    const on = (all(how.layers) >> @as(@Vector(8, u4), @truncate(m >> all(8)))) & all(1) != all(0);
    var other = all(how.fixed);
    var half = if (how.half) on else on & @as(@Vector(8, bool), @splat(false));
    if (how.sub) {
        var c1: [8]u16 = undefined;
        for (&c1, sub) |*c, v| c.* = cgram[v & 0xff];
        const there = @as(V, sub.*) & all(0xff) != all(0);
        other = @select(u16, there, @as(V, c1), other);
        // Not halved over the subscreen's backdrop.
        half = half & there;
    }
    var out: [3]V = undefined;
    inline for (&out, .{ 0, 5, 10 }) |*to, shift| {
        const a = (color >> all(shift)) & all(how.clip);
        const b = @select(u16, on, (other >> all(shift)) & all(0x1f), all(0));
        const sum = if (how.subtract) a -| b else a + b;
        const v = @select(u16, half, sum >> all(1), @min(sum, all(31)));
        to.* = v << all(3) | v >> all(2);
    }
    return @as(@Vector(8, u32), out[0]) << @as(@Vector(8, u5), @splat(16)) | @as(@Vector(8, u32), out[1] << all(8) | out[2]);
}

/// The palette as it's shown, the brightness in it, worked out again only
/// when either's changed since the last line.
const ShownPalette = struct {
    cgram: [0x100]u16 = @splat(0),
    brightness: [32]u8 = @splat(0),
    rgb: [0x100]u32 = @splat(0),

    fn of(self: *ShownPalette, ppu: *const Ppu) *const [0x100]u32 {
        if (!std.mem.eql(u16, &self.cgram, &ppu.cgram) or !std.mem.eql(u8, &self.brightness, ppu.brightnessMult[0..32])) {
            self.cgram = ppu.cgram;
            self.brightness = ppu.brightnessMult[0..32].*;
            for (&self.rgb, self.cgram) |*to, color| {
                to.* = @as(u32, self.brightness[color & 0x1f]) << 16 |
                    @as(u32, self.brightness[(color >> 5) & 0x1f]) << 8 |
                    self.brightness[(color >> 10) & 0x1f];
            }
        }
        return &self.rgb;
    }
};
var g_shown: ShownPalette = .{};
/// What a color window clips to: black, whatever the pixel.
const kClipped: [0x100]u32 = @splat(0);

fn PpuDrawWholeLine(ppu: *Ppu, y: u32) void {
    const row: usize = y - 1;
    // The mask starts each frame clear (the light pass sees to that), so a
    // line that marks nothing needs nothing doing to it.
    g_light_row = if (g_light_mask) |m| m.mask + row * m.pitch else null;
    defer g_light_row = null;
    if (ppu.forcedBlank) {
        const n = 4 * (256 + @as(usize, ppu.extraLeftRight) * 2);
        @memset(ppu.renderBuffer.?[row * ppu.renderPitch ..][0..n], 0);
        return;
    }

    if (ppu.mode == 7 and (ppu.renderFlags & kPpuRenderFlags_4x4Mode7) != 0) {
        PpuDrawMode7Upsampled(ppu, y);
        return;
    }

    // Default background is backdrop
    clearBackdrop(&ppu.bgBuffers[0]);

    // Render main screen
    PpuDrawBackgrounds(ppu, y, 0);

    // The 6:th bit is automatically zero, math is never applied to the first half of the sprites.
    const math_enabled: u32 = ppu.mathEnabled;

    // A dark room's darkness is subtractive math: with dynamic lighting on,
    // the line skips it and marks where it would have gone (g_light_mask).
    // Its subscreen, the lantern's light picture, isn't needed then.
    const relight = g_light_row != null and g_light_mask.?.dark and ppu.subtractColor;

    // Render also the subscreen?
    var rendered_subscreen = false;
    if (ppu.preventMathMode != 3 and ppu.addSubscreen and math_enabled != 0 and !relight) {
        clearBackdrop(&ppu.bgBuffers[1]);
        if (ppu.screenEnabled[1] != 0) {
            PpuDrawBackgrounds(ppu, y, 1);
            rendered_subscreen = true;
        }
    }

    // Color window affects the drawing mode in each region
    var cwin: PpuWindows = undefined;
    PpuWindows_Calc(&cwin, ppu, 5);
    var cw_clip_math: u32 = ((cwin.bits & kCwBitsMod[ppu.clipMode]) ^ kCwBitsMod[ppu.clipMode + 4]) |
        @as(u32, (cwin.bits & kCwBitsMod[ppu.preventMathMode]) ^ kCwBitsMod[ppu.preventMathMode + 4]) << 8;

    const dst_org: [*]u8 = ppu.renderBuffer.? + row * ppu.renderPitch;
    var dst: [*]u8 = dst_org + @as(usize, ppu.extraLeftRight - ppu.extraLeftCur) * 4;

    if (g_light_mask) |m| if (m.layers) |layers| {
        const lr = layers + row * m.pitch;
        const x0: usize = ppu.extraLeftRight - ppu.extraLeftCur;
        const first = bufIndex(cwin.edges[0]);
        const n = bufIndex(cwin.edges[cwin.nr]) - first;
        const main = ppu.bgBuffers[0].data[first..][0..n];
        const to = lr[x0..][0..n];
        const sub = ppu.bgBuffers[1].data[first..][0..n];
        // The compiler won't do these several at a time unasked.
        const V = @Vector(16, u16);
        const ones: V = @splat(0xf);
        const eight: @Vector(16, u4) = @splat(8);
        const four: @Vector(16, u4) = @splat(4);
        var k: usize = 0;
        while (k + 16 <= n) : (k += 16) {
            const m0 = (@as(V, main[k..][0..16].*) >> eight) & ones;
            const m1 = if (rendered_subscreen) (@as(V, sub[k..][0..16].*) >> four) & (ones << four) else ones << four;
            to[k..][0..16].* = @as(@Vector(16, u8), @truncate(m0 | m1));
        }
        while (k < n) : (k += 1) {
            const m1: u16 = if (rendered_subscreen) (sub[k] >> 4) & 0xf0 else 0xf0;
            to[k] = @truncate(((main[k] >> 8) & 0xf) | m1);
        }
    };

    // Outside a dark room, the mask is just the scene, everything but the
    // HUD on BG3; the line's drawn as it always is.
    if (g_light_row) |lit_row| if (!g_light_mask.?.dark) {
        const first = bufIndex(cwin.edges[0]);
        const x0: usize = ppu.extraLeftRight - ppu.extraLeftCur;
        const n = bufIndex(cwin.edges[cwin.nr]) - first;
        const to = lit_row[x0..][0..n];
        const main = ppu.bgBuffers[0].data[first..][0..n];
        const V = @Vector(16, u16);
        var k: usize = 0;
        while (k + 16 <= n) : (k += 16) {
            const on = @as(V, main[k..][0..16].*) & @as(V, @splat(0xf00)) != @as(V, @splat(0x200));
            to[k..][0..16].* = @as(@Vector(16, u8), @intFromBool(on));
        }
        while (k < n) : (k += 1) to[k] = @intFromBool(main[k] & 0xf00 != 0x200);
    };

    const palette = g_shown.of(ppu);
    var windex: u32 = 0;
    while (true) {
        const left: usize = bufIndex(cwin.edges[windex]);
        const right: usize = bufIndex(cwin.edges[windex + 1]);
        // If clip is set, then zero out the rgb values from the main screen.
        const clip_color_mask: u32 = if (cw_clip_math & 1 != 0) 0x1f else 0;
        const shown = if (cw_clip_math & 1 != 0) palette else &kClipped;
        const math_enabled_cur: u32 = if (cw_clip_math & 0x100 != 0) math_enabled else 0;
        const fixed_color: u32 = ppu.fixedColorR | @as(u32, ppu.fixedColorG) << 5 | @as(u32, ppu.fixedColorB) << 10;
        if (math_enabled_cur == 0 or (fixed_color == 0 and !ppu.halfColor and !rendered_subscreen)) {
            // Math is disabled (or has no effect), so can avoid the per-pixel maths check
            for (ppu.bgBuffers[0].data[left..right]) |v| {
                writePixel32(dst, shown[v & 0xff]);
                dst += 4;
            }
        } else if (relight) {
            // As above, but noting each pixel the math would have darkened.
            const lit_row = g_light_row.?;
            var x: usize = (@intFromPtr(dst) - @intFromPtr(dst_org)) / 4;
            for (left..right) |i| {
                const v = ppu.bgBuffers[0].data[i];
                const main_layer: u5 = @truncate((v >> 8) & 0xf);
                // 1 for the darkness's, 2 for the rest of the scene, 0 for
                // the HUD on BG3: see g_light_mask.
                lit_row[x] = if (math_enabled_cur & (@as(u32, 1) << main_layer) != 0) 1 else if (main_layer != 2) 2 else 0;
                writePixel32(dst, shown[v & 0xff]);
                dst += 4;
                x += 1;
            }
        } else {
            const half_color_map: []const u8 = if (ppu.halfColor) &ppu.brightnessMultHalf else &ppu.brightnessMult;
            // Store this in locals
            const flags = math_enabled_cur | @as(u32, @intFromBool(ppu.addSubscreen)) << 8 |
                @as(u32, @intFromBool(ppu.subtractColor)) << 9;
            // Eight pixels at a time, at full brightness (nearly always).
            var done = left;
            if (ppu.brightness == 15) {
                const how = MathHow{
                    .layers = @truncate(math_enabled_cur),
                    .sub = ppu.addSubscreen,
                    .subtract = ppu.subtractColor,
                    .half = ppu.halfColor,
                    .clip = @truncate(clip_color_mask),
                    .fixed = @truncate(fixed_color),
                };
                while (done + 8 <= right) : (done += 8) {
                    const out: *align(1) [8]u32 = @ptrCast(dst);
                    out.* = mathTile(how, &ppu.cgram, ppu.bgBuffers[0].data[done..][0..8], ppu.bgBuffers[1].data[done..][0..8]);
                    dst += 32;
                }
            }
            // Need to check for each pixel whether to use math or not based on the main screen layer.
            for (done..right) |i| {
                const main_layer: u5 = @truncate((ppu.bgBuffers[0].data[i] >> 8) & 0xf);
                if (flags & (@as(u32, 1) << main_layer) == 0) {
                    writePixel32(dst, shown[ppu.bgBuffers[0].data[i] & 0xff]);
                    dst += 4;
                    continue;
                }
                const color: u32 = ppu.cgram[ppu.bgBuffers[0].data[i] & 0xff];
                var r = color & clip_color_mask;
                var g = (color >> 5) & clip_color_mask;
                var b = (color >> 10) & clip_color_mask;
                var color_map: []const u8 = &ppu.brightnessMult;
                var color2: u32 = undefined;
                if (flags & 0x100 != 0) { // addSubscreen ?
                    if ((ppu.bgBuffers[1].data[i] & 0xff) != 0) {
                        color2 = ppu.cgram[ppu.bgBuffers[1].data[i] & 0xff];
                        color_map = half_color_map;
                    } else { // Don't halve if ppu->addSubscreen && backdrop
                        color2 = fixed_color;
                    }
                } else {
                    color2 = fixed_color;
                    color_map = half_color_map;
                }
                const r2 = color2 & 0x1f;
                const g2 = (color2 >> 5) & 0x1f;
                const b2 = (color2 >> 10) & 0x1f;
                if (flags & 0x200 != 0) { // subtractColor?
                    r = if (r >= r2) r - r2 else 0;
                    g = if (g >= g2) g - g2 else 0;
                    b = if (b >= b2) b - b2 else 0;
                } else {
                    r += r2;
                    g += g2;
                    b += b2;
                }
                writePixel32(dst, color_map[b] | @as(u32, color_map[g]) << 8 | @as(u32, color_map[r]) << 16);
                dst += 4;
            }
        }
        cw_clip_math >>= 1;
        windex += 1;
        if (windex >= cwin.nr) break;
    }

    // Clear out stuff on the sides.
    if (ppu.extraLeftRight - ppu.extraLeftCur != 0)
        @memset(dst_org[0 .. 4 * @as(usize, ppu.extraLeftRight - ppu.extraLeftCur)], 0);
    if (ppu.extraLeftRight - ppu.extraRightCur != 0) {
        const off = (256 + @as(usize, ppu.extraLeftRight) * 2 - @as(usize, ppu.extraLeftRight - ppu.extraRightCur)) * 4;
        @memset((dst_org + off)[0 .. 4 * @as(usize, ppu.extraLeftRight - ppu.extraRightCur)], 0);
    }

    // Last, after the sides are blanked, so the HUD holds its place at the
    // edges however much of the room there is to show beside it.
    if (hudSplitLine(ppu, y)) drawHudSplit(ppu, y, dst_org);
}

fn ppu_handlePixel(ppu: *Ppu, x: c_int, y: c_int) void {
    var r: i32 = 0;
    var r2: i32 = 0;
    var g: i32 = 0;
    var g2: i32 = 0;
    var b: i32 = 0;
    var b2: i32 = 0;
    if (!ppu.forcedBlank) {
        const mainLayer = ppu_getPixel(ppu, x, y, false, &r, &g, &b);

        const colorWindowState = ppu_getWindowState(ppu, 5, x);
        if (ppu.clipMode == 3 or
            (ppu.clipMode == 2 and colorWindowState) or
            (ppu.clipMode == 1 and !colorWindowState))
        {
            r = 0;
            g = 0;
            b = 0;
        }
        var secondLayer: i32 = 5; // backdrop
        const mathEnabled = mainLayer < 6 and (ppu.mathEnabled & (@as(u32, 1) << @intCast(mainLayer))) != 0 and
            !(ppu.preventMathMode == 3 or
                (ppu.preventMathMode == 2 and colorWindowState) or
                (ppu.preventMathMode == 1 and !colorWindowState));
        if ((mathEnabled and ppu.addSubscreen) or ppu.mode == 5 or ppu.mode == 6) {
            secondLayer = ppu_getPixel(ppu, x, y, true, &r2, &g2, &b2);
        }
        // TODO: subscreen pixels can be clipped to black as well
        // TODO: math for subscreen pixels (add/sub sub to main)
        if (mathEnabled) {
            const use_sub = ppu.addSubscreen and secondLayer != 5;
            if (ppu.subtractColor) {
                r -= if (use_sub) r2 else ppu.fixedColorR;
                g -= if (use_sub) g2 else ppu.fixedColorG;
                b -= if (use_sub) b2 else ppu.fixedColorB;
            } else {
                r += if (use_sub) r2 else ppu.fixedColorR;
                g += if (use_sub) g2 else ppu.fixedColorG;
                b += if (use_sub) b2 else ppu.fixedColorB;
            }
            if (ppu.halfColor and (secondLayer != 5 or !ppu.addSubscreen)) {
                r >>= 1;
                g >>= 1;
                b >>= 1;
            }
            r = intMin(intMax(r, 0), 31);
            g = intMin(intMax(g, 0), 31);
            b = intMin(intMax(b, 0), 31);
        }
        if (!(ppu.mode == 5 or ppu.mode == 6)) {
            r2 = r;
            g2 = g;
            b2 = b;
        }
    }
    const row: usize = @intCast(y - 1);
    const col: usize = @intCast(x + @as(c_int, ppu.extraLeftRight));
    const pixelBuffer = ppu.renderBuffer.? + row * ppu.renderPitch + col * 4;
    const brightness: i32 = ppu.brightness;
    pixelBuffer[0] = @intCast(@divTrunc(((b << 3) | (b >> 2)) * brightness, 15));
    pixelBuffer[1] = @intCast(@divTrunc(((g << 3) | (g >> 2)) * brightness, 15));
    pixelBuffer[2] = @intCast(@divTrunc(((r << 3) | (r >> 2)) * brightness, 15));
    pixelBuffer[3] = 0;
}

const bitDepthsPerMode = [10][4]u8{
    .{ 2, 2, 2, 2 },
    .{ 4, 4, 2, 5 },
    .{ 4, 4, 5, 5 },
    .{ 8, 4, 5, 5 },
    .{ 8, 2, 5, 5 },
    .{ 4, 2, 5, 5 },
    .{ 4, 5, 5, 5 },
    .{ 8, 5, 5, 5 },
    .{ 4, 4, 2, 5 },
    .{ 8, 7, 5, 5 },
};

// array for layer definitions per mode:
//   0-7: mode 0-7; 8: mode 1 + l3prio; 9: mode 7 + extbg
//   0-3; layers 1-4; 4: sprites; 5: nonexistent
const layersPerMode = [10][12]u8{
    .{ 4, 0, 1, 4, 0, 1, 4, 2, 3, 4, 2, 3 },
    .{ 4, 0, 1, 4, 0, 1, 4, 2, 4, 2, 5, 5 },
    .{ 4, 0, 4, 1, 4, 0, 4, 1, 5, 5, 5, 5 },
    .{ 4, 0, 4, 1, 4, 0, 4, 1, 5, 5, 5, 5 },
    .{ 4, 0, 4, 1, 4, 0, 4, 1, 5, 5, 5, 5 },
    .{ 4, 0, 4, 1, 4, 0, 4, 1, 5, 5, 5, 5 },
    .{ 4, 0, 4, 4, 0, 4, 5, 5, 5, 5, 5, 5 },
    .{ 4, 4, 4, 0, 4, 5, 5, 5, 5, 5, 5, 5 },
    .{ 2, 4, 0, 1, 4, 0, 1, 4, 4, 2, 5, 5 },
    .{ 4, 4, 1, 4, 0, 4, 1, 5, 5, 5, 5, 5 },
};

const prioritysPerMode = [10][12]u8{
    .{ 3, 1, 1, 2, 0, 0, 1, 1, 1, 0, 0, 0 },
    .{ 3, 1, 1, 2, 0, 0, 1, 1, 0, 0, 5, 5 },
    .{ 3, 1, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5 },
    .{ 3, 1, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5 },
    .{ 3, 1, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5 },
    .{ 3, 1, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5 },
    .{ 3, 1, 2, 1, 0, 0, 5, 5, 5, 5, 5, 5 },
    .{ 3, 2, 1, 0, 0, 5, 5, 5, 5, 5, 5, 5 },
    .{ 1, 3, 1, 1, 2, 0, 0, 1, 0, 0, 5, 5 },
    .{ 3, 2, 1, 1, 0, 0, 0, 5, 5, 5, 5, 5 },
};

const layerCountPerMode = [10]u8{ 12, 10, 8, 8, 8, 8, 6, 5, 10, 7 };

/// figure out which color is on this location on main- or subscreen, sets it
/// in r, g, b. Returns which layer it is: 0-3 for bg layer, 4 or 6 for sprites
/// (depending on palette), 5 for backdrop
fn ppu_getPixel(ppu: *Ppu, x: c_int, y: c_int, sub: bool, r: *i32, g: *i32, b: *i32) i32 {
    var actMode: u32 = if (ppu.mode == 1) 8 else ppu.mode;
    actMode = if (ppu.mode == 7 and ppu.m7extBg_always_zero) 9 else actMode;
    var layer: i32 = 5;
    var pixel: i32 = 0;
    const screen: u1 = if (sub) 1 else 0;
    for (0..layerCountPerMode[actMode]) |i| {
        const curLayer: u32 = layersPerMode[actMode][i];
        const curPriority: u32 = prioritysPerMode[actMode][i];
        const layerActive = isScreenEnabled(ppu, screen, curLayer) and
            (!isScreenWindowed(ppu, screen, curLayer) or !ppu_getWindowState(ppu, @intCast(curLayer), x));
        if (layerActive) {
            if (curLayer < 4) {
                // bg layer
                var lx = x;
                var ly = y;
                if (isMosaicEnabled(ppu, curLayer)) {
                    lx -= @rem(lx, ppu.mosaicSize);
                    ly -= @rem(ly - 1, ppu.mosaicSize);
                }
                if (ppu.mode == 7) {
                    pixel = ppu_getPixelForMode7(ppu, lx, @intCast(curLayer), curPriority != 0);
                } else {
                    lx += ppu.bgLayer[curLayer].hScroll;
                    ly += ppu.bgLayer[curLayer].vScroll;
                    pixel = ppu_getPixelForBgLayer(ppu, lx & 0x3ff, ly & 0x3ff, @intCast(curLayer), curPriority != 0);
                }
            } else {
                // get a pixel from the sprite buffer
                pixel = 0;
                const at: usize = @intCast(x + kPpuExtraLeftRight);
                if ((ppu.objBuffer.data[at] >> 12) == spritePrioToPrioHi(curPriority))
                    pixel = ppu.objBuffer.data[at] & 0xff;
            }
        }
        if (pixel > 0) {
            layer = @intCast(curLayer);
            break;
        }
    }
    const color: u16 = ppu.cgram[@as(usize, @intCast(pixel)) & 0xff];
    r.* = color & 0x1f;
    g.* = (color >> 5) & 0x1f;
    b.* = (color >> 10) & 0x1f;
    if (layer == 4 and pixel < 0xc0) layer = 6; // sprites with palette color < 0xc0
    return layer;
}

fn ppu_getPixelForBgLayer(ppu: *Ppu, x: c_int, y: c_int, layer: u32, priority: bool) i32 {
    const layerp = &ppu.bgLayer[layer];
    // figure out address of tilemap word and read it
    const wideTiles = ppu.mode == 5 or ppu.mode == 6;
    const tileBitsX: u5 = if (wideTiles) 4 else 3;
    const tileHighBitX: c_int = if (wideTiles) 0x200 else 0x100;
    const tileBitsY: u5 = 3;
    const tileHighBitY: c_int = 0x100;
    var tilemapAdr: u16 = layerp.tilemapAdr +%
        @as(u16, @intCast((((y >> tileBitsY) & 0x1f) << 5) | ((x >> tileBitsX) & 0x1f)));
    if ((x & tileHighBitX) != 0 and layerp.tilemapWider) tilemapAdr +%= 0x400;
    if ((y & tileHighBitY) != 0 and layerp.tilemapHigher)
        tilemapAdr +%= if (layerp.tilemapWider) 0x800 else 0x400;
    var tile = ppu.vram[tilemapAdr & 0x7fff];
    if (g_bg_tile_source) |src| {
        if (!wideTiles and g_bg_tile_source_layers & (@as(u8, 1) << @intCast(layer)) != 0)
            tile = src(ppu, layer, @bitCast(x), @bitCast(y)) orelse tile;
    }
    // check priority, get palette
    if (((tile & 0x2000) != 0) != priority) return 0; // wrong priority
    var paletteNum: i32 = (tile & 0x1c00) >> 10;
    // figure out position within tile
    // row indexes into vram, col shifts a 16-bit plane, so it has to be a u4.
    const row: u32 = if (tile & 0x8000 != 0) @intCast(7 - (y & 0x7)) else @intCast(y & 0x7);
    const col: u4 = if (tile & 0x4000 != 0) @intCast(x & 0x7) else @intCast(7 - (x & 0x7));
    var tileNum: u32 = tile & 0x3ff;
    if (wideTiles) {
        // if unflipped right half of tile, or flipped left half of tile
        if (((x & 8) != 0) != ((tile & 0x4000) != 0)) tileNum += 1;
    }
    // read tiledata, ajust palette for mode 0
    const bitDepth: u32 = bitDepthsPerMode[ppu.mode][layer];
    if (ppu.mode == 0) paletteNum += @intCast(8 * layer);
    // plane 1 (always)
    var paletteSize: i32 = 4;
    const tile_base: u32 = @as(u32, layerp.tileAdr) +% ((tileNum & 0x3ff) *% 4 *% bitDepth) +% row;
    const plane1 = ppu.vram[tile_base & 0x7fff];
    var pixel: i32 = (plane1 >> col) & 1;
    pixel |= @as(i32, (plane1 >> (8 + col)) & 1) << 1;
    // plane 2 (for 4bpp, 8bpp)
    if (bitDepth > 2) {
        paletteSize = 16;
        const plane2 = ppu.vram[(tile_base +% 8) & 0x7fff];
        pixel |= @as(i32, (plane2 >> col) & 1) << 2;
        pixel |= @as(i32, (plane2 >> (8 + col)) & 1) << 3;
    }
    // plane 3 & 4 (for 8bpp)
    if (bitDepth > 4) {
        paletteSize = 256;
        const plane3 = ppu.vram[(tile_base +% 16) & 0x7fff];
        pixel |= @as(i32, (plane3 >> col) & 1) << 4;
        pixel |= @as(i32, (plane3 >> (8 + col)) & 1) << 5;
        const plane4 = ppu.vram[(tile_base +% 24) & 0x7fff];
        pixel |= @as(i32, (plane4 >> col) & 1) << 6;
        pixel |= @as(i32, (plane4 >> (8 + col)) & 1) << 7;
    }
    // return cgram index, or 0 if transparent, palette number in bits 10-8 for 8-color layers
    return if (pixel == 0) 0 else paletteSize * paletteNum + pixel;
}

fn ppu_calculateMode7Starts(ppu: *Ppu, y_in: c_int) void {
    const hScroll = expand13(ppu.m7matrix[6]);
    const vScroll = expand13(ppu.m7matrix[7]);
    const xCenter = expand13(ppu.m7matrix[4]);
    const yCenter = expand13(ppu.m7matrix[5]);
    // do calculation
    var clippedH = hScroll - xCenter;
    var clippedV = vScroll - yCenter;
    clippedH = if (clippedH & 0x2000 != 0) (clippedH | ~@as(i32, 1023)) else (clippedH & 1023);
    clippedV = if (clippedV & 0x2000 != 0) (clippedV | ~@as(i32, 1023)) else (clippedV & 1023);
    var y = y_in;
    if (isMosaicEnabled(ppu, 0)) {
        y -= @rem(y - 1, ppu.mosaicSize);
    }
    const ry: i32 = if (ppu.m7yFlip) 255 - @as(u8, @truncate(@as(u32, @bitCast(y)))) else @as(u8, @truncate(@as(u32, @bitCast(y))));
    ppu.m7startX = (@as(i32, ppu.m7matrix[0]) * clippedH & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[1]) * ry & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[1]) * clippedV & ~@as(i32, 63)) +
        (xCenter << 8);
    ppu.m7startY = (@as(i32, ppu.m7matrix[2]) * clippedH & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[3]) * ry & ~@as(i32, 63)) +
        (@as(i32, ppu.m7matrix[3]) * clippedV & ~@as(i32, 63)) +
        (yCenter << 8);
}

fn ppu_getPixelForMode7(ppu: *Ppu, x_in: c_int, layer: u32, priority: bool) i32 {
    var x = x_in;
    if (isMosaicEnabled(ppu, layer))
        x -= @rem(x, ppu.mosaicSize);
    const rx: i32 = if (ppu.m7xFlip) 255 - @as(u8, @truncate(@as(u32, @bitCast(x)))) else @as(u8, @truncate(@as(u32, @bitCast(x))));
    var xPos = (ppu.m7startX + @as(i32, ppu.m7matrix[0]) * rx) >> 8;
    var yPos = (ppu.m7startY + @as(i32, ppu.m7matrix[2]) * rx) >> 8;
    var outsideMap = xPos < 0 or xPos >= 1024 or yPos < 0 or yPos >= 1024;
    xPos &= 0x3ff;
    yPos &= 0x3ff;
    if (!ppu.m7largeField) outsideMap = false;
    const tile: u32 = if (outsideMap) 0 else vramAt(ppu, @intCast((yPos >> 3) * 128 + (xPos >> 3))) & 0xff;
    const pixel: u8 = if (outsideMap and !ppu.m7charFill)
        0
    else
        @truncate(vramAt(ppu, @intCast(@as(i32, @intCast(tile)) * 64 + (yPos & 7) * 8 + (xPos & 7))) >> 8);
    if (layer == 1) {
        if (((pixel & 0x80) != 0) != priority) return 0;
        return pixel & 0x7f;
    }
    return pixel;
}

fn ppu_getWindowState(ppu: *Ppu, layer: c_int, x: c_int) bool {
    return windowStateAt(ppu, layer, x, layer != 2);
}

/// Whether a split HUD's pixel, moved to screen x `x` (0 the 4:3 screen's
/// left edge), is hidden by BG3's windows there: the closing circle hides the
/// moved pieces by where they are, not by where the HUD had them.
fn hudSplitHidden(ppu: *Ppu, x: c_int) bool {
    return isScreenWindowed(ppu, 0, 2) and windowStateAt(ppu, 2, x, true);
}

fn windowStateAt(ppu: *Ppu, layer: c_int, x: c_int, wide: bool) bool {
    const winflags = getWindowFlags(ppu, @intCast(layer));
    if ((winflags & kWindow1Enabled) == 0 and (winflags & kWindow2Enabled) == 0) {
        return false;
    }
    const w1 = window1EdgesWide(ppu, wide);
    if ((winflags & kWindow1Enabled) != 0 and (winflags & kWindow2Enabled) == 0) {
        const t = x >= w1.left and x <= w1.right;
        return if (winflags & kWindow1Inversed != 0) !t else t;
    }
    if ((winflags & kWindow1Enabled) == 0 and (winflags & kWindow2Enabled) != 0) {
        const t = x >= ppu.window2left and x <= ppu.window2right;
        return if (winflags & kWindow2Inversed != 0) !t else t;
    }
    var test1 = x >= w1.left and x <= w1.right;
    var test2 = x >= ppu.window2left and x <= ppu.window2right;
    if (winflags & kWindow1Inversed != 0) test1 = !test1;
    if (winflags & kWindow2Inversed != 0) test2 = !test2;
    return test1 or test2;
}

// TODO: iterate over oam normally to determine in-range sprites,
//   then iterate those in-range sprites in reverse for tile-fetching
// TODO: rectangular sprites, wierdness with sprites at -256
fn ppu_evaluateSprites(ppu: *Ppu, line: c_int) bool {
    var index: u32 = 0;
    const index_end: u32 = 0;
    var spritesLeft: i32 = 32 + 1;
    var tilesLeft: i32 = 34 + 1;
    const spriteSizes = [2]u8{ kSpriteSizes[ppu.objSize][0], kSpriteSizes[ppu.objSize][1] };
    const extra_left_right: i32 = ppu.extraLeftRight;
    if (ppu.renderFlags & kPpuRenderFlags_NoSpriteLimits != 0) {
        spritesLeft = 1024;
        tilesLeft = 1024;
    }
    const tilesLeftOrg = tilesLeft;

    while (true) {
        sprite: {
            const yy: i32 = ppu.oam[index] >> 8;
            if (yy == 0xf0)
                break :sprite; // this works for zelda because sprites are always 8 or 16.
            // check if the sprite is on this line and get the sprite size
            var row: i32 = (line - yy) & 0xff;
            const highOam: u32 = ppu.oam[0x100 + (index >> 4)] >> @intCast(index & 15);
            const spriteSize: i32 = spriteSizes[(highOam >> 1) & 1];
            if (row >= spriteSize)
                break :sprite;
            // in y-range, get the x location, using the high bit as well
            var x: i32 = @as(i32, ppu.oam[index] & 0xff) + @as(i32, @intCast(highOam & 1)) * 256;
            x -= @intFromBool(x >= 256 + extra_left_right) * @as(i32, 512);
            // if in x-range
            if (x <= -(spriteSize + extra_left_right))
                break :sprite;
            // break if we found 32 sprites already
            spritesLeft -= 1;
            if (spritesLeft == 0) {
                return tilesLeft != tilesLeftOrg;
            }
            // get some data for the sprite and y-flip row if needed
            const oam1: u32 = ppu.oam[index + 1];
            const objAdr: u32 = if (oam1 & 0x100 != 0) ppu.objTileAdr2 else ppu.objTileAdr1;
            if (oam1 & 0x8000 != 0)
                row = spriteSize - 1 - row;
            // fetch all tiles in x-range
            const paletteBase: u32 = 0x80 + 16 * ((oam1 & 0xe00) >> 9);
            const prio = spritePrioToPrio((oam1 & 0x3000) >> 12, (oam1 & 0x800) == 0);
            const z: PpuZbufType = @truncate(paletteBase + (prio << 8));

            var col: i32 = 0;
            while (col < spriteSize) : (col += 8) {
                if (col + x > -8 - extra_left_right and col + x < 256 + extra_left_right) {
                    // break if we found 34 8*1 slivers already
                    tilesLeft -= 1;
                    if (tilesLeft == 0) {
                        return true;
                    }
                    // figure out which tile this uses, looping within 16x16 pages, and get it's data
                    const usedCol: i32 = if (oam1 & 0x4000 != 0) spriteSize - 1 - col else col;
                    const usedTile: u32 = ((((oam1 & 0xff) >> 4) +% @as(u32, @bitCast(row >> 3))) << 4) |
                        (((oam1 & 0xf) +% @as(u32, @bitCast(usedCol >> 3))) & 0xf);
                    const base: u32 = objAdr +% usedTile *% 16 +% @as(u32, @bitCast(row & 0x7));
                    const plane: u32 = vramAt(ppu, base) | @as(u32, vramAt(ppu, base +% 8)) << 16;
                    // go over each pixel
                    const px_left = intMax(-(col + x + kPpuExtraLeftRight), 0);
                    const px_right = intMin(256 + kPpuExtraLeftRight - (col + x), 8);
                    var dst: [*]PpuZbufType = ppu.objBuffer.data[@intCast(col + x + px_left + kPpuExtraLeftRight)..].ptr;

                    var px = px_left;
                    while (px < px_right) : ({
                        px += 1;
                        dst += 1;
                    }) {
                        const shift: u5 = if (oam1 & 0x4000 != 0) @intCast(px) else @intCast(7 - px);
                        const bits = plane >> shift;
                        const pixel: u32 = ((bits >> 0) & 1) | ((bits >> 7) & 2) | ((bits >> 14) & 4) | ((bits >> 21) & 8);
                        // draw it in the buffer if there is a pixel here, and the buffer there is still empty
                        if (pixel != 0 and (dst[0] & 0xff) == 0)
                            dst[0] = z +% @as(PpuZbufType, @truncate(pixel));
                    }
                }
            }
        }
        index = (index + 2) & 0xff;
        if (index == index_end) break;
    }
    return tilesLeft != tilesLeftOrg;
}

pub export fn ppu_read(ppu: *Ppu, adr: u8) callconv(.c) u8 {
    switch (adr) {
        0x39, 0x3a => { // VMDATALREAD, VMDATAHREAD
            if (!g_lenient) return 0xff;
            const high = adr == 0x3a;
            const ret: u8 = if (high) @truncate(g_vram_read_buffer >> 8) else @truncate(g_vram_read_buffer);
            if (high == ppu.vramIncrementOnHigh) {
                g_vram_read_buffer = ppu.vram[ppu.vramPointer & 0x7fff];
                ppu.vramPointer +%= ppu.vramIncrement;
            }
            return ret;
        },
        0x34, 0x35, 0x36 => {
            const result: i32 = @as(i32, ppu.m7matrix[0]) * (@as(i32, ppu.m7matrix[1]) >> 8);
            const shift: u5 = @intCast(8 * (adr - 0x34));
            return @truncate(@as(u32, @bitCast(result >> shift)) & 0xff);
        },
        else => return 0xff,
    }
}

/// Takes register values vanilla ALttP never writes instead of asserting on
/// them, for running a whole ROM: boot code clears every register, and the
/// port's verification only ever starts after that.
pub var g_lenient: bool = false;

fn check(ok: bool) void {
    if (!g_lenient) std.debug.assert(ok);
}

/// The value a VRAM read ($2139/$213a) returns, fetched ahead as the chip does.
var g_vram_read_buffer: u16 = 0;

pub export fn ppu_write(ppu: *Ppu, adr: u8, val: u8) callconv(.c) void {
    switch (adr) {
        0x00 => { // INIDISP
            ppu.brightness = val & 0xf;
            ppu.forcedBlank = val & 0x80 != 0;
        },
        0x01 => { // OBSEL
            check(val == 2);
            ppu.objSize = val >> 5;
            ppu.objTileAdr1 = @as(u16, val & 7) << 13;
            ppu.objTileAdr2 = ppu.objTileAdr1 +% (@as(u16, ((val >> 3) & 3) + 1) << 12);
        },
        0x02 => {
            ppu.oamAdr = (ppu.oamAdr & ~@as(u16, 0xff)) | val;
            ppu.oamSecondWrite = false;
        },
        0x03 => {
            check((val & 0x80) == 0);
            ppu.oamAdr = (ppu.oamAdr & ~@as(u16, 0xff00)) | (@as(u16, val & 1) << 8);
            ppu.oamSecondWrite = false;
        },
        0x04 => {
            if (!ppu.oamSecondWrite) {
                ppu.oamBuffer = val;
            } else {
                if (ppu.oamAdr < 0x110) {
                    ppu.oam[ppu.oamAdr] = (@as(u16, val) << 8) | ppu.oamBuffer;
                    ppu.oamAdr +%= 1;
                }
            }
            ppu.oamSecondWrite = !ppu.oamSecondWrite;
        },
        0x05 => { // BGMODE
            ppu.mode = val & 0x7;
            check(val == 7 or val == 9);
            check(ppu.mode == 1 or ppu.mode == 7);
            check((val & 0xf0) == 0);
        },
        0x06 => { // MOSAIC
            ppu.mosaicSize = (val >> 4) + 1;
            ppu.mosaicEnabled = if (ppu.mosaicSize > 1) val else 0;
        },
        // BG1SC..BG4SC; small tilemaps are used in attract intro
        0x07, 0x08, 0x09, 0x0a => {
            const bg = &ppu.bgLayer[adr - 7];
            bg.tilemapWider = val & 0x1 != 0;
            bg.tilemapHigher = val & 0x2 != 0;
            bg.tilemapAdr = @as(u16, val & 0xfc) << 8;
        },
        0x0b => { // BG12NBA
            ppu.bgLayer[0].tileAdr = @as(u16, val & 0xf) << 12;
            ppu.bgLayer[1].tileAdr = @as(u16, val & 0xf0) << 8;
        },
        0x0c => { // BG34NBA
            ppu.bgLayer[2].tileAdr = @as(u16, val & 0xf) << 12;
            ppu.bgLayer[3].tileAdr = @as(u16, val & 0xf0) << 8;
        },
        // BG1HOFS, then the plain BG-HOFS registers it falls through to
        0x0d, 0x0f, 0x11, 0x13 => {
            if (adr == 0x0d) {
                ppu.m7matrix[6] = @bitCast(@as(u16, (@as(u16, val) << 8) | ppu.m7prev) & 0x1fff);
                ppu.m7prev = val;
            }
            ppu.bgLayer[(adr - 0xd) / 2].hScroll =
                ((@as(u16, val) << 8) | (ppu.scrollPrev & 0xf8) | (ppu.scrollPrev2 & 0x7)) & 0x3ff;
            ppu.scrollPrev = val;
            ppu.scrollPrev2 = val;
        },
        // BG1VOFS, then the plain BG-VOFS registers it falls through to
        0x0e, 0x10, 0x12, 0x14 => {
            if (adr == 0x0e) {
                ppu.m7matrix[7] = @bitCast(@as(u16, (@as(u16, val) << 8) | ppu.m7prev) & 0x1fff);
                ppu.m7prev = val;
            }
            ppu.bgLayer[(adr - 0xe) / 2].vScroll = ((@as(u16, val) << 8) | ppu.scrollPrev) & 0x3ff;
            ppu.scrollPrev = val;
        },
        0x15 => { // VMAIN
            if ((val & 3) == 0) {
                ppu.vramIncrement = 1;
            } else if ((val & 3) == 1) {
                ppu.vramIncrement = 32;
            } else {
                ppu.vramIncrement = 128;
            }
            check(((val & 0xc) >> 2) == 0);
            ppu.vramIncrementOnHigh = val & 0x80 != 0;
        },
        0x16 => { // VMADDL
            ppu.vramPointer = (ppu.vramPointer & 0xff00) | val;
            g_vram_read_buffer = ppu.vram[ppu.vramPointer & 0x7fff];
        },
        0x17 => { // VMADDH
            ppu.vramPointer = (ppu.vramPointer & 0x00ff) | (@as(u16, val) << 8);
            g_vram_read_buffer = ppu.vram[ppu.vramPointer & 0x7fff];
        },
        0x18 => { // VMDATAL
            const vramAdr = ppu.vramPointer;
            ppu.vram[vramAdr & 0x7fff] = (ppu.vram[vramAdr & 0x7fff] & 0xff00) | val;
            if (!ppu.vramIncrementOnHigh) ppu.vramPointer +%= ppu.vramIncrement;
        },
        0x19 => { // VMDATAH
            const vramAdr = ppu.vramPointer;
            ppu.vram[vramAdr & 0x7fff] = (ppu.vram[vramAdr & 0x7fff] & 0x00ff) | (@as(u16, val) << 8);
            if (ppu.vramIncrementOnHigh) ppu.vramPointer +%= ppu.vramIncrement;
        },
        0x1a => { // M7SEL
            check(val == 0x80);
            ppu.m7largeField = val & 0x80 != 0;
            ppu.m7charFill = val & 0x40 != 0;
            ppu.m7yFlip = val & 0x2 != 0;
            ppu.m7xFlip = val & 0x1 != 0;
        },
        0x1b, 0x1c, 0x1d, 0x1e => { // M7A etc
            ppu.m7matrix[adr - 0x1b] = @bitCast((@as(u16, val) << 8) | ppu.m7prev);
            ppu.m7prev = val;
        },
        0x1f, 0x20 => {
            ppu.m7matrix[adr - 0x1b] = @bitCast(((@as(u16, val) << 8) | ppu.m7prev) & 0x1fff);
            ppu.m7prev = val;
        },
        0x21 => {
            ppu.cgramPointer = val;
            ppu.cgramSecondWrite = false;
        },
        0x22 => {
            if (!ppu.cgramSecondWrite) {
                ppu.cgramBuffer = val;
            } else {
                ppu.cgram[ppu.cgramPointer] = (@as(u16, val) << 8) | ppu.cgramBuffer;
                ppu.cgramPointer +%= 1;
            }
            ppu.cgramSecondWrite = !ppu.cgramSecondWrite;
        },
        0x23 => ppu.windowsel = (ppu.windowsel & ~@as(u32, 0xff)) | val, // W12SEL
        0x24 => ppu.windowsel = (ppu.windowsel & ~@as(u32, 0xff00)) | (@as(u32, val) << 8), // W34SEL
        0x25 => ppu.windowsel = (ppu.windowsel & ~@as(u32, 0xff0000)) | (@as(u32, val) << 16), // WOBJSEL
        0x26 => ppu.window1left = val,
        0x27 => ppu.window1right = val,
        0x28 => ppu.window2left = val,
        0x29 => ppu.window2right = val,
        0x2a => check(val == 0), // WBGLOG
        0x2b => check(val == 0), // WOBJLOG
        0x2c => ppu.screenEnabled[0] = val, // TM
        0x2d => ppu.screenEnabled[1] = val, // TS
        0x2e => ppu.screenWindowed[0] = val, // TMW
        0x2f => ppu.screenWindowed[1] = val, // TSW
        0x30 => { // CGWSEL
            check((val & 1) == 0); // directColor always zero
            ppu.addSubscreen = val & 0x2 != 0;
            ppu.preventMathMode = (val & 0x30) >> 4;
            ppu.clipMode = (val & 0xc0) >> 6;
        },
        0x31 => { // CGADSUB
            ppu.subtractColor = val & 0x80 != 0;
            ppu.halfColor = val & 0x40 != 0;
            ppu.mathEnabled = val & 0x3f;
        },
        0x32 => { // COLDATA
            if (val & 0x80 != 0) ppu.fixedColorB = val & 0x1f;
            if (val & 0x40 != 0) ppu.fixedColorG = val & 0x1f;
            if (val & 0x20 != 0) ppu.fixedColorR = val & 0x1f;
        },
        0x33 => {
            check(val == 0);
            ppu.m7extBg_always_zero = val & 0x40 != 0;
        },
        else => {},
    }
}

const testing = std.testing;

test "the mosaic grid continues left of the visible line" {
    // Widescreen window edges start at -extraLeftCur. The table only covers
    // 0..kPpuXPixels-1, so those had to be handled arithmetically; masking them
    // into range panicked for x of -1..-64 and read the wrong block beyond that.
    var ppu = std.mem.zeroes(Ppu);
    ppu.mosaicSize = 8;
    var j: u8 = 0;
    for (&ppu.mosaicModulo, 0..) |*m, i| {
        m.* = @truncate(i -% j);
        j = if (j + 1 == ppu.mosaicSize) 0 else j + 1;
    }

    // In range, the helper still reads the table verbatim.
    for ([_]i32{ 0, 1, 7, 8, 255, 447 }) |x|
        try testing.expectEqual(@as(i32, ppu.mosaicModulo[@intCast(x)]), mosaicBlockStart(&ppu, x));

    // Left of zero the grid continues, so the offset into the block stays
    // inside 0..mosaicSize-1 and the step stays positive.
    for ([_]i32{ -1, -8, -41, -64, -65, -96 }) |x| {
        const start = mosaicBlockStart(&ppu, x);
        const offset = x - start;
        try testing.expect(offset >= 0 and offset < ppu.mosaicSize);
        try testing.expectEqual(@as(i32, 0), @rem(start, ppu.mosaicSize));
    }
}


fn testPpu() !*Ppu {
    const ppu = try testing.allocator.create(Ppu);
    ppu.* = std.mem.zeroes(Ppu);
    ppu.extraLeftRight = kPpuExtraLeftRight;
    ppu_reset(ppu);
    return ppu;
}

test "ppu_reset puts the chip in forced blank with the object tables set" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    try testing.expect(ppu.forcedBlank);
    try testing.expectEqual(@as(u16, 0x4000), ppu.objTileAdr1);
    try testing.expectEqual(@as(u16, 0x5000), ppu.objTileAdr2);
    try testing.expectEqual(@as(u8, 1), ppu.mosaicSize);
    try testing.expect(ppu.m7largeField);
}

test "vram writes honor the increment mode" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);

    ppu_write(ppu, 0x15, 0x00); // VMAIN: increment by 1 on low write
    ppu_write(ppu, 0x16, 0x10); // VMADDL
    ppu_write(ppu, 0x17, 0x00); // VMADDH
    ppu_write(ppu, 0x18, 0x34); // VMDATAL
    try testing.expectEqual(@as(u16, 0x0034), ppu.vram[0x10]);
    try testing.expectEqual(@as(u16, 0x11), ppu.vramPointer);

    // With increment on high, the low write does not advance.
    ppu_write(ppu, 0x15, 0x80);
    ppu_write(ppu, 0x16, 0x20);
    ppu_write(ppu, 0x18, 0x78);
    try testing.expectEqual(@as(u16, 0x20), ppu.vramPointer);
    ppu_write(ppu, 0x19, 0x56);
    try testing.expectEqual(@as(u16, 0x5678), ppu.vram[0x20]);
    try testing.expectEqual(@as(u16, 0x21), ppu.vramPointer);
}

test "cgram takes two writes per color" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu_write(ppu, 0x21, 0x05); // CGADD
    ppu_write(ppu, 0x22, 0xff); // low byte, buffered
    try testing.expectEqual(@as(u16, 0), ppu.cgram[5]);
    ppu_write(ppu, 0x22, 0x7f); // high byte commits
    try testing.expectEqual(@as(u16, 0x7fff), ppu.cgram[5]);
    try testing.expectEqual(@as(u8, 6), ppu.cgramPointer);
}

test "oam takes two writes per entry and stops at $110" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu_write(ppu, 0x02, 0x00);
    ppu_write(ppu, 0x03, 0x00);
    ppu_write(ppu, 0x04, 0x34);
    ppu_write(ppu, 0x04, 0x12);
    try testing.expectEqual(@as(u16, 0x1234), ppu.oam[0]);
    try testing.expectEqual(@as(u16, 1), ppu.oamAdr);

    ppu.oamAdr = 0x110; // past the end: writes are dropped
    ppu_write(ppu, 0x04, 0xaa);
    ppu_write(ppu, 0x04, 0xbb);
    try testing.expectEqual(@as(u16, 0x110), ppu.oamAdr);
}

test "background registers unpack into the layer state" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);

    ppu_write(ppu, 0x07, 0xfc | 0x3); // BG1SC: address plus both size bits
    try testing.expect(ppu.bgLayer[0].tilemapWider);
    try testing.expect(ppu.bgLayer[0].tilemapHigher);
    try testing.expectEqual(@as(u16, 0xfc00), ppu.bgLayer[0].tilemapAdr);

    ppu_write(ppu, 0x0b, 0x21); // BG12NBA
    try testing.expectEqual(@as(u16, 0x1000), ppu.bgLayer[0].tileAdr);
    try testing.expectEqual(@as(u16, 0x2000), ppu.bgLayer[1].tileAdr);
}

test "scroll registers latch the previous write" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    // BG2HOFS is 10 bits, built from the new byte and the two latches.
    ppu_write(ppu, 0x0f, 0x12);
    ppu_write(ppu, 0x0f, 0x03);
    try testing.expectEqual(@as(u16, (0x0300 | 0x12) & 0x3ff), ppu.bgLayer[1].hScroll);

    ppu_write(ppu, 0x10, 0x34); // BG2VOFS
    ppu_write(ppu, 0x10, 0x01);
    try testing.expectEqual(@as(u16, (0x0100 | 0x34) & 0x3ff), ppu.bgLayer[1].vScroll);
}

test "mosaic size and the layer mask" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu_write(ppu, 0x06, 0x30 | 0x3); // size 4, layers 0 and 1
    try testing.expectEqual(@as(u8, 4), ppu.mosaicSize);
    try testing.expect(isMosaicEnabled(ppu, 0));
    try testing.expect(isMosaicEnabled(ppu, 1));
    try testing.expect(!isMosaicEnabled(ppu, 2));
    // A size of 1 disables mosaic entirely, whatever the layer bits say.
    ppu_write(ppu, 0x06, 0x0f);
    try testing.expectEqual(@as(u8, 1), ppu.mosaicSize);
    try testing.expectEqual(@as(u8, 0), ppu.mosaicEnabled);
}

test "window position and selection registers" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu_write(ppu, 0x26, 10); // W1 left
    ppu_write(ppu, 0x27, 20); // W1 right
    try testing.expectEqual(@as(u8, 10), ppu.window1left);
    try testing.expectEqual(@as(u8, 20), ppu.window1right);

    ppu_write(ppu, 0x23, 0x12);
    ppu_write(ppu, 0x24, 0x34);
    ppu_write(ppu, 0x25, 0x56);
    try testing.expectEqual(@as(u32, 0x563412), ppu.windowsel);
}

test "window state follows the enable and invert bits" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu.window1left = 10;
    ppu.window1right = 20;

    ppu.windowsel = 0; // no windows for layer 0
    try testing.expect(!ppu_getWindowState(ppu, 0, 15));

    ppu.windowsel = kWindow1Enabled;
    try testing.expect(ppu_getWindowState(ppu, 0, 15));
    try testing.expect(!ppu_getWindowState(ppu, 0, 25));

    ppu.windowsel = kWindow1Enabled | kWindow1Inversed;
    try testing.expect(!ppu_getWindowState(ppu, 0, 15));
    try testing.expect(ppu_getWindowState(ppu, 0, 25));
}

test "an unwindowed span covers the whole line plus the extra columns" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu.extraLeftCur = 16;
    ppu.extraRightCur = 8;
    var win: PpuWindows = undefined;
    PpuWindows_Clear(&win, ppu, 0);
    try testing.expectEqual(@as(u32, 1), win.nr);
    try testing.expectEqual(@as(i16, -16), win.edges[0]);
    try testing.expectEqual(@as(i16, 264), win.edges[1]);
    try testing.expectEqual(@as(u8, 0), win.bits);

    // Layer 2 never gets the extra space.
    PpuWindows_Clear(&win, ppu, 2);
    try testing.expectEqual(@as(i16, 0), win.edges[0]);
    try testing.expectEqual(@as(i16, 256), win.edges[1]);
}

test "one window splits the line into spans" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu.window1left = 64;
    ppu.window1right = 127;
    ppu.windowsel = kWindow1Enabled;

    var win: PpuWindows = undefined;
    PpuWindows_Calc(&win, ppu, 0);
    try testing.expectEqual(@as(u32, 3), win.nr);
    try testing.expectEqual(@as(i16, 0), win.edges[0]);
    try testing.expectEqual(@as(i16, 64), win.edges[1]);
    try testing.expectEqual(@as(i16, 128), win.edges[2]);
    try testing.expectEqual(@as(i16, 256), win.edges[3]);
    // The middle span is the one inside the window.
    try testing.expectEqual(@as(u8, 0b010), win.bits);
}

test "brightness tables are built once per brightness level" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    var buffer: [16]u8 = undefined;

    ppu.brightness = 15;
    PpuBeginDrawing(ppu, &buffer, 4, 0);
    try testing.expectEqual(@as(u8, 0), ppu.brightnessMult[0]);
    try testing.expectEqual(@as(u8, 255), ppu.brightnessMult[31]);
    // The 31 spare entries past the end all clamp to the last value.
    try testing.expectEqual(@as(u8, 255), ppu.brightnessMult[62]);
    // Half brightness is the same table, doubled up.
    try testing.expectEqual(ppu.brightnessMult[5], ppu.brightnessMultHalf[10]);
    try testing.expectEqual(ppu.brightnessMult[5], ppu.brightnessMultHalf[11]);

    ppu.brightness = 0;
    PpuBeginDrawing(ppu, &buffer, 4, 0);
    try testing.expectEqual(@as(u8, 0), ppu.brightnessMult[31]);
}

test "brightness set partway down the frame applies to the lines after it" {
    // A seed's empty file select turns the screen on a few lines into the
    // frame; drawn with the brightness the frame began with, it was all black.
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    var buffer: [256 * 4 * 2]u8 = undefined;

    ppu_write(ppu, 0x00, 0x80);
    PpuBeginDrawing(ppu, &buffer, 256 * 4, kPpuRenderFlags_NewRenderer);
    try testing.expectEqual(@as(u8, 0), ppu.brightnessMult[31]);
    ppu_write(ppu, 0x00, 0x0f);
    ppu_runLine(ppu, 1);
    try testing.expectEqual(@as(u8, 255), ppu.brightnessMult[31]);
}

test "the HUD split covers the HUD's lines, on its own PPU, with BG3 still" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    const other = try testPpu();
    defer testing.allocator.destroy(other);
    ppu.mode = 1;
    other.mode = 1;
    defer g_hud_split = .{};

    g_hud_split = .{ .ppu = ppu, .shift = 71 };
    try testing.expect(!hudSplitLine(ppu, 15));
    try testing.expect(hudSplitLine(ppu, 16));
    try testing.expect(hudSplitLine(ppu, 63));
    try testing.expect(!hudSplitLine(ppu, 64));
    // Another console is left alone.
    try testing.expect(!hudSplitLine(other, 20));
    // Scrolled, the split follows the HUD down the screen - the item menu
    // sliding in from above - and skips what's taken its place.
    ppu.bgLayer[2].vScroll = @bitCast(@as(i16, -40));
    try testing.expect(!hudSplitLine(ppu, 20));
    try testing.expect(hudSplitLine(ppu, 60));
    ppu.bgLayer[2].vScroll = 0;
    // Scrolled sideways, BG3 is showing something else.
    ppu.bgLayer[2].hScroll = 8;
    try testing.expect(!hudSplitLine(ppu, 20));
    ppu.bgLayer[2].hScroll = 0;
    // No margin to move into, no split.
    g_hud_split.shift = 0;
    try testing.expect(!hudSplitLine(ppu, 20));
}

test "the render scale is 4x only for upsampled mode 7" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    const both = kPpuRenderFlags_4x4Mode7 | kPpuRenderFlags_NewRenderer;

    ppu.mode = 7;
    ppu.forcedBlank = false;
    try testing.expectEqual(@as(c_int, 4), PpuGetCurrentRenderScale(ppu, both));
    try testing.expectEqual(@as(c_int, 1), PpuGetCurrentRenderScale(ppu, kPpuRenderFlags_NewRenderer));
    ppu.forcedBlank = true;
    try testing.expectEqual(@as(c_int, 1), PpuGetCurrentRenderScale(ppu, both));
    ppu.forcedBlank = false;
    ppu.mode = 1;
    try testing.expectEqual(@as(c_int, 1), PpuGetCurrentRenderScale(ppu, both));
}

test "the extra side space is clamped to what the build allows" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    PpuSetExtraSideSpace(ppu, 1000, 1000, 1000);
    try testing.expectEqual(@as(u8, kPpuExtraLeftRight), ppu.extraLeftCur);
    try testing.expectEqual(@as(u8, kPpuExtraLeftRight), ppu.extraRightCur);
    try testing.expectEqual(@as(u8, 16), ppu.extraBottomCur);
    PpuSetExtraSideSpace(ppu, 8, 4, 2);
    try testing.expectEqual(@as(u8, 8), ppu.extraLeftCur);
    try testing.expectEqual(@as(u8, 4), ppu.extraRightCur);
    try testing.expectEqual(@as(u8, 2), ppu.extraBottomCur);
}

test "ppu_read only answers the multiplication result registers" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    ppu.m7matrix[0] = 0x0002;
    ppu.m7matrix[1] = 0x0300; // >> 8 = 3
    try testing.expectEqual(@as(u8, 6), ppu_read(ppu, 0x34));
    try testing.expectEqual(@as(u8, 0), ppu_read(ppu, 0x35));
    try testing.expectEqual(@as(u8, 0xff), ppu_read(ppu, 0x00));
}

test "clearBackdrop fills the buffer with the backdrop marker" {
    const ppu = try testPpu();
    defer testing.allocator.destroy(ppu);
    clearBackdrop(&ppu.bgBuffers[0]);
    for (ppu.bgBuffers[0].data) |v|
        try testing.expectEqual(@as(PpuZbufType, 0x0500), v);
}

test "sprite priority packing matches the layer ordering comment" {
    // Sprites with priority 3 land above BG1 priority 1, and priority 0
    // sprites land below BG1 priority 0.
    try testing.expectEqual(@as(u32, 14), spritePrioToPrioHi(3));
    try testing.expectEqual(@as(u32, 2), spritePrioToPrioHi(0));
    // The low bits carry the palette-derived color math flag.
    try testing.expectEqual(spritePrioToPrio(3, false) + 2, spritePrioToPrio(3, true));
}

test "the mode tables came over intact" {
    try testing.expectEqual(10, layersPerMode.len);
    try testing.expectEqual(10, prioritysPerMode.len);
    try testing.expectEqual(10, bitDepthsPerMode.len);
    try testing.expectEqual(12, layerCountPerMode[0]);
    try testing.expectEqual(7, layerCountPerMode[9]);
    // Mode 1 with the l3 priority bit is entry 8.
    try testing.expectEqual(@as(u8, 2), layersPerMode[8][0]);
    try testing.expectEqual(@as(u8, 1), prioritysPerMode[8][0]);
    try testing.expectEqual(@as(u8, 4), bitDepthsPerMode[1][0]);
    try testing.expectEqual(8, kSpriteSizes.len);
    try testing.expectEqual(@as(u8, 16), kSpriteSizes[0][1]);
}
