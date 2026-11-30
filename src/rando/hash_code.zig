//! A seed's code: five item pictures that say which world it makes, as
//! alttpr.com's file select shows its own. Two players who see the same five
//! are playing the same game; a typo in the seed, one setting apart, or two
//! versions of the game that fill the same seed differently all come out as
//! another five.
//!
//! The code comes from the world itself: the seed, the settings as the save
//! keeps them, the save's format version, and everything the fill decided
//! (where each item went, the bosses, Retro's shops, and entrance shuffle's
//! connections). Matching settings and seed aren't enough on their own, so
//! a game that changed how it fills a seed shows a different code even
//! when nobody bumped the version.
const std = @import("std");
const fill = @import("fill.zig");
const save = @import("save.zig");
const world_mod = @import("world.zig");

const World = world_mod.World;
const Config = world_mod.Config;

/// The pictures a code is made of, as the tracker draws them (tracker.zig's
/// kCodeIcons is in this order).
pub const kNames = [32][]const u8{
    "Bow",        "Boomerang",   "Hookshot",     "Bombs",
    "Mushroom",   "Magic Powder", "Ice Rod",     "Pendant",
    "Bombos",     "Ether",       "Quake",        "Lamp",
    "Hammer",     "Shovel",      "Flute",        "Bug Net",
    "Book",       "Bottle",      "Green Potion", "Cane",
    "Cape",       "Mirror",      "Boots",        "Gloves",
    "Flippers",   "Sword",       "Shield",       "Tunic",
    "Heart",      "Map",         "Compass",      "Crystal",
};

/// Five pictures, each an index into kNames.
pub const Code = [5]u8;

fn put(h: *std.hash.Wyhash, comptime T: type, v: T) void {
    var b: [@sizeOf(T)]u8 = undefined;
    std.mem.writeInt(T, &b, v, .little);
    h.update(&b);
}

/// The code of `w`, seed `seed`'s world.
pub fn ofWorld(w: *const World, seed: u64) Code {
    var h = std.hash.Wyhash.init(0x5a3d_c0de);
    put(&h, u8, save.kVersion);
    put(&h, u64, seed);
    h.update(&save.encode(w.cfg));
    put(&h, u8, @intFromBool(w.cfg.legacy_v1));
    for (w.placed) |p| put(&h, u16, if (p) |it| @intCast(@backingInt(it)) else 0xffff);
    for (w.bosses) |b| put(&h, u16, @intCast(@backingInt(b)));
    var shops = w.retro_shops.iterator();
    while (shops.next()) |s| put(&h, u16, @intCast(@backingInt(s)));
    if (w.cfg.entrance_shuffle != .none) {
        for (w.er.to) |v| put(&h, u16, v);
        for (w.er.target) |v| put(&h, u8, v);
        for (w.er.via) |v| put(&h, u16, v);
        for (w.er_take_anys) |r| put(&h, u16, if (r) |reg| @intCast(@backingInt(reg)) else 0xffff);
        put(&h, u8, @intFromBool(w.er_sword_cave));
    }
    const x = h.final();
    var code: Code = undefined;
    for (&code, 0..) |*c, i| c.* = @intCast(x >> @intCast(i * 5) & 31);
    return code;
}

/// Seed `seed`'s code, made with `cfg`: null when it won't fill.
pub fn of(seed: u64, cfg: Config) ?Code {
    const w = fill.generate(seed, cfg) catch return null;
    return ofWorld(&w, seed);
}

/// The last code worked out, kept so a screen drawn every frame fills the
/// seed once rather than sixty times a second.
pub const Memo = struct {
    seed: u64 = 0,
    cfg: Config = .{},
    code: ?Code = null,
    known: bool = false,

    pub fn get(m: *Memo, seed: u64, cfg: Config) ?Code {
        if (m.known and m.seed == seed and std.meta.eql(m.cfg, cfg)) return m.code;
        m.* = .{ .seed = seed, .cfg = cfg, .code = of(seed, cfg), .known = true };
        return m.code;
    }
};

/// The code in words, "Bow, Hammer, ...".
pub fn write(code: Code, out: *std.Io.Writer) !void {
    for (code, 0..) |c, i| {
        if (i != 0) try out.writeAll(", ");
        try out.writeAll(kNames[c]);
    }
}

test "a seed's code is the same every time, and another seed or setting changes it" {
    const a = of(5, .{}).?;
    try std.testing.expectEqual(a, of(5, .{}).?);
    try std.testing.expect(!std.mem.eql(u8, &a, &of(6, .{}).?));
    try std.testing.expect(!std.mem.eql(u8, &a, &of(5, .{ .item_placement = .basic }).?));
    // A setting the fill never reads still makes another game.
    try std.testing.expect(!std.mem.eql(u8, &a, &of(5, .{ .enemy_health = .hard }).?));
    for (a) |c| try std.testing.expect(c < kNames.len);
}

test "the code follows the placement, not just the seed and settings" {
    var w = try fill.generate(5, .{});
    const a = ofWorld(&w, 5);
    // Two items swapped: what another version's fill might do.
    const i = for (w.placed, 0..) |p, k| {
        if (p != null and w.placed[k + 1] != null and w.placed[k + 1] != p) break k;
    } else unreachable;
    std.mem.swap(?world_mod.Item, &w.placed[i], &w.placed[i + 1]);
    try std.testing.expect(!std.mem.eql(u8, &a, &ofWorld(&w, 5)));
}

test "the code in words" {
    var buf: [128]u8 = undefined;
    var out = std.Io.Writer.fixed(&buf);
    try write(.{ 0, 12, 31, 7, 16 }, &out);
    try std.testing.expectEqualStrings("Bow, Hammer, Crystal, Pendant, Book", out.buffered());
}
