//! Retro's shops and take-any caves: what each sells, and where. VT's
//! app/Randomizer.php setShops, its shops as the region files under
//! app/Region/Standard make them (app/Shop.php, app/Shop/TakeAny.php), and
//! how z3randomizer's shopkeeper.asm plays them (both MIT).
//!
//! Without Retro every shop is the game's own, as alttpr.com's are (VT
//! makes them custom shops with the vanilla stock), and nothing here
//! changes anything.
//!
//! With Retro:
//!   - Five of the nine shops (World.retro_shops, which fill.zig picks,
//!     since the logic counts what they sell) sell arrows for 80 rupees,
//!     a key that opens any dungeon's doors for 100 and ten bombs for 50,
//!     in place of their stock. The Dark World Forest Shop's arrows cost 80
//!     as well, wherever they're sold. "Arrows" are a single arrow, which
//!     under the rupee bow is the quiver: once Link has one, each shot costs
//!     rupees (retro.zig).
//!   - Five of the 31 caves VT calls take-anys (fairy caves, hint caves, the
//!     fortune tellers and gamblers: single-entrance caves with nothing to
//!     find) become an old man's: four offer a blue potion or a heart
//!     container, take one and the other's gone; the fifth offers a sword
//!     (300 rupees under vanilla or swordless weapons). Which five is this
//!     file's own pick, from the seed: kTakeAnySalt starts an rng stream of
//!     its own, so the fill's placement doesn't change it. VT has no logic
//!     for them. With entrance shuffle they're the Entrance Randomizer's
//!     pick instead (erPlan), each the cave wherever its door is now.
//!
//! A take-any works as in z3randomizer: its cave's door leads into one of
//! the shop rooms instead (TakeAny's writes to the overworld entrance table
//! at 0x1BBB73: entrance 0x46 to the Kakariko Shop's room, 0x58 to the Lake
//! Hylia Shop's, 0x60 to the Dark World shops'), and the shop room knows
//! which shop it is by the door Link came in through (PreviousOverworldDoor,
//! the overworld door's index plus one). A shop room's exit goes back to the
//! door that was used, so leaving comes out where Link went in.
//!
//! A take-any that's been taken from stays empty: bit i of kTakenAt is the
//! i-th take-any of kPlan's five. The game's save data ends at 0x406 and
//! z3randomizer's sram.asm leaves 0x478 to 0x49f unused (rando/save.zig
//! keeps its settings in the first 24), so 0x490 is free for it. Shop
//! items can be bought again and again, as z3randomizer's can.
const std = @import("std");
const items = @import("items.zig");
const world_mod = @import("world.zig");

const Item = items.Item;
const World = world_mod.World;
const er_data = @import("er/data.zig");
pub const Shop = world_mod.Shop;

/// Save block offset of the take-anys' taken bits.
pub const kTakenAt = 0x490;

pub const Ware = struct {
    item: Item,
    price: u16,
};

/// Up to three things on the counter, left to right.
pub const Stock = [3]?Ware;

pub const ShopInfo = struct {
    name: []const u8,
    room: u16,
    /// The overworld door's index plus one, or 0 for any (the Death
    /// Mountain shop, whose room is its own).
    door: u8,
    stock: Stock,
};

fn sale(item: Item, price: u16) ?Ware {
    return .{ .item = item, .price = price };
}

