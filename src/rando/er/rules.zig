//! The Entrance Randomizer's logic, as rules on its world's entrances and
//! locations: what a Rules table holds, the State its rules are asked of
//! (BaseClasses.py's CollectionState helpers), and the parts of Rules.py that
//! hang on the shuffle itself, ported by hand. The rest of Rules.py and all of
//! Bosses.py are rules_gen.zig, translated by a script.
//!
//! ER (github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d, MIT) asks its
//! rules of its own items; here they're asked of the randomizer's Items, each
//! ER item name answered by what it means in this game's pool (has()).
const std = @import("std");
const data = @import("data.zig");
const gen = @import("rules_gen.zig");
const logic = @import("logic.zig");
const world_mod = @import("../world.zig");
const items_mod = @import("../items.zig");
const locs = @import("../locations.zig");

pub const Item = items_mod.Item;
pub const Items = items_mod.Items;
pub const ErItem = gen.ErItem;
pub const Region = data.Region;
pub const Ent = data.Ent;
pub const ErLoc = data.ErLoc;
pub const World = world_mod.World;
pub const Config = world_mod.Config;

pub const ReqFn = *const fn (s: *const State) bool;
pub const AlwaysFn = *const fn (s: *const State, item: Item) bool;
pub const ItemRuleFn = *const fn (item: Item) bool;

pub const kEnts = std.enums.values(Ent).len;
pub const kRegions = std.enums.values(Region).len;
pub const kErLocs = std.enums.values(ErLoc).len;

// --------------------------------------------------------------- the table

pub const Op = enum(u8) { set, and_, or_ };
const kMaxTerms = 6;

/// One entrance's or location's access rule: set_rule and add_rule's
/// calls, in order. set_rule starts it over; add_rule folds the new rule in
/// with `and` (or `or`) the old one, as Rules.py's add_rule does.
pub const Spot = struct {
    f: [kMaxTerms]ReqFn = undefined,
    op: [kMaxTerms]Op = undefined,
    n: u8 = 0,
    /// The bunny's rule (set_bunny_rules' add_rule), an index into
    /// Rules.bunny, and-ed on last.
    bunny: u16 = 0xffff,

    fn set(spot: *Spot, f: ReqFn) void {
        spot.f[0] = f;
        spot.op[0] = .set;
        spot.n = 1;
    }

    fn add(spot: *Spot, f: ReqFn, op: Op) void {
        if (spot.n == kMaxTerms) @panic("ER rule with too many terms");
        spot.f[spot.n] = f;
        spot.op[spot.n] = op;
        spot.n += 1;
    }

    /// The rule without the bunny's part.
    pub fn base(spot: *const Spot, s: *const State) bool {
        var v = true;
        for (spot.f[0..spot.n], spot.op[0..spot.n]) |f, op| {
            v = switch (op) {
                .set => f(s),
                .and_ => v and f(s),
                .or_ => v or f(s),
            };
        }
        return v;
    }

    pub fn eval(spot: *const Spot, s: *const State) bool {
        if (!spot.base(s)) return false;
        if (spot.bunny == 0xffff) return true;
        return s.bunnyOk(spot.bunny);
    }
};

/// One way past the bunny (get_rule_to_add's path_to_access_rule): reach
/// `reach` from the light world (the dark world in Inverted), then get
/// through each entrance of `path` on its rule.
pub const BunnyWay = struct { reach: Ent, path_at: u16, path_len: u16 };
/// A bunny rule: the Moon Pearl, or any of its ways.
pub const BunnyRule = struct { ways_at: u16, ways_len: u16 };

pub const Goal = enum { ganon, crystals, dungeons, pedestal, triforcehunt, ganonhunt, completionist };

/// Everything Rules.py sets for a world: each entrance's and location's
/// rule, the items a location may or may not hold, and the regions that can
/// always be reached (can_reach_private overridden), with the settings the
/// rules ask about by ER's names.
pub const Rules = struct {
    ent: [kEnts]Spot = @splat(.{}),
    loc: [kErLocs]Spot = @splat(.{}),
    /// forbid_item's items, per location (the few each has).
    forbidden: [kErLocs][4]Item = undefined,
    n_forbid: [kErLocs]u8 = @splat(0),
    always: [kErLocs]?AlwaysFn = @splat(null),
    item_rule: [kErLocs]?ItemRuleFn = @splat(null),
    /// A region's can_reach_private, or-ed with getting in by an entrance.
    root: [kRegions]?ReqFn = @splat(null),
    /// A region that's always reachable whatever its root says.
    always_root: std.StaticBitSet(kRegions) = .empty,

    bunny: [kRegions]BunnyRule = undefined,
    n_bunny: u16 = 0,
    /// Each region's bunny rule once made (get_rule_to_add asks the same of
    /// every location in a region).
    bunny_of: [kRegions]u16 = @splat(0xffff),
    ways: [1024]BunnyWay = undefined,
    n_ways: u16 = 0,
    path: [4096]Ent = undefined,
    n_path: u16 = 0,

    // The settings, by ER's names (the World's own as VT hands them to ER).
    mode: enum { open, standard, inverted } = .open,
    goal: Goal = .ganon,
    swords: enum { random, assured, vanilla, swordless } = .random,
    accessibility: enum { items, locations, none } = .items,
    shuffle: enum { vanilla, simple, restricted, full, crossed, insanity } = .vanilla,
    keysanity: bool = false,
    retro: bool = false,
    can_take_damage: bool = true,
    sewer_light_cone: bool = false,
    crystals_needed_for_ganon: u8 = 7,
    crystals_needed_for_gt: u8 = 7,
    treasure_hunt_count: u8 = 0,
    lamps_needed_for_dark_rooms: u8 = 1,

    /// The plan the rules are made for (its connections and worlds), while
    /// they're made.
    plan: *const logic.Plan = undefined,

    pub fn setEnt(r: *Rules, e: Ent, f: ReqFn) void {
        r.ent[@intFromEnum(e)].set(f);
    }
    pub fn addEnt(r: *Rules, e: Ent, f: ReqFn, op: Op) void {
        r.ent[@intFromEnum(e)].add(f, op);
    }
    pub fn setLoc(r: *Rules, l: ErLoc, f: ReqFn) void {
        r.loc[@intFromEnum(l)].set(f);
    }
    pub fn addLoc(r: *Rules, l: ErLoc, f: ReqFn, op: Op) void {
        r.loc[@intFromEnum(l)].add(f, op);
    }
    pub fn forbid(r: *Rules, l: ErLoc, it: Item) void {
        const i = @intFromEnum(l);
        for (r.forbidden[i][0..r.n_forbid[i]]) |x| if (x == it) return;
        r.forbidden[i][r.n_forbid[i]] = it;
        r.n_forbid[i] += 1;
    }
    pub fn alwaysAllow(r: *Rules, l: ErLoc, f: AlwaysFn) void {
        r.always[@intFromEnum(l)] = f;
    }
    pub fn itemRule(r: *Rules, l: ErLoc, f: ItemRuleFn) void {
        r.item_rule[@intFromEnum(l)] = f;
    }
    fn setRoot(r: *Rules, reg: Region, f: ReqFn) void {
        r.root[@intFromEnum(reg)] = f;
    }
    fn alwaysReach(r: *Rules, reg: Region) void {
        r.always_root.set(@intFromEnum(reg));
    }

    /// Whether `item` may go in `l` by its item rules (Location.item_rule).
    pub fn itemAllowed(r: *const Rules, l: ErLoc, item: Item) bool {
        const i = @intFromEnum(l);
        for (r.forbidden[i][0..r.n_forbid[i]]) |x| if (x == item) return false;
        if (r.item_rule[i]) |f| if (!f(item)) return false;
        return true;
    }
};

