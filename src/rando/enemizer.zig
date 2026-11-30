//! The table-driven half of alttpr.com's Enemizer settings: how much enemies
//! hurt (Enemy Damage), how much they take (Enemy Health), and what's under
//! a room's pots (Pot Shuffle). A port of what Enemizer (github.com/
//! cassidoxa/Enimizer, 6.1.0.180, the version alttpr.com runs) writes to the
//! ROM for them: Randomization.cs's Randomize_Sprites_HP, Randomize_Sprites_DMG,
//! ShuffleDamageGroups and SetKillableThief, and PotListing.cs's randomizePots.
//! VT turns alttpr.com's choices into Enemizer's options in app/Enemizer.php.
//!
//! Everything here is a pure function of the seed and the settings, each from
//! its own rng stream (a salt on the seed, as shops.zig does for the
//! take-anys), so the item placement never moves when they change and the
//! same seed and settings always come to the same tables. rando/enemies.zig
//! puts them in the running game.
const std = @import("std");
const world = @import("world.zig");
const tables = @import("enemy_tables.zig");
const sprite_tables = @import("../sprite_tables.zig");

const Config = world.Config;

/// The sprites Enemizer leaves alone when it changes health and damage:
/// the bosses and their parts, Agahnim and Ganon.
const kBossSprites = [_]u8{
    0x54, 0x09, 0x53, 0x88, 0x89, 0x53, 0x8C, 0x92, 0x70, 0xBD, 0xBE, 0xBF, 0xCB,
    0xCE, 0xA2, 0xA3, 0x8D, 0x7A, 0x7B, 0xCC, 0xCD, 0xA4, 0xD6, 0xD7,
};

fn isBoss(j: usize) bool {
    for (kBossSprites) |b| if (b == j) return true;
    return false;
}

pub const kSpriteCount = sprite_tables.kSpriteInit_Health.len;
pub const kThief: u8 = 0xC4;

const kHealthSalt: u64 = 0x3c1f_9a27_e0b4_6d58;
const kDamageSalt: u64 = 0x91d4_2e6b_7f03_c8a5;
const kPotSalt: u64 = 0x5e72_b10d_a9c6_3f84;
/// Starts the enemy shuffle's own stream (rando/enemy_shuffle.zig), and its
/// coin for a killable Thief.
pub const kEnemySalt: u64 = 0xd04b_6a39_8e25_f1c7;

/// A seed's health and damage tables: what SpritePrep_LoadProperties gives
/// each sprite type, and what each damage class takes off Link in each mail.
pub const Stats = struct {
    /// kSpriteInit_Health.
    health: [kSpriteCount]u8 = sprite_tables.kSpriteInit_Health,
    /// kSpriteInit_BumpDamage: the damage class in the low four bits.
    bump_damage: [kSpriteCount]u8 = sprite_tables.kSpriteInit_BumpDamage,
    /// kPlayerDamages: ten damage classes, green, blue and red mail each.
    player_damage: [30]i8 = sprite_tables.kPlayerDamages,
};

/// SetKillableThief's choice: VT's AllowKillableThief, on with Shuffled
/// enemies, a coin flip with Random ones.
pub fn killableThief(seed: u64, cfg: Config) bool {
    return switch (cfg.enemy_shuffle) {
        .none => false,
        .shuffled => true,
        .random => blk: {
            var prng = std.Random.DefaultPrng.init(seed ^ kEnemySalt ^ 0x7417);
            break :blk prng.random().boolean();
        },
    };
}

/// Seed `seed`'s tables with settings `cfg`.
pub fn stats(seed: u64, cfg: Config) Stats {
    var s = Stats{};
    // SetKillableThief runs first, so the Thief gets a soldier's 4 before
    // health is shuffled.
    if (killableThief(seed, cfg) and s.health[kThief] != 0xff) s.health[kThief] = 4;
    randomizeHealth(&s.health, seed, cfg);
    randomizeDamage(&s, seed, cfg);
    return s;
}