/// The nine shops in World.Shop's order, with their own stock.
pub const kShops = [_]ShopInfo{
    .{ .name = "Light World Kakariko Shop", .room = 0x11f, .door = 0x46, .stock = .{ sale(.red_potion, 150), sale(.heart, 10), sale(.ten_bombs, 50) } },
    .{ .name = "Light World Lake Hylia Shop", .room = 0x112, .door = 0x58, .stock = .{ sale(.red_potion, 150), sale(.heart, 10), sale(.ten_bombs, 50) } },
    .{ .name = "Light World Death Mountain Shop", .room = 0x0ff, .door = 0x00, .stock = .{ sale(.red_potion, 150), sale(.heart, 10), sale(.ten_bombs, 50) } },
    .{ .name = "Dark World Forest Shop", .room = 0x110, .door = 0x75, .stock = .{ sale(.red_shield, 500), sale(.bee, 10), sale(.ten_arrows, 30) } },
    .{ .name = "Dark World Lumberjack Hut Shop", .room = 0x10f, .door = 0x57, .stock = .{ sale(.red_potion, 150), sale(.blue_shield, 50), sale(.ten_bombs, 50) } },
    .{ .name = "Dark World Outcasts Shop", .room = 0x10f, .door = 0x60, .stock = .{ sale(.red_potion, 150), sale(.blue_shield, 50), sale(.ten_bombs, 50) } },
    .{ .name = "Dark World Lake Hylia Shop", .room = 0x10f, .door = 0x74, .stock = .{ sale(.red_potion, 150), sale(.blue_shield, 50), sale(.ten_bombs, 50) } },
    .{ .name = "Dark World Potion Shop", .room = 0x10f, .door = 0x6f, .stock = .{ sale(.red_potion, 150), sale(.blue_shield, 50), sale(.ten_bombs, 50) } },
    .{ .name = "Dark World Death Mountain Shop", .room = 0x112, .door = 0x6e, .stock = .{ sale(.red_potion, 150), sale(.heart, 10), sale(.ten_bombs, 50) } },
};

comptime {
    std.debug.assert(kShops.len == std.enums.values(Shop).len);
}

/// What Retro's five shops sell.
pub const kRetroStock: Stock = .{ sale(.shop_arrow, 80), sale(.shop_key, 100), sale(.ten_bombs, 50) };

pub const TakeAnyInfo = struct {
    name: []const u8,
    /// The cave's overworld door, its index plus one.
    door: u8,
    /// The entrance it leads to instead, and that entrance's room.
    entrance: u8,
};

fn ta(name: []const u8, door: u8, entrance: u8) TakeAnyInfo {
    return .{ .name = name, .door = door, .entrance = entrance };
}

/// The take-any caves, in VT's region order.
pub const kTakeAnys = [_]TakeAnyInfo{
    ta("Fortune Teller (Light)", 0x65, 0x46),
    ta("Bush Covered House", 0x44, 0x46),
    ta("Lost Woods Gamble", 0x3c, 0x58),
    ta("Lumberjack House", 0x76, 0x46),
    ta("Snitch Lady East", 0x3e, 0x46),
    ta("Snitch Lady West", 0x3f, 0x46),
    ta("Bomb Hut", 0x4a, 0x46),
    ta("Long Fairy Cave", 0x55, 0x58),
    ta("Lake Hylia Fairy", 0x5e, 0x58),
    ta("Hookshot Fairy", 0x50, 0x58),
    ta("Dark Sanctuary Hint", 0x5a, 0x58),
    ta("Fortune Teller (Dark)", 0x66, 0x60),
    ta("Archery Game", 0x59, 0x60),
    ta("Bonk Fairy (Dark)", 0x78, 0x58),
    ta("Dark Lake Hylia Ledge Fairy", 0x81, 0x58),
    ta("Dark Lake Hylia Ledge Hint", 0x6a, 0x58),
    ta("Dark Lake Hylia Ledge Spike Cave", 0x7c, 0x58),
    ta("20 Rupee Cave", 0x7b, 0x58),
    ta("50 Rupee Cave", 0x79, 0x58),
    ta("Bonk Fairy (Light)", 0x77, 0x58),
    ta("Desert Fairy", 0x72, 0x58),
    ta("Good Bee Cave", 0x6b, 0x58),
    ta("Lake Hylia Fortune Teller", 0x73, 0x46),
    ta("Light Hype Fairy", 0x6c, 0x58),
    ta("Kakariko Gamble Game", 0x67, 0x46),
    ta("Dark Desert Fairy", 0x56, 0x58),
    ta("Dark Desert Hint", 0x62, 0x58),
    ta("Dark Lake Hylia Fairy", 0x6d, 0x58),
    ta("East Dark World Hint", 0x69, 0x58),
    ta("Palace of Darkness Hint", 0x68, 0x60),
    ta("Dark Death Mountain Fairy", 0x70, 0x58),
};

