//! The font alttpr.com's text is drawn in, for a randomized file's
//! messages: z3randomizer's (textrenderer.asm), which draws every letter of
//! VT's script from its own uncompressed font (data/newfont.bin, MIT,
//! Equilateral IT) in a cell eight pixels wide, and the few characters it
//! leaves to the Japanese game's font (the Hylian bird, ankh and waves and
//! the four arrows, which data/kanjireplacements.asm writes over seven of its
//! kanji) eleven wide: the glyph and the three pixels the Japanese
//! renderer puts after a character that isn't "thin".
//!
//! It's laid out as the US font is (16 glyphs a row of tiles, a glyph's
//! bottom half the row below its top), so the game's own renderer draws it
//! (messaging.zig's VWF_RenderSingle): it's the US font with the places of
//! the characters VT writes taken by alttpr.com's, every one eight pixels
//! wide. ':', '~' and '@', which the US font hasn't got, take the places of
//! its [A], [B] and [X], which VT never writes; a wide glyph is drawn as
//! two, its left eight columns in the US place of its character (the
//! snake's for the bird) and the rest, three wide, in one of the US
//! hearts' (wideRight), which VT writes only in lines it blanks.
//!
//! The kana z3randomizer leaves in the Japanese font, which VT's two runs
//! of Japanese use, aren't here: they're Nintendo's, from the Japanese ROM,
//! and the port's assets come from the US one. script.zig romanizes them.
const std = @import("std");
const MemBlk = @import("../util.zig").MemBlk;

/// z3randomizer's data/newfont.bin: 128 glyphs, 8 by 16, two bits a pixel.
const kNewFont = @embedFile("alttpr_newfont.bin");

/// The US font's place for a space.
pub const kSpace: u8 = 0x59;

/// Where alttpr.com's ':', '~' and '@' are drawn from in this font: the
/// US font's [A], [B] and [X].
pub const kColon: u8 = 91;
pub const kTilde: u8 = 92;
pub const kAt: u8 = 93;

/// One of VT's characters (a byte of the Japanese game's encoding): its
/// place in this font, and where z3randomizer's FontProperties table has
/// its glyph in newfont.bin.
const Thin = struct { vt: u8, slot: u8, off: u16 };

const kThin = blk: {
    var t: [62 + 17]Thin = undefined;
    var n: usize = 0;
    // 0 to 9, A to Z and a to z, the font's rows as FontProperties lists
    // them: sixteen glyphs to a row of tiles, a row 0x100 bytes on.
    for (0..10) |i| {
        t[n] = .{ .vt = 0xa0 + i, .slot = 52 + i, .off = 0x800 + 0x10 * i };
        n += 1;
    }
    for (0..26) |i| {
        t[n] = .{ .vt = 0xaa + i, .slot = i, .off = if (i < 16) 0x10 * i else 0x200 + 0x10 * (i - 16) };
        n += 1;
    }
    for (0..26) |i| {
        t[n] = .{ .vt = 0xd0 + i, .slot = 26 + i, .off = if (i < 16) 0x400 + 0x10 * i else 0x600 + 0x10 * (i - 16) };
        n += 1;
    }
    for ([_]Thin{
        .{ .vt = 0xc6, .slot = 63, .off = 0x6d0 }, // ?
        .{ .vt = 0xc7, .slot = 62, .off = 0x6c0 }, // !
        .{ .vt = 0xc8, .slot = 66, .off = 0x2d0 }, // ,
        .{ .vt = 0xc9, .slot = 64, .off = 0x2b0 }, // -
        .{ .vt = 0xcd, .slot = 65, .off = 0x2c0 }, // .
        .{ .vt = 0xce, .slot = kTilde, .off = 0x2f0 }, // ~
        .{ .vt = 0xea, .slot = kColon, .off = 0xa80 }, // :
        .{ .vt = 0xeb, .slot = kAt, .off = 0xa90 }, // @, thin
        .{ .vt = 0x9d, .slot = 81, .off = 0x6e0 }, // '
        .{ .vt = 0x9e, .slot = 76, .off = 0xaf0 }, // "
        .{ .vt = 0x9f, .slot = 67, .off = 0x2e0 }, // the ellipsis
        .{ .vt = 0x99, .slot = 68, .off = 0x2a0 }, // the choice's cursor
        .{ .vt = 0x9b, .slot = 74, .off = 0x6a0 }, // Link's face, its left
        .{ .vt = 0x9c, .slot = 75, .off = 0x6b0 }, // and right
        .{ .vt = 0xff, .slot = kSpace, .off = 0xdf0 }, // a space
    }) |x| {
        t[n] = x;
        n += 1;
    }
    break :blk t[0..n].*;
};

