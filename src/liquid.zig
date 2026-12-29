//! What HD Water/Lava's shader (shaders/light_apply.frag) wants to know
//! about the water and lava on the screen that takes a look around each
//! pixel to find out, worked out here once a frame rather than by every one
//! of the screen's pixels for itself:
//!
//! - How far each pixel of it is from the nearest bank, for the foam that
//!   laps at the shore and the crust that cools along lava's edges.
//! - The water's own colors and how deep it is, blended smooth, on a grid
//!   half as fine as the frame. The grid's fixed to the world rather than
//!   the screen, so nothing shimmers as the camera moves. In a room with
//!   lava it's how much lava there is around instead, for its glow.
//! - The three colors the lava's drawn in.
const std = @import("std");
const lighting = @import("lighting.zig");

const kMaxWidth = lighting.kMaxWidth;
const kMaxHeight = lighting.kMaxHeight;

/// How far from a bank is far enough not to matter, in SNES pixels: what 255
/// is in `edge`. light_apply.frag's kReach.
pub const kReach = 20;

const kSoftWidth = kMaxWidth / 2 + 1;
const kSoftHeight = kMaxHeight / 2 + 1;

pub const Liquid = struct {
    /// A pixel a u32, the frame's width to a row: how far from a bank, in
    /// red, 255 for kReach or more.
    edge: []const u32,
    /// The grid, `soft_w` to a row: the water's color, with how deep it is
    /// in alpha (or how much lava's around).
    soft: []const u32,
    soft_w: usize,
    soft_h: usize,
    /// What to add to a pixel's place on the frame before halving it for
    /// its place on the grid.
    off: [2]f32,
    /// The lava's dark red, red and orange, 0 to 1.
    lava: [3][3]f32,
};

var g_edge: [kMaxWidth * kMaxHeight]u32 = undefined;
var g_soft: [kSoftWidth * kSoftHeight]u32 = undefined;

/// Looks over the frame's mask, once it's filled in, and the picture.
pub fn build(pixels: [*]const u8, pitch: usize, f: *const lighting.GpuFrame, mask: []const u32) Liquid {
    findEdges(mask, f.width, f.height);
    const ox = f.cam_x - f.left;
    const bx: usize = @intCast(ox & 1);
    const by: usize = @intCast(f.cam_y & 1);
    const sw = f.width / 2 + 1;
    const sh = f.height / 2 + 1;
    soften(pixels, pitch, mask, f.width, f.height, bx, by, f.water);
    return .{
        .edge = g_edge[0 .. f.width * f.height],
        .soft = g_soft[0 .. sw * sh],
        .soft_w = sw,
        .soft_h = sh,
        .off = .{ @floatFromInt(bx), @floatFromInt(by) },
        .lava = if (f.lava_hd) lavaColors(pixels, pitch, mask, f.width, f.height) else @splat(@splat(0)),
    };
}

/// Whether a pixel of the mask is dry land: not water or lava, nor the HUD
/// or a sprite, which could be over either.
fn isBank(m: u32) bool {
    return m & 0xff == 0 and m >> 16 & 0xff != 0 and m >> 24 & 1 != 0;
}

const kFar = 2 * (kReach + 1) * (kReach + 1);

/// The distance, squared, to red's 0 to 255.
const kDistance = blk: {
    @setEvalBranchQuota(4 * kFar);
    var t: [kFar + 1]u8 = undefined;
    for (&t, 0..) |*d, i| d.* = @intFromFloat(@min(255.0, @sqrt(@as(f64, i)) * 255.0 / kReach + 0.5));
    break :blk t;
};

