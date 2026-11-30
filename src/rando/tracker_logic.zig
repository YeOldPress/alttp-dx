//! What the tracker shows as in logic: which of the seed's checks Link can
//! get right now with what he has, by the seed's own logic (world.zig's
//! canAccess, which asks the Entrance Randomizer's for entrance shuffle and
//! opens everything under No Logic).
//!
//! What Link has is read out of the save block the tracker sees, as VT's
//! ItemCollection would count it (itemsFrom):
//!
//!   - The inventory, each slot as the items VT's logic names: the sword as
//!     the uncle's and progressive swords up to its level (the uncle's is
//!     what canKillEscapeThings asks for, and any sword kills the escape's
//!     guards), the shield, mail, gloves and bow as that many progressive
//!     ones (the silver bow is two), every bottle whatever it holds, half
//!     or quarter magic, the hearts as containers and pieces.
//!   - The items that share a slot from z3randomizer's InventoryTracking
//!     (receipt.zig's track): both boomerangs, the mushroom once had (VT
//!     still counts it after the witch takes it), the powder, the shovel
//!     and the flute. The flute is VT's OcarinaInactive, as the pool has it,
//!     and canFly says what that's good for (in Inverted it wants waking in
//!     the Light World first); a flute Link started with awake is
//!     OcarinaActive.
//!   - Pendants and crystals from their bits, big keys, maps and compasses
//!     from each dungeon's bit (dungeon_items.zig), Triforce pieces from
//!     z3randomizer's goal counter.
//!   - The events VT counts as items, once they've happened: Zelda rescued
//!     (sram_progress_indicator 2), Agahnim beaten (3), Agahnim's second
//!     fall (the pyramid's hole broken open, $7EF2DB's 0x20, which Fast
//!     Ganon and Ganonhunt start with; neither goal's Ganon asks for it).
//!     Only what's been done counts, as the community trackers have it:
//!     the pyramid isn't in logic by way of an Agahnim not yet beaten.
//!     Entrance shuffle's logic is ER's own, whose sweep_for_events counts
//!     an event as soon as it can be reached (er/logic.zig), so there an
//!     Agahnim who can be beaten opens what's past him.
//!   - VT's TenBombs: bombs in hand, or the spot that held TenBombs searched.
//!   - Retro: the shops' keys and arrows (VT's ShopKey and ShopArrow) once
//!     one of the seed's shops selling them can be reached with the rest,
//!     as World.collectOtherItems has them.
//!
//! Small keys are counted as found, not held. VT's rules ask how many of a
//! dungeon's keys have been collected (KeyD1 at least 4), and the save block
//! keeps the keys still in hand: a key spent on a door is gone from it, and
//! a key from a pot or an enemy (which VT never shuffles, and its rules
//! don't count) is in it. So each key is counted where it was found: every
//! location whose flag says it's been searched (searched) and whose placed
//! item is a small key adds that key, plus any Link started with. That's
//! the count VT's logic means, the same tracker_native.zig's fillCounters
//! keeps at $7EF4E0 on, but from every location, not just the chests and
//! bosses: with keys shuffled (Dungeon Items mcs and full, Retro) one can be
//! anywhere, an NPC's or a heart piece's spot included.
//!
//! compute() is cheap to call every frame: reading the save block is a few
//! hundred byte reads, and the logic itself (a canAccess per location) is
//! worked out again only when what Link has, the seed, its settings or its
//! bosses change (Reach.generation counts the times). The checks left and
//! in logic per tracker marker and dungeon are counted every call, since
//! opening a chest of rupees changes them without changing what Link has.
//!
//! For the tracker's drawing code (tracker.zig, tracker_native.zig):
//!
//!   - Reach.known, Reach.loc: by Loc, as before.
//!   - Reach.generation: bumps whenever loc[] (and prize[]) are worked out
//!     again; the same number means the same answer.
//!   - Reach.dungeon[i], by tracker_data.zig's kDungeons order: the
//!     dungeon's checks (the ones its `checks` flags stand for) not yet
//!     searched (`left`), and how many of those are in logic (`in_logic`).
//!   - Reach.prize[i], the same order: whether the dungeon's prize
//!     (pendant, crystal, or Agahnim for Castle Tower and Agahnim 2 for
//!     Ganon's Tower) is in logic; null for Hyrule Castle, which has none.
//!   - Reach.marker[i], by tracker_data.zig's kLocations order: the same
//!     counts for each overworld marker's checks.
//!   - areaOf(loc), searched(view, loc), checkOf(loc): which marker or
//!     dungeon a location belongs to, whether the save block says it's been
//!     searched, and the flag that says so (null for the locations that
//!     aren't checks: events, prizes, medallions, fountains, the fat fairy's
//!     trades).
//!   - itemsFrom(view, world): what Link has, as the logic counts it.
//!
//! The locations that aren't checks still get an answer in Reach.loc (the
//! events', prizes' and trades' own rules; the medallions and fountains are
//! always true), and count toward no marker or dungeon. The pedestal's and
//! the tablets' rules are VT's: the pendants for the pedestal, the Book and
//! a sword for a tablet, so one that can only be read isn't in logic. The
//! Chest Game is one check, its marker's. Retro's shops and take-any caves
//! aren't locations; what they sell counts toward the logic (ShopKey,
//! ShopArrow) and nothing else.
const std = @import("std");
const locs = @import("locations.zig");
const items_mod = @import("items.zig");
const world_mod = @import("world.zig");
const game = @import("game.zig");
const chests = @import("chests.zig");
const drops = @import("drops.zig");
const npcs = @import("npcs.zig");
const standing = @import("standing.zig");
const prizes = @import("prizes.zig");
const dungeon_items = @import("dungeon_items.zig");
const data = @import("../tracker_data.zig");