/// Randomize_Sprites_HP: every sprite that has health and isn't a boss gets
/// some from a range: Easy 1 to 3, Hard 2 to 24, Expert 4 to 49 (VT's easy,
/// hard and expert are Enemizer's Easy, Hard and Patty).
fn randomizeHealth(health: *[kSpriteCount]u8, seed: u64, cfg: Config) void {
    const min: u8, const max: u8 = switch (cfg.enemy_health) {
        .default => return,
        .easy => .{ 1, 4 },
        .hard => .{ 2, 25 },
        .expert => .{ 4, 50 },
    };
    var prng = std.Random.DefaultPrng.init(seed ^ kHealthSalt);
    const r = prng.random();
    for (health, 0..) |*h, j| {
        if (h.* == 0xff or isBoss(j)) continue;
        h.* = r.intRangeLessThan(u8, min, max);
    }
}

/// Randomize_Sprites_DMG and ShuffleDamageGroups: every sprite but the
/// bosses gets one of the first eight damage classes, the whole byte as
/// Enemizer writes it, and the ten classes get new damage. Shuffled keeps
/// blue mail at three quarters of green's and red at three eighths, up to
/// four hearts in green; Random picks each mail's on its own, up to eight.
/// AllowEnemyZeroDamage is on, so anything may do none.
fn randomizeDamage(s: *Stats, seed: u64, cfg: Config) void {
    if (cfg.enemy_damage == .default) return;
    const chaos = cfg.enemy_damage == .random;
    var prng = std.Random.DefaultPrng.init(seed ^ kDamageSalt);
    const r = prng.random();
    for (&s.bump_damage, 0..) |*d, j| {
        if (isBoss(j)) continue;
        d.* = r.uintLessThan(u8, 8);
    }
    const max: u8 = if (chaos) 64 else 32;
    for (0..10) |i| {
        const green = r.uintLessThan(u8, max);
        const blue, const red = if (chaos)
            .{ r.uintLessThan(u8, max), r.uintLessThan(u8, max) }
        else
            .{ @as(u8, @intCast(@as(u16, green) * 3 / 4)), @as(u8, @intCast(@as(u16, green) * 3 / 8)) };
        s.player_damage[i * 3 + 0] = @bitCast(green);
        s.player_damage[i * 3 + 1] = @bitCast(blue);
        s.player_damage[i * 3 + 2] = @bitCast(red);
    }
}

// ---------------------------------------------------------------------------
// Pot shuffle
// ---------------------------------------------------------------------------

/// Pot room `room`'s secrets as Pot Shuffle leaves them: every pot of the
/// room (PotListing.cs's) with its place and what's in it, the first `len`
/// to be written over the room's own list.
pub const PotList = struct {
    room: u16,
    entries: [32][3]u8 = undefined,
    len: usize = 0,
};

/// randomizePots for one room: the hole pots keep their holes; a pot kept
/// for a key or a switch gets it; then each of the room's other things goes
/// in a pot picked at random. In Retro (fixRetroArrows) arrows are blue
/// rupees.
fn shufflePotRoom(r: std.Random, g: *const tables.PotRoom, retro: bool) PotList {
    var out = PotList{ .room = g.room };
    var items: [32]u8 = undefined;
    var n_items: usize = 0;
    for (g.items) |it| {
        if (it == 0x80) continue;
        items[n_items] = if (retro and it == 0x09) 0x07 else it;
        n_items += 1;
    }
    // The pots not given to a hole, as indexes into g.pots.
    var empty: [32]u8 = undefined;
    var n_empty: usize = 0;
    var reserved_key = false;
    var reserved_switch = false;
    for (g.pots, 0..) |p, i| {
        if (p.reserved == 3) {
            out.entries[out.len] = .{ p.x, p.y, 0x80 };
            out.len += 1;
        } else {
            empty[n_empty] = @intCast(i);
            n_empty += 1;
        }
        if (p.reserved == 1) reserved_key = true;
        if (p.reserved == 2) reserved_switch = true;
    }
    const Remove = struct {
        fn item(list: []u8, n: *usize, v: u8) void {
            for (list[0..n.*], 0..) |x, i| if (x == v) {
                std.mem.copyForwards(u8, list[i .. n.* - 1], list[i + 1 .. n.*]);
                n.* -= 1;
                return;
            };
        }
    };
    // Enemizer picks a pot index among the empty ones' count but looks it up
    // in the room's whole list, and tries again until it lands on the kept
    // pot. Every room's kept pot is in reach, so this always ends.
    var tries: usize = 0;
    while ((reserved_key or reserved_switch) and tries < 10000) : (tries += 1) {
        inline for (.{ .{ 1, 0x08 }, .{ 2, 0x88 } }) |kind| {
            const want = if (kind[0] == 1) &reserved_key else &reserved_switch;
            if (want.*) {
                const pid = r.uintLessThan(usize, n_empty);
                if (g.pots[pid].reserved == kind[0]) {
                    Remove.item(&items, &n_items, kind[1]);
                    out.entries[out.len] = .{ g.pots[pid].x, g.pots[pid].y, kind[1] };
                    out.len += 1;
                    Remove.item(&empty, &n_empty, @intCast(pid));
                    want.* = false;
                }
            }
        }
    }
    while (n_items > 0 and n_empty > 0) {
        const pid = r.uintLessThan(usize, n_empty);
        const oid = items[r.uintLessThan(usize, n_items)];
        const p = g.pots[empty[pid]];
        out.entries[out.len] = .{ p.x, p.y, oid };
        out.len += 1;
        Remove.item(&items, &n_items, oid);
        std.mem.copyForwards(u8, empty[pid .. n_empty - 1], empty[pid + 1 .. n_empty]);
        n_empty -= 1;
    }
    return out;
}

