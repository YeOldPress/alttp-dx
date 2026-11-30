//! Boss shuffle: which boss waits in each arena. A port of the VT
//! randomizer's Randomizer::placeBosses and the canPlaceBoss rules
//! (github.com/sporchia/alttp_vt_randomizer, MIT).
const std = @import("std");
const world = @import("world.zig");

const Boss = world.Boss;
const BossSlot = world.BossSlot;

/// The arenas, most restrictive first, the order VT fills them in.
const kOrder = [_]BossSlot{
    .gt_top,
    .gt_middle,
    .tower_of_hera,
    .skull_woods,
    .eastern_palace,
    .desert_palace,
    .palace_of_darkness,
    .swamp_palace,
    .thieves_town,
    .ice_palace,
    .misery_mire,
    .turtle_rock,
    .gt_bottom,
};

/// Region::canPlaceBoss and the overrides in Tower of Hera, Skull Woods and
/// Ganon's Tower: who can stand in `slot`'s arena. Agahnim's two fights
/// never move, and swordless keeps Kholdstare home in Ice Palace.
pub fn canPlace(cfg: world.Config, boss: Boss, slot: BossSlot) bool {
    if (slot != .ice_palace and cfg.swordless() and boss == .kholdstare) return false;
    return switch (boss) {
        .agahnim, .agahnim2 => false,
        // The top arenas are Moldorm's: no room for those that need floor.
        .armos_knights, .arrghus, .blind, .lanmolas => slot != .tower_of_hera and slot != .gt_top,
        .trinexx => slot != .tower_of_hera and slot != .gt_top and slot != .skull_woods,
        else => true,
    };
}

/// get_random_int(min, max), both ends included.
fn int(rng: std.Random, min: usize, max: usize) usize {
    return rng.intRangeAtMost(usize, min, max);
}

/// fy_shuffle.
fn shuffle(rng: std.Random, list: []Boss) void {
    var i = list.len;
    while (i > 0) {
        i -= 1;
        const r = int(rng, 0, i);
        std.mem.swap(Boss, &list[i], &list[r]);
    }
}

/// Puts a boss in every arena of `w` for its boss_shuffle setting. With it
/// off, every arena keeps its own.
pub fn place(rng: std.Random, w: *world.World) void {
    const cfg = w.cfg;
    w.bosses = world.kVanillaBosses;
    if (cfg.boss_shuffle == .none) return;

    // Every boss but Agahnim's two, and Kholdstare when he's held home.
    var placeable_buf: [12]Boss = undefined;
    var placeable: []Boss = placeable_buf[0..0];
    for (std.enums.values(Boss)) |b| {
        if (b == .agahnim or b == .agahnim2) continue;
        if (cfg.swordless() and b == .kholdstare) continue;
        placeable_buf[placeable.len] = b;
        placeable = placeable_buf[0 .. placeable.len + 1];
    }

    // A queue: one that won't fit goes to the back (array_push/array_shift).
    var queue: [32]Boss = undefined;
    var head: usize = 0;
    var tail: usize = 0;
    switch (cfg.boss_shuffle) {
        .none, .random => {},
        // One of each, and the three that have a second arena in the
        // original game.
        .simple => {
            for (placeable) |b| {
                queue[tail] = b;
                tail += 1;
            }
            for ([_]Boss{ .armos_knights, .lanmolas, .moldorm }) |b| {
                queue[tail] = b;
                tail += 1;
            }
            shuffle(rng, queue[0..tail]);
        },
        // One of each, and three others (randomCollection(3)).
        .full => {
            for (placeable) |b| {
                queue[tail] = b;
                tail += 1;
            }
            var old_buf: [12]Boss = undefined;
            var old = old_buf[0..placeable.len];
            @memcpy(old, placeable);
            for (0..3) |_| {
                const i = int(rng, 0, old.len - 1);
                queue[tail] = old[i];
                tail += 1;
                std.mem.copyForwards(Boss, old[i .. old.len - 1], old[i + 1 ..]);
                old = old[0 .. old.len - 1];
            }
            shuffle(rng, queue[0..tail]);
        },
    }

    for (kOrder) |slot| {
        // Swordless: Ice Palace keeps Kholdstare, out of the draw.
        if (cfg.swordless() and slot == .ice_palace) continue;
        const boss = switch (cfg.boss_shuffle) {
            .none => unreachable,
            .random => blk: {
                const all = std.enums.values(Boss);
                while (true) {
                    const b = all[int(rng, 0, all.len - 1)];
                    if (canPlace(cfg, b, slot)) break :blk b;
                }
            },
            .simple, .full => blk: {
                // VT goes round the queue until one fits. Most restrictive
                // first means one always does; the bound is only a guard.
                var tries = tail - head;
                while (tries > 0) : (tries -= 1) {
                    const b = queue[head];
                    head += 1;
                    if (canPlace(cfg, b, slot)) break :blk b;
                    queue[tail] = b;
                    tail += 1;
                    if (tail == queue.len) {
                        std.mem.copyForwards(Boss, queue[0 .. tail - head], queue[head..tail]);
                        tail -= head;
                        head = 0;
                    }
                }
                break :blk slot.vanilla();
            },
        };
        w.bosses[@backingInt(slot)] = boss;
    }
}