pub const Loc = locs.Loc;
pub const kLocCount = locs.kLocs.len;
pub const kDungeonCount = data.kDungeons.len;
pub const kMarkerCount = data.kLocations.len;

const Item = items_mod.Item;
const Items = items_mod.Items;
const World = world_mod.World;
const Config = world_mod.Config;
const Check = data.Check;

/// A marker's or a dungeon's checks: those not yet searched, and how many
/// of them are in logic.
pub const Count = struct {
    left: u8 = 0,
    in_logic: u8 = 0,
};

/// Which checks are in logic.
pub const Reach = struct {
    /// Whether the logic's known at all. False: the tracker shows no logic
    /// colors (a file that isn't randomized, or a seed whose settings it
    /// can't tell).
    known: bool = false,
    /// By rando/locations.zig's Loc: true when Link can get it now. Says
    /// nothing about whether it's been taken; the tracker knows that.
    loc: [kLocCount]bool = @splat(false),
    /// Bumps each time `loc` and `prize` are worked out again.
    generation: u32 = 0,
    /// By tracker_data.zig's kDungeons: its checks left, and in logic.
    dungeon: [kDungeonCount]Count = @splat(.{}),
    /// By kDungeons: whether its prize is in logic, null where it has none.
    prize: [kDungeonCount]?bool = @splat(null),
    /// By tracker_data.zig's kLocations: each marker's checks left, and in
    /// logic.
    marker: [kMarkerCount]Count = @splat(.{}),
};

// ------------------------------------------------------- where each check is

/// Where a check's marker is on the tracker.
pub const Area = union(enum) {
    /// Not a check: an event, a prize, a medallion, a fountain, a trade.
    none,
    /// tracker_data.zig's kDungeons index.
    dungeon: u8,
    /// tracker_data.zig's kLocations index.
    marker: u8,
};

fn roomCheck(room: u16, bit: u16) Check {
    return if (bit >= 0x100)
        .{ .off = room * 2 + 1, .mask = @intCast(bit >> 8) }
    else
        .{ .off = room * 2, .mask = @intCast(bit) };
}

fn markerIndex(comptime name: []const u8) usize {
    return comptime blk: {
        for (data.kLocations, 0..) |l, i| {
            if (std.mem.eql(u8, l.name, name)) break :blk i;
        }
        @compileError("no tracker marker " ++ name);
    };
}

/// The spots whose flags only the tracker's table names: the heart pieces
/// (an overworld area's 0x40, or the room flag their half of the room
/// sets), the pedestal, the digging spots and the Chest Game. Each one's
/// marker has its flag first.
const kByName = [_]struct { []const u8, Loc }{
    .{ "Lost Woods Hideout", .lost_woods_hideout },
    .{ "Lumberjack Tree", .lumberjack_tree },
    .{ "Spectacle Rock Cave", .spectacle_rock_cave },
    .{ "Cave 45", .cave_45 },
    .{ "Graveyard Ledge", .graveyard_ledge },
    .{ "Checkerboard Cave", .checkerboard_cave },
    .{ "Hammer Pegs", .hammer_pegs },
    .{ "Spectacle Rock", .spectacle_rock },
    .{ "Floating Island", .floating_island },
    .{ "Race Game", .maze_race },
    .{ "Desert Ledge", .desert_ledge },
    .{ "Lake Hylia Island", .lake_hylia_island },
    .{ "Bumper Cave Ledge", .bumper_cave },
    .{ "Pyramid", .pyramid },
    .{ "Digging Game", .digging_game },
    .{ "Zora's Ledge", .zoras_ledge },
    .{ "Flute Spot", .flute_spot },
    .{ "Master Sword Pedestal", .master_sword_pedestal },
    .{ "Chest Game", .chest_game },
    .{ "Sunken Treasure", .sunken_treasure },
};