/// The room each take-any entrance leads to.
pub fn entranceRoom(entrance: u8) u16 {
    return switch (entrance) {
        0x46 => 0x11f,
        0x58 => 0x112,
        else => 0x10f,
    };
}

/// Starts the take-anys' rng stream from the seed.
const kTakeAnySalt: u64 = 0x7a6b_e41f_0d5c_93a1;

/// A file's take-anys: four with a blue potion and a heart container, then
/// the old man's sword, each an index into kTakeAnys, with the door each is
/// behind (its index plus one, as the door that leads there unshuffled is
/// known, rando/er/engine.zig's vanillaDoorFor) and the entrance it leads
/// to instead.
pub const Plan = struct {
    take_anys: [5]u8 = @splat(0),
    doors: [5]u8 = @splat(0),
    entrances: [5]u8 = @splat(0),
    /// The fifth's prize: a sword, or rupees without swords to find.
    sword: Item = .progressive_sword,
    /// With entrance shuffle, the Entrance Randomizer's region each is
    /// (the fifth its "Old Man Sword Cave", the rest its "Take-Any #n").
    er_regions: [5]?er_data.Region = @splat(null),
};

/// The take-anys for seed `seed` with settings `cfg` (Retro's): VT's pick,
/// or with entrance shuffle the Entrance Randomizer's (erPlan).
pub fn plan(seed: u64, cfg: world_mod.Config) Plan {
    var p = Plan{};
    if (cfg.entrance_shuffle != .none) {
        erPlan(seed, cfg, &p);
    } else {
        var prng = std.Random.DefaultPrng.init(seed ^ kTakeAnySalt);
        const r = prng.random();
        var left: [kTakeAnys.len]u8 = undefined;
        for (&left, 0..) |*l, i| l.* = @intCast(i);
        var n: usize = left.len;
        for (&p.take_anys) |*t| {
            const i = r.uintLessThan(usize, n);
            t.* = left[i];
            left[i] = left[n - 1];
            n -= 1;
        }
        for (p.take_anys, 0..) |t, i| {
            p.doors[i] = kTakeAnys[t].door;
            p.entrances[i] = kTakeAnys[t].entrance;
        }
    }
    if (cfg.weapons == .swordless or cfg.weapons == .vanilla) p.sword = .three_hundred_rupees;
    return p;
}

/// The caves ItemList.py's take_any_locations lists, by ER's region, each
/// with this file's name for it (kTakeAnys').
const kErTakeAnys = [_]struct { er_data.Region, []const u8 }{
    .{ .@"Snitch Lady (East)", "Snitch Lady East" },
    .{ .@"Snitch Lady (West)", "Snitch Lady West" },
    .{ .@"Bush Covered House", "Bush Covered House" },
    .{ .@"Light World Bomb Hut", "Bomb Hut" },
    .{ .@"Fortune Teller (Light)", "Fortune Teller (Light)" },
    .{ .@"Lake Hylia Fortune Teller", "Lake Hylia Fortune Teller" },
    .{ .@"Lumberjack House", "Lumberjack House" },
    .{ .@"Bonk Fairy (Light)", "Bonk Fairy (Light)" },
    .{ .@"Bonk Fairy (Dark)", "Bonk Fairy (Dark)" },
    .{ .@"Lake Hylia Healer Fairy", "Lake Hylia Fairy" },
    .{ .@"Swamp Healer Fairy", "Light Hype Fairy" },
    .{ .@"Desert Healer Fairy", "Desert Fairy" },
    .{ .@"Dark Lake Hylia Healer Fairy", "Dark Lake Hylia Fairy" },
    .{ .@"Dark Lake Hylia Ledge Healer Fairy", "Dark Lake Hylia Ledge Fairy" },
    .{ .@"Dark Desert Healer Fairy", "Dark Desert Fairy" },
    .{ .@"Dark Death Mountain Healer Fairy", "Dark Death Mountain Fairy" },
    .{ .@"Long Fairy Cave", "Long Fairy Cave" },
    .{ .@"Good Bee Cave", "Good Bee Cave" },
    .{ .@"20 Rupee Cave", "20 Rupee Cave" },
    .{ .@"Kakariko Gamble Game", "Kakariko Gamble Game" },
    .{ .@"50 Rupee Cave", "50 Rupee Cave" },
    .{ .@"Lost Woods Gamble", "Lost Woods Gamble" },
    .{ .@"Hookshot Fairy", "Hookshot Fairy" },
    .{ .@"Palace of Darkness Hint", "Palace of Darkness Hint" },
    .{ .@"East Dark World Hint", "East Dark World Hint" },
    .{ .@"Archery Game", "Archery Game" },
    .{ .@"Dark Lake Hylia Ledge Hint", "Dark Lake Hylia Ledge Hint" },
    .{ .@"Dark Lake Hylia Ledge Spike Cave", "Dark Lake Hylia Ledge Spike Cave" },
    .{ .@"Fortune Teller (Dark)", "Fortune Teller (Dark)" },
    .{ .@"Dark Sanctuary Hint", "Dark Sanctuary Hint" },
    .{ .@"Dark Desert Hint", "Dark Desert Hint" },
};