const testing = std.testing;

fn placed(seed: u64, cfg: world.Config) world.World {
    var prng = std.Random.DefaultPrng.init(seed);
    var w = world.World.init(cfg);
    place(prng.random(), &w);
    return w;
}

test "boss shuffle off keeps every boss home" {
    const w = placed(1, .{});
    try testing.expectEqualSlices(Boss, &world.kVanillaBosses, &w.bosses);
}

test "every shuffle puts a boss each arena allows in every arena" {
    for ([_]@FieldType(world.Config, "boss_shuffle"){ .simple, .full, .random }) |mode| {
        for ([_]bool{ false, true }) |swordless| {
            var moved = false;
            for (0..300) |seed| {
                const cfg = world.Config{ .boss_shuffle = mode, .weapons = if (swordless) .swordless else .randomized };
                const w = placed(seed, cfg);
                var counts = std.enums.EnumArray(Boss, u8).initFill(0);
                for (std.enums.values(BossSlot)) |slot| {
                    const b = w.boss(slot);
                    try testing.expect(canPlace(cfg, b, slot));
                    counts.getPtr(b).* += 1;
                    if (b != slot.vanilla()) moved = true;
                }
                if (swordless) try testing.expectEqual(Boss.kholdstare, w.boss(.ice_palace));
                switch (mode) {
                    // Each once, and Armos, Lanmolas and Moldorm twice.
                    .simple => for (std.enums.values(Boss)) |b| {
                        const want: u8 = switch (b) {
                            .agahnim, .agahnim2 => 0,
                            .armos_knights, .lanmolas, .moldorm => 2,
                            else => 1,
                        };
                        try testing.expectEqual(want, counts.get(b));
                    },
                    // Each at least once, none more than twice.
                    .full => for (std.enums.values(Boss)) |b| {
                        if (b == .agahnim or b == .agahnim2) continue;
                        try testing.expect(counts.get(b) >= 1 and counts.get(b) <= 2);
                    },
                    else => {},
                }
            }
            try testing.expect(moved);
        }
    }
}

test "the same seed places the same bosses" {
    const cfg = world.Config{ .boss_shuffle = .full };
    try testing.expectEqualSlices(Boss, &placed(42, cfg).bosses, &placed(42, cfg).bosses);
}

test "seeds fill with every boss shuffle, and keep the bosses they drew" {
    const fill = @import("fill.zig");
    for ([_]@FieldType(world.Config, "boss_shuffle"){ .simple, .full, .random }) |mode| {
        for (0..4) |seed| {
            const cfg = world.Config{ .boss_shuffle = mode };
            const w = try fill.generate(seed, cfg);
            for (std.enums.values(BossSlot)) |slot| try testing.expect(canPlace(cfg, w.boss(slot), slot));
            try testing.expectEqualSlices(Boss, &w.bosses, &(try fill.generate(seed, cfg)).bosses);
        }
    }
}