/// The place of VT's character `b` in this font; null for one it doesn't
/// draw (the commands, and the few glyphs VT never writes).
pub fn slotOf(b: u8) ?u8 {
    for (kThin) |t| if (t.vt == b) return t.slot;
    return null;
}

/// A wide glyph, eleven pixels a row and sixteen rows, as z3randomizer's
/// Japanese renderer leaves it in its line buffer ('.' 1, '+' 2, '#' 3):
/// decoded from kanjireplacements.asm, its rows newfont.bin's (a letter's
/// top is row 2).
const Wide = struct { left: u8, right: u8, rows: [16]*const [11]u8 };

/// VT's extra glyphs, 0xFD and 0x10 to 0x16 (the Japanese game's kanji
/// 0xDD to 0xE3): their places, left and right.
const kWide = [_]Wide{
    .{ .left = 73, .right = 82, .rows = .{ // the Hylian bird
        "           ", "           ", "..... ...  ", ".+++..+++. ",
        "..++. ...  ", " .++. ...  ", " .+.+.+++. ", " .+..+.... ",
        " ..++++.   ", "  ..+..+.  ", "   ..+..+. ", "   .+.+++. ",
        "   .+.+... ", "   .+.+.   ", "  .++++.   ", "   ....    ",
    } },
    .{ .left = 71, .right = 83, .rows = .{ // the ankh
        "           ", "           ", "   ....    ", "  ..++..   ",
        "  .+..+.   ", "  .+..+.   ", "  .+..+.   ", "....++.... ",
        ".+......+. ", "..++++++.. ", ".+......+. ", "....++. .. ",
        "   .++.    ", "   .++.    ", "   .++.    ", "   ....    ",
    } },
    .{ .left = 72, .right = 84, .rows = .{ // the waves
        "           ", "           ", "       ... ", "  ... ..+. ",
        " ..+...++. ", "..+++.++.. ", ".++.+++..  ", ".+...+..   ",
        "...  ..... ", "  ... ..+. ", " ..+...++. ", "..+++.++.. ",
        ".++.+++..  ", ".+...+..   ", "... ...    ", "           ",
    } },
    .{ .left = 77, .right = 85, .rows = .{ // up
        "           ", "           ", "           ", "    ..     ",
        "   .++.    ", "  .++++.   ", " .++++++.  ", ".++++++++. ",
        "...++++... ", "  .++++.   ", "  .++++.   ", "  .++++.   ",
        "  .++++.   ", "  .++++.   ", "  .++++.   ", "  ......   ",
    } },
    .{ .left = 78, .right = 86, .rows = .{ // down
        "           ", "           ", "           ", "  ......   ",
        "  .++++.   ", "  .++++.   ", "  .++++.   ", "  .++++.   ",
        "  .++++.   ", "  .++++.   ", "...++++... ", ".++++++++. ",
        " .++++++.  ", "  .++++.   ", "   .++.    ", "    ..     ",
    } },
    .{ .left = 80, .right = 87, .rows = .{ // right
        "           ", "           ", "           ", "   ..      ",
        "   .+.     ", "   .++.    ", "....+++.   ", ".+++++++.  ",
        ".++++++++. ", ".++++++++. ", ".+++++++.  ", "....+++.   ",
        "   .++.    ", "   .+.     ", "   ..      ", "           ",
    } },
    .{ .left = 79, .right = 88, .rows = .{ // left
        "           ", "           ", "           ", "     ..    ",
        "    .+.    ", "   .++.    ", "  .+++.... ", " .+++++++. ",
        ".++++++++. ", ".++++++++. ", " .+++++++. ", "  .+++.... ",
        "   .++.    ", "    .+.    ", "     ..    ", "           ",
    } },
};

