//! Making a seed: the item pool, the pendants and crystals, and the fill
//! that places everything so the game can always be finished. A port of the
//! VT randomizer's app/Randomizer.php (prepareWorld, setShops' Retro picks,
//! setMedallions, the placeBosses call, fillPrizes, setFountains),
//! app/Filler/RandomAssumed.php, the pools in config/item.php and the
//! counts app/World.php and app/World/Retro.php change for each setting
//! (github.com/sporchia/alttp_vt_randomizer, MIT).
//!
//! The same seed and settings always make the same placement here, but not
//! the same as alttpr.com's: VT's PHP random numbers aren't ours.
//!
//! The hard and expert item pools are the normal one: as in VT, the game
//! turns the swords, shields, mail, bows and hearts past each pool's limit
//! into twenty rupees as they're picked up (Config.overflow).
//!
//! Files made before the settings existed (Config.legacy_v1) make their
//! seeds as v1 did, which differs from VT in two places: pendants stay
//! pendants and crystals crystals, and Misery Mire and Turtle Rock open with
//! their vanilla medallions. Every v1 setting (item placement and
//! accessibility) fills exactly as it did then.
const std = @import("std");
const world_mod = @import("world.zig");
const items_mod = @import("items.zig");
const locs = @import("locations.zig");

const World = world_mod.World;
const Config = world_mod.Config;
const Shop = world_mod.Shop;
const Item = items_mod.Item;
const Items = items_mod.Items;
const Loc = locs.Loc;

pub const Error = error{ NoAvailableLocation, TooManyItems, CannotPlacePrize, Unwinnable };

/// A list of items, in order, with room for the whole pool.
const List = struct {
    buf: [512]Item = undefined,
    len: usize = 0,

    fn add(self: *List, it: Item) void {
        self.buf[self.len] = it;
        self.len += 1;
    }

    fn addN(self: *List, it: Item, n: usize) void {
        for (0..n) |_| self.add(it);
    }

    fn slice(self: *List) []Item {
        return self.buf[0..self.len];
    }

    fn pop(self: *List) ?Item {
        if (self.len == 0) return null;
        self.len -= 1;
        return self.buf[self.len];
    }

    fn appendAll(self: *List, other: []const Item) void {
        for (other) |it| self.add(it);
    }

    fn toItems(self: *const List) Items {
        var out = Items{};
        for (self.buf[0..self.len]) |it| out.add(it);
        return out;
    }
};

/// A list of locations, in order.
const LocList = struct {
    buf: [locs.kLocs.len]Loc = undefined,
    len: usize = 0,

    fn add(self: *LocList, l: Loc) void {
        self.buf[self.len] = l;
        self.len += 1;
    }

    fn slice(self: *LocList) []Loc {
        return self.buf[0..self.len];
    }

    fn empty(self: *const LocList, w: *const World) LocList {
        var out = LocList{};
        for (self.buf[0..self.len]) |l| {
            if (w.itemAt(l) == null) out.add(l);
        }
        return out;
    }

    fn reversed(self: *const LocList) LocList {
        var out = LocList{};
        var i = self.len;
        while (i > 0) {
            i -= 1;
            out.add(self.buf[i]);
        }
        return out;
    }
};