/// Each location's "searched" flag in the save block, from the modules that
/// set them: the chests (chests.zig), the bosses' heart containers (their
/// room's 0x800), the torches' and the Tower of Hera's caged key (the
/// room's 0x400), the NPCs (npcs.zig), the Library and the tablets
/// (drops.zig), the catfish and the mushroom (standing.zig), and kByName.
const kLocCheck: [kLocCount]?Check = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: [kLocCount]?Check = @splat(null);
    for (chests.kSlots) |s| t[@backingInt(s.loc)] = roomCheck(s.room, @as(u16, 0x10) << @intCast(s.nth));
    for (data.kDungeons) |d| {
        const b = d.boss orelse continue;
        if (drops.bossLoc((b.off - 1) / 2)) |l| t[@backingInt(l)] = b;
    }
    t[@backingInt(Loc.tower_of_hera_basement_cage)] = roomCheck(standing.kHeraBasementRoom, 0x400);
    for ([_]u16{ 0x73, 0x8c }) |room| {
        const l = drops.dashLoc(room).?;
        t[@backingInt(l)] = roomCheck(room, 0x400);
    }
    for (std.enums.values(npcs.Npc)) |n| t[@backingInt(n.loc())] = switch (npcs.flagOf(n)) {
        .save => |f| .{ .off = f.at, .mask = f.bit },
        .room => |f| roomCheck(f.room, f.mask >> 4),
    };
    t[@backingInt(Loc.library)] = .{ .off = drops.kLibraryFlag.offset, .mask = drops.kLibraryFlag.mask };
    t[@backingInt(Loc.ether_tablet)] = .{ .off = drops.kEtherTabletFlag.offset, .mask = drops.kEtherTabletFlag.mask };
    t[@backingInt(Loc.bombos_tablet)] = .{ .off = drops.kBombosTabletFlag.offset, .mask = drops.kBombosTabletFlag.mask };
    t[@backingInt(Loc.catfish)] = .{ .off = standing.kCatfishFlag.off, .mask = standing.kCatfishFlag.mask };
    t[@backingInt(Loc.mushroom)] = .{ .off = standing.kMushroomFlag.off, .mask = standing.kMushroomFlag.mask };
    for (kByName) |e| t[@backingInt(e[1])] = data.kLocations[markerIndex(e[0])].checks[0];
    break :blk t;
};

fn sameCheck(a: Check, b: Check) bool {
    return a.off == b.off and a.mask == b.mask;
}

/// Each location's marker or dungeon: the one whose flags include its own.
const kLocArea: [kLocCount]Area = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: [kLocCount]Area = @splat(.none);
    for (kLocCheck, 0..) |maybe, i| {
        const ck = maybe orelse continue;
        for (data.kDungeons, 0..) |d, di| {
            for (d.checks) |c| if (sameCheck(c, ck)) {
                t[i] = .{ .dungeon = di };
            };
        }
        for (data.kLocations, 0..) |l, li| {
            for (l.checks) |c| if (sameCheck(c, ck)) {
                t[i] = .{ .marker = li };
            };
        }
    }
    break :blk t;
};

/// Each dungeon's prize: its pendant or crystal, Agahnim's for Castle Tower
/// and his second's for Ganon's Tower, in the region its checks are in.
/// Hyrule Castle's Zelda is an event, not a prize.
const kDungeonPrize: [kDungeonCount]?Loc = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: [kDungeonCount]?Loc = @splat(null);
    for (0..kDungeonCount) |di| {
        var region: ?locs.Region = null;
        for (kLocArea, 0..) |a, i| {
            if (a == .dungeon and a.dungeon == di) region = locs.kLocs[i].region;
        }
        for (locs.kLocs, 0..) |info, i| {
            if (info.region != region.?) continue;
            const l: Loc = @fromBackingInt(@intCast(i));
            switch (info.kind) {
                .prize_pendant, .prize_crystal => t[di] = l,
                .prize_event => if (l != .zelda) {
                    t[di] = l;
                },
                else => {},
            }
        }
    }
    break :blk t;
};

/// The save block flag that says `loc` has been searched, or null when it
/// isn't a check.
pub fn checkOf(loc: Loc) ?Check {
    return kLocCheck[@backingInt(loc)];
}

/// The tracker marker or dungeon `loc` is one of the checks of.
pub fn areaOf(loc: Loc) Area {
    return kLocArea[@backingInt(loc)];
}

/// Whether save block `view` says `loc` has been searched: false for the
/// locations that aren't checks.
pub fn searched(view: *const [0x500]u8, loc: Loc) bool {
    const ck = checkOf(loc) orelse return false;
    return view[ck.off] & ck.mask != 0;
}

// ------------------------------------------------------- what Link has

// Save block offsets ($7EF000 on), as the game and z3randomizer's sram.asm
// have them.
const kBow = 0x340;
const kBoomerang = 0x341;
const kHookshot = 0x342;
const kBombs = 0x343;
const kMushroom = 0x344;
const kFlute = 0x34c;
const kGloves = 0x354;
const kSword = 0x359;
const kShield = 0x35a;
const kArmor = 0x35b;
const kBottles = 0x35c;
const kHeartPieces = 0x36b;
const kMaxHealth = 0x36c;
const kPendants = 0x374;
const kCrystals = 0x37a;
const kMagicUse = 0x37b;
const kInventoryTracking = 0x38c;
const kBowTracking = 0x38e;
const kLampCount = 0x390;
const kProgressIndicator = 0x3c5;
const kPyramidEvent = 0x280 + 0x5b;
const kGoalCounter = 0x418;