/// The place of VT's extra glyph 0xFD `b` (its left eight columns); null
/// for one it hasn't.
pub fn wideSlotOf(b: u8) ?u8 {
    if (b < 0x10 or b - 0x10 >= kWide.len) return null;
    return kWide[b - 0x10].left;
}

/// The place of the rest of the wide glyph whose left is at `slot`, drawn
/// straight after it; null for a glyph that's all in one place.
pub fn wideRight(slot: u8) ?u8 {
    for (kWide) |w| if (w.left == slot) return w.right;
    return null;
}

/// The font's rows of tiles hold 16 glyphs; glyph `slot`'s top tile.
fn topTile(slot: u8) usize {
    return @as(usize, slot & 0x70) * 2 + (slot & 0xf);
}

const kGlyphBytes = 4096;

/// The font, as a dialogue font asset is: its glyphs, then their widths.
var g_blob: [2 + kGlyphBytes + 256 + 2]u8 = undefined;
var g_font: ?MemBlk = null;

/// The font built over `us`, the US dialogue font asset (glyphs, widths).
pub fn font(us_glyphs: []const u8, us_widths: []const u8) MemBlk {
    if (g_font) |f| return f;
    const nw: usize = @min(us_widths.len, 256);
    const glyphs = g_blob[2..][0..kGlyphBytes];
    @memset(glyphs, 0);
    @memcpy(glyphs[0..@min(us_glyphs.len, kGlyphBytes)], us_glyphs[0..@min(us_glyphs.len, kGlyphBytes)]);
    const widths = g_blob[2 + kGlyphBytes ..][0..nw];
    @memcpy(widths, us_widths[0..nw]);
    put(glyphs, widths);
    std.mem.writeInt(u16, g_blob[0..2], kGlyphBytes, .little);
    std.mem.writeInt(u16, g_blob[2 + kGlyphBytes + nw ..][0..2], 1, .little);
    g_font = .{ .ptr = &g_blob, .size = 2 + kGlyphBytes + nw + 2 };
    return g_font.?;
}

/// Puts alttpr.com's glyphs in their places in `glyphs`, and their widths.
fn put(glyphs: *[kGlyphBytes]u8, widths: []u8) void {
    for (kThin) |t| {
        const top = topTile(t.slot) * 16;
        @memcpy(glyphs[top..][0..16], kNewFont[t.off..][0..16]);
        @memcpy(glyphs[top + 16 * 16 ..][0..16], kNewFont[t.off + 0x100 ..][0..16]);
        if (t.slot < widths.len) widths[t.slot] = 8;
    }
    for (kWide) |w| {
        drawWide(glyphs, w.left, w.rows, 0, 8);
        drawWide(glyphs, w.right, w.rows, 8, 11);
        if (w.left < widths.len) widths[w.left] = 8;
        if (w.right < widths.len) widths[w.right] = 3;
    }
}

/// The same letters drawn as narrow as the US font's, over `base`, a font
/// in the same places: for the port's own text when the game's font is the
/// Japanese one, whose letters are all capitals, and wide.
var g_narrow_blob: @TypeOf(g_blob) = undefined;
var g_narrow: ?MemBlk = null;

pub fn narrowFont(base_glyphs: []const u8, base_widths: []const u8) MemBlk {
    if (g_narrow) |f| return f;
    const nw: usize = @min(base_widths.len, 256);
    const glyphs = g_narrow_blob[2..][0..kGlyphBytes];
    @memset(glyphs, 0);
    @memcpy(glyphs[0..@min(base_glyphs.len, kGlyphBytes)], base_glyphs[0..@min(base_glyphs.len, kGlyphBytes)]);
    const widths = g_narrow_blob[2 + kGlyphBytes ..][0..nw];
    @memcpy(widths, base_widths[0..nw]);
    for (kThin) |t| {
        // Only the letters, digits and marks: the rest of the places are
        // pictures (the buttons, the cursor, Link's face).
        const letter = t.slot <= 67 or t.slot == 76 or t.slot == 81;
        if (letter and t.slot < nw) widths[t.slot] = drawNarrow(glyphs, t, t.slot);
        // [A], [B], [X] and [Y], the buttons, are the letters.
        if (std.mem.indexOfScalar(u8, &.{ 'A' - 'A', 'B' - 'A', 'X' - 'A', 'Y' - 'A' }, t.slot)) |i| {
            const button = kColon + @as(u8, @intCast(i));
            if (button < nw) widths[button] = drawNarrow(glyphs, t, button);
        }
    }
    std.mem.writeInt(u16, g_narrow_blob[0..2], kGlyphBytes, .little);
    std.mem.writeInt(u16, g_narrow_blob[2 + kGlyphBytes + nw ..][0..2], 1, .little);
    g_narrow = .{ .ptr = &g_narrow_blob, .size = 2 + kGlyphBytes + nw + 2 };
    return g_narrow.?;
}