// --------------------------------------------------------------- the state

/// What a rule is asked of: the world as placed so far, the items assumed,
/// and what can be reached with them (the regions and ER's events), as ER's
/// CollectionState has it.
pub const State = struct {
    r: *const Rules,
    plan: *const logic.Plan,
    w: *const World,
    it: *const Items,
    reach: *const logic.Reach,

    fn cfg(s: *const State) *const Config {
        return &s.w.cfg;
    }

    // ------------------------------------------------- items, by ER's names

    /// state.has(name, count): ER's items as this game's pool has them.
    /// Swords, gloves, shields and bows are progressive here, and the
    /// events ER keeps as items are the World's (Agahnim) or the logic's
    /// own (the floodgate, the frog, the smith, the purple chest).
    pub fn has(s: *const State, comptime it: ErItem, n: u8) bool {
        const i = s.it;
        return switch (it) {
            .@"Triforce" => i.has(.triforce),
            .@"Hammer" => i.has(.hammer),
            .@"Book of Mudora" => i.has(.book_of_mudora),
            .@"Ocarina" => i.has(.ocarina_inactive) or i.has(.ocarina_active),
            .@"Shovel" => i.has(.shovel),
            .@"Flippers" => i.has(.flippers),
            .@"Magic Powder" => i.has(.powder),
            .@"Mushroom" => i.has(.mushroom),
            .@"Cape" => i.has(.cape),
            .@"Hookshot" => i.has(.hookshot),
            // Rules.py's Paradox Cave rule asks for a "Mirror", which isn't an
            // item ER has, so it never holds.
            .@"Mirror" => false,
            .@"Fire Rod" => i.has(.fire_rod),
            .@"Ice Rod" => i.has(.ice_rod),
            .@"Cane of Byrna" => i.has(.cane_of_byrna),
            .@"Cane of Somaria" => i.has(.cane_of_somaria),
            .@"Pegasus Boots" => i.has(.pegasus_boots),
            .@"Bombos" => i.has(.bombos),
            .@"Lamp" => i.hasN(.lamp, n),
            .@"Bug Catching Net" => i.has(.bug_catching_net),
            .@"Blue Boomerang" => i.has(.boomerang),
            .@"Red Boomerang" => i.has(.red_boomerang),
            .@"Mirror Shield" => i.has(.mirror_shield) or i.hasN(.progressive_shield, 3),
            .@"Master Sword" => i.hasSword(2),
            .@"Tempered Sword" => i.hasSword(3),
            .@"Golden Sword" => i.hasSword(4),
            .@"Silver Arrows" => i.has(.silver_arrow_upgrade) or i.has(.bow_and_silver_arrows) or
                (@as(u16, i.count(.progressive_bow)) + i.count(.progressive_bow_alternate)) >= 2,
            .@"Crystal 1" => i.has(.crystal1),
            .@"Crystal 2" => i.has(.crystal2),
            .@"Crystal 3" => i.has(.crystal3),
            .@"Crystal 4" => i.has(.crystal4),
            .@"Crystal 5" => i.has(.crystal5),
            .@"Crystal 6" => i.has(.crystal6),
            .@"Crystal 7" => i.has(.crystal7),
            .@"Red Pendant" => i.has(.pendant_of_wisdom),
            .@"Blue Pendant" => i.has(.pendant_of_power),
            .@"Green Pendant" => i.has(.pendant_of_courage),
            .@"Triforce Piece" => i.hasN(.triforce_piece, n),
            .@"Beat Agahnim 1" => i.has(.defeat_agahnim) or s.reach.ev.aga1,
            .@"Beat Agahnim 2" => i.has(.defeat_agahnim2) or s.reach.ev.aga2,
            .@"Open Floodgate" => s.reach.ev.floodgate,
            .@"Get Frog" => s.reach.ev.frog,
            .@"Return Smith" => s.reach.ev.smith,
            .@"Pick Up Purple Chest" => s.reach.ev.purple,
            else => blk: {
                const name = @tagName(it);
                if (comptime std.mem.startsWith(u8, name, "Small Key") or std.mem.startsWith(u8, name, "Big Key"))
                    break :blk i.count(ourItem(it)) >= n;
                @compileError("no meaning for ER's " ++ name);
            },
        };
    }

    /// state.has_key: under Retro, any key that can be bought.
    pub fn hasKey(s: *const State, comptime it: ErItem, n: u8) bool {
        if (s.r.retro) return s.it.has(.shop_key);
        return s.it.count(ourItem(it)) >= n;
    }

    pub fn itemCount(s: *const State, comptime it: ErItem) u8 {
        return switch (it) {
            .@"Triforce Piece" => s.it.count(.triforce_piece),
            else => @compileError("item_count of " ++ @tagName(it)),
        };
    }

    pub fn hasPearl(s: *const State) bool {
        return s.it.has(.moon_pearl);
    }
    pub fn hasMirror(s: *const State) bool {
        return s.it.has(.magic_mirror);
    }
    pub fn hasBoots(s: *const State) bool {
        return s.it.has(.pegasus_boots);
    }
    pub fn canLiftRocks(s: *const State) bool {
        return s.it.canLiftRocks();
    }
    pub fn canLiftHeavyRocks(s: *const State) bool {
        return s.it.canLiftDarkRocks();
    }
    pub fn hasSword(s: *const State) bool {
        return s.it.hasSword(1);
    }
    pub fn hasBeamSword(s: *const State) bool {
        return s.it.hasSword(2);
    }
    pub fn hasBluntWeapon(s: *const State) bool {
        return s.hasSword() or s.it.has(.hammer);
    }
    pub fn hasFireSource(s: *const State) bool {
        return s.it.has(.fire_rod) or s.it.has(.lamp);
    }
    pub fn canMeltThings(s: *const State) bool {
        return s.it.has(.fire_rod) or (s.it.has(.bombos) and s.hasSword());
    }
    pub fn canAvoidLasers(s: *const State) bool {
        return s.has(.@"Mirror Shield", 1) or s.it.has(.cane_of_byrna) or s.it.has(.cape);
    }
    /// can_shoot_arrows: a bow, and under Retro arrows bought.
    pub fn canShootArrows(s: *const State) bool {
        return s.it.canShootArrows(1);
    }
    pub fn hasBottle(s: *const State) bool {
        return s.it.hasABottle();
    }
    pub fn hasCrystals(s: *const State, n: u8) bool {
        return s.it.crystalCount() >= n;
    }
    pub fn hasMiseryMireMedallion(s: *const State) bool {
        const m = s.w.itemAt(.misery_mire_medallion) orelse return false;
        return s.it.has(m);
    }
    pub fn hasTurtleRockMedallion(s: *const State) bool {
        const m = s.w.itemAt(.turtle_rock_medallion) orelse return false;
        return s.it.has(m);
    }

    /// heart_count: the boss hearts and pieces up to the pool's limits
    /// (difficulty_requirements, the same as the World's overflow counts),
    /// the Sanctuary's heart, and the three Link starts with.
    pub fn hasHearts(s: *const State, n: u8) bool {
        const o = s.cfg().overflow();
        const bhc = @min(s.it.count(.boss_heart_container), o.boss_heart_container);
        const poh = @min(s.it.count(.piece_of_heart), o.piece_of_heart);
        // The three Link starts with are boss heart containers the World
        // collects before the rest (fill.zig's pre_collected).
        const start: u16 = 3;
        const total = @as(u16, bhc -| @min(bhc, 3)) + s.it.count(.heart_container) + poh / 4 + start;
        return total >= n;
    }

    /// can_extend_magic: Link's whole bar (8, 16 or 32 to the 1/2 and 1/4
    /// upgrades) plus a refill a bottle, once a shop that always sells green
    /// or blue potions can be reached (the Potion Shop), counting less of
    /// each under the hard and expert functionalities unless a full refill
    /// is asked for.
    pub fn canExtendMagic(s: *const State, small: u16, full: bool) bool {
        var base: u16 = 8;
        if (s.it.has(.quarter_magic)) {
            base = 32;
        } else if (s.it.has(.half_magic)) {
            base = 16;
        }
        if (s.reachRegion(.@"Potion Shop")) {
            const bottles = s.it.bottleCount();
            base += switch (s.cfg().item_functionality) {
                .hard => if (full) base * bottles else (base * bottles) / 2,
                .expert => if (full) base * bottles else (base * bottles) / 4,
                .normal => base * bottles,
            };
        }
        return base >= small;
    }

    pub fn canKillMostThings(s: *const State, enemies: u8) bool {
        return s.hasBluntWeapon() or s.it.has(.cane_of_somaria) or
            (s.it.has(.cane_of_byrna) and (enemies < 6 or s.canExtendMagic(16, false))) or
            s.canShootArrows() or s.it.has(.fire_rod) or (s.it.has(.ten_bombs) and enemies < 6);
    }

    pub fn canGetGoodBee(s: *const State) bool {
        return s.hasBottle() and s.it.has(.bug_catching_net) and
            (s.hasBoots() or (s.hasSword() and s.it.has(.quake))) and
            s.reachRegion(.@"Good Bee Cave") and s.isNotBunny(.@"Good Bee Cave");
    }

    /// can_flute: the flute, played where Link isn't a bunny in the Light
    /// World.
    pub fn canFlute(s: *const State) bool {
        return s.has(.@"Ocarina", 1) and s.reachRegion(.@"Light World") and s.isNotBunny(.@"Light World");
    }

    pub fn isNotBunny(s: *const State, comptime reg: Region) bool {
        if (s.hasPearl()) return true;
        const i = @intFromEnum(reg);
        return if (s.plan.inverted) s.plan.dw.isSet(i) else s.plan.lw.isSet(i);
    }

    pub fn canReachLightWorld(s: *const State) bool {
        return s.reach.lw_any;
    }
    pub fn canReachDarkWorld(s: *const State) bool {
        return s.reach.dw_any;
    }

    // --------------------------------------------------------- reachability

    pub fn reachRegion(s: *const State, reg: Region) bool {
        return s.reach.region.isSet(@intFromEnum(reg));
    }

    pub fn reachLoc(s: *const State, l: ErLoc) bool {
        const reg = s.plan.loc_region[@intFromEnum(l)];
        if (reg == logic.none) return false;
        if (!s.reach.region.isSet(reg)) return false;
        return s.r.loc[@intFromEnum(l)].eval(s);
    }

    pub fn reachEnt(s: *const State, e: Ent) bool {
        const p = s.plan.parent[@intFromEnum(e)];
        if (p == logic.none) return false;
        if (!s.reach.region.isSet(p)) return false;
        return s.r.ent[@intFromEnum(e)].eval(s);
    }

    /// get_rule_to_add's rule: the Moon Pearl, or a way from the home world.
    pub fn bunnyOk(s: *const State, i: u16) bool {
        if (s.hasPearl()) return true;
        const b = s.r.bunny[i];
        for (s.r.ways[b.ways_at..][0..b.ways_len]) |way| {
            if (!s.reachEnt(way.reach)) continue;
            var ok = true;
            for (s.r.path[way.path_at..][0..way.path_len]) |e| {
                if (!s.r.ent[@intFromEnum(e)].base(s)) {
                    ok = false;
                    break;
                }
            }
            if (ok) return true;
        }
        return false;
    }

    // ------------------------------------------------------------ placement

    /// item_name(state, loc) == (item, player).
    pub fn itemIs(s: *const State, comptime l: ErLoc, comptime it: ErItem) bool {
        const ours = comptime (data.kOurLoc[@intFromEnum(l)] orelse @compileError("no location for " ++ @tagName(l)));
        return s.w.itemAt(ours) == ourItem(it);
    }

    pub fn itemInAny(s: *const State, comptime it: ErItem, comptime where: []const ErLoc) bool {
        inline for (where) |l| if (s.itemIs(l, it)) return true;
        return false;
    }

    // --------------------------------------------------------------- bosses

    /// location.parent_region.dungeon.boss.can_defeat(state): the boss the
    /// World put in the arena of the dungeon `l` is in.
    pub fn canDefeatBossAt(s: *const State, comptime l: ErLoc) bool {
        const d = comptime dungeonOfLoc(l);
        return s.canDefeatDungeonBoss(d);
    }

    pub fn canDefeatGtBoss(s: *const State, comptime which: enum { bottom, middle, top }) bool {
        return canDefeat(s, s.w.boss(switch (which) {
            .bottom => .gt_bottom,
            .middle => .gt_middle,
            .top => .gt_top,
        }));
    }

    fn canDefeatDungeonBoss(s: *const State, comptime d: data.Dungeon) bool {
        const slot: world_mod.BossSlot = switch (d) {
            .@"Eastern Palace" => .eastern_palace,
            .@"Desert Palace" => .desert_palace,
            .@"Tower of Hera" => .tower_of_hera,
            .@"Palace of Darkness" => .palace_of_darkness,
            .@"Swamp Palace" => .swamp_palace,
            .@"Skull Woods" => .skull_woods,
            .@"Thieves Town" => .thieves_town,
            .@"Ice Palace" => .ice_palace,
            .@"Misery Mire" => .misery_mire,
            .@"Turtle Rock" => .turtle_rock,
            .@"Agahnims Tower" => return gen.AgahnimDefeatRule(s),
            .@"Ganons Tower" => return gen.AgahnimDefeatRule(s),
            .@"Hyrule Castle" => return true,
        };
        return canDefeat(s, s.w.boss(slot));
    }

    /// tr_big_key_chest_keys_needed (set_trock_key_rules).
    pub fn trBigKeyChestKeysNeeded(s: *const State) u8 {
        const at = s.w.itemAt(.turtle_rock_big_key_chest);
        if (at == .key_d7) return 0;
        if (at == .big_key_d7) return 2;
        return 4;
    }
};