/// The inventory slots that hold one item each, had when non-zero.
const kPlain = [_]struct { u16, Item }{
    .{ kHookshot, .hookshot },
    .{ 0x345, .fire_rod },
    .{ 0x346, .ice_rod },
    .{ 0x347, .bombos },
    .{ 0x348, .ether },
    .{ 0x349, .quake },
    .{ 0x34b, .hammer },
    .{ 0x34d, .bug_catching_net },
    .{ 0x34e, .book_of_mudora },
    .{ 0x350, .cane_of_somaria },
    .{ 0x351, .cane_of_byrna },
    .{ 0x352, .cape },
    .{ 0x353, .magic_mirror },
    .{ 0x355, .pegasus_boots },
    .{ 0x356, .flippers },
    .{ 0x357, .moon_pearl },
};

/// Each big key, map and compass, and its dungeon's bit in the word that
/// says it's had (dungeon_items.zig's credit).
const DungeonBit = struct { item: Item, off: u16, bit: u16 };
const kDungeonBits = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const DungeonBit = &.{};
    for (std.enums.values(Item)) |item| {
        const off: u16 = switch (items_mod.kind(item)) {
            .big_key => dungeon_items.kBigKeyBits,
            .map => dungeon_items.kMapBits,
            .compass => dungeon_items.kCompassBits,
            else => continue,
        };
        const palace = dungeon_items.of(item).?.palace.?;
        out = out ++ [_]DungeonBit{.{ .item = item, .off = off, .bit = dungeon_items.bit(palace) }};
    }
    const arr = out[0..out.len].*;
    break :blk arr;
};

fn addN(it: *Items, item: Item, n: u8) void {
    for (0..n) |_| it.add(item);
}

/// What Link has in save block `view`, as VT's ItemCollection counts it
/// for world `w` (see the top of the file), before Retro's shops.
pub fn itemsFrom(view: *const [0x500]u8, w: *const World) Items {
    var it = Items{};
    for (kPlain) |p| {
        if (view[p[0]] != 0) it.add(p[1]);
    }
    if (view[0x34a] != 0) addN(&it, .lamp, @max(1, view[kLampCount]));

    // Levels: the uncle's sword and progressive ones up to the level, which
    // is what hasSword counts.
    const sword: u8 = if (view[kSword] == 0xff) 0 else @min(view[kSword], 4);
    if (sword >= 1) {
        it.add(.uncle_sword);
        addN(&it, .progressive_sword, sword - 1);
    }
    addN(&it, .progressive_shield, @min(view[kShield], 3));
    addN(&it, .progressive_armor, @min(view[kArmor], 2));
    addN(&it, .progressive_glove, @min(view[kGloves], 2));
    // The bow: 1 or 2 a bow, 3 or 4 the silver bow; z3randomizer's
    // BowTracking too, 0x80 a bow found and 0x40 the silvers.
    var bow: u8 = switch (view[kBow]) {
        0 => 0,
        1, 2 => 1,
        else => 2,
    };
    const bow_bits = view[kBowTracking];
    if (bow_bits & 0x80 != 0) bow = @max(bow, 1);
    if (bow_bits & 0xc0 == 0xc0) bow = 2;
    addN(&it, .progressive_bow, bow);

    // The shared slots, by InventoryTracking and by what the slot shows.
    const t = view[kInventoryTracking];
    if (t & 0x80 != 0 or view[kBoomerang] == 1) it.add(.boomerang);
    if (t & 0x40 != 0 or view[kBoomerang] == 2) it.add(.red_boomerang);
    if (t & 0x28 != 0 or view[kMushroom] == 1) it.add(.mushroom);
    if (t & 0x10 != 0 or view[kMushroom] == 2) it.add(.powder);
    if (t & 0x04 != 0 or view[kFlute] == 1) it.add(.shovel);
    if (t & 0x03 != 0 or view[kFlute] >= 2)
        it.add(if (w.pre_collected.has(.ocarina_active)) .ocarina_active else .ocarina_inactive);

    for (0..4) |i| {
        if (view[kBottles + i] != 0) it.add(.bottle);
    }
    switch (view[kMagicUse]) {
        0 => {},
        1 => it.add(.half_magic),
        else => it.add(.quarter_magic),
    }
    // Hearts: the three Link starts with are VT's three pre-collected
    // containers.
    addN(&it, .boss_heart_container, view[kMaxHealth] / 8);
    addN(&it, .piece_of_heart, view[kHeartPieces] & 3);

    inline for (.{ .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom }) |p| {
        if (view[kPendants] & prizes.itemBit(p) != 0) it.add(p);
    }
    inline for (.{ .crystal1, .crystal2, .crystal3, .crystal4, .crystal5, .crystal6, .crystal7 }) |c| {
        if (view[kCrystals] & prizes.itemBit(c) != 0) it.add(c);
    }
    const pieces = std.mem.readInt(u16, view[kGoalCounter..][0..2], .little);
    addN(&it, .triforce_piece, @intCast(@min(pieces, 255)));

    for (kDungeonBits) |d| {
        if (std.mem.readInt(u16, view[d.off..][0..2], .little) & d.bit != 0) it.add(d.item);
    }

    // Small keys, where they were found (see the top of the file), and
    // TenBombs.
    for (0..kLocCount) |i| {
        const loc: Loc = @fromBackingInt(@intCast(i));
        const placed = w.placed[i] orelse continue;
        if (!searched(view, loc)) continue;
        if (items_mod.kind(placed) == .key) it.add(placed);
        if (placed == .ten_bombs) it.add(.ten_bombs);
    }
    if (view[kBombs] != 0 and !it.has(.ten_bombs)) it.add(.ten_bombs);
    for (std.enums.values(Item)) |item| {
        if (items_mod.kind(item) == .key) addN(&it, item, w.pre_collected.count(item));
    }

    // The events, once done.
    if (view[kProgressIndicator] >= 2 or w.pre_collected.has(.rescue_zelda)) it.add(.rescue_zelda);
    if (view[kProgressIndicator] >= 3) it.add(.defeat_agahnim);
    if (view[kPyramidEvent] & 0x20 != 0) it.add(.defeat_agahnim2);
    return it;
}