const Gen = struct {
    rng: std.Random.DefaultPrng,
    w: World,

    fn random(g: *Gen) std.Random {
        return g.rng.random();
    }

    /// get_random_int(min, max), both ends included.
    fn int(g: *Gen, min: usize, max: usize) usize {
        return g.random().intRangeAtMost(usize, min, max);
    }

    fn shuffle(g: *Gen, list: []Item) void {
        g.random().shuffle(Item, list);
    }

    /// Collection::randomCollection(n): n of them, in random order.
    fn randomLocs(g: *Gen, from: *const LocList, n: usize) LocList {
        var old = from.*;
        var out = LocList{};
        var left = n;
        while (left > 0 and old.len > 0) : (left -= 1) {
            const i = g.int(0, old.len - 1);
            out.add(old.buf[i]);
            std.mem.copyForwards(Loc, old.buf[i .. old.len - 1], old.buf[i + 1 .. old.len]);
            old.len -= 1;
        }
        return out;
    }

    /// World.getBottle: a bottle, empty or with anything catchable in it
    /// (no fairy where the item functionality lets none be caught).
    fn bottle(g: *Gen, filled: bool) Item {
        const kBottles = [_]Item{ .bottle, .bottle_with_red_potion, .bottle_with_green_potion, .bottle_with_blue_potion, .bottle_with_bee, .bottle_with_gold_bee, .bottle_with_fairy };
        const last = kBottles.len - @as(usize, if (g.w.cfg.catchableFairies()) 1 else 2);
        return kBottles[g.int(if (filled) 1 else 0, last)];
    }

    // ------------------------------------------------------------ pools

    /// config/item.php's 'dungeon': every dungeon's keys, big key, map and
    /// compass. Retro's World takes out the keys its shops sell instead
    /// (all of Palace of Darkness's and Ganon's Tower's, and with the hard
    /// and expert pools Turtle Rock's and Swamp Palace's too).
    fn dungeonPool(cfg: Config, list: *List) void {
        const kCounts = [_]struct { Item, usize }{
            .{ .big_key_a2, 1 }, .{ .big_key_d1, 1 }, .{ .big_key_d2, 1 }, .{ .big_key_d3, 1 },
            .{ .big_key_d4, 1 }, .{ .big_key_d5, 1 }, .{ .big_key_d6, 1 }, .{ .big_key_d7, 1 },
            .{ .big_key_p1, 1 }, .{ .big_key_p2, 1 }, .{ .big_key_p3, 1 }, .{ .key_a2, 4 },
            .{ .key_d1, 6 },     .{ .key_d2, 1 },     .{ .key_d3, 3 },     .{ .key_d4, 1 },
            .{ .key_d5, 2 },     .{ .key_d6, 3 },     .{ .key_d7, 4 },     .{ .key_a1, 2 },
            .{ .key_h2, 1 },     .{ .key_p2, 1 },     .{ .key_p3, 1 },     .{ .map_a2, 1 },
            .{ .map_d1, 1 },     .{ .map_d2, 1 },     .{ .map_d3, 1 },     .{ .map_d4, 1 },
            .{ .map_d5, 1 },     .{ .map_d6, 1 },     .{ .map_d7, 1 },     .{ .map_h2, 1 },
            .{ .map_p1, 1 },     .{ .map_p2, 1 },     .{ .map_p3, 1 },     .{ .compass_a2, 1 },
            .{ .compass_d1, 1 }, .{ .compass_d2, 1 }, .{ .compass_d3, 1 }, .{ .compass_d4, 1 },
            .{ .compass_d5, 1 }, .{ .compass_d6, 1 }, .{ .compass_d7, 1 }, .{ .compass_p1, 1 },
            .{ .compass_p2, 1 }, .{ .compass_p3, 1 },
        };
        for (kCounts) |e| {
            const none = cfg.retro() and switch (e[0]) {
                .key_d1, .key_a2 => true,
                .key_d7, .key_d2 => cfg.item_pool != .normal,
                else => false,
            };
            list.addN(e[0], if (none) 0 else e[1]);
        }
    }

    /// config/item.php's 'advancement', the bottles each drawn at random,
    /// and the Triforce Hunt goals' pieces (alttp.goals' item.count).
    fn advancementPool(g: *Gen, list: *List) void {
        list.addN(.progressive_sword, 4);
        list.addN(.boss_heart_container, 10);
        for (0..4) |_| list.add(g.bottle(false));
        inline for (.{ .bombos, .book_of_mudora, .cane_of_somaria, .cape, .ether, .fire_rod, .flippers, .hammer, .hookshot, .ice_rod, .lamp, .magic_mirror, .moon_pearl, .mushroom, .ocarina_inactive, .pegasus_boots, .powder, .quake, .shovel }) |it| list.add(it);
        list.addN(.progressive_glove, 2);
        list.addN(.progressive_bow, 2);
        list.add(.bug_catching_net);
        list.addN(.progressive_shield, 3);
        list.add(.cane_of_byrna);
        list.add(.ten_bombs);
        list.add(.half_magic);
        list.addN(.triforce_piece, g.w.cfg.triforcePieces().pool);
    }

    /// config/item.php's 'nice'.
    fn nicePool(list: *List) void {
        list.add(.heart_container);
        list.addN(.progressive_armor, 2);
        list.add(.boomerang);
        list.add(.red_boomerang);
        list.add(.one_hundred_rupees);
        list.addN(.three_hundred_rupees, 5);
    }

    /// config/item.php's 'junk', with the twenty rupees Retro's World adds
    /// for the keys it took out.
    fn junkPool(cfg: Config, list: *List) void {
        list.addN(.piece_of_heart, 24);
        list.add(.arrow);
        list.addN(.ten_arrows, 12);
        list.addN(.three_bombs, 16);
        list.addN(.one_rupee, 2);
        list.addN(.five_rupees, 4);
        list.addN(.twenty_rupees, 28);
        list.addN(.fifty_rupees, 7);
        if (cfg.retro()) list.addN(.twenty_rupees2, if (cfg.item_pool == .normal) 10 else 15);
    }

    // ----------------------------------------------- the world's set up

    /// Randomizer.setShops, as far as the fill goes: Retro's five shops that
    /// sell a key, arrows and bombs (never Inverted's Dark World Lake Hylia
    /// Shop, which is its Link's house's neighbor). The game stocks them
    /// (shops.zig); the logic counts what they sell (World.retro_shops).
    fn setShops(g: *Gen) void {
        if (!g.w.cfg.retro()) return;
        var shops: [std.enums.values(Shop).len]Shop = undefined;
        var n: usize = 0;
        for (std.enums.values(Shop)) |s| {
            if (g.w.cfg.inverted() and s == .dark_world_lake_hylia) continue;
            shops[n] = s;
            n += 1;
        }
        var left: usize = 5;
        while (left > 0 and n > 0) : (left -= 1) {
            const i = g.int(0, n - 1);
            g.w.retro_shops.insert(shops[i]);
            std.mem.copyForwards(Shop, shops[i .. n - 1], shops[i + 1 .. n]);
            n -= 1;
        }
    }

    /// Randomizer.setMedallions: Misery Mire's and Turtle Rock's, each any
    /// of the three.
    fn setMedallions(g: *Gen) void {
        const kMedallions = [_]Item{ .ether, .bombos, .quake };
        inline for (.{ Loc.misery_mire_medallion, Loc.turtle_rock_medallion }) |l| {
            if (g.w.itemAt(l) == null) g.w.placed[@backingInt(l)] = kMedallions[g.int(0, 2)];
        }
    }

    // ----------------------------------------------------------- prizes

    fn isPrize(l: Loc) bool {
        return switch (World.info(l).kind) {
            .prize_crystal, .prize_pendant => true,
            else => false,
        };
    }

    /// Randomizer.fillPrizes: the crystal dungeons first, then the pendant
    /// ones, each given a prize it'd take to finish it still reachable with
    /// everything else assumed. VT's default (prize.crossWorld) draws them
    /// all from one shuffled pile, so a pendant can end a crystal dungeon
    /// and the other way round; a v1 file's seed (`cross` false) keeps them
    /// to their kind, a crystal for each crystal dungeon.
    fn fillPrizes(g: *Gen, cross: bool) Error!void {
        var all = LocList{};
        for (0..locs.kLocs.len) |i| {
            const l: Loc = @fromBackingInt(@intCast(i));
            if (isPrize(l)) all.add(l);
        }
        const kCrystals = .{ .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 };
        const kPendants = .{ .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom };
        var attempts: usize = 6;
        while (attempts > 0) : (attempts -= 1) {
            const order = g.randomLocs(&all, 15);
            var ok = true;
            var places = List{};
            if (cross) {
                inline for (kCrystals ++ kPendants) |p| places.add(p);
                g.shuffle(places.slice());
            }
            inline for (.{ .prize_crystal, .prize_pendant }) |want| {
                if (!cross) {
                    places = .{};
                    if (want == .prize_crystal) {
                        inline for (kCrystals) |c| places.add(c);
                    } else {
                        inline for (kPendants) |p| places.add(p);
                    }
                    g.shuffle(places.slice());
                }
                for (order.buf[0..order.len]) |loc| {
                    if (!ok) break;
                    if (World.info(loc).kind != want or g.w.itemAt(loc) != null) continue;
                    const total = places.len;
                    var placed: ?Item = null;
                    var assumed: Items = .{};
                    var tries: usize = 0;
                    while (tries < total) : (tries += 1) {
                        const prize = places.pop().?;
                        g.w.resetCollected();
                        var base = List{};
                        dungeonPool(g.w.cfg, &base);
                        g.advancementPool(&base);
                        base.appendAll(places.slice());
                        assumed = g.w.collectItems(base.toItems());
                        if (g.w.canAccess(loc, &assumed)) {
                            placed = prize;
                            break;
                        }
                        // Back to the front of the line.
                        std.mem.copyBackwards(Item, places.buf[1 .. places.len + 1], places.buf[0..places.len]);
                        places.buf[0] = prize;
                        places.len += 1;
                    }
                    const prize = placed orelse continue;
                    g.w.placed[@backingInt(loc)] = prize;
                    if (!g.w.won(assumed)) ok = false;
                }
            }
            // Every one filled, and still a way to the end: done. Otherwise
            // empty them and try another order.
            var full = ok;
            for (all.buf[0..all.len]) |l| full = full and g.w.itemAt(l) != null;
            if (full) return;
            for (all.buf[0..all.len]) |l| g.w.placed[@backingInt(l)] = null;
        }
        return Error.CannotPlacePrize;
    }

    // ------------------------------------------------------------- fill

    /// RandomAssumed.fillItemsInLocations: each item into the first of
    /// `locations` it can go in (a random one for a map or compass), with
    /// every item not yet placed, and `base`, assumed in hand. Under
    /// Beatable Only, once the game can be won anyway, an item that isn't a
    /// dungeon item kept home may go anywhere it's allowed, reachable or
    /// not (v1 files' seeds never skip).
    fn fillItems(g: *Gen, fill: []const Item, locations: *const LocList, base: *const Items) Error!void {
        var remaining = Items{};
        for (fill) |it| remaining.add(it);
        var empty_count: usize = 0;
        for (locations.buf[0..locations.len]) |l| empty_count += @intFromBool(g.w.itemAt(l) == null);
        if (fill.len > empty_count) return Error.TooManyItems;
        const cfg = g.w.cfg;

        for (fill) |item| {
            remaining.remove(item);
            var assumed = remaining;
            assumed.merge(base);
            assumed.merge(&g.w.pre_collected);
            g.w.resetCollected();
            var found: usize = 0;
            while (true) {
                const more = g.w.collectOtherItems(&assumed);
                assumed.merge(&more);
                const now = g.w.collectedCount();
                if (now == found) break;
                found = now;
            }
            const home = switch (items_mod.kind(item)) {
                .key => !cfg.wildKeys(),
                .big_key => !cfg.wildBigKeys(),
                .map => !cfg.wildMaps(),
                .compass => !cfg.wildCompasses(),
                else => false,
            };
            const skip_access = !cfg.legacy_v1 and cfg.accessibility == .none and !home and g.w.won(assumed);
            var fillable = LocList{};
            for (locations.buf[0..locations.len]) |l| {
                if (g.w.itemAt(l) == null and g.w.canFill(l, item, &assumed, !skip_access)) fillable.add(l);
            }
            if (fillable.len == 0) return Error.NoAvailableLocation;
            const at = switch (items_mod.kind(item)) {
                .map, .compass => fillable.buf[g.int(0, fillable.len - 1)],
                else => fillable.buf[0],
            };
            g.w.placed[@backingInt(at)] = item;
        }
    }

    /// Filler.fastFillItemsInLocations: the last of `items` into the first
    /// empty location, and so on, no questions asked.
    fn fastFill(g: *Gen, items: *List, locations: *const LocList) void {
        for (locations.buf[0..locations.len]) |l| {
            if (g.w.itemAt(l) != null) continue;
            const it = items.pop() orelse return;
            g.w.placed[@backingInt(l)] = it;
        }
    }

    /// RandomAssumed.fill.
    fn assumedFill(g: *Gen, dungeon: []const Item, required: []Item, nice: []Item, extra: *List) Error!void {
        var all = LocList{};
        for (0..locs.kLocs.len) |i| {
            const l: Loc = @fromBackingInt(@intCast(i));
            if (g.w.itemAt(l) == null) all.add(l);
        }
        var order = g.randomLocs(&all, all.len);

        var base = Items{};
        for (required) |it| base.add(it);
        for (nice) |it| base.add(it);
        try g.fillItems(dungeon, &order, &base);

        // Some junk in Ganon's Tower, so the good stuff's spread around.
        var gt = LocList{};
        for (all.buf[0..all.len]) |l| {
            if (World.info(l).region == .ganons_tower and g.w.itemAt(l) == null) gt.add(l);
        }
        const range = g.w.cfg.ganonsTowerJunkRange();
        const gt_pick = g.randomLocs(&gt, g.int(range[0], range[1]));
        g.shuffle(extra.slice());
        var trash = List{};
        const take = @min(gt_pick.len, extra.len);
        trash.appendAll(extra.buf[0..take]);
        std.mem.copyForwards(Item, extra.buf[0 .. extra.len - take], extra.buf[take..extra.len]);
        extra.len -= take;
        g.fastFill(&trash, &gt_pick);

        order = order.empty(&g.w).reversed();
        g.shuffle(required);
        try g.fillItems(required, &order, &Items{});

        var rest = order.empty(&g.w);
        rest = g.randomLocs(&rest, rest.len);
        g.shuffle(nice);
        var nice_list = List{};
        nice_list.appendAll(nice);
        g.fastFill(&nice_list, &rest);

        g.shuffle(extra.slice());
        const last = rest.empty(&g.w);
        g.fastFill(extra, &last);
    }

    /// Takes every item `pred` picks out of `from` into `to`, the rest kept
    /// in order.
    fn moveOut(from: *List, to: *List, comptime pred: fn (Config, Item) bool, cfg: Config) void {
        var keep = List{};
        for (from.slice()) |it| {
            if (pred(cfg, it)) to.add(it) else keep.add(it);
        }
        from.* = keep;
    }

    /// The dungeon items let loose (region.wild*), which go in the general
    /// fill. Standard's escape key stays home, unless there's no logic.
    fn isWild(cfg: Config, it: Item) bool {
        return switch (items_mod.kind(it)) {
            .big_key => cfg.wildBigKeys(),
            .key => cfg.wildKeys() and (cfg.mode != .standard or it != .key_h2 or cfg.noLogic()),
            .map => cfg.wildMaps(),
            .compass => cfg.wildCompasses(),
            else => false,
        };
    }

    /// Randomizer.prepareWorld, then the fill.
    fn run(g: *Gen) Error!void {
        const w = &g.w;
        const cfg = w.cfg;
        const legacy = cfg.legacy_v1;
        // The goal: the Triforce, from Ganon or the pedestal. The Triforce
        // Hunt has none: Murahdahla's pieces win it.
        switch (cfg.goal) {
            .pedestal => w.placed[@backingInt(Loc.master_sword_pedestal)] = .triforce,
            .triforce_hunt => {},
            else => w.placed[@backingInt(Loc.ganon)] = .triforce,
        }

        var dungeon = List{};
        dungeonPool(cfg, &dungeon);
        var advancement = List{};
        g.advancementPool(&advancement);
        var nice = List{};
        nicePool(&nice);
        var trash = List{};
        junkPool(cfg, &trash);

        // The three hearts Link starts with, as the three Boss Heart
        // Containers VT's Randomizer pre-collects (its bomb and arrow
        // capacity upgrades there no rule asks about). Only basic placement's
        // hasHealth counts them.
        for (0..3) |_| w.pre_collected.add(.boss_heart_container);
        // The glitched logics start with the boots, twenty rupees in their
        // place.
        if (cfg.glitches != .none) {
            for (advancement.slice(), 0..) |it, i| {
                if (it != .pegasus_boots) continue;
                std.mem.copyForwards(Item, advancement.buf[i .. advancement.len - 1], advancement.buf[i + 1 .. advancement.len]);
                advancement.len -= 1;
                w.pre_collected.add(.pegasus_boots);
                trash.add(.twenty_rupees);
                break;
            }
        }
        if (cfg.mode != .standard) w.pre_collected.add(.rescue_zelda);

        if (legacy) {
            // v1: Misery Mire and Turtle Rock open with their own
            // medallions, and the bosses are the original game's.
            w.placed[@backingInt(Loc.misery_mire_medallion)] = .ether;
            w.placed[@backingInt(Loc.turtle_rock_medallion)] = .quake;
        } else {
            g.setShops();
            g.setMedallions();
            @import("bosses.zig").place(g.random(), w);
        }

        try g.fillPrizes(!legacy);

        // Fountains: what an empty bottle's filled with.
        w.placed[@backingInt(Loc.waterfall_bottle)] = g.bottle(true);
        w.placed[@backingInt(Loc.pyramid_bottle)] = g.bottle(true);
        w.placed[@backingInt(Loc.pyramid_fairy_bow)] = .bow_and_arrows;

        // The swords, bottles and health come out of the pools, to be put
        // back as the logic and the placement wants.
        var swords = List{};
        var bottles = List{};
        var health = List{};
        var armors = List{};
        var keep = List{};
        for (advancement.slice()) |it| {
            switch (items_mod.kind(it)) {
                .sword => swords.add(it),
                .bottle => bottles.add(it),
                else => if (it == .silver_arrow_upgrade) nice.add(it) else keep.add(it),
            }
        }
        advancement = keep;
        keep = .{};
        for (nice.slice()) |it| {
            switch (items_mod.kind(it)) {
                .sword => swords.add(it),
                .health => health.add(it),
                .armor => armors.add(it),
                else => keep.add(it),
            }
        }
        nice = keep;
        keep = .{};
        for (trash.slice()) |it| {
            if (items_mod.kind(it) == .health) health.add(it) else keep.add(it);
        }
        trash = keep;
        if (cfg.item_placement == .basic) {
            advancement.appendAll(health.slice());
            advancement.appendAll(armors.slice());
        } else {
            nice.appendAll(health.slice());
            nice.appendAll(armors.slice());
        }
        switch (cfg.weapons) {
            // No swords: twenty rupees for each, and the silvers wanted if
            // the two bows won't make them.
            .swordless => {
                for (swords.slice()) |_| nice.add(.twenty_rupees2);
                var bows: usize = 0;
                var silvers = false;
                for (advancement.slice()) |it| {
                    bows += @intFromBool(it == .progressive_bow);
                    silvers = silvers or it == .silver_arrow_upgrade or it == .bow_and_silver_arrows;
                }
                for (w.placed) |p| silvers = silvers or p == .silver_arrow_upgrade or p == .bow_and_silver_arrows;
                for (nice.slice()) |it| silvers = silvers or it == .silver_arrow_upgrade;
                if (bows < 2 and !silvers) advancement.add(.silver_arrow_upgrade);
            },
            // Where the original game has them: the uncle's, the fat
            // fairy's, the smiths' and the pedestal's (twenty rupees when
            // the pedestal holds the Triforce).
            .vanilla => {
                _ = swords.pop();
                w.placed[@backingInt(Loc.links_uncle)] = .uncle_sword;
                inline for (.{ Loc.pyramid_fairy_left, Loc.blacksmith }) |l| {
                    if (swords.pop()) |s| w.placed[@backingInt(l)] = s;
                }
                if (w.itemAt(.master_sword_pedestal) == .triforce) {
                    _ = swords.pop();
                    trash.add(.twenty_rupees);
                } else if (swords.pop()) |s| {
                    w.placed[@backingInt(Loc.master_sword_pedestal)] = s;
                }
            },
            // The uncle's sword and the Master Sword are needed; the other
            // two are nice to have. Basic placement's bosses want the
            // Tempered Sword too, so it goes back in with them (VT's
            // region.requireBetterSword). Assured starts with the uncle's,
            // fifty rupees in its place; Retro's old man has one, twenty
            // rupees in its place.
            .randomized, .assured => {
                if (swords.pop()) |_| {
                    if (cfg.weapons == .assured) {
                        w.pre_collected.add(.uncle_sword);
                        trash.add(.fifty_rupees);
                    } else {
                        advancement.add(.uncle_sword);
                    }
                }
                if (swords.pop()) |s| advancement.add(s);
                if (cfg.requireBetterSword()) if (swords.pop()) |s| advancement.add(s);
                if (cfg.takeAnys()) if (swords.pop()) |_| trash.add(.twenty_rupees);
                nice.appendAll(swords.slice());
            },
        }
        // One bottle's needed.
        if (bottles.pop()) |b| advancement.add(b);
        nice.appendAll(bottles.slice());

        // Retro's bow shoots rupees: five rupees for every arrow.
        if (cfg.rupeeBow()) {
            for (trash.slice()) |*it| {
                if (it.* == .arrow or it.* == .ten_arrows) it.* = .five_rupees;
            }
        }

        // Basic placement keeps a Skull Woods key in the Pinball Room (VT's
        // region.forceSkullWoodsKey).
        if (cfg.item_placement == .basic) {
            for (dungeon.slice(), 0..) |it, i| {
                if (it != .key_d3) continue;
                std.mem.copyForwards(Item, dungeon.buf[i .. dungeon.len - 1], dungeon.buf[i + 1 .. dungeon.len]);
                dungeon.len -= 1;
                w.placed[@backingInt(Loc.skull_woods_pinball_room)] = .key_d3;
                break;
            }
        }
        // The dungeon items let loose go with the rest of what's needed.
        moveOut(&dungeon, &advancement, isWild, cfg);

        g.shuffle(advancement.slice());
        g.shuffle(nice.slice());
        g.shuffle(trash.slice());
        try g.assumedFill(dungeon.slice(), advancement.slice(), nice.slice(), &trash);

        // A pool smaller than the world leaves the last few with nothing,
        // as VT writes them.
        for (&w.placed) |*p| {
            if (p.* == null) p.* = .nothing;
        }
    }
};

