//! Entrance shuffle: alttpr.com's Entrance Shuffle setting (none, simple,
//! restricted, full, crossed, insanity), which alttpr.com gets from the
//! ALttP Entrance Randomizer (VT's app/EntranceRandomizer.php runs
//! github.com/cassidoxa/ALttPEntranceRandomizer, pinned at 8a1ac4d as
//! z3/entrancerandomizer 31.2; MIT).
//!
//! What's here, by file:
//!
//!   - shuffle.zig: EntranceShuffle.py's shuffle for each mode, open and
//!     inverted, made from a stream of random numbers of its own (the
//!     seed's, salted), so the item placement of a seed without entrance
//!     shuffle never changes.
//!   - data.zig: ER's world (Regions.py, InvertedRegions.py, Dungeons.py)
//!     and EntranceShuffle.py's tables, made by a script.
//!   - rules_gen.zig, rules.zig, logic.zig: ER's own logic (Rules.py,
//!     Bosses.py, BaseClasses.py's CollectionState) over ER's regions as
//!     connected. With entrance shuffle on, the World asks it instead of
//!     VT's rules (world.zig's canAccess and canFill), so the fill places
//!     every item where ER's logic says it can be reached. The fill itself
//!     and the item pool stay the randomizer's (VT's RandomAssumed), as do
//!     the bosses, prizes, medallions and shops.
//!   - engine.zig: the running game's side, the doors and exits ER writes
//!     into the ROM's tables (Rom.py's patch_rom), swapped in while the
//!     file's played.
//!   - hints.zig, hint_data.zig: ER's own hint texts (Rom.py's
//!     write_strings), which a seed with entrance shuffle shows in place of
//!     VT's (rando/hints.zig asks it).
//!   - spoiler lines for the connections (spoiler.zig asks spoilerLines).
const std = @import("std");
pub const data = @import("data.zig");
pub const logic = @import("logic.zig");
pub const shuffle = @import("shuffle.zig");
pub const rules = @import("rules.zig");
const world_mod = @import("../world.zig");
const items_mod = @import("../items.zig");
const locs = @import("../locations.zig");

const World = world_mod.World;
const Config = world_mod.Config;
const Items = items_mod.Items;
const Item = items_mod.Item;
const Loc = locs.Loc;
pub const Links = logic.Links;

pub const Error = shuffle.Error;

/// Whether `cfg` shuffles entrances.
pub fn on(cfg: Config) bool {
    return cfg.entrance_shuffle != .none;
}

/// The random numbers for attempt `attempt`'s shuffle of seed `seed`: a
/// stream apart from the fill's, so turning the shuffle on changes nothing
/// else about how a seed's made.
fn rngFor(seed: u64, attempt: u64, sub: u64) std.Random.DefaultPrng {
    return std.Random.DefaultPrng.init((seed *% 0x9E3779B97F4A7C15) ^ 0x454e5452414e4345 ^ (attempt *% 0x100000001b3) ^ (sub << 48));
}

/// Shuffles `w`'s entrances, for fill attempt `attempt` of seed `seed`.
/// EntranceShuffle.py raises when a shuffle paints itself into a corner;
/// this tries again with the next numbers.
pub fn link(w: *World, seed: u64, attempt: u64) Error!void {
    var sub: u64 = 0;
    while (sub < 16) : (sub += 1) {
        var prng = rngFor(seed, attempt, sub);
        w.er = shuffle.link(prng.random(), w.cfg) catch continue;
        return;
    }
    return Error.ShuffleFailed;
}

pub fn canAccess(w: *const World, loc: Loc, it: *const Items) bool {
    return logic.canAccess(w, loc, it);
}

pub fn canFill(w: *const World, loc: Loc, item: Item, it: *const Items, check_access: bool) bool {
    return logic.canFill(w, loc, item, it, check_access);
}