/// Draws a letter as glyph `slot`, with one column of each two-pixel stroke
/// left out, and returns how wide that makes it.
fn drawNarrow(glyphs: *[kGlyphBytes]u8, t: Thin, slot: u8) u8 {
    const Column = [16]u2;
    var cols: [8]Column = undefined;
    for (0..16) |y| {
        const row = kNewFont[t.off + (y >> 3) * 0x100 + (y & 7) * 2 ..][0..2];
        for (&cols, 0..) |*c, x| {
            const bit: u3 = @intCast(7 - x);
            c[y] = @intCast((row[0] >> bit & 1) | (row[1] >> bit & 1) << 1);
        }
    }
    var out: [8]Column = @splat(@splat(0));
    var w: u8 = 0;
    var x: usize = 0;
    while (x < 8) : (x += 1) {
        var c = cols[x];
        if (w == 0 and std.mem.allEqual(u2, &c, 0)) continue;
        if (x < 7) {
            // A stroke's two columns are the ones mostly filled on both sides.
            const next = cols[x + 1];
            var both: usize = 0;
            var one: usize = 0;
            for (c, next) |a, b| {
                if (a == 2 and b == 2) both += 1 else if (a == 2 or b == 2) one += 1;
            }
            if (both >= 3 and both > one) {
                // Where only one's filled, the outline shows.
                for (&c, next) |*a, b| a.* = if (a.* == 0 or b == 0) @max(a.*, b) else @min(a.*, b);
                x += 1;
            }
        }
        out[w] = c;
        w += 1;
    }
    while (w > 0 and std.mem.allEqual(u2, &out[w - 1], 0)) w -= 1;
    const top = topTile(slot) * 16;
    for (0..16) |y| {
        var planes: [2]u8 = @splat(0);
        for (out, 0..) |c, i| {
            const bit: u3 = @intCast(7 - i);
            planes[0] |= @as(u8, c[y] & 1) << bit;
            planes[1] |= @as(u8, c[y] >> 1) << bit;
        }
        glyphs[top + (y >> 3) * 256 + (y & 7) * 2 ..][0..2].* = planes;
    }
    return w;
}

/// Columns `c0` to `c1` of a wide glyph's `rows` as glyph `slot`.
fn drawWide(glyphs: *[kGlyphBytes]u8, slot: u8, rows: [16]*const [11]u8, c0: usize, c1: usize) void {
    for (rows, 0..) |row, y| {
        var p0: u8 = 0;
        var p1: u8 = 0;
        for (c0..c1) |x| {
            const v: u8 = switch (row[x]) {
                '.' => 1,
                '+' => 2,
                '#' => 3,
                else => 0,
            };
            const bit: u3 = @intCast(7 - (x - c0));
            p0 |= (v & 1) << bit;
            p1 |= (v >> 1) << bit;
        }
        const tile = topTile(slot) + (y / 8) * 16;
        glyphs[tile * 16 + (y % 8) * 2] = p0;
        glyphs[tile * 16 + (y % 8) * 2 + 1] = p1;
    }
}

// ------------------------------------------------------------------ tests

const testing = std.testing;