/// A seed's placement: everything in its place, and the game winnable.
/// Tries a few times over if the fill paints itself into a corner, as VT
/// does, the same way each time for a seed.
///
/// Completionist wants every location reachable (prepareWorld turns its
/// accessibility to 100% Locations). A seed the fill left unwinnable is
/// thrown away and tried again, as alttpr.com's generator does; a v1
/// file's seed is made exactly as v1 made it.
pub fn generate(seed: u64, cfg_in: Config) Error!World {
    var cfg = cfg_in;
    if (cfg.goal == .completionist) cfg.accessibility = .locations;
    var last_err: Error = Error.NoAvailableLocation;
    var attempt: u64 = 0;
    while (attempt < 20) : (attempt += 1) {
        var g = Gen{
            .rng = std.Random.DefaultPrng.init(seed *% 0x9E3779B97F4A7C15 +% attempt),
            .w = World.init(cfg),
        };
        // Entrance shuffle connects the world first, from random numbers
        // of its own (rando/er), and the fill asks ER's logic.
        if (cfg.entrance_shuffle != .none) @import("er/er.zig").link(&g.w, seed, attempt) catch {
            last_err = Error.Unwinnable;
            continue;
        };
        if (cfg.entrance_shuffle != .none and cfg.takeAnys()) {
            // The Entrance Randomizer's take-anys, its sword cave's sword
            // in its logic (the pool's lost a sword for it, as VT's has).
            const plan = @import("shops.zig").plan(seed, cfg);
            g.w.er_take_anys = plan.er_regions;
            g.w.er_sword_cave = items_mod.kind(plan.sword) == .sword;
        }
        g.run() catch |err| {
            last_err = err;
            continue;
        };
        if (!cfg.legacy_v1 and !beatable(&g.w)) {
            last_err = Error.Unwinnable;
            continue;
        }
        return g.w;
    }
    return last_err;
}