/// Bosses.py's defeat rule for `b`.
pub fn canDefeat(s: *const State, b: world_mod.Boss) bool {
    return switch (b) {
        .armos_knights => gen.ArmosKnightsDefeatRule(s),
        .lanmolas => gen.LanmolasDefeatRule(s),
        .moldorm => gen.MoldormDefeatRule(s),
        .helmasaur_king => gen.HelmasaurKingDefeatRule(s),
        .arrghus => gen.ArrghusDefeatRule(s),
        .mothula => gen.MothulaDefeatRule(s),
        .blind => gen.BlindDefeatRule(s),
        .kholdstare => gen.KholdstareDefeatRule(s),
        .vitreous => gen.VitreousDefeatRule(s),
        .trinexx => gen.TrinexxDefeatRule(s),
        .agahnim, .agahnim2 => gen.AgahnimDefeatRule(s),
    };
}

fn dungeonOfLoc(comptime l: ErLoc) data.Dungeon {
    @setEvalBranchQuota(100000);
    for (data.kOpenRegions) |maybe| {
        const d = maybe orelse continue;
        for (d.locs) |x| if (x == l) return d.dungeon orelse @compileError("not in a dungeon: " ++ @tagName(l));
    }
    @compileError("no region for " ++ @tagName(l));
}