test "every character VT writes has a place, and none shares one" {
    // The letters, digits and marks charToHex gives one byte.
    const vt_bytes = [_]u8{ 0x99, 0x9f, 0xc6, 0xc7, 0xc8, 0xc9, 0xcd, 0xce, 0xea, 0x9d, 0x9b, 0x9c, 0xff };
    for (vt_bytes) |b| try testing.expect(slotOf(b) != null);
    for (0xa0..0xc4) |b| try testing.expect(slotOf(@intCast(b)) != null);
    for (0xd0..0xea) |b| try testing.expect(slotOf(@intCast(b)) != null);
    for (0x10..0x17) |b| try testing.expect(wideSlotOf(@intCast(b)) != null);
    var used: [128]bool = @splat(false);
    for (kThin) |t| {
        try testing.expect(!used[t.slot]);
        used[t.slot] = true;
    }
    for (kWide) |w| {
        try testing.expect(!used[w.left] and !used[w.right]);
        used[w.left] = true;
        used[w.right] = true;
    }
    // Every place is a letter's in the US encoding, below its commands.
    for (used, 0..) |u, i| if (u) try testing.expect(i < 0x67);
}

test "the narrow font's letters fit the US font's widths" {
    const widths = @import("../util.zig").FindIndexInMemblk(narrowFont(&@as([kGlyphBytes]u8, @splat(0)), &@as([0x63]u8, @splat(4))), 1);
    const w = widths.ptr.?[0..widths.size];
    try testing.expectEqual(@as(u8, 6), w[0]); // A
    try testing.expectEqual(@as(u8, 5), w[26]); // a
    try testing.expectEqual(@as(u8, 4), w[65]); // .
    // Every letter's there, the widest eight pixels, and the pictures that
    // aren't buttons stay as they were.
    var total: usize = 0;
    for (w[0..62]) |x| {
        try testing.expect(x >= 3 and x <= 8);
        total += x;
    }
    try testing.expect(total <= 62 * 6 + 10);
    try testing.expectEqual(w[0], w[kColon]);
    try testing.expectEqual(@as(u8, 4), w[71]);
}

test "the font is the US one with alttpr.com's glyphs in their places" {
    var us_glyphs: [kGlyphBytes]u8 = @splat(0xaa);
    var us_widths: [0x67]u8 = @splat(5);
    const f = font(&us_glyphs, &us_widths);
    const FindIndexInMemblk = @import("../util.zig").FindIndexInMemblk;
    const glyphs = FindIndexInMemblk(f, 0);
    const widths = FindIndexInMemblk(f, 1);
    try testing.expectEqual(@as(usize, kGlyphBytes), glyphs.size);
    try testing.expectEqual(@as(usize, 0x67), widths.size);
    // 'A' is newfont's first glyph, top and bottom.
    try testing.expectEqualSlices(u8, kNewFont[0..16], glyphs.ptr.?[0..16]);
    try testing.expectEqualSlices(u8, kNewFont[0x100..][0..16], glyphs.ptr.?[16 * 16 ..][0..16]);
    // ':' is newfont's, in [A]'s place (tile 0xab).
    try testing.expectEqualSlices(u8, kNewFont[0xa80..][0..16], glyphs.ptr.?[topTile(kColon) * 16 ..][0..16]);
    try testing.expectEqual(@as(u8, 8), widths.ptr.?[kColon]);
    try testing.expectEqual(@as(u8, 8), widths.ptr.?[kSpace]);
    // The bird's left eight columns where the snake was, its right three
    // in a heart's place.
    try testing.expectEqual(@as(u8, 8), widths.ptr.?[73]);
    try testing.expectEqual(@as(u8, 3), widths.ptr.?[82]);
    try testing.expectEqual(@as(?u8, 82), wideRight(73));
    try testing.expectEqual(@as(?u8, null), wideRight(0));
    // ".+++..+++. ", its fourth row: plane 0 is set where it's '.', 1
    // where it's '+'.
    const row = glyphs.ptr.?[topTile(73) * 16 + 3 * 2 ..][0..2];
    try testing.expectEqual(@as(u8, 0b10001100), row[0]);
    try testing.expectEqual(@as(u8, 0b01110011), row[1]);
    // What alttpr.com hasn't got is the US font's.
    try testing.expectEqual(@as(u8, 5), widths.ptr.?[69]);
    try testing.expectEqual(@as(u8, 0xaa), glyphs.ptr.?[topTile(69) * 16]);
}