/// Whether the seed's goal can be met, everything it takes had in some
/// order from nothing: the check every seed has to pass.
pub fn beatable(w: *World) bool {
    w.resetCollected();
    return w.won(.{});
}

// ------------------------------------------------------------------- tests

const rules = @import("rules.zig");

test "seeds fill, every one can be finished, and the same seed fills the same" {
    var seed: u64 = 1;
    while (seed <= 40) : (seed += 1) {
        var w = try generate(seed, .{});
        try std.testing.expect(beatable(&w));
        var again = try generate(seed, .{});
        try std.testing.expectEqualSlices(?Item, &w.placed, &again.placed);
    }
}

test "a seed places VT's whole pool, every dungeon item at home" {
    const w = try generate(7, .{});
    var counts = Items{};
    for (w.placed, 0..) |maybe, i| {
        const kind = locs.kLocs[i].kind;
        const item = maybe orelse {
            // Only what says how things open is ever left out of a fill.
            return error.EmptyLocation;
        };
        switch (kind) {
            .prize_crystal, .prize_pendant, .prize_event, .medallion, .fountain, .trade => continue,
            else => {},
        }
        counts.add(item);
        if (items_mod.isDungeonItem(item)) {
            var home = false;
            for (rules.kRegionItems[@backingInt(locs.kLocs[i].region)]) |ri| home = home or ri == item;
            try std.testing.expect(home);
        }
    }
    try std.testing.expectEqual(@as(u8, 3), counts.count(.progressive_sword));
    try std.testing.expectEqual(@as(u8, 1), counts.count(.uncle_sword));
    try std.testing.expectEqual(@as(u8, 24), counts.count(.piece_of_heart));
    try std.testing.expectEqual(@as(u8, 6), counts.count(.key_d1));
    try std.testing.expectEqual(@as(u8, 3), counts.count(.progressive_shield));
    var total: usize = 0;
    for (counts.n) |c| total += c;
    try std.testing.expectEqual(@as(usize, 216), total);
}