/// Every pot room's new list for seed `seed`, in kPotRooms' order.
pub fn shufflePots(seed: u64, cfg: Config) [tables.kPotRooms.len]PotList {
    var out: [tables.kPotRooms.len]PotList = undefined;
    var prng = std.Random.DefaultPrng.init(seed ^ kPotSalt);
    const r = prng.random();
    for (&tables.kPotRooms, &out) |*g, *o| o.* = shufflePotRoom(r, g, cfg.retro());
    return out;
}

/// Writes pot shuffle's lists over `secrets`, a copy of kDungeonSecrets (a
/// table of each room's offset, then each room's list of three-byte
/// entries ended by FF FF), as Enemizer writes them over the ROM's: from
/// the start of each room's list. A room whose list is too short, which
/// none of the game's is, is left as it is.
pub fn applyPots(secrets: []u8, lists: []const PotList) void {
    for (lists) |*l| {
        const at = 2 * @as(usize, l.room);
        if (at + 2 > secrets.len) continue;
        const off: usize = std.mem.readInt(u16, secrets[at..][0..2], .little);
        var n: usize = 0;
        while (off + n * 3 + 2 <= secrets.len and
            std.mem.readInt(u16, secrets[off + n * 3 ..][0..2], .little) != 0xffff) n += 1;
        if (n < l.len) continue;
        for (l.entries[0..l.len], 0..) |e, i| @memcpy(secrets[off + i * 3 ..][0..3], &e);
    }
}

// ---------------------------------------------------------------------------
// Tile rooms
// ---------------------------------------------------------------------------

/// Whether alttpr.com runs Enemizer on a seed at all (VT's World::isEnemized):
/// boss shuffle or any of the four settings here.
pub fn enemized(cfg: Config) bool {
    return cfg.boss_shuffle != .none or cfg.enemy_shuffle != .none or cfg.pot_shuffle or
        cfg.enemy_damage != .default or cfg.enemy_health != .default;
}

const kMoldormSalt: u64 = 0x2a8f_57c3_d6e1_094b;

/// BootlegMagic, which VT always turns on: whenever Enemizer runs, Moldorm
/// has 1 to 8 eyes, picked from the seed. The eyes less one, as the game's
/// loop counts them (1 in the game).
pub fn moldormEyes(seed: u64) u8 {
    var prng = std.Random.DefaultPrng.init(seed ^ kMoldormSalt);
    return prng.random().uintLessThan(u8, 8);
}

/// RandomizeTileTrapPattern: with Random enemies, the tile rooms throw their
/// tiles in one of Enemizer's patterns (tiles/*.json), picked from the seed.
pub fn tilePattern(seed: u64, cfg: Config) ?u8 {
    if (cfg.enemy_shuffle != .random) return null;
    var prng = std.Random.DefaultPrng.init(seed ^ kEnemySalt ^ 0x711e);
    return @intCast(prng.random().uintLessThan(usize, tables.kTilePatterns.len));
}