/// Retro's shop wares (World.collectOtherItems): a key and arrows from any
/// of the seed's five shops that sell them, arrows from the Dark World
/// Forest Shop too, once Link can shop there with `it`. Arrows can open the
/// way to another shop, so it's asked until nothing changes.
fn addShopWares(w: *const World, it: *Items) void {
    if (!w.cfg.retro()) return;
    var arrow_shops = w.retro_shops;
    arrow_shops.insert(.dark_world_forest);
    var changed = true;
    while (changed) {
        changed = false;
        if (!it.has(.shop_key) and canShopAny(w, w.retro_shops, it)) {
            it.add(.shop_key);
            changed = true;
        }
        if (!it.has(.shop_arrow) and canShopAny(w, arrow_shops, it)) {
            it.add(.shop_arrow);
            changed = true;
        }
    }
}

fn canShopAny(w: *const World, shops: std.EnumSet(world_mod.Shop), it: *const Items) bool {
    var iter = shops.iterator();
    while (iter.next()) |s| {
        if (s.canShop(w, it)) return true;
    }
    return false;
}

// ------------------------------------------------------------------ cache

/// What the logic's answer depends on.
const Key = struct {
    seed: u64,
    cfg: Config,
    bosses: @FieldType(World, "bosses"),
    items: Items,
};

var g_key: Key = undefined;
var g_valid = false;
var g_generation: u32 = 0;
var g_loc: [kLocCount]bool = @splat(false);
var g_prize: [kDungeonCount]?bool = @splat(null);

/// Works out every location's canAccess for `have` in `w`.
fn work(w: *const World, have: Items) void {
    var it = have;
    addShopWares(w, &it);
    for (0..kLocCount) |i| g_loc[i] = w.canAccess(@fromBackingInt(@intCast(i)), &it);
    for (kDungeonPrize, 0..) |maybe, di| {
        const l = maybe orelse {
            g_prize[di] = null;
            continue;
        };
        g_prize[di] = g_loc[@backingInt(l)];
    }
}

/// The checks in logic for the randomized file being played, from the save
/// block the tracker sees (tracker_native.zig's view: $7EF000 on, with the
/// room being played merged in). Cheap to call every frame: it works the
/// answer out again only when what Link has changes.
pub fn compute(view: *const [0x500]u8, out: *Reach) void {
    if (!game.active()) {
        out.* = .{};
        return;
    }
    const w = game.world();
    const key = Key{ .seed = game.seed(), .cfg = w.cfg, .bosses = w.bosses, .items = itemsFrom(view, w) };
    if (!g_valid or !std.meta.eql(g_key, key)) {
        work(w, key.items);
        g_key = key;
        g_valid = true;
        g_generation +%= 1;
    }
    out.known = true;
    out.loc = g_loc;
    out.generation = g_generation;
    out.prize = g_prize;
    out.dungeon = @splat(.{});
    out.marker = @splat(.{});
    for (0..kLocCount) |i| {
        const loc: Loc = @fromBackingInt(@intCast(i));
        if (w.placed[i] == null or searched(view, loc)) continue;
        const c: *Count = switch (areaOf(loc)) {
            .none => continue,
            .dungeon => |d| &out.dungeon[d],
            .marker => |m| &out.marker[m],
        };
        c.left += 1;
        if (g_loc[i]) c.in_logic += 1;
    }
}

// ------------------------------------------------------------------ tests

const testing = std.testing;

fn freshBlock() [0x500]u8 {
    var b: [0x500]u8 = @splat(0);
    b[0x36c] = 0x18;
    b[0x36d] = 0x18;
    b[0x379] = 0xf8;
    @import("new_file.zig").apply(&b, game.world());
    return b;
}