/// Seeds `first` to `last` with `cfg`: each fills, and can be finished.
fn expectSeeds(cfg: Config, first: u64, last: u64) !void {
    var seed = first;
    while (seed <= last) : (seed += 1) {
        var w = generate(seed, cfg) catch |err| {
            std.debug.print("seed {d} with {any}: {s}\n", .{ seed, cfg, @errorName(err) });
            return err;
        };
        if (!beatable(&w)) {
            std.debug.print("seed {d} with {any} can't be finished\n", .{ seed, cfg });
            return error.Unbeatable;
        }
    }
}

/// The settings a seed's chosen with: Config's fields up to legacy_v1.
const kChoices = blk: {
    const info = @typeInfo(Config).@"struct";
    var n = 0;
    while (!std.mem.eql(u8, info.field_names[n], "legacy_v1")) n += 1;
    break :blk .{ .names = info.field_names[0..n], .types = info.field_types[0..n] };
};

test "every value of every setting fills seeds that can be finished" {
    inline for (kChoices.names, kChoices.types) |name, T| {
        switch (@typeInfo(T)) {
            .@"enum" => for (std.enums.values(T)) |v| {
                var cfg = Config{};
                @field(cfg, name) = v;
                try expectSeeds(cfg, 1, 4);
            },
            .bool => for ([_]bool{ false, true }) |v| {
                var cfg = Config{};
                @field(cfg, name) = v;
                try expectSeeds(cfg, 1, 4);
            },
            .int => for (0..8) |v| {
                var cfg = Config{};
                @field(cfg, name) = @intCast(v);
                try expectSeeds(cfg, 1, 2);
            },
            else => unreachable,
        }
    }
}