/// A tile room's spawn spot `i` of pattern `p` (TileCollection.UpdateRom):
/// x and y within the room, as Overlord14_TileRoom's tables have them.
pub fn tileSpot(p: u8, i: usize) [2]u8 {
    const t = tables.kTilePatterns[p].tiles[i];
    return .{ (t[0] + 3) * 16, (t[1] + 4) * 16 };
}

const testing = std.testing;

test "health and damage stay the game's unless they're shuffled" {
    const s = stats(7, .{});
    try testing.expectEqualSlices(u8, &sprite_tables.kSpriteInit_Health, &s.health);
    try testing.expectEqualSlices(u8, &sprite_tables.kSpriteInit_BumpDamage, &s.bump_damage);
    try testing.expectEqualSlices(i8, &sprite_tables.kPlayerDamages, &s.player_damage);
}

test "enemy health comes from Enemizer's ranges, and bosses keep theirs" {
    inline for (.{ .{ .easy, 1, 3 }, .{ .hard, 2, 24 }, .{ .expert, 4, 49 } }) |c| {
        const s = stats(11, .{ .enemy_health = c[0] });
        for (s.health, 0..) |h, j| {
            const orig = sprite_tables.kSpriteInit_Health[j];
            if (orig == 0xff or isBoss(j)) {
                try testing.expectEqual(orig, h);
            } else {
                try testing.expect(h >= c[1] and h <= c[2]);
            }
        }
    }
}

test "enemy damage: classes 0 to 7, and the mail tables Enemizer makes" {
    const s = stats(3, .{ .enemy_damage = .shuffled });
    for (s.bump_damage, 0..) |d, j| {
        if (isBoss(j)) try testing.expectEqual(sprite_tables.kSpriteInit_BumpDamage[j], d) else try testing.expect(d < 8);
    }
    for (0..10) |i| {
        const g: u8 = @bitCast(s.player_damage[i * 3]);
        try testing.expect(g < 32);
        try testing.expectEqual(@as(i8, @intCast(@as(u16, g) * 3 / 4)), s.player_damage[i * 3 + 1]);
        try testing.expectEqual(@as(i8, @intCast(@as(u16, g) * 3 / 8)), s.player_damage[i * 3 + 2]);
    }
    const c = stats(3, .{ .enemy_damage = .random });
    for (c.player_damage) |d| try testing.expect(d >= 0 and d < 64);
}

test "a killable Thief starts at 4 health, then takes the shuffle with the rest" {
    try testing.expectEqual(@as(u8, 4), stats(1, .{ .enemy_shuffle = .shuffled }).health[kThief]);
    try testing.expectEqual(sprite_tables.kSpriteInit_Health[kThief], stats(1, .{}).health[kThief]);
    try testing.expect(killableThief(1, .{ .enemy_shuffle = .shuffled }));
    try testing.expect(!killableThief(1, .{}));
}

test "the same seed and settings always make the same tables" {
    const cfg = Config{ .enemy_health = .expert, .enemy_damage = .random };
    try testing.expectEqualDeep(stats(42, cfg), stats(42, cfg));
    try testing.expect(!std.meta.eql(stats(42, cfg).health, stats(43, cfg).health));
    // Each setting has its own stream: damage doesn't move when health does.
    try testing.expectEqualDeep(stats(42, cfg).player_damage, stats(42, .{ .enemy_damage = .random }).player_damage);
}