fn setSearched(b: *[0x500]u8, loc: Loc) void {
    const ck = checkOf(loc).?;
    b[ck.off] |= ck.mask;
}

/// A check of `w`'s holding `item`, if any, that `pred` (when given) likes.
fn findItem(w: *const World, item: Item, pred: ?*const fn (Loc) bool) ?Loc {
    for (w.placed, 0..) |p, i| {
        const l: Loc = @fromBackingInt(@intCast(i));
        if (p == item and checkOf(l) != null and (pred == null or pred.?(l))) return l;
    }
    return null;
}

test "every check has a flag, and every flag of the tracker's is one location's" {
    for (locs.kLocs, 0..) |info, i| {
        const l: Loc = @fromBackingInt(@intCast(i));
        const check = switch (info.kind) {
            .medallion, .fountain, .trade, .prize_event, .prize_pendant, .prize_crystal => false,
            else => true,
        };
        try testing.expectEqual(check, checkOf(l) != null);
        try testing.expectEqual(check, areaOf(l) != .none);
    }
    // Each of the tracker's flags stands for exactly one location.
    for (data.kDungeons, 0..) |d, di| {
        for (d.checks) |c| {
            var n: usize = 0;
            for (kLocCheck, 0..) |maybe, i| {
                const ck = maybe orelse continue;
                if (sameCheck(ck, c)) {
                    n += 1;
                    try testing.expectEqual(Area{ .dungeon = @intCast(di) }, kLocArea[i]);
                }
            }
            try testing.expectEqual(@as(usize, 1), n);
        }
    }
    for (data.kLocations) |m| {
        for (m.checks) |c| {
            var n: usize = 0;
            for (kLocCheck) |maybe| n += @intFromBool(maybe != null and sameCheck(maybe.?, c));
            try testing.expectEqual(@as(usize, 1), n);
        }
    }
    // Every prize but Hyrule Castle's.
    for (kDungeonPrize, 0..) |p, di| try testing.expectEqual(std.mem.eql(u8, data.kDungeons[di].short, "HC"), p == null);
    try testing.expectEqual(@as(?Loc, .agahnim), kDungeonPrize[12]);
    try testing.expectEqual(@as(?Loc, .agahnim_2), kDungeonPrize[10]);
    try testing.expectEqual(@as(?Loc, .eastern_palace_prize), kDungeonPrize[0]);
}

test "a file that isn't randomized has no logic" {
    game.stop();
    var r: Reach = .{};
    r.known = true;
    const b: [0x500]u8 = @splat(0);
    compute(&b, &r);
    try testing.expect(!r.known);
}

test "a fresh Open seed: the house and the uncle in logic, Ganon's Tower not" {
    try testing.expect(game.start(7, .{}));
    defer game.stop();
    const b = freshBlock();
    var r: Reach = .{};
    compute(&b, &r);
    try testing.expect(r.known);
    for ([_]Loc{ .links_house, .links_uncle, .secret_passage, .sanctuary, .sahasrahlas_hut_left, .kakariko_well_top, .lost_woods_hideout, .sunken_treasure, .eastern_palace_compass_chest, .mushroom }) |l|
        try testing.expect(r.loc[@backingInt(l)]);
    for ([_]Loc{ .ganons_tower_bobs_torch, .ganons_tower_moldorm_chest, .ganon, .master_sword_pedestal, .library, .pyramid, .zoras_ledge, .ether_tablet, .tower_of_hera_big_chest, .agahnim }) |l|
        try testing.expect(!r.loc[@backingInt(l)]);
    // Ganon's Tower's row: everything left, nothing in logic.
    try testing.expectEqual(@as(u8, @intCast(data.kDungeons[10].checks.len)), r.dungeon[10].left);
    try testing.expectEqual(@as(u8, 0), r.dungeon[10].in_logic);
    try testing.expectEqual(@as(?bool, false), r.prize[10]);
    try testing.expectEqual(@as(?bool, null), r.prize[11]);
    // Link's House's marker: one left, in logic.
    try testing.expectEqual(Count{ .left = 1, .in_logic = 1 }, r.marker[markerIndex("Link's House")]);
}