/// set_defeat_dungeon_boss_rule's rule for location `l`.
pub fn bossRule(comptime l: ErLoc) ReqFn {
    return &struct {
        fn f(s: *const State) bool {
            return s.canDefeatBossAt(l);
        }
    }.f;
}

/// add_lamp_requirement.
pub fn lamp(s: *const State) bool {
    return s.has(.@"Lamp", s.r.lamps_needed_for_dark_rooms);
}

/// The randomizer's item for one of ER's that a rule names as itself (a
/// dungeon's key, the Triforce).
pub fn ourItem(comptime it: ErItem) Item {
    return switch (it) {
        .@"Triforce" => .triforce,
        .@"Small Key (Escape)" => .key_h2,
        .@"Small Key (Agahnims Tower)" => .key_a1,
        .@"Small Key (Desert Palace)" => .key_p2,
        .@"Small Key (Tower of Hera)" => .key_p3,
        .@"Small Key (Palace of Darkness)" => .key_d1,
        .@"Small Key (Swamp Palace)" => .key_d2,
        .@"Small Key (Skull Woods)" => .key_d3,
        .@"Small Key (Thieves Town)" => .key_d4,
        .@"Small Key (Ice Palace)" => .key_d5,
        .@"Small Key (Misery Mire)" => .key_d6,
        .@"Small Key (Turtle Rock)" => .key_d7,
        .@"Small Key (Ganons Tower)" => .key_a2,
        .@"Big Key (Eastern Palace)" => .big_key_p1,
        .@"Big Key (Desert Palace)" => .big_key_p2,
        .@"Big Key (Tower of Hera)" => .big_key_p3,
        .@"Big Key (Palace of Darkness)" => .big_key_d1,
        .@"Big Key (Swamp Palace)" => .big_key_d2,
        .@"Big Key (Skull Woods)" => .big_key_d3,
        .@"Big Key (Thieves Town)" => .big_key_d4,
        .@"Big Key (Ice Palace)" => .big_key_d5,
        .@"Big Key (Misery Mire)" => .big_key_d6,
        .@"Big Key (Turtle Rock)" => .big_key_d7,
        .@"Big Key (Ganons Tower)" => .big_key_a2,
        else => @compileError("no item for ER's " ++ @tagName(it)),
    };
}

// ---------------------------------------------------------------- set_rules

/// Rules.py's set_rules for the plan's world.
pub fn build(r: *Rules, plan: *const logic.Plan, cfg: Config) void {
    r.* = .{};
    r.plan = plan;
    r.mode = if (cfg.inverted()) .inverted else if (cfg.mode == .standard) .standard else .open;
    r.goal = switch (cfg.goal) {
        .ganon => .ganon,
        .fast_ganon => .crystals,
        .dungeons => .dungeons,
        .pedestal => .pedestal,
        .triforce_hunt => .triforcehunt,
        .ganonhunt => .ganonhunt,
        .completionist => .completionist,
    };
    r.swords = switch (cfg.weapons) {
        .randomized => .random,
        .assured => .assured,
        .vanilla => .vanilla,
        .swordless => .swordless,
    };
    r.accessibility = switch (cfg.accessibility) {
        .items => .items,
        .locations => .locations,
        .none => .none,
    };
    r.shuffle = switch (cfg.entrance_shuffle) {
        .none => .vanilla,
        .simple => .simple,
        .restricted => .restricted,
        .full => .full,
        .crossed => .crossed,
        .insanity => .insanity,
    };
    r.keysanity = cfg.dungeon_items == .full;
    r.retro = cfg.retro();
    r.sewer_light_cone = cfg.mode == .standard;
    r.crystals_needed_for_ganon = cfg.crystals_ganon;
    r.crystals_needed_for_gt = cfg.crystals_tower;
    r.treasure_hunt_count = cfg.triforcePieces().required;
    r.lamps_needed_for_dark_rooms = cfg.lamp_required;

    // VT hands ER no logic but "nologic" and "noglitches" (every glitched
    // logic is no glitches there), and under No Logic nothing has a rule:
    // the World doesn't ask (canAccess answers true first).
    if (r.mode != .inverted) {
        gen.global_rules(r);
        roots(r);
    }
    switch (r.mode) {
        .open => gen.open_rules(r),
        .standard => gen.standard_rules(r),
        .inverted => {
            gen.open_rules(r);
            gen.inverted_rules(r);
            invertedRoots(r);
        },
    }
    gen.no_glitches_rules(r);

    switch (r.goal) {
        .dungeons => r.addLoc(.@"Ganon", ganonDungeons, .and_),
        .ganon => r.addLoc(.@"Ganon", ganonAga2, .and_),
        else => {},
    }

    if (r.mode != .inverted) bigBombRules(r) else invertedBigBombRules(r);

    // If the swamp and dam haven't moved, the swamp wants the Mirror.
    if (!plan.links.swamp_patch) r.addEnt(.@"Swamp Palace Moat", hasMirror, .and_);

    bunnyRules(r, r.mode == .inverted);
}

fn ganonDungeons(s: *const State) bool {
    return s.reachLoc(.@"Master Sword Pedestal") and s.has(.@"Beat Agahnim 1", 1) and s.has(.@"Beat Agahnim 2", 1) and s.hasCrystals(7);
}
fn ganonAga2(s: *const State) bool {
    return s.has(.@"Beat Agahnim 2", 1);
}
fn hasMirror(s: *const State) bool {
    return s.hasMirror();
}
fn always(s: *const State) bool {
    _ = s;
    return true;
}
fn never(s: *const State) bool {
    _ = s;
    return false;
}

/// global_rules' save and quit points: Link's House and the Sanctuary (in
/// Standard, Link's House once the Sanctuary's reached, and the uncle's
/// passage from the start), and the old man's house once he's found.
fn roots(r: *Rules) void {
    if (r.mode == .standard) {
        r.alwaysReach(.@"Hyrule Castle Secret Entrance");
        r.setRoot(.@"Links House", struct {
            fn f(s: *const State) bool {
                return s.reachRegion(.@"Sanctuary");
            }
        }.f);
    } else {
        r.alwaysReach(.@"Links House");
        r.alwaysReach(.@"Sanctuary");
    }
    r.setRoot(.@"Old Man House", oldManFound);
}

fn oldManFound(s: *const State) bool {
    return s.reachLoc(.@"Old Man");
}

/// inverted_rules' save and quit points: Link's House, the door the Dark
/// Sanctuary is behind (always reachable, wherever it is), the old man's
/// house, and the castle's ledge from the Light World with the Mirror once
/// Agahnim's beaten.
fn invertedRoots(r: *Rules) void {
    r.alwaysReach(.@"Inverted Links House");
    if (r.plan.entranceInto(.@"Inverted Dark Sanctuary")) |e| {
        const p = r.plan.parent[@intFromEnum(e)];
        if (p != logic.none) r.always_root.set(p);
    }
    r.setRoot(.@"Old Man House", oldManFound);
    r.setRoot(.@"Hyrule Castle Ledge", struct {
        fn f(s: *const State) bool {
            return s.hasMirror() and s.has(.@"Beat Agahnim 1", 1) and s.canReachLightWorld();
        }
    }.f);
}