test "settings mixed at random fill seeds that can be finished" {
    var prng = std.Random.DefaultPrng.init(0x5eed);
    const r = prng.random();
    for (0..48) |i| {
        var cfg = Config{};
        inline for (kChoices.names, kChoices.types) |name, T| {
            switch (@typeInfo(T)) {
                .@"enum" => @field(cfg, name) = r.enumValue(T),
                .bool => @field(cfg, name) = r.boolean(),
                .int => @field(cfg, name) = r.intRangeAtMost(u8, 0, 7),
                else => unreachable,
            }
        }
        try expectSeeds(cfg, 100 + i, 100 + i);
    }
}

test "a v1 file's seed keeps its prizes to their kind and its medallions vanilla" {
    var seed: u64 = 1;
    while (seed <= 10) : (seed += 1) {
        const w = try generate(seed, .{ .legacy_v1 = true });
        try std.testing.expectEqual(Item.ether, w.itemAt(.misery_mire_medallion).?);
        try std.testing.expectEqual(Item.quake, w.itemAt(.turtle_rock_medallion).?);
        for (w.placed, 0..) |p, i| {
            const want: items_mod.Kind = switch (locs.kLocs[i].kind) {
                .prize_crystal => .crystal,
                .prize_pendant => .pendant,
                else => continue,
            };
            try std.testing.expectEqual(want, items_mod.kind(p.?));
        }
    }
}