/// The Entrance Randomizer's take-anys (ItemList.py's set_up_take_anys, as
/// a seed with entrance shuffle on alttpr.com has them): five of its
/// take_any_locations at random (the Dark Sanctuary's left out in
/// Inverted), the last of them the old man's sword cave (entrance 0x58, the
/// Lake Hylia shop's room), and the other four each leading into one of the
/// three shop rooms at random. Each is the cave wherever its door is now
/// (region.entrances[0]), so it's known by the door that leads to its
/// region unshuffled, in the mode's own world. Its own stream of random
/// numbers, apart from the fill's and the shuffle's.
fn erPlan(seed: u64, cfg: world_mod.Config, p: *Plan) void {
    var prng = std.Random.DefaultPrng.init(seed ^ kTakeAnySalt ^ 0x4552_5441);
    const r = prng.random();
    var pool: [kErTakeAnys.len]u8 = undefined;
    var n: usize = 0;
    for (kErTakeAnys, 0..) |e, i| {
        if (cfg.inverted() and e[0] == .@"Dark Sanctuary Hint") continue;
        pool[n] = @intCast(i);
        n += 1;
    }
    // random.sample(take_any_locations, 5).
    var sample: [5]u8 = undefined;
    for (&sample) |*x| {
        const i = r.uintLessThan(usize, n);
        x.* = pool[i];
        pool[i] = pool[n - 1];
        n -= 1;
    }
    // regions.pop(): the old man's from the end, then the other four.
    const kTargets = [_]u8{ 0x58, 0x60, 0x46 };
    for (0..5) |k| {
        const slot: usize = if (k == 0) 4 else k - 1;
        const e = kErTakeAnys[sample[4 - k]];
        p.take_anys[slot] = takeAnyIndex(e[1]);
        p.er_regions[slot] = e[0];
        p.doors[slot] = erDoor(e[0], cfg);
        p.entrances[slot] = if (k == 0) 0x58 else kTargets[r.uintLessThan(usize, kTargets.len)];
    }
}

fn takeAnyIndex(name: []const u8) u8 {
    for (kTakeAnys, 0..) |t, i| {
        if (std.mem.eql(u8, t.name, name)) return @intCast(i);
    }
    unreachable;
}

/// The door (its index plus one) that leads to ER's region `reg` unshuffled
/// in `cfg`'s mode, as rando/er/engine.zig's vanillaDoorFor knows doors.
fn erDoor(reg: er_data.Region, cfg: world_mod.Config) u8 {
    const defaults = if (cfg.inverted()) &er_data.inverted_default_connections else &er_data.default_connections;
    for (defaults) |c| {
        if (c[1] != reg) continue;
        switch (er_data.kDoorAddr[@intFromEnum(c[0])]) {
            .door => |d| return d.index + 1,
            else => {},
        }
    }
    return 0;
}