/// Each pixel's distance to the nearest bank: down and up the columns first,
/// then the nearest across the rows. Exact, so the lines of foam it shapes
/// are round, and then smoothed a little, to round the shore's stair steps.
fn findEdges(mask: []const u32, w: usize, h: usize) void {
    const S = struct {
        var down: [kMaxHeight][kMaxWidth]u16 = undefined;
        var dist: [kMaxHeight][kMaxWidth]u16 = undefined;
        var across: [kMaxHeight][kMaxWidth]u16 = undefined;
    };
    for (0..h) |y| {
        const row = mask[y * w ..][0..w];
        for (row, S.down[y][0..w], 0..) |m, *d, x| {
            d.* = if (isBank(m)) 0 else if (y == 0) kReach + 1 else @min(S.down[y - 1][x] + 1, kReach + 1);
        }
    }
    var y = h - 1;
    while (y > 0) {
        y -= 1;
        for (S.down[y][0..w], S.down[y + 1][0..w]) |*d, below| d.* = @min(d.*, below + 1);
    }
    const lanes = 16;
    const V = @Vector(lanes, u16);
    for (0..h) |r| {
        // Room either side for looking past the frame's edges, where there's
        // no telling, and for the last lanes of the row.
        var sq: [kMaxWidth + 2 * kReach + lanes]u16 = @splat(kFar);
        for (sq[kReach..][0..w], S.down[r][0..w]) |*s, d| s.* = d * d;
        var x: usize = 0;
        while (x < w) : (x += lanes) {
            var best: V = @splat(kFar);
            for (0..2 * kReach + 1) |i| {
                const dx = @as(i32, @intCast(i)) - kReach;
                const there: V = sq[x + i ..][0..lanes].*;
                best = @min(best, there + @as(V, @splat(@intCast(dx * dx))));
            }
            const out: [lanes]u16 = best;
            for (out[0..@min(lanes, w - x)], 0..) |b, i| S.dist[r][x + i] = kDistance[b];
        }
    }
    // One, two, one, across and then down.
    for (0..h) |r| {
        const src = S.dist[r][0..w];
        const dst = S.across[r][0..w];
        dst[0] = src[0] * 4;
        dst[w - 1] = src[w - 1] * 4;
        for (dst[1 .. w - 1], src[0 .. w - 2], src[1 .. w - 1], src[2..]) |*d, a, b, c| d.* = a + 2 * b + c;
    }
    for (0..h) |r| {
        const a = S.across[r -| 1][0..w];
        const b = S.across[r][0..w];
        const c = S.across[@min(r + 1, h - 1)][0..w];
        for (g_edge[r * w ..][0..w], a, b, c) |*o, u, v, d| o.* = @as(u32, (u + 2 * v + d + 8) >> 4) << 16;
    }
}

/// What's added up over each cell of the grid: red, green, blue and how many
/// pixels of the water's own colors; how many deep, how many water; how many
/// lava, and how many altogether.
const Cell = @Vector(8, u32);

fn soften(pixels: [*]const u8, pitch: usize, mask: []const u32, w: usize, h: usize, bx: usize, by: usize, water: bool) void {
    const S = struct {
        var a: [kSoftWidth * kSoftHeight]Cell = undefined;
        var b: [kSoftWidth * kSoftHeight]Cell = undefined;
    };
    const sw = w / 2 + 1;
    const sh = h / 2 + 1;
    const cells = S.a[0 .. sw * sh];
    @memset(cells, @splat(0));
    // The water's color over the whole screen, for anywhere there's none of
    // its own colors near.
    var clean: Cell = @splat(0);
    var any: Cell = @splat(0);
    for (0..h) |y| {
        const row: [*]align(1) const u32 = @ptrCast(pixels + y * pitch);
        const out = cells[(y + by) / 2 * sw ..][0..sw];
        for (mask[y * w ..][0..w], 0..) |m, x| {
            const b = m & 0xff;
            var v = Cell{ 0, 0, 0, 0, 0, 0, 0, 1 };
            if (b == lighting.kLavaMark) {
                v[6] = 1;
            } else if (b > 2) {
                const px = row[x];
                const c = Cell{ px >> 16 & 0xff, px >> 8 & 0xff, px & 0xff, 1, 0, 0, 0, 0 };
                any += c;
                if (b & 1 == 1) {
                    v += c;
                    clean += c;
                }
                v[4] = @intFromBool(b > 229);
                v[5] = 1;
            }
            out[(x + bx) / 2] += v;
        }
    }
    const all = if (clean[3] != 0) clean else any;
    // Twice over, for a blend that fades out to its edges rather than
    // stopping square.
    blur(cells, S.b[0 .. sw * sh], sw, sh);
    blur(S.b[0 .. sw * sh], cells, sw, sh);
    for (cells, g_soft[0 .. sw * sh]) |cell, *o| {
        const c = if (cell[3] != 0) cell else all;
        const n = @max(c[3], 1);
        const alpha = if (water) 255 * cell[4] / @max(cell[5], 1) else 255 * cell[6] / @max(cell[7], 1);
        o.* = alpha << 24 | (c[0] / n) << 16 | (c[1] / n) << 8 | c[2] / n;
    }
}