test "VT's default prizes mix pendants and crystals, and its medallions are random" {
    var crossed = false;
    var medallions = Items{};
    var seed: u64 = 1;
    while (seed <= 30) : (seed += 1) {
        const w = try generate(seed, .{});
        medallions.add(w.itemAt(.misery_mire_medallion).?);
        medallions.add(w.itemAt(.turtle_rock_medallion).?);
        var prizes = Items{};
        for (w.placed, 0..) |p, i| {
            switch (locs.kLocs[i].kind) {
                .prize_crystal => crossed = crossed or items_mod.kind(p.?) == .pendant,
                .prize_pendant => crossed = crossed or items_mod.kind(p.?) == .crystal,
                else => continue,
            }
            prizes.add(p.?);
        }
        // Each of the ten, once.
        inline for (.{ .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7, .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom }) |it| {
            try std.testing.expectEqual(@as(u8, 1), prizes.count(it));
        }
    }
    try std.testing.expect(crossed);
    inline for (.{ .ether, .bombos, .quake }) |m| try std.testing.expect(medallions.has(m));
}

/// Everything `w` placed in the locations that hold what's found.
fn placedItems(w: *const World) Items {
    var counts = Items{};
    for (w.placed, 0..) |maybe, i| {
        switch (locs.kLocs[i].kind) {
            .prize_crystal, .prize_pendant, .prize_event, .medallion, .fountain, .trade => continue,
            else => {},
        }
        counts.add(maybe.?);
    }
    return counts;
}

test "the weapons settings put the swords where VT does" {
    {
        const w = try generate(3, .{ .weapons = .swordless });
        const c = placedItems(&w);
        try std.testing.expect(!c.hasSword(1));
        try std.testing.expectEqual(@as(u8, 4), c.count(.twenty_rupees2));
    }
    {
        const w = try generate(3, .{ .weapons = .vanilla });
        try std.testing.expectEqual(Item.uncle_sword, w.itemAt(.links_uncle).?);
        try std.testing.expectEqual(Item.progressive_sword, w.itemAt(.pyramid_fairy_left).?);
        try std.testing.expectEqual(Item.progressive_sword, w.itemAt(.blacksmith).?);
        try std.testing.expectEqual(Item.progressive_sword, w.itemAt(.master_sword_pedestal).?);
    }
    {
        const w = try generate(3, .{ .weapons = .vanilla, .goal = .pedestal });
        try std.testing.expectEqual(Item.triforce, w.itemAt(.master_sword_pedestal).?);
        try std.testing.expectEqual(@as(u8, 2), placedItems(&w).count(.progressive_sword));
    }
    {
        const w = try generate(3, .{ .weapons = .assured });
        try std.testing.expect(w.pre_collected.has(.uncle_sword));
        try std.testing.expect(!placedItems(&w).has(.uncle_sword));
        try std.testing.expectEqual(@as(u8, 3), placedItems(&w).count(.progressive_sword));
    }
}