/// One shop or take-any as the room being played has it.
pub const Here = struct {
    stock: Stock,
    /// A take-any: everything's free, and it's one thing and done.
    take_any: ?u3 = null,
    name: []const u8,
};

/// What's sold in room `room`, entered by overworld door `door` (its index
/// plus one), in world `w` with take-anys `p`, when it isn't the shop the
/// game has there: null for the game's own.
pub fn here(w: *const World, p: *const Plan, room: u16, door: u8) ?Here {
    if (!w.cfg.retro()) return null;
    for (p.take_anys, 0..) |t, i| {
        if (p.doors[i] != door or entranceRoom(p.entrances[i]) != room) continue;
        return .{
            .stock = if (i < 4) .{ free(.blue_potion), free(.boss_heart_container), null } else .{ free(p.sword), null, null },
            .take_any = @intCast(i),
            .name = kTakeAnys[t].name,
        };
    }
    for (kShops, 0..) |s, i| {
        if (s.room != room or (s.door != 0 and s.door != door)) continue;
        const shop: Shop = @fromBackingInt(@intCast(i));
        if (w.retro_shops.contains(shop)) return .{ .stock = kRetroStock, .name = s.name };
        if (shop == .dark_world_forest) {
            var stock = s.stock;
            stock[2] = sale(.shop_arrow, 80);
            return .{ .stock = stock, .name = s.name };
        }
        return null;
    }
    return null;
}

fn free(item: Item) ?Ware {
    return .{ .item = item, .price = 0 };
}

/// Where overworld door `door` (index plus one) leads: `entrance`, the
/// game's, unless it's one of this file's take-anys.
pub fn doorEntrance(cfg: world_mod.Config, p: *const Plan, door: u8, entrance: u8) u8 {
    if (!cfg.takeAnys()) return entrance;
    for (p.doors, p.entrances) |d, e| {
        if (d == door) return e;
    }
    return entrance;
}

pub fn taken(block: []const u8, take_any: u3) bool {
    return block[kTakenAt] & (@as(u8, 1) << take_any) != 0;
}

pub fn markTaken(block: []u8, take_any: u3) void {
    block[kTakenAt] |= @as(u8, 1) << take_any;
}

/// For the spoiler: each of the file's shops and take-anys, and what it
/// sells.
pub fn writeSpoiler(out: *std.Io.Writer, wld: *const World, p: *const Plan) !void {
    if (!wld.cfg.retro()) return;
    try out.writeAll("\nShops\n");
    for (kShops, 0..) |s, i| {
        const shop: Shop = @fromBackingInt(@intCast(i));
        if (!wld.retro_shops.contains(shop) and shop != .dark_world_forest) continue;
        const h = here(wld, p, s.room, if (s.door == 0) 1 else s.door).?;
        try writeStock(out, s.name, h.stock);
    }
    for (p.take_anys, 0..) |t, i| {
        const h = here(wld, p, entranceRoom(p.entrances[i]), p.doors[i]).?;
        try writeStock(out, kTakeAnys[t].name, h.stock);
    }
}

fn writeStock(out: *std.Io.Writer, name: []const u8, stock: Stock) !void {
    try out.print("  {s}:", .{name});
    for (stock) |maybe| {
        const ware = maybe orelse continue;
        try out.print(" {t}", .{ware.item});
        if (ware.price != 0) try out.print(" ({d})", .{ware.price});
    }
    try out.writeAll("\n");
}

const testing = std.testing;