// ------------------------------------------------------ set_trock_key_rules

/// set_trock_key_rules: Turtle Rock's key doors, by which of its four parts
/// can be got into from outside (worked out with every item had and the TR
/// doors shut, as get_all_state(keys=True) does).
pub fn set_trock_key_rules(r: *Rules) void {
    if (r.accessibility == .locations) r.forbid(.@"Turtle Rock - Big Key Chest", .key_d7);

    inline for (.{ "Turtle Rock Dark Room Staircase", "Turtle Rock (Chain Chomp Room) (North)", "Turtle Rock (Chain Chomp Room) (South)", "Turtle Rock Pokey Room" }) |e| {
        r.setEnt(@field(Ent, e), never);
    }

    const all = logic.allStateReach(r);
    const back = all.region.isSet(@intFromEnum(Region.@"Turtle Rock (Eye Bridge)"));
    const front = all.region.isSet(@intFromEnum(Region.@"Turtle Rock (Entrance)"));
    const big_chest = all.region.isSet(@intFromEnum(Region.@"Turtle Rock (Big Chest)"));
    const middle = all.region.isSet(@intFromEnum(Region.@"Turtle Rock (Second Section)"));

    r.setEnt(.@"Turtle Rock Dark Room Staircase", keysTr3);
    r.setEnt(.@"Turtle Rock (Chain Chomp Room) (South)", keysTr4);
    r.setEnt(.@"Turtle Rock (Chain Chomp Room) (North)", keysTr4);
    r.setEnt(.@"Turtle Rock Pokey Room", keysTr4);

    var non_bk: LocList = .{};
    non_bk.add(.@"Turtle Rock - Big Chest");
    non_bk.add(.@"Turtle Rock - Boss");
    const back_part = [_]ErLoc{ .@"Turtle Rock - Crystaroller Room", .@"Turtle Rock - Eye Bridge - Bottom Left", .@"Turtle Rock - Eye Bridge - Bottom Right", .@"Turtle Rock - Eye Bridge - Top Left", .@"Turtle Rock - Eye Bridge - Top Right" };
    const not_loc = r.accessibility != .locations;

    if (back) {
        r.setLoc(.@"Turtle Rock - Big Key Chest", trBkChest4OrKey);
        r.setEnt(.@"Turtle Rock Dark Room Staircase", keysTr4);
        if (not_loc) r.alwaysAllow(.@"Turtle Rock - Big Key Chest", trKeyHere) else r.forbid(.@"Turtle Rock - Big Key Chest", .key_d7);
    } else if (front and middle) {
        r.setLoc(.@"Turtle Rock - Big Key Chest", trBkChestNeeded);
        if (not_loc) r.alwaysAllow(.@"Turtle Rock - Big Key Chest", trKeyHere) else r.forbid(.@"Turtle Rock - Big Key Chest", .key_d7);
        non_bk.addAll(&back_part);
    } else if (front) {
        r.setEnt(.@"Turtle Rock (Chain Chomp Room) (North)", keysTr2);
        r.setEnt(.@"Turtle Rock Pokey Room", keysTr1);
        r.setLoc(.@"Turtle Rock - Big Key Chest", trBkChestNeeded);
        if (not_loc) r.alwaysAllow(.@"Turtle Rock - Big Key Chest", trKeyHere2) else r.forbid(.@"Turtle Rock - Big Key Chest", .key_d7);
        non_bk.addAll(&back_part);
    } else if (big_chest) {
        r.setEnt(.@"Turtle Rock (Chain Chomp Room) (South)", trChompSouth);
        r.setLoc(.@"Turtle Rock - Big Key Chest", trBkChest4OrKey);
        if (not_loc) r.alwaysAllow(.@"Turtle Rock - Big Key Chest", trKeyHere) else r.forbid(.@"Turtle Rock - Big Key Chest", .key_d7);
        non_bk.addAll(&back_part);
        if (!r.keysanity) non_bk.add(.@"Turtle Rock - Big Key Chest");
    } else {
        r.setEnt(.@"Turtle Rock (Chain Chomp Room) (South)", trChompSouth);
        r.setLoc(.@"Turtle Rock - Big Key Chest", trBkChest4OrKey);
        if (not_loc) r.alwaysAllow(.@"Turtle Rock - Big Key Chest", trKeyHere);
        non_bk.addAll(&back_part);
        if (!r.keysanity) {
            non_bk.add(.@"Turtle Rock - Big Key Chest");
            non_bk.add(.@"Turtle Rock - Chain Chomps");
        }
    }
    for (non_bk.items()) |l| r.forbid(l, .big_key_d7);
    r.forbid(.@"Turtle Rock - Boss", .key_d7);
}

const LocList = struct {
    buf: [12]ErLoc = undefined,
    n: usize = 0,
    fn add(l: *LocList, x: ErLoc) void {
        l.buf[l.n] = x;
        l.n += 1;
    }
    fn addAll(l: *LocList, xs: []const ErLoc) void {
        for (xs) |x| l.add(x);
    }
    fn items(l: *const LocList) []const ErLoc {
        return l.buf[0..l.n];
    }
};

fn keysTr1(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", 1);
}
fn keysTr2(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", 2);
}
fn keysTr3(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", 3);
}
fn keysTr4(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", 4);
}
fn trBkChest4OrKey(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", 4) or s.w.itemAt(.turtle_rock_big_key_chest) == .key_d7;
}
fn trBkChestNeeded(s: *const State) bool {
    return s.hasKey(.@"Small Key (Turtle Rock)", s.trBigKeyChestKeysNeeded());
}
fn trKeyHere(s: *const State, item: Item) bool {
    _ = s;
    return item == .key_d7;
}
fn trKeyHere2(s: *const State, item: Item) bool {
    return item == .key_d7 and s.hasKey(.@"Small Key (Turtle Rock)", 2);
}
fn trChompSouth(s: *const State) bool {
    if (s.itemInAny(.@"Big Key (Turtle Rock)", &.{ .@"Turtle Rock - Compass Chest", .@"Turtle Rock - Roller Room - Left", .@"Turtle Rock - Roller Room - Right" }))
        return s.hasKey(.@"Small Key (Turtle Rock)", 2);
    return s.hasKey(.@"Small Key (Turtle Rock)", 4);
}

/// The locations set_trock_key_rules' rules ask after, besides kWatched.
pub const kTrWatched = [_]ErLoc{ .@"Turtle Rock - Big Key Chest", .@"Turtle Rock - Compass Chest", .@"Turtle Rock - Roller Room - Left", .@"Turtle Rock - Roller Room - Right" };

// ------------------------------------------------------- the big bomb rules