test "pot shuffle moves a room's things among its pots and keeps them all" {
    const lists = shufflePots(9, .{});
    for (&tables.kPotRooms, lists) |*g, l| {
        // The same things, holes included.
        var want: [256]u8 = @splat(0);
        var got: [256]u8 = @splat(0);
        var reserved_key = false;
        var reserved_switch = false;
        var holes: usize = 0;
        for (g.pots) |p| {
            if (p.reserved == 1) reserved_key = true;
            if (p.reserved == 2) reserved_switch = true;
            if (p.reserved == 3) holes += 1;
        }
        for (g.items) |it| if (it != 0x80) {
            want[it] += 1;
        };
        want[0x80] += @intCast(holes);
        for (l.entries[0..l.len]) |e| got[e[2]] += 1;
        // Enemizer puts a key in a key pot whether or not the room had one.
        if (reserved_key and want[0x08] == 0) want[0x08] = 1;
        if (reserved_switch and want[0x88] == 0) want[0x88] = 1;
        // More things than pots leaves the rest out.
        if (l.len < g.items.len) continue;
        try testing.expectEqualSlices(u8, &want, &got);
        // Each in a different pot of the room's.
        for (l.entries[0..l.len], 0..) |e, i| {
            var found = false;
            for (g.pots) |p| found = found or (p.x == e[0] and p.y == e[1]);
            try testing.expect(found);
            for (l.entries[0..i]) |f| try testing.expect(!(f[0] == e[0] and f[1] == e[1]));
            // A key or switch goes where the room keeps one, and a hole stays.
            for (g.pots) |p| if (p.x == e[0] and p.y == e[1]) {
                if (p.reserved == 3) try testing.expectEqual(@as(u8, 0x80), e[2]);
                if (e[2] == 0x08 and reserved_key) try testing.expectEqual(@as(u8, 1), p.reserved);
                if (e[2] == 0x88 and reserved_switch) try testing.expectEqual(@as(u8, 2), p.reserved);
            };
        }
    }
    try testing.expectEqualDeep(shufflePots(9, .{}), shufflePots(9, .{}));
}

test "Retro's pots have blue rupees for arrows" {
    for (shufflePots(5, .{ .mode = .retro })) |l| for (l.entries[0..l.len]) |e| try testing.expect(e[2] != 0x09);
}

test "pot lists are written over a room's own, in place" {
    // Room 1 with three entries, every other room pointing at the end.
    var secrets: [2 * 296 + 11]u8 = @splat(0);
    const at = 2 * 296;
    for (0..296) |i| std.mem.writeInt(u16, secrets[i * 2 ..][0..2], at + 9, .little);
    std.mem.writeInt(u16, secrets[2..4], at, .little);
    @memcpy(secrets[at..][0..11], &[_]u8{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 0xff, 0xff });
    var l = PotList{ .room = 1, .len = 2 };
    l.entries[0] = .{ 0xa, 0xb, 0xc };
    l.entries[1] = .{ 0xd, 0xe, 0xf };
    applyPots(&secrets, &.{l});
    try testing.expectEqualSlices(u8, &[_]u8{ 0xa, 0xb, 0xc, 0xd, 0xe, 0xf, 7, 8, 9, 0xff, 0xff }, secrets[at..]);
    // Too long for its room: left alone.
    l.len = 4;
    applyPots(&secrets, &.{l});
    try testing.expectEqual(@as(u8, 7), secrets[at + 6]);
}

test "a tile pattern's spots are inside the room" {
    for (0..tables.kTilePatterns.len) |p| {
        try testing.expect(tables.kTilePatterns[p].tiles.len <= 22);
        for (0..tables.kTilePatterns[p].tiles.len) |i| {
            const s = tileSpot(@intCast(p), i);
            try testing.expect(s[0] >= 0x30 and s[0] <= 0xc0 and s[1] >= 0x40 and s[1] <= 0xd0);
        }
    }
    try testing.expectEqual(@as(?u8, null), tilePattern(1, .{ .enemy_shuffle = .shuffled }));
    try testing.expect(tilePattern(1, .{ .enemy_shuffle = .random }) != null);
}

test "Enemizer runs on boss shuffle and the four settings, and Moldorm's eyes are the seed's" {
    try testing.expect(!enemized(.{}));
    try testing.expect(enemized(.{ .boss_shuffle = .simple }));
    try testing.expect(enemized(.{ .pot_shuffle = true }));
    try testing.expect(enemized(.{ .enemy_health = .easy }));
    var seen: [8]bool = @splat(false);
    for (0..200) |s| {
        const e = moldormEyes(s);
        try testing.expect(e < 8);
        try testing.expectEqual(e, moldormEyes(s));
        seen[e] = true;
    }
    for (seen) |b| try testing.expect(b);
}