test "the pools change with the mode, the goal and the glitches as VT's do" {
    {
        // Retro: no Palace of Darkness or Ganon's Tower keys, ten more
        // twenty rupees, every arrow five rupees, keys loose.
        const w = try generate(4, .{ .mode = .retro });
        const c = placedItems(&w);
        try std.testing.expectEqual(@as(u8, 0), c.count(.key_d1));
        try std.testing.expectEqual(@as(u8, 0), c.count(.key_a2));
        try std.testing.expectEqual(@as(u8, 10), c.count(.twenty_rupees2));
        try std.testing.expectEqual(@as(u8, 0), c.count(.ten_arrows));
        try std.testing.expectEqual(@as(usize, 5), w.retro_shops.count());
        const hard = placedItems(&(try generate(4, .{ .mode = .retro, .item_pool = .hard })));
        try std.testing.expectEqual(@as(u8, 0), hard.count(.key_d7));
        try std.testing.expectEqual(@as(u8, 15), hard.count(.twenty_rupees2));
    }
    {
        const w = try generate(4, .{ .goal = .triforce_hunt, .triforce_pieces_pool = 30, .triforce_pieces_required = 20 });
        try std.testing.expectEqual(@as(u8, 30), placedItems(&w).count(.triforce_piece));
        try std.testing.expect(!placedItems(&w).has(.triforce));
    }
    {
        const w = try generate(4, .{ .goal = .pedestal });
        try std.testing.expectEqual(Item.triforce, w.itemAt(.master_sword_pedestal).?);
        try std.testing.expect(w.itemAt(.ganon).? != .triforce);
    }
    {
        const w = try generate(4, .{ .glitches = .overworld });
        try std.testing.expect(w.pre_collected.has(.pegasus_boots));
        try std.testing.expect(!placedItems(&w).has(.pegasus_boots));
    }
    {
        // Full shuffle: some dungeon item away from home.
        const w = try generate(4, .{ .dungeon_items = .full });
        var away: usize = 0;
        for (w.placed, 0..) |p, i| {
            const it = p orelse continue;
            if (!items_mod.isDungeonItem(it)) continue;
            var home = false;
            for (rules.kRegionItems[@backingInt(locs.kLocs[i].region)]) |ri| home = home or ri == it;
            away += @intFromBool(!home);
        }
        try std.testing.expect(away > 10);
    }
    {
        // The hard functionality catches no fairy in a bottle.
        var seed: u64 = 1;
        while (seed <= 20) : (seed += 1) {
            const w = try generate(seed, .{ .item_functionality = .hard });
            try std.testing.expect(!placedItems(&w).has(.bottle_with_fairy));
            try std.testing.expect(w.itemAt(.waterfall_bottle).? != .bottle_with_fairy);
        }
    }
}

test "No Logic asks nothing of anything" {
    var w = try generate(6, .{ .glitches = .no_logic });
    try std.testing.expect(w.canAccess(.ganon, &Items{}));
    try std.testing.expect(w.canEnter(.ganons_tower, &Items{}));
    w.resetCollected();
    try std.testing.expect(w.won(.{}));
}

test "Retro with entrance shuffle: the old man's sword is out of the pool, twenty rupees in, and the Entrance Randomizer's logic counts his cave's" {
    for ([_]@FieldType(Config, "entrance_shuffle"){ .none, .full }) |m| {
        var w = try generate(5, .{ .mode = .retro, .entrance_shuffle = m });
        const placed = placedItems(&w);
        // Uncle's and two more: one of the pool's four is the old man's.
        try std.testing.expectEqual(@as(u8, 1), placed.count(.uncle_sword));
        try std.testing.expectEqual(@as(u8, 2), placed.count(.progressive_sword));
        try std.testing.expectEqual(m != .none, w.er_sword_cave);
        // What the sweep finds: the swords in the locations it reaches, and
        // with entrance shuffle the old man's.
        w.resetCollected();
        const got = w.collectItems(.{});
        var found: u8 = 0;
        for (w.placed, w.collected) |p, c| {
            if (c and p == .progressive_sword) found += 1;
        }
        try std.testing.expectEqual(found + @intFromBool(m != .none), got.count(.progressive_sword));
    }
    // Swordless: the old man has three hundred rupees, which the logic
    // has no use for.
    const w = try generate(5, .{ .mode = .retro, .entrance_shuffle = .simple, .weapons = .swordless });
    try std.testing.expect(!w.er_sword_cave);
    try std.testing.expect(w.er_take_anys[4] != null);
}