/// How many cells either side go into each blend.
const kBlur = 2;

/// Each cell the sum of those round it, kBlur each way.
fn blur(src: []const Cell, dst: []Cell, w: usize, h: usize) void {
    const S = struct {
        var rows: [kSoftWidth * kSoftHeight]Cell = undefined;
    };
    for (0..h) |y| {
        const in = src[y * w ..][0..w];
        const out = S.rows[y * w ..][0..w];
        var sum: Cell = @splat(0);
        for (in[0..@min(kBlur, w)]) |c| sum += c;
        for (out, 0..) |*o, x| {
            if (x + kBlur < w) sum += in[x + kBlur];
            if (x > kBlur) sum -= in[x - kBlur - 1];
            o.* = sum;
        }
    }
    var sums: [kSoftWidth]Cell = @splat(@splat(0));
    for (0..@min(kBlur, h)) |y| for (sums[0..w], S.rows[y * w ..][0..w]) |*s, c| {
        s.* += c;
    };
    for (0..h) |y| {
        if (y + kBlur < h) for (sums[0..w], S.rows[(y + kBlur) * w ..][0..w]) |*s, c| {
            s.* += c;
        };
        if (y > kBlur) for (sums[0..w], S.rows[(y - kBlur - 1) * w ..][0..w]) |*s, c| {
            s.* -= c;
        };
        @memcpy(dst[y * w ..][0..w], sums[0..w]);
    }
}

/// The three colors the lava's drawn in, its dark red, red and orange, each
/// averaged over the screen: the game animates it, more of one showing on
/// some frames than others, and blended as they come it would all pulse in
/// time. One that isn't there is made from the others, as Turtle Rock's are.
fn lavaColors(pixels: [*]const u8, pitch: usize, mask: []const u32, w: usize, h: usize) [3][3]f32 {
    const F = @Vector(3, f32);
    var sums: [3]@Vector(3, u32) = @splat(@splat(0));
    var n: [3]u32 = @splat(0);
    for (0..h) |y| {
        const row: [*]align(1) const u32 = @ptrCast(pixels + y * pitch);
        for (mask[y * w ..][0..w], 0..) |m, x| {
            if (m & 0xff != lighting.kLavaMark) continue;
            const c = @Vector(3, u32){ row[x] >> 16 & 0xff, row[x] >> 8 & 0xff, row[x] & 0xff };
            const k: usize = if (c[1] > 76) 2 else if (c[0] < 191) 0 else 1;
            sums[k] += c;
            n[k] += 1;
        }
    }
    var avg: [3]F = undefined;
    for (&avg, sums, n) |*a, s, k| a.* = @as(F, @floatFromInt(s)) / @as(F, @splat(@floatFromInt(@max(k, 1) * 255)));
    const red: F = if (n[1] != 0) avg[1] else if (n[2] != 0) avg[2] * F{ 0.906, 0.27, 1.0 } else avg[0] * F{ 1.56, 1.37, 1.4 };
    const dark: F = if (n[0] != 0) avg[0] else red * F{ 0.64, 0.73, 0.71 };
    const orange: F = if (n[2] != 0) avg[2] else red * F{ 1.1, 3.7, 1.0 };
    return .{ dark, red, orange };
}