/// set_big_bomb_rules: getting the big bomb from wherever the bomb shop is
/// to the pyramid's crack, by which kind of door the shop's behind.
fn bigBombRules(r: *Rules) void {
    const bomb = r.plan.entranceInto(.@"Big Bomb Shop") orelse return;
    r.setEnt(.@"Pyramid Fairy", struct {
        fn f(s: *const State) bool {
            return s.reachRegion(.@"East Dark World") and s.reachRegion(.@"Big Bomb Shop") and s.has(.@"Crystal 5", 1) and s.has(.@"Crystal 6", 1);
        }
    }.f);
    const B = struct {
        fn cpb(s: *const State) bool {
            return s.has(.@"Hammer", 1) and s.hasPearl();
        }
        fn south(s: *const State) bool {
            return s.canLiftRocks() and cpb(s);
        }
        fn br(s: *const State) bool {
            return south(s) or s.reachEnt(.@"Top of Pyramid");
        }
        fn flute(s: *const State) bool {
            return s.has(.@"Ocarina", 1);
        }
        fn normalLw(s: *const State) bool {
            return br(s) or s.hasMirror();
        }
        fn lwWalkable(s: *const State) bool {
            return s.hasMirror() and br(s);
        }
        fn northDw(s: *const State) bool {
            return (s.canLiftHeavyRocks() and cpb(s)) or (s.hasMirror() and br(s));
        }
        fn bumperBottom(s: *const State) bool {
            return (s.canLiftHeavyRocks() and cpb(s)) or (((s.canLiftRocks() or flute(s)) and s.hasMirror()) and br(s));
        }
        fn southDw(s: *const State) bool {
            return cpb(s) or (s.hasMirror() and s.reachEnt(.@"Top of Pyramid"));
        }
        fn isolatedDw(s: *const State) bool {
            return s.hasMirror() and flute(s) and br(s);
        }
        fn isolatedLw(s: *const State) bool {
            return flute(s) and br(s);
        }
        fn westDm(s: *const State) bool {
            return flute(s) and (s.hasMirror() or br(s));
        }
        fn eastDm(s: *const State) bool {
            return flute(s) and ((s.hasMirror() and s.has(.@"Hookshot", 1)) or br(s));
        }
        fn fairyAscension(s: *const State) bool {
            return flute(s) and ((s.hasMirror() and s.has(.@"Hookshot", 1) and s.canLiftHeavyRocks()) or br(s));
        }
        fn castleLedge(s: *const State) bool {
            return s.hasMirror() or (flute(s) and br(s));
        }
        fn desertLedge(s: *const State) bool {
            return ((s.reachRegion(.@"Dark Desert") and s.hasMirror()) or flute(s)) and br(s);
        }
        fn oldManWest(s: *const State) bool {
            return (flute(s) or s.canLiftRocks()) and br(s);
        }
        fn graveyard(s: *const State) bool {
            return (flute(s) or (s.reachRegion(.@"West Dark World") and s.hasPearl() and s.hasMirror())) and br(s);
        }
        fn mirrorFromSdw(s: *const State) bool {
            return (flute(s) or (s.reachRegion(.@"South Dark World") and s.hasMirror())) and br(s);
        }
        fn dwPotionShop(s: *const State) bool {
            return (s.hasPearl() and (s.has(.@"Hammer", 1) or s.canLiftRocks())) or (s.hasMirror() and br(s));
        }
        fn kingsGrave(s: *const State) bool {
            return (s.canLiftHeavyRocks() and s.hasMirror()) or
                ((s.canLiftHeavyRocks() or flute(s) or (s.reachRegion(.@"West Dark World") and s.hasPearl() and s.hasMirror())) and br(s));
        }
    };
    const T = struct { names: []const Ent, f: ReqFn };
    const table = [_]T{
        .{ .names = &.{ .@"Blinds Hideout", .@"Bonk Fairy (Light)", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Bush Covered House", .@"Tavern (Front)", .@"Light World Bomb Hut", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Bonk Rock Cave", .@"Library", .@"Potion Shop", .@"Waterfall of Wishing", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Eastern Palace", .@"Kakariko Gamble Game", .@"Kakariko Well Cave", .@"Bat Cave Cave", .@"Elder House (East)", .@"Elder House (West)", .@"North Fairy Cave", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Cave", .@"Two Brothers House (East)", .@"Sanctuary", .@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Secret Entrance Stairs" }, .f = B.normalLw },
        .{ .names = &.{ .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Red Shield Shop", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Fairy", .@"Misery Mire" }, .f = B.lwWalkable },
        .{ .names = &.{ .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Dark Sanctuary Hint", .@"Fortune Teller (Dark)", .@"Dark World Shop", .@"Dark World Lumberjack Shop", .@"Thieves Town", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)" }, .f = B.northDw },
        .{ .names = &.{.@"Bumper Cave (Bottom)"}, .f = B.bumperBottom },
        .{ .names = &.{ .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Archery Game", .@"Big Bomb Shop", .@"Dark Lake Hylia Shop", .@"Swamp Palace" }, .f = B.southDw },
        .{ .names = &.{ .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Fairy", .@"Mimic Cave", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section", .@"Ice Palace", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)", .@"Dark Death Mountain Ledge (East)", .@"Bumper Cave (Top)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave", .@"Ganons Tower", .@"Turtle Rock Isolated Ledge Entrance", .@"Hookshot Cave Back Entrance" }, .f = B.isolatedDw },
        .{ .names = &.{ .@"Capacity Upgrade", .@"Tower of Hera", .@"Death Mountain Return Cave (West)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Desert Palace Entrance (East)" }, .f = B.isolatedLw },
        .{ .names = &.{ .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Spectacle Rock Cave Peak", .@"Spectacle Rock Cave", .@"Spectacle Rock Cave (Bottom)" }, .f = B.westDm },
        .{ .names = &.{ .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Hookshot Fairy", .@"Spiral Cave (Bottom)" }, .f = B.eastDm },
        .{ .names = &.{.@"Fairy Ascension Cave (Bottom)"}, .f = B.fairyAscension },
        .{ .names = &.{ .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Agahnims Tower" }, .f = B.castleLedge },
        .{ .names = &.{ .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)", .@"Desert Palace Entrance (South)", .@"Checkerboard Cave" }, .f = B.desertLedge },
        .{ .names = &.{.@"Old Man Cave (West)"}, .f = B.oldManWest },
        .{ .names = &.{.@"Graveyard Cave"}, .f = B.graveyard },
        .{ .names = &.{ .@"Two Brothers House (West)", .@"Cave 45" }, .f = B.mirrorFromSdw },
        .{ .names = &.{.@"Dark World Potion Shop"}, .f = B.dwPotionShop },
        .{ .names = &.{.@"Kings Grave"}, .f = B.kingsGrave },
    };
    for (table) |t| {
        if (std.mem.indexOfScalar(Ent, t.names, bomb) != null) {
            r.addEnt(.@"Pyramid Fairy", t.f, .and_);
            return;
        }
    }
}

/// set_inverted_big_bomb_rules. Where Rules.py tests `state.can_flute`
/// without calling it (and so takes it as always true), this calls it.
fn invertedBigBombRules(r: *Rules) void {
    const bomb = r.plan.entranceInto(.@"Inverted Big Bomb Shop") orelse return;
    r.setEnt(.@"Pyramid Fairy", struct {
        fn f(s: *const State) bool {
            return s.reachRegion(.@"East Dark World") and s.reachRegion(.@"Inverted Big Bomb Shop") and s.has(.@"Crystal 5", 1) and s.has(.@"Crystal 6", 1);
        }
    }.f);
    const B = struct {
        fn mirror(s: *const State) bool {
            return s.hasMirror();
        }
        fn fluteMirror(s: *const State) bool {
            return s.canFlute() and s.hasMirror();
        }
        fn northDw(s: *const State) bool {
            return s.canFlute() or (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1)) or (s.hasMirror() and s.reachRegion(.@"Light World"));
        }
        fn southDw(s: *const State) bool {
            return s.has(.@"Hammer", 1) or s.canFlute() or (s.hasMirror() and s.reachRegion(.@"Light World"));
        }
        fn flute(s: *const State) bool {
            return s.canFlute();
        }
        fn lwWalkable(s: *const State) bool {
            return s.canFlute() or (s.hasMirror() and s.reachRegion(.@"Light World"));
        }
        fn lwBush(s: *const State) bool {
            return s.hasMirror() and (s.canFlute() or s.hasPearl() or (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1)));
        }
        fn dwShop(s: *const State) bool {
            return s.canFlute() or (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1)) or
                (s.hasMirror() and s.reachRegion(.@"Light World") and (s.hasPearl() or s.has(.@"Hammer", 1)));
        }
        fn bumperBottom(s: *const State) bool {
            return s.canFlute() or (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1)) or (s.hasMirror() and s.canLiftRocks() and s.reachRegion(.@"Light World"));
        }
        fn oldManWest(s: *const State) bool {
            return s.hasMirror() and ((s.canLiftHeavyRocks() and s.has(.@"Hammer", 1)) or (s.canLiftRocks() and s.hasPearl()) or s.canFlute());
        }
        fn dwPotionShop(s: *const State) bool {
            return s.canFlute() or s.has(.@"Hammer", 1) or s.canLiftRocks();
        }
        fn kingsGrave(s: *const State) bool {
            return (s.canFlute() or (s.hasPearl() and s.canLiftHeavyRocks())) and s.hasMirror();
        }
        fn twoBrothersWest(s: *const State) bool {
            return (s.canFlute() or s.has(.@"Hammer", 1) or s.has(.@"Beat Agahnim 1", 1)) and s.hasMirror();
        }
        fn waterfall(s: *const State) bool {
            return s.has(.@"Flippers", 1) and s.hasPearl() and s.hasMirror();
        }
        fn icePalace(s: *const State) bool {
            return s.has(.@"Flippers", 1) or s.canFlute();
        }
        fn capacity(s: *const State) bool {
            return (s.has(.@"Flippers", 1) or s.canFlute()) and s.hasMirror();
        }
    };
    const T = struct { names: []const Ent, f: ?ReqFn };
    const table = [_]T{
        .{ .names = &.{ .@"Palace of Darkness", .@"Palace of Darkness Hint", .@"Dark Lake Hylia Fairy", .@"East Dark World Hint" }, .f = null },
        .{ .names = &.{ .@"Blinds Hideout", .@"Bonk Fairy (Light)", .@"Lake Hylia Fairy", .@"Light Hype Fairy", .@"Desert Fairy", .@"Chicken House", .@"Aginahs Cave", .@"Sahasrahlas Hut", .@"Cave Shop (Lake Hylia)", .@"Blacksmiths Hut", .@"Sick Kids House", .@"Lost Woods Gamble", .@"Fortune Teller (Light)", .@"Snitch Lady (East)", .@"Snitch Lady (West)", .@"Tavern (Front)", .@"Kakariko Shop", .@"Mini Moldorm Cave", .@"Long Fairy Cave", .@"Good Bee Cave", .@"20 Rupee Cave", .@"50 Rupee Cave", .@"Ice Rod Cave", .@"Bonk Rock Cave", .@"Library", .@"Potion Shop", .@"Dam", .@"Lumberjack House", .@"Lake Hylia Fortune Teller", .@"Eastern Palace", .@"Kakariko Gamble Game", .@"Kakariko Well Cave", .@"Bat Cave Cave", .@"Elder House (East)", .@"Elder House (West)", .@"North Fairy Cave", .@"Lost Woods Hideout Stump", .@"Lumberjack Tree Cave", .@"Two Brothers House (East)", .@"Sanctuary", .@"Hyrule Castle Entrance (South)", .@"Hyrule Castle Secret Entrance Stairs", .@"Hyrule Castle Entrance (West)", .@"Hyrule Castle Entrance (East)", .@"Inverted Ganons Tower", .@"Cave 45", .@"Checkerboard Cave", .@"Inverted Big Bomb Shop" }, .f = B.mirror },
        .{ .names = &.{ .@"Old Man Cave (East)", .@"Old Man House (Bottom)", .@"Old Man House (Top)", .@"Death Mountain Return Cave (East)", .@"Spectacle Rock Cave Peak", .@"Tower of Hera", .@"Death Mountain Return Cave (West)", .@"Paradox Cave (Top)", .@"Fairy Ascension Cave (Top)", .@"Spiral Cave", .@"Paradox Cave (Bottom)", .@"Paradox Cave (Middle)", .@"Hookshot Fairy", .@"Spiral Cave (Bottom)", .@"Mimic Cave", .@"Fairy Ascension Cave (Bottom)", .@"Desert Palace Entrance (West)", .@"Desert Palace Entrance (North)", .@"Desert Palace Entrance (South)" }, .f = B.fluteMirror },
        .{ .names = &.{ .@"Brewery", .@"C-Shaped House", .@"Chest Game", .@"Dark World Hammer Peg Cave", .@"Inverted Dark Sanctuary", .@"Fortune Teller (Dark)", .@"Dark World Lumberjack Shop", .@"Thieves Town", .@"Skull Woods First Section Door", .@"Skull Woods Second Section Door (East)" }, .f = B.northDw },
        .{ .names = &.{ .@"Hype Cave", .@"Bonk Fairy (Dark)", .@"Archery Game", .@"Inverted Links House", .@"Dark Lake Hylia Shop", .@"Swamp Palace" }, .f = B.southDw },
        .{ .names = &.{ .@"Spike Cave", .@"Cave Shop (Dark Death Mountain)", .@"Dark Death Mountain Fairy", .@"Skull Woods Second Section Door (West)", .@"Skull Woods Final Section", .@"Turtle Rock", .@"Dark Death Mountain Ledge (West)", .@"Dark Death Mountain Ledge (East)", .@"Bumper Cave (Top)", .@"Superbunny Cave (Top)", .@"Superbunny Cave (Bottom)", .@"Hookshot Cave", .@"Turtle Rock Isolated Ledge Entrance", .@"Hookshot Cave Back Entrance", .@"Inverted Agahnims Tower" }, .f = B.flute },
        .{ .names = &.{ .@"Dark Lake Hylia Ledge Fairy", .@"Dark Lake Hylia Ledge Spike Cave", .@"Dark Lake Hylia Ledge Hint", .@"Mire Shed", .@"Dark Desert Hint", .@"Dark Desert Fairy", .@"Misery Mire", .@"Red Shield Shop" }, .f = B.lwWalkable },
        .{ .names = &.{ .@"Bush Covered House", .@"Light World Bomb Hut", .@"Graveyard Cave" }, .f = B.lwBush },
        .{ .names = &.{.@"Dark World Shop"}, .f = B.dwShop },
        .{ .names = &.{.@"Bumper Cave (Bottom)"}, .f = B.bumperBottom },
        .{ .names = &.{.@"Old Man Cave (West)"}, .f = B.oldManWest },
        .{ .names = &.{.@"Dark World Potion Shop"}, .f = B.dwPotionShop },
        .{ .names = &.{.@"Kings Grave"}, .f = B.kingsGrave },
        .{ .names = &.{.@"Two Brothers House (West)"}, .f = B.twoBrothersWest },
        .{ .names = &.{.@"Waterfall of Wishing"}, .f = B.waterfall },
        .{ .names = &.{.@"Ice Palace"}, .f = B.icePalace },
        .{ .names = &.{.@"Capacity Upgrade"}, .f = B.capacity },
        // Self locking: the shuffles never put the bomb shop here.
        .{ .names = &.{.@"Pyramid Fairy"}, .f = never },
    };
    for (table) |t| {
        if (std.mem.indexOfScalar(Ent, t.names, bomb) != null) {
            if (t.f) |f| {
                if (bomb == .@"Pyramid Fairy") r.setEnt(.@"Pyramid Fairy", f) else r.addEnt(.@"Pyramid Fairy", f, .and_);
            }
            return;
        }
    }
    // Rules.py raises for the rest (Desert Palace Entrance (East), the
    // Spectacle Rock Cave doors): no way to get the bomb out. The crack
    // can't be opened, so nothing behind it can be counted on.
    r.setEnt(.@"Pyramid Fairy", never);
}

// ------------------------------------------------------------- bunny rules

const kBunnyImpassable = [_]Region{ .@"Bumper Cave", .@"Two Brothers House", .@"Hookshot Cave", .@"Skull Woods First Section (Right)", .@"Skull Woods First Section (Left)", .@"Skull Woods First Section (Top)", .@"Turtle Rock (Entrance)", .@"Turtle Rock (Second Section)", .@"Turtle Rock (Big Chest)", .@"Skull Woods Second Section (Drop)", .@"Turtle Rock (Eye Bridge)", .@"Sewers", .@"Pyramid", .@"Spiral Cave (Top)", .@"Desert Palace Main (Inner)", .@"Fairy Ascension Cave (Drop)" };
const kBunnyAccessible = [_]ErLoc{ .@"Link's Uncle", .@"Sahasrahla", .@"Sick Kid", .@"Lost Woods Hideout", .@"Lumberjack Tree", .@"Checkerboard Cave", .@"Potion Shop", .@"Spectacle Rock Cave", .@"Pyramid", .@"Hype Cave - Generous Guy", .@"Peg Cave", .@"Bumper Cave Ledge", .@"Dark Blacksmith Ruins", .@"Bombos Tablet" };
const kBunnyAccessibleInverted = kBunnyAccessible ++ [_]ErLoc{ .@"Ether Tablet", .@"Purple Chest" };

/// set_bunny_rules and set_inverted_bunny_rules: in the world Link's a
/// bunny in, the caves he can't get through as one, and the locations he
/// can't take as one, want the Moon Pearl, or a way in from his own world
/// (a cave that crosses over, followed back to an entrance in his world).
fn bunnyRules(r: *Rules, inverted: bool) void {
    const plan = r.plan;
    // The world Link's a bunny in (`foreign`), and his own.
    const foreign = if (inverted) &plan.lw else &plan.dw;
    const home = if (inverted) &plan.dw else &plan.lw;

    for (kBunnyImpassable) |reg| {
        if (!foreign.isSet(@intFromEnum(reg))) continue;
        const b = bunnyRuleFor(r, reg, foreign, home);
        const def = plan.defs[@intFromEnum(reg)] orelse continue;
        for (def.exits) |e| {
            const spot = &r.ent[@intFromEnum(e)];
            if (spot.n == 0) spot.set(always);
            spot.bunny = b;
        }
    }
    if (inverted) {
        if (foreign.isSet(@intFromEnum(Region.@"The Sky"))) {
            const b = bunnyRuleFor(r, .@"The Sky", foreign, home);
            if (plan.defs[@intFromEnum(Region.@"The Sky")]) |def| for (def.exits) |e| {
                const spot = &r.ent[@intFromEnum(e)];
                if (spot.n == 0) spot.set(always);
                spot.bunny = b;
            };
        }
    }
    const shop = Region.@"Light World Death Mountain Shop";
    if (foreign.isSet(@intFromEnum(shop))) {
        if (plan.entranceInto(shop)) |e| {
            const spot = &r.ent[@intFromEnum(e)];
            if (spot.n == 0) spot.set(always);
            spot.bunny = bunnyRuleFor(r, shop, foreign, home);
        }
    }
    const accessible: []const ErLoc = if (inverted) &kBunnyAccessibleInverted else &kBunnyAccessible;
    for (0..kErLocs) |i| {
        const reg = plan.loc_region[i];
        if (reg == logic.none or !foreign.isSet(reg)) continue;
        const l: ErLoc = @enumFromInt(i);
        if (std.mem.indexOfScalar(ErLoc, accessible, l) != null) continue;
        const spot = &r.loc[i];
        if (spot.n == 0) spot.set(always);
        spot.bunny = bunnyRuleFor(r, @enumFromInt(reg), foreign, home);
    }
}

/// get_rule_to_add: a region only in the bunny's world wants the pearl; one
/// in both worlds also takes any path back through regions in both to an
/// entrance whose region is only in Link's own.
fn bunnyRuleFor(r: *Rules, reg: Region, foreign: *const std.StaticBitSet(kRegions), home: *const std.StaticBitSet(kRegions)) u16 {
    const plan = r.plan;
    if (r.bunny_of[@intFromEnum(reg)] != 0xffff) return r.bunny_of[@intFromEnum(reg)];
    const idx = r.n_bunny;
    r.n_bunny += 1;
    r.bunny_of[@intFromEnum(reg)] = idx;
    r.bunny[idx] = .{ .ways_at = r.n_ways, .ways_len = 0 };
    if (!home.isSet(@intFromEnum(reg))) return idx;

    // A breadth-first search back from the region over the entrances into
    // it, each queued region carrying the entrances crossed to get here.
    const Q = struct { reg: u16, path_at: u16, path_len: u16 };
    var queue: [kRegions]Q = undefined;
    var head: usize = 0;
    var tail: usize = 0;
    var seen = std.StaticBitSet(kRegions).empty;
    seen.set(@intFromEnum(reg));
    // The paths, as runs in a scratch pool.
    var pool: [4096]Ent = undefined;
    var n_pool: usize = 0;
    queue[tail] = .{ .reg = @intFromEnum(reg), .path_at = 0, .path_len = 0 };
    tail += 1;
    while (head < tail) {
        const cur = queue[head];
        head += 1;
        for (plan.incoming(cur.reg)) |e| {
            const p = plan.parent[@intFromEnum(e)];
            if (p == logic.none or seen.isSet(p)) continue;
            // new_path = path + [entrance.access_rule]
            const at = n_pool;
            @memcpy(pool[at..][0..cur.path_len], pool[cur.path_at..][0..cur.path_len]);
            pool[at + cur.path_len] = e;
            n_pool += cur.path_len + 1;
            const len: u16 = cur.path_len + 1;
            seen.set(p);
            if (!home.isSet(p)) continue;
            if (foreign.isSet(p)) {
                queue[tail] = .{ .reg = p, .path_at = @intCast(at), .path_len = len };
                tail += 1;
            } else {
                // A pure home-world region: reach entrance `e` and pass the
                // path's rules (the path's last is `e` itself, which
                // reachEnt already checks).
                const path_at = r.n_path;
                @memcpy(r.path[path_at..][0..len], pool[at..][0..len]);
                r.n_path += len;
                r.ways[r.n_ways] = .{ .reach = e, .path_at = path_at, .path_len = len };
                r.n_ways += 1;
                r.bunny[idx].ways_len += 1;
            }
        }
    }
    return idx;
}

/// standard_rules' uncle_item_rule: what the uncle holds has to get Link to
/// the Sanctuary with nothing else but what he starts with, and the
/// escape's key, which stays in the castle and is placed before the uncle's
/// item (ER's own fill places the uncle's sword before asking this at all).
pub fn uncleItemOk(w: *const World, item: Item) bool {
    var it = w.pre_collected;
    it.add(item);
    it.add(.key_h2);
    return logic.reachWith(w, &it).region.isSet(@intFromEnum(Region.@"Sanctuary"));
}

comptime {
    _ = gen;
}