test "what Link picks up opens what VT says it does" {
    try testing.expect(game.start(7, .{}));
    defer game.stop();
    var b = freshBlock();
    var r: Reach = .{};
    const at = struct {
        fn f(rr: *const Reach, l: Loc) bool {
            return rr.loc[@backingInt(l)];
        }
    }.f;
    compute(&b, &r);
    try testing.expect(!at(&r, .library) and !at(&r, .kings_tomb) and !at(&r, .zoras_ledge));
    // The boots: the Library, and the rest of the dash.
    b[0x355] = 1;
    compute(&b, &r);
    try testing.expect(at(&r, .library));
    try testing.expect(!at(&r, .kings_tomb));
    // The Titan's Mitt with them: the King's Tomb.
    b[kGloves] = 1;
    compute(&b, &r);
    try testing.expect(!at(&r, .kings_tomb));
    b[kGloves] = 2;
    compute(&b, &r);
    try testing.expect(at(&r, .kings_tomb));
    // Flippers: Zora's Ledge.
    b[0x356] = 1;
    compute(&b, &r);
    try testing.expect(at(&r, .zoras_ledge));
    // The hammer, a glove and the pearl: into the Dark World by the
    // Kakariko portal, and the Pyramid's heart piece.
    b = freshBlock();
    b[kGloves] = 1;
    b[0x357] = 1;
    compute(&b, &r);
    try testing.expect(!at(&r, .pyramid));
    b[0x34b] = 1;
    compute(&b, &r);
    try testing.expect(at(&r, .pyramid));
    try testing.expect(at(&r, .brewery));
    // Agahnim beaten: the pyramid again, with nothing but that.
    b = freshBlock();
    b[kProgressIndicator] = 3;
    compute(&b, &r);
    try testing.expect(at(&r, .pyramid));
    // The pedestal wants the three pendants (and the Book only to read it).
    b = freshBlock();
    b[kPendants] = 7;
    compute(&b, &r);
    try testing.expect(at(&r, .master_sword_pedestal));
    b[kPendants] = 3;
    compute(&b, &r);
    try testing.expect(!at(&r, .master_sword_pedestal));
    // The tablets: the Book and a sword to raise.
    b = freshBlock();
    b[0x34e] = 1;
    b[kSword] = 2;
    b[0x353] = 2;
    b[0x357] = 1;
    b[kGloves] = 2;
    compute(&b, &r);
    try testing.expect(at(&r, .bombos_tablet));
}

test "the save block counts as VT's ItemCollection does" {
    try testing.expect(game.start(7, .{}));
    defer game.stop();
    const w = game.world();
    // What Link starts with, written the way a new file writes it, comes
    // back as items the logic answers the same for.
    const sets = [_][]const Item{
        &.{ .progressive_glove, .progressive_glove, .hammer, .moon_pearl, .pegasus_boots },
        &.{ .progressive_sword, .progressive_sword, .book_of_mudora, .magic_mirror, .lamp, .flippers },
        &.{ .progressive_bow, .progressive_bow, .hookshot, .fire_rod, .ice_rod, .bottle, .half_magic, .cape },
        &.{ .ocarina_inactive, .shovel, .mushroom, .powder, .boomerang, .red_boomerang, .bug_catching_net },
        &.{ .crystal5, .crystal6, .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom, .moon_pearl, .hammer, .progressive_glove },
    };
    for (sets) |set| {
        var have = Items{};
        for (set) |s| have.add(s);
        var b = freshBlock();
        @import("starting_items.zig").apply(&b, &have, .{});
        const got = itemsFrom(&b, w);
        var want = have;
        want.merge(&w.pre_collected);
        if (b[kSword] != 0 and b[kSword] != 0xff) {
            // The sword's levels as the uncle's and progressive ones.
            want.n[@backingInt(Item.progressive_sword)] -= 1;
            want.add(.uncle_sword);
        }
        for (0..kLocCount) |i| {
            const l: Loc = @fromBackingInt(@intCast(i));
            try testing.expectEqual(w.canAccess(l, &want), w.canAccess(l, &got));
        }
    }
    // The mushroom once had stays had after the witch takes it.
    var b = freshBlock();
    b[kInventoryTracking] = 0x08;
    try testing.expect(itemsFrom(&b, w).has(.mushroom));
    // A sword of 0xff is none.
    b[kSword] = 0xff;
    try testing.expect(!itemsFrom(&b, w).hasSword(1));
}