test "five different take-anys, the same for a seed, another for another" {
    const cfg = world_mod.Config{ .mode = .retro };
    const a = plan(5, cfg);
    try testing.expectEqualSlices(u8, &a.take_anys, &plan(5, cfg).take_anys);
    for (a.take_anys, 0..) |t, i| {
        try testing.expect(t < kTakeAnys.len);
        for (a.take_anys[0..i]) |u| try testing.expect(t != u);
    }
    var differ = false;
    for (6..20) |s| differ = differ or !std.mem.eql(u8, &a.take_anys, &plan(s, cfg).take_anys);
    try testing.expect(differ);
    try testing.expectEqual(Item.progressive_sword, a.sword);
    try testing.expectEqual(Item.three_hundred_rupees, plan(5, .{ .mode = .retro, .weapons = .swordless }).sword);
}

test "Retro's shops and caves, and nothing at all without Retro" {
    var wld = World.init(.{ .mode = .retro });
    wld.retro_shops.insert(.dark_world_lumberjack_hut);
    wld.retro_shops.insert(.light_world_death_mountain);
    const p = plan(9, wld.cfg);

    const hut = here(&wld, &p, 0x10f, 0x57).?;
    try testing.expectEqual(Item.shop_key, hut.stock[1].?.item);
    try testing.expectEqual(@as(u16, 100), hut.stock[1].?.price);
    try testing.expectEqual(@as(?u3, null), hut.take_any);
    // The same room by another door is another shop: the game's own.
    try testing.expectEqual(@as(?Here, null), here(&wld, &p, 0x10f, 0x60));
    // The Death Mountain shop's room is its own, whichever door.
    try testing.expectEqual(Item.shop_arrow, here(&wld, &p, 0x0ff, 0x12).?.stock[0].?.item);
    // The Forest Shop's arrows cost 80 and are the quiver.
    const forest = here(&wld, &p, 0x110, 0x75).?;
    try testing.expectEqual(Item.red_shield, forest.stock[0].?.item);
    try testing.expectEqual(Item.shop_arrow, forest.stock[2].?.item);
    try testing.expectEqual(@as(u16, 80), forest.stock[2].?.price);

    for (p.take_anys, 0..) |t, i| {
        const info = kTakeAnys[t];
        try testing.expectEqual(info.entrance, doorEntrance(wld.cfg, &p, info.door, 0x99));
        const h = here(&wld, &p, entranceRoom(info.entrance), info.door).?;
        try testing.expectEqual(@as(?u3, @intCast(i)), h.take_any);
        try testing.expectEqual(if (i < 4) Item.blue_potion else Item.progressive_sword, h.stock[0].?.item);
        try testing.expectEqual(@as(u16, 0), h.stock[0].?.price);
    }

    const open = World.init(.{});
    try testing.expectEqual(@as(?Here, null), here(&open, &p, 0x10f, 0x57));
    try testing.expectEqual(@as(u8, 0x99), doorEntrance(open.cfg, &p, kTakeAnys[p.take_anys[0]].door, 0x99));
}

test "a take-any once taken stays taken" {
    var block: [0x500]u8 = @splat(0);
    try testing.expect(!taken(&block, 3));
    markTaken(&block, 3);
    try testing.expect(taken(&block, 3));
    try testing.expect(!taken(&block, 2));
}

test "with entrance shuffle, the Entrance Randomizer's take-anys: five of its caves, the last the sword's" {
    for ([_]world_mod.Config.Mode{ .retro, .inverted }) |mode| {
        var seed: u64 = 1;
        while (seed < 40) : (seed += 1) {
            const cfg: world_mod.Config = .{ .mode = mode, .entrance_shuffle = .full };
            const p = plan(seed, cfg);
            try testing.expectEqual(@as(u8, 0x58), p.entrances[4]);
            for (p.take_anys, 0..) |t, i| {
                try testing.expect(p.doors[i] != 0);
                try testing.expect(p.entrances[i] == 0x58 or p.entrances[i] == 0x60 or p.entrances[i] == 0x46);
                if (mode == .inverted) try testing.expect(!std.mem.eql(u8, kTakeAnys[t].name, "Dark Sanctuary Hint"));
                for (p.take_anys[0..i]) |u| try testing.expect(u != t);
            }
            try testing.expectEqual(p, plan(seed, cfg));
        }
    }
}
