//! A seed's spoiler log: every location, region by region, and what the
//! seed put there. `zelda3 tools rando <seed>` prints it, and the start
//! menu's Randomizer screen saves it to a file.
const std = @import("std");
const world_mod = @import("world.zig");
const locs = @import("locations.zig");
const fill = @import("fill.zig");

const World = world_mod.World;
const Config = world_mod.Config;

/// Writes `w`'s placement, seed `seed`'s, to `out`. A seed made with
/// anything but the default settings says which, on the line after its
/// number.
pub fn write(w: *const World, seed: u64, out: *std.Io.Writer) !void {
    try out.print("Seed {d}\n", .{seed});
    const d = Config{};
    if (w.cfg.item_placement != d.item_placement or w.cfg.accessibility != d.accessibility) {
        try out.print("Item placement: {s}, accessibility: {s}\n", .{ @tagName(w.cfg.item_placement), @tagName(w.cfg.accessibility) });
    }
    for (locs.kRegionNames, 0..) |rname, ri| {
        try out.print("\n{s}\n", .{rname});
        for (locs.kLocs, 0..) |l, li| {
            if (@backingInt(l.region) != ri) continue;
            const item = w.placed[li] orelse continue;
            try out.print("  {s}: {s}\n", .{ l.name, @tagName(item) });
        }
    }
}

/// Seed `seed`'s spoiler log, made with `cfg`, in memory `alloc` owns.
pub fn text(alloc: std.mem.Allocator, seed: u64, cfg: Config) ![]u8 {
    const w = try fill.generate(seed, cfg);
    var out: std.Io.Writer.Allocating = .init(alloc);
    errdefer out.deinit();
    try write(&w, seed, &out.writer);
    return out.toOwnedSlice();
}

test "a spoiler names the seed, its settings when they aren't the defaults, and every placed location" {
    const a = std.testing.allocator;
    const plain = try text(a, 5, .{});
    defer a.free(plain);
    try std.testing.expect(std.mem.startsWith(u8, plain, "Seed 5\n\n"));
    try std.testing.expect(std.mem.indexOf(u8, plain, "Sahasrahla's Hut - Left: ") != null);
    var lines: usize = 0;
    var it = std.mem.splitScalar(u8, plain, '\n');
    while (it.next()) |l| lines += @intFromBool(std.mem.startsWith(u8, l, "  "));
    var placed: usize = 0;
    const w = try fill.generate(5, .{});
    for (w.placed) |p| placed += @intFromBool(p != null);
    try std.testing.expectEqual(placed, lines);

    const basic = try text(a, 5, .{ .item_placement = .basic, .accessibility = .locations });
    defer a.free(basic);
    try std.testing.expect(std.mem.startsWith(u8, basic, "Seed 5\nItem placement: basic, accessibility: locations\n\n"));
}