test "small keys count where they were found, not what's in hand" {
    defer game.stop();
    // Keys shuffled anywhere: find a Palace of Darkness key outside it, at
    // a spot that isn't a chest (an NPC's, a heart piece's) if a seed has
    // one, which z3randomizer's own counters at $7EF4E0 never see.
    var seed: u64 = 1;
    var off_chest: ?Loc = null;
    while (seed < 60) : (seed += 1) {
        try testing.expect(game.start(seed, .{ .dungeon_items = .full }));
        off_chest = findItem(game.world(), .key_d1, &struct {
            fn f(l: Loc) bool {
                const k = locs.kLocs[@backingInt(l)].kind;
                return k != .chest and k != .big_chest and k != .drop;
            }
        }.f);
        if (off_chest != null) break;
    }
    const w = game.world();
    var b = freshBlock();
    // Keys in hand that weren't found at a location (a pot's) don't count.
    b[dungeon_items.keySlot(6)] = 3;
    try testing.expectEqual(@as(u8, 0), itemsFrom(&b, w).count(.key_d1));
    var n: u8 = 0;
    for (w.placed, 0..) |p, i| {
        if (p != .key_d1) continue;
        setSearched(&b, @fromBackingInt(@intCast(i)));
        n += 1;
        try testing.expectEqual(n, itemsFrom(&b, w).count(.key_d1));
    }
    try testing.expectEqual(@as(u8, 6), n);
    // Spent or not, they stay counted.
    b[dungeon_items.keySlot(6)] = 0;
    try testing.expectEqual(@as(u8, 6), itemsFrom(&b, w).count(.key_d1));
    if (off_chest) |l| {
        b = freshBlock();
        setSearched(&b, l);
        try testing.expectEqual(@as(u8, 1), itemsFrom(&b, w).count(.key_d1));
    }
    // Big keys by their bit.
    b = freshBlock();
    try testing.expect(!itemsFrom(&b, w).has(.big_key_d1));
    b[dungeon_items.kBigKeyBits + 1] |= 0x02;
    try testing.expect(itemsFrom(&b, w).has(.big_key_d1));

    // The logic follows: Palace of Darkness's dark maze wants keys found,
    // which Link with everything else but no keys can't reach.
    b = freshBlock();
    for ([_]u16{ 0x34a, 0x34b, 0x357, 0x342, 0x355, 0x356, 0x353 }) |o| b[o] = 1;
    b[kGloves] = 2;
    b[kSword] = 2;
    b[kBow] = 3;
    b[dungeon_items.kBigKeyBits + 1] |= 0x02;
    var r: Reach = .{};
    compute(&b, &r);
    try testing.expect(!r.loc[@backingInt(Loc.palace_of_darkness_dark_maze_top)]);
    for (w.placed, 0..) |p, i| if (p == .key_d1) setSearched(&b, @fromBackingInt(@intCast(i)));
    compute(&b, &r);
    try testing.expect(r.loc[@backingInt(Loc.palace_of_darkness_dark_maze_top)]);
}

test "Retro's shops sell the keys once one can be reached" {
    try testing.expect(game.start(4, .{ .mode = .retro }));
    defer game.stop();
    const w = game.world();
    const b = freshBlock();
    var it = itemsFrom(&b, w);
    addShopWares(w, &it);
    // Kakariko's or Lake Hylia's shop, if it's one of the five, is open
    // from the start; either way the answer is the shops' own.
    try testing.expectEqual(canShopAny(w, w.retro_shops, &itemsFrom(&b, w)), it.has(.shop_key));
    var r: Reach = .{};
    compute(&b, &r);
    try testing.expect(r.known);
    for (0..kLocCount) |i| try testing.expectEqual(w.canAccess(@fromBackingInt(@intCast(i)), &it), r.loc[i]);
}

test "entrance shuffle asks ER's logic, and No Logic opens everything" {
    defer game.stop();
    inline for (.{ .simple, .crossed }) |m| {
        try testing.expect(game.start(5, .{ .entrance_shuffle = m }));
        const w = game.world();
        const b = freshBlock();
        var r: Reach = .{};
        compute(&b, &r);
        try testing.expect(r.known);
        var n: usize = 0;
        const it = itemsFrom(&b, w);
        for (0..kLocCount) |i| {
            try testing.expectEqual(w.canAccess(@fromBackingInt(@intCast(i)), &it), r.loc[i]);
            n += @intFromBool(r.loc[i]);
        }
        // Something's open from the start, and not everything.
        try testing.expect(n > 0 and n < kLocCount);
        try testing.expect(!r.loc[@backingInt(Loc.ganons_tower_moldorm_chest)]);
    }
    try testing.expect(game.start(5, .{ .glitches = .no_logic }));
    const b = freshBlock();
    var r: Reach = .{};
    compute(&b, &r);
    for (r.loc) |ok| try testing.expect(ok);
}

test "the answer's worked out again only when what Link has, or the seed, changes" {
    try testing.expect(game.start(7, .{}));
    defer game.stop();
    var b = freshBlock();
    var r: Reach = .{};
    compute(&b, &r);
    const g0 = r.generation;
    compute(&b, &r);
    try testing.expectEqual(g0, r.generation);
    // A chest of rupees opened: nothing new to have, one fewer left.
    const house = markerIndex("Link's House");
    try testing.expectEqual(@as(u8, 1), r.marker[house].left);
    const prev = b;
    setSearched(&b, .links_house);
    const placed = game.world().itemAt(.links_house).?;
    compute(&b, &r);
    try testing.expectEqual(@as(u8, 0), r.marker[house].left);
    if (items_mod.kind(placed) != .key and placed != .ten_bombs) try testing.expectEqual(g0, r.generation);
    // The hookshot: worked out again.
    b = prev;
    b[kHookshot] = 1;
    compute(&b, &r);
    try testing.expect(r.generation != g0);
    const g1 = r.generation;
    // Another seed, the same save block: again.
    try testing.expect(game.start(8, .{}));
    compute(&b, &r);
    try testing.expect(r.generation != g1);
    const g2 = r.generation;
    // The same seed, other settings: again.
    try testing.expect(game.start(8, .{ .mode = .inverted }));
    compute(&b, &r);
    try testing.expect(r.generation != g2);
    // A boss moved: again.
    const g3 = r.generation;
    game.setBossForTest(.eastern_palace, .trinexx);
    compute(&b, &r);
    try testing.expect(r.generation != g3);
}