const testing = std.testing;

/// Scene, not a sprite, with the given blue.
fn testPixel(blue: u32) u32 {
    return 0xff020000 | blue;
}

test "the distance from the shore is true, near enough, and stops at its reach" {
    const w = 64;
    const h = 64;
    var mask: [w * h]u32 = @splat(testPixel(255));
    // Nothing but water: as far as can be.
    findEdges(&mask, w, h);
    for (g_edge[0 .. w * h]) |e| try testing.expectEqual(@as(u32, 255), e >> 16);
    // A rock in the middle.
    mask[32 * w + 32] = testPixel(0);
    findEdges(&mask, w, h);
    for ([_][2]usize{ .{ 42, 32 }, .{ 32, 20 }, .{ 38, 40 }, .{ 25, 25 }, .{ 45, 45 } }) |p| {
        const dx = @as(f32, @floatFromInt(p[0])) - 32;
        const dy = @as(f32, @floatFromInt(p[1])) - 32;
        const want = @sqrt(dx * dx + dy * dy);
        const got = @as(f32, @floatFromInt(g_edge[p[1] * w + p[0]] >> 16)) * kReach / 255;
        try testing.expectApproxEqAbs(want, got, 0.25);
    }
    try testing.expectEqual(@as(u32, 255), g_edge[0] >> 16);
    // A sprite or the HUD over the water is no shore.
    mask[32 * w + 32] = 0xfe020000;
    mask[10 * w + 10] = 0xff000000;
    findEdges(&mask, w, h);
    for (g_edge[0 .. w * h]) |e| try testing.expectEqual(@as(u32, 255), e >> 16);
}

test "the water's color and depth blend smoothly, and hold still as the camera moves" {
    const w = 32;
    const h = 32;
    var mask: [w * h]u32 = undefined;
    var px: [w * h]u32 = undefined;
    // Deep and dark on the left of the world's column 16, shallow and light
    // on the right.
    for ([_]usize{ 0, 1 }) |cam| {
        for (0..h) |y| for (0..w) |x| {
            const deep = x + cam < 16;
            mask[y * w + x] = testPixel(if (deep) 255 else 141);
            px[y * w + x] = if (deep) 0x204080 else 0x6090e0;
        };
        soften(@ptrCast(&px), w * 4, &mask, w, h, cam, 0, true);
        const row = g_soft[8 * (w / 2 + 1) ..][0 .. w / 2 + 1];
        try testing.expectEqual(@as(u32, 0xff204080), row[2]);
        try testing.expectEqual(@as(u32, 0x006090e0), row[13]);
        // Halfway between them, right at the line, wherever the camera is.
        try testing.expect(row[7] >> 24 > 128 and row[8] >> 24 < 128);
        for (row[1..14], row[0..13]) |a, b| try testing.expect(a >> 24 <= b >> 24);
    }
}

test "lava's three colors are told apart, and a missing one's made up" {
    const w = 8;
    const mask: [w]u32 = @splat(testPixel(lighting.kLavaMark));
    const px = [w]u32{ 0x901010, 0x901010, 0xe02010, 0xe02010, 0xe02010, 0xf08010, 0xf08010, 0xf08010 };
    const c = lavaColors(@ptrCast(&px), w * 4, &mask, w, 1);
    try testing.expectApproxEqAbs(@as(f32, 0x90) / 255.0, c[0][0], 0.001);
    try testing.expectApproxEqAbs(@as(f32, 0xe0) / 255.0, c[1][0], 0.001);
    try testing.expectApproxEqAbs(@as(f32, 0x80) / 255.0, c[2][1], 0.001);
    const only: [w]u32 = @splat(0xe02010);
    const d = lavaColors(@ptrCast(&only), w * 4, &mask, w, 1);
    try testing.expect(d[0][0] < d[1][0] and d[2][1] > d[1][1]);
}