/// Where Retro's shops are, in ER's world: the shop room's region, wherever
/// its door is now.
pub fn canShop(w: *const World, s: world_mod.Shop, it: *const Items) bool {
    const reg: data.Region = switch (s) {
        .light_world_kakariko => .@"Kakariko Shop",
        .light_world_lake_hylia => .@"Cave Shop (Lake Hylia)",
        .light_world_death_mountain => .@"Light World Death Mountain Shop",
        .dark_world_forest => .@"Red Shield Shop",
        .dark_world_lumberjack_hut => .@"Dark World Lumberjack Shop",
        .dark_world_outcasts => .@"Village of Outcasts Shop",
        .dark_world_lake_hylia => .@"Dark Lake Hylia Shop",
        .dark_world_potion => .@"Dark World Potion Shop",
        .dark_world_death_mountain => .@"Cave Shop (Dark Death Mountain)",
    };
    return logic.canReachRegion(w, reg, it);
}

/// Region.canEnter for one of VT's regions, which only the World's own
/// questions ask with entrance shuffle on: the Triforce Hunt's Murahdahla
/// (in the castle's courtyard, or the Light World in Inverted, as ER puts
/// him), and the rest by where each region's way in is in ER's world.
pub fn canEnterVt(w: *const World, reg: locs.Region, it: *const Items) bool {
    const inv = w.cfg.inverted();
    const er: data.Region = switch (reg) {
        .north_east_light_world => if (inv) .@"Light World" else .@"Hyrule Castle Courtyard",
        .north_west_light_world, .south_light_world => .@"Light World",
        .escape => .@"Hyrule Castle",
        .eastern_palace => .@"Eastern Palace",
        .desert_palace => .@"Desert Palace Main (Outer)",
        .west_death_mountain => .@"Death Mountain",
        .east_death_mountain => .@"East Death Mountain (Bottom)",
        .tower_of_hera => .@"Tower of Hera (Bottom)",
        .hyrule_castle_tower => if (inv) .@"Inverted Agahnims Tower" else .@"Agahnims Tower",
        .east_dark_world_death_mountain => .@"Dark Death Mountain (East Bottom)",
        .west_dark_world_death_mountain => .@"Dark Death Mountain (West Bottom)",
        .north_east_dark_world => .@"East Dark World",
        .north_west_dark_world => .@"West Dark World",
        .south_dark_world => .@"South Dark World",
        .mire => .@"Dark Desert",
        .palace_of_darkness => .@"Palace of Darkness (Entrance)",
        .swamp_palace => .@"Swamp Palace (Entrance)",
        .skull_woods => .@"Skull Woods First Section",
        .thieves_town => .@"Thieves Town (Entrance)",
        .ice_palace => .@"Ice Palace (Entrance)",
        .misery_mire => .@"Misery Mire (Entrance)",
        .turtle_rock => .@"Turtle Rock (Entrance)",
        .ganons_tower => if (inv) .@"Inverted Ganons Tower (Entrance)" else .@"Ganons Tower (Entrance)",
        .medallions, .fountains => return true,
    };
    return logic.canReachRegion(w, er, it);
}

/// A new file's save block (from $7EF000): ER's fix_trock_doors, Turtle
/// Rock's two bombable walls already open (InitialSram.py's
/// pre_open_tr_bomb_doors: rooms 0x23 and 0xD5's door bit), for whoever
/// comes into Turtle Rock from behind.
pub fn applyNewFile(block: []u8, cfg: Config) void {
    if (!on(cfg)) return;
    block[0x23 * 2 + 1] |= 0x80;
    block[0xd5 * 2 + 1] |= 0x80;
}

// ----------------------------------------------------------------- spoiler

/// ER's spoiler's Entrances, one line each (`entrance <=> exit`, `=>` one
/// way in, `<=` one way out), in the order the shuffle made them, to `out`.
pub fn writeSpoiler(w: *const World, out: anytype) !void {
    for (w.er.spoiler()) |sp| {
        const arrow = switch (sp.dir) {
            .both => "<=>",
            .exit => "<=",
            .entrance => "=>",
        };
        const to = if (sp.to_region) @tagName(@as(data.Region, @enumFromInt(sp.to))) else @tagName(@as(data.Ent, @enumFromInt(sp.to)));
        try out.print("  {s} {s} {s}\n", .{ @tagName(sp.ent), arrow, to });
    }
}

test {
    _ = @import("tests.zig");
    _ = @import("hints.zig");
}
