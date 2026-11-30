//! The spoiler log inside the game, for the Select menu's Spoiler Log page
//! (settings_menu.zig): the seed being played's log (rando/spoiler.zig),
//! made again from its seed and settings, as rows to scroll through. A
//! heading for each part, then each setting or location on the left and
//! what it is on the right.
//!
//! The dialogue font it's drawn in has no colon, slash or percent sign, and
//! the log names most items by their tags (`progressive_sword`), so both
//! sides are put into words the font has.
const std = @import("std");
const game = @import("rando/game.zig");
const spoiler = @import("rando/spoiler.zig");

pub const Kind = enum { heading, entry, gap };

pub const Row = struct {
    kind: Kind,
    left: []const u8,
    right: []const u8 = "",
};

var g_arena: std.heap.ArenaAllocator = std.heap.ArenaAllocator.init(std.heap.c_allocator);
var g_rows: std.ArrayList(Row) = .empty;
/// The seed and settings the rows are for.
const For = struct { seed: u64, cfg: game.Config };
var g_for: ?For = null;

/// The rows for the seed being played, made the first time they're asked
/// for and again when the seed changes. Empty when no seed is.
pub fn rows() []const Row {
    if (!game.active()) return &.{};
    const now = For{ .seed = game.seed(), .cfg = game.config() };
    if (g_for) |f| if (f.seed == now.seed and std.meta.eql(f.cfg, now.cfg)) return g_rows.items;
    _ = g_arena.reset(.retain_capacity);
    g_rows = .empty;
    g_for = now;
    const a = g_arena.allocator();
    const text = spoiler.text(a, now.seed, now.cfg) catch return &.{};
    parse(a, text, &g_rows) catch {};
    return g_rows.items;
}

/// The log's lines as rows: lines that end a part's first line are
/// headings, `Name: what` lines entries, and the seed's own line (the page
/// says it already) left out.
fn parse(a: std.mem.Allocator, text: []const u8, out: *std.ArrayList(Row)) !void {
    var it = std.mem.splitScalar(u8, text, '\n');
    var first = true;
    while (it.next()) |raw| {
        const line = std.mem.trimEnd(u8, raw, " \r");
        if (first) {
            first = false;
            if (std.mem.startsWith(u8, line, "Seed ")) continue;
        }
        if (line.len == 0) continue;
        const body = std.mem.trimStart(u8, line, " ");
        if (std.mem.lastIndexOf(u8, body, ": ")) |colon| {
            try out.append(a, .{ .kind = .entry, .left = try words(a, body[0..colon]), .right = try words(a, body[colon + 2 ..]) });
        } else if (body.len == line.len) {
            if (out.items.len != 0) try out.append(a, .{ .kind = .gap, .left = "" });
            try out.append(a, .{ .kind = .heading, .left = try words(a, body) });
        } else {
            try out.append(a, .{ .kind = .entry, .left = try words(a, body) });
        }
    }
}

/// `s` in what the dialogue font has: a tag's underscores as spaces, its
/// words capitalized, "100%" as "All", and no slashes or colons.
pub fn words(a: std.mem.Allocator, s: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    const tag = std.mem.indexOfScalar(u8, s, '_') != null or (s.len != 0 and std.ascii.isLower(s[0]) and std.mem.indexOfScalar(u8, s, ' ') == null);
    var i: usize = 0;
    var word_start = true;
    while (i < s.len) : (i += 1) {
        if (std.mem.startsWith(u8, s[i..], "100%")) {
            try out.appendSlice(a, "All");
            i += 3;
            continue;
        }
        const ch = s[i];
        switch (ch) {
            '_', ' ' => {
                try out.append(a, ' ');
                word_start = true;
            },
            '/' => try out.append(a, '-'),
            ':', '%' => {},
            else => {
                try out.append(a, if (tag and word_start) std.ascii.toUpper(ch) else ch);
                word_start = false;
            },
        }
    }
    return out.items;
}

/// The row of the heading before `at`, or the first row.
pub fn prevHeading(list: []const Row, at: usize) usize {
    var i = at;
    while (i > 0) {
        i -= 1;
        if (list[i].kind == .heading) return i;
    }
    return 0;
}

/// The row of the heading after `at`, or `at` when there's none.
pub fn nextHeading(list: []const Row, at: usize) usize {
    var i = at + 1;
    while (i < list.len) : (i += 1) {
        if (list[i].kind == .heading) return i;
    }
    return at;
}

const testing = std.testing;

test "a log's lines become headings and entries in the font's words" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var out: std.ArrayList(Row) = .empty;
    try parse(a, "Seed 5\nPreset: Default\nAccessibility: 100% Inventory\n\nNorth East Light World\n  Sahasrahla's Hut - Left: progressive_shield\n  King Zora: ten_arrows\n", &out);
    const r = out.items;
    try testing.expectEqual(@as(usize, 6), r.len);
    try testing.expectEqualStrings("Preset", r[0].left);
    try testing.expectEqualStrings("All Inventory", r[1].right);
    try testing.expectEqual(Kind.gap, r[2].kind);
    try testing.expectEqual(Kind.heading, r[3].kind);
    try testing.expectEqualStrings("North East Light World", r[3].left);
    try testing.expectEqualStrings("Sahasrahla's Hut - Left", r[4].left);
    try testing.expectEqualStrings("Progressive Shield", r[4].right);
    try testing.expectEqualStrings("Ten Arrows", r[5].right);
    try testing.expectEqual(@as(usize, 3), nextHeading(r, 0));
    try testing.expectEqual(@as(usize, 3), prevHeading(r, 5));
    try testing.expectEqual(@as(usize, 0), prevHeading(r, 3));
}

test "every seed's log parses, and says where everything is" {
    defer game.stop();
    try testing.expect(game.start(324618840, .{}));
    const r = rows();
    var entries: usize = 0;
    for (r) |row| entries += @intFromBool(row.kind == .entry);
    // The settings, medallions, prizes and every location.
    try testing.expect(entries > 216);
    for (r) |row| {
        for ([_][]const u8{ row.left, row.right }) |s| {
            try testing.expect(std.mem.indexOfAny(u8, s, ":%/_") == null);
        }
    }
}
