//! The randomizer's world: where every item's been placed, and what can be
//! reached with a set of items. A port of the VT randomizer's app/World.php,
//! app/Region.php and app/Location.php (github.com/sporchia/
//! alttp_vt_randomizer, MIT), with the rules themselves in rando/rules/.
const std = @import("std");
const items_mod = @import("items.zig");
const locs = @import("locations.zig");
const rules = @import("rules.zig");
const er = @import("er/er.zig");

pub const Item = items_mod.Item;
pub const Items = items_mod.Items;
pub const Loc = locs.Loc;
pub const Region = locs.Region;
pub const kLocCount = locs.kLocs.len;
pub const kRegionCount = locs.kRegionNames.len;

/// The settings a seed is made with: every option alttpr.com's randomizer
/// page has (config/alttp.php's 'randomizer.item' lists, as VT's
/// RandomizerController turns them into a World's config), apart from
/// entrance and enemy shuffle. The defaults are alttpr.com's default preset.
///
/// The fields up to `boss_shuffle` are the choices, in the order the save
/// block keeps them (rando/save.zig); everything after is worked out from
/// them or fixed.
pub const Config = struct {
    /// VT's mode.state, alttpr.com's World State.
    mode: Mode = .open,
    /// VT's logic, alttpr.com's Glitches Required.
    glitches: Glitches = .none,
    item_placement: ItemPlacement = .advanced,
    /// Which dungeon items may leave their dungeon: none (standard), maps
    /// and compasses (mc), those and small keys (mcs), or everything (full).
    dungeon_items: enum { standard, mc, mcs, full } = .standard,
    accessibility: Accessibility = .items,
    goal: Goal = .ganon,
    /// Crystals it takes to open Ganon's Tower, 0 to 7.
    crystals_tower: u8 = 7,
    /// Crystals it takes for Ganon to be beatable, 0 to 7.
    crystals_ganon: u8 = 7,
    weapons: enum { randomized, assured, vanilla, swordless } = .randomized,
    item_pool: enum { normal, hard, expert } = .normal,
    item_functionality: enum { normal, hard, expert } = .normal,
    /// The telepathic tiles give hints about the seed.
    hints: bool = true,
    boss_shuffle: enum { none, simple, full, random } = .none,
    /// alttpr.com's Entrance Shuffle (VT's entrances).
    entrance_shuffle: enum { none, simple, restricted, full, crossed, insanity } = .none,
    /// alttpr.com's Enemizer settings (VT's enemizer.*): enemies shuffled
    /// among rooms or picked at random, pots' contents shuffled, how much
    /// enemies hurt, and how much they take.
    enemy_shuffle: enum { none, shuffled, random } = .none,
    pot_shuffle: bool = false,
    enemy_damage: enum { default, shuffled, random } = .default,
    enemy_health: enum { default, easy, hard, expert } = .default,

    /// Not a choice: set for files made before the settings above existed
    /// (save format version 1), whose placement kept pendants and crystals
    /// to their own kind and left Misery Mire's and Turtle Rock's
    /// medallions vanilla. Their seeds still make the world they made.
    legacy_v1: bool = false,
    /// How many lamps the logic wants before going through the dark.
    lamp_required: u8 = 1,
    /// A boss may hold its dungeon's map or compass.
    boss_normal_location: bool = true,
    /// Triforce Hunt and Ganonhunt: pieces in the pool, and how many it
    /// takes (VT's item.Goal.Required), to set them apart from the goal's
    /// own; null for those (see triforcePieces).
    triforce_pieces_pool: ?u8 = null,
    triforce_pieces_required: ?u8 = null,

    pub const ItemPlacement = enum { basic, advanced };
    pub const Accessibility = enum { items, locations, none };
    pub const Mode = enum { open, standard, inverted, retro };
    pub const Glitches = enum { none, overworld, hybrid_major, major, no_logic };
    pub const Goal = enum { ganon, fast_ganon, dungeons, pedestal, triforce_hunt, ganonhunt, completionist };

    pub fn swordless(self: Config) bool {
        return self.weapons == .swordless;
    }

    pub fn inverted(self: Config) bool {
        return self.mode == .inverted;
    }

    /// Retro: rupee bow, keys that open any dungeon's doors, take-any caves.
    pub fn retro(self: Config) bool {
        return self.mode == .retro;
    }

    // World's constructor: dungeonItems as region.wild* switches, and
    // Retro's wildKeys.
    pub fn wildMaps(self: Config) bool {
        return self.dungeon_items != .standard;
    }
    pub fn wildCompasses(self: Config) bool {
        return self.dungeon_items != .standard;
    }
    pub fn wildKeys(self: Config) bool {
        return self.dungeon_items == .mcs or self.dungeon_items == .full or self.retro();
    }
    pub fn wildBigKeys(self: Config) bool {
        return self.dungeon_items == .full;
    }

    /// VT's rom.genericKeys: any small key opens any dungeon's doors.
    pub fn genericKeys(self: Config) bool {
        return self.retro();
    }

    /// The glitches the logic may expect, as config/logic.php lists them for
    /// each logic.
    pub fn canSuperBunny(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canFakeFlipper(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canSuperSpeed(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canBootsClip(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canMirrorClip(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canWaterWalk(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canDungeonRevive(self: Config) bool {
        return self.glitches != .none;
    }
    pub fn canOneFrameClipUW(self: Config) bool {
        return self.glitches == .hybrid_major or self.glitches == .major or self.glitches == .no_logic;
    }
    pub fn canMirrorWrap(self: Config) bool {
        return self.glitches == .major or self.glitches == .no_logic;
    }
    pub fn canOWYBA(self: Config) bool {
        return self.glitches == .major or self.glitches == .no_logic;
    }
    pub fn canOneFrameClipOW(self: Config) bool {
        return self.glitches == .major or self.glitches == .no_logic;
    }
    pub fn canTransitionWrapped(self: Config) bool {
        return self.glitches == .major or self.glitches == .no_logic;
    }
    /// No Logic: regions aren't initialized, so nothing has a rule.
    pub fn noLogic(self: Config) bool {
        return self.glitches == .no_logic;
    }

    /// World's $glitched_logic: the logics that clip through the world's
    /// walls, which free the item menu and keep dungeon items vanilla.
    pub fn glitchedLogic(self: Config) bool {
        return self.glitches == .hybrid_major or self.glitches == .major or self.glitches == .no_logic;
    }

    /// rom.vanillaKeys and the rest: under a glitched logic, a dungeon's own
    /// key (big key, map, compass) kept to its dungeon is written as the
    /// plain one, so it works wherever the clipping takes it.
    pub fn vanillaKeys(self: Config) bool {
        return !self.wildKeys() and self.glitchedLogic();
    }
    pub fn vanillaBigKeys(self: Config) bool {
        return !self.wildBigKeys() and self.glitchedLogic();
    }
    pub fn vanillaMaps(self: Config) bool {
        return !self.wildMaps() and self.glitchedLogic();
    }
    pub fn vanillaCompasses(self: Config) bool {
        return !self.wildCompasses() and self.glitchedLogic();
    }

    /// Retro's rom.rupeeBow: the bow shoots rupees.
    pub fn rupeeBow(self: Config) bool {
        return self.retro();
    }

    /// Retro's region.takeAnys: the old man's caves, one with a sword.
    pub fn takeAnys(self: Config) bool {
        return self.retro();
    }

    /// region.requireBetterBow: the silvers for Ganon, under basic placement
    /// and swordless.
    pub fn requireBetterBow(self: Config) bool {
        return self.item_placement == .basic or self.swordless();
    }

    /// region.requireBetterSword: the Tempered Sword for some bosses and
    /// Ganon, under basic placement.
    pub fn requireBetterSword(self: Config) bool {
        return self.item_placement == .basic;
    }

    /// rom.CatchableFairies: the hard and expert functionalities let no
    /// fairy into a bottle, so none starts in one either.
    pub fn catchableFairies(self: Config) bool {
        return self.item_functionality == .normal;
    }

    /// rom.BottleFill.Magic (0x80 a full bar, 0x40 under hard, 0x20 under
    /// expert), over a full bar: what the logic counts a bottle of magic as.
    pub fn bottleMagic(self: Config) f32 {
        return switch (self.item_functionality) {
            .normal => 1,
            .hard => 0.5,
            .expert => 0.25,
        };
    }

    /// The most of each kind of item the game hands over before the rest
    /// turn into twenty rupees (item.overflow.count, which World's
    /// constructor sets for the hard and expert pools, and swordless's two
    /// bows). The pool itself doesn't shrink: the game swaps them as
    /// they're picked up (Rom.setLimitProgressive* and setSubstitutions).
    pub const Overflow = struct {
        sword: u8 = 4,
        shield: u8 = 3,
        armor: u8 = 2,
        bottle: u8 = 4,
        bow: u8 = 2,
        boss_heart_container: u8 = 10,
        piece_of_heart: u8 = 24,
    };

    pub fn overflow(self: Config) Overflow {
        var o: Overflow = switch (self.item_pool) {
            .normal => .{},
            .hard => .{ .sword = 3, .armor = 0, .shield = 2, .bow = 1, .boss_heart_container = 6, .piece_of_heart = 16 },
            .expert => .{ .sword = 2, .armor = 0, .shield = 1, .bow = 1, .boss_heart_container = 2, .piece_of_heart = 8 },
        };
        if (self.swordless()) o.bow = 2;
        return o;
    }

    /// What an item past its overflow count turns into
    /// (item.overflow.replacement's default).
    pub const kOverflowReplacement: Item = .twenty_rupees2;

    /// shops.HardMode: the hard and expert pools sell no capacity upgrades.
    pub fn hardModeShops(self: Config) bool {
        return self.item_pool != .normal;
    }

    /// The Triforce pieces in the pool and the ones it takes to win, for the
    /// goals that have them (none for the others).
    pub fn triforcePieces(self: Config) struct { pool: u8, required: u8 } {
        return switch (self.goal) {
            // config/alttp.php's 'goals': 30 pieces and 20 wanted for the
            // hunt, 50 and 40 for Ganonhunt.
            .triforce_hunt => .{ .pool = self.triforce_pieces_pool orelse 30, .required = self.triforce_pieces_required orelse 20 },
            .ganonhunt => .{ .pool = self.triforce_pieces_pool orelse 50, .required = self.triforce_pieces_required orelse 40 },
            else => .{ .pool = 0, .required = 0 },
        };
    }

    /// World.getGanonsTowerJunkFillRange: how many of Ganon's Tower's
    /// locations may get junk before the good stuff's placed, fewer the
    /// fewer crystals open it. None under the glitched logics, where it
    /// may be got into early (except Inverted's).
    pub fn ganonsTowerJunkRange(self: Config) [2]usize {
        if (self.noLogic() or (!self.inverted() and self.glitches != .none)) return .{ 0, 0 };
        const ct: usize = self.crystals_tower;
        if (self.goal == .triforce_hunt or self.goal == .pedestal) return .{ 15 * ct / 7, 25 * ct / 7 };
        return .{ 0, 15 * ct / 7 };
    }
};

/// Where a boss can be: each dungeon's arena, and Ganon's Tower's three.
/// Agahnim's two fights don't move.
pub const BossSlot = enum {
    eastern_palace,
    desert_palace,
    tower_of_hera,
    palace_of_darkness,
    swamp_palace,
    skull_woods,
    thieves_town,
    ice_palace,
    misery_mire,
    turtle_rock,
    gt_bottom,
    gt_middle,
    gt_top,

    /// Who's there in the original game, and with boss shuffle off.
    pub fn vanilla(slot: BossSlot) Boss {
        return switch (slot) {
            .eastern_palace, .gt_bottom => .armos_knights,
            .desert_palace, .gt_middle => .lanmolas,
            .tower_of_hera, .gt_top => .moldorm,
            .palace_of_darkness => .helmasaur_king,
            .swamp_palace => .arrghus,
            .skull_woods => .mothula,
            .thieves_town => .blind,
            .ice_palace => .kholdstare,
            .misery_mire => .vitreous,
            .turtle_rock => .trinexx,
        };
    }
};

pub const kVanillaBosses: [std.enums.values(BossSlot).len]Boss = blk: {
    var t: [std.enums.values(BossSlot).len]Boss = undefined;
    for (std.enums.values(BossSlot), 0..) |s, i| t[i] = s.vanilla();
    break :blk t;
};

pub const Boss = enum {
    armos_knights,
    lanmolas,
    moldorm,
    agahnim,
    helmasaur_king,
    arrghus,
    mothula,
    blind,
    kholdstare,
    vitreous,
    trinexx,
    agahnim2,
};

/// Whether `it` is enough to beat `boss`: VT's app/Boss.php.
pub fn canBeat(boss: Boss, w: *const World, it: *const Items) bool {
    const basic = w.cfg.item_placement == .basic;
    const swordless = w.cfg.swordless();
    return switch (boss) {
        .armos_knights => it.hasSword(1) or it.has(.hammer) or it.canShootArrows(1) or
            it.has(.boomerang) or it.has(.red_boomerang) or
            (it.canExtendMagic(4) and (it.has(.fire_rod) or it.has(.ice_rod))) or
            (it.canExtendMagic(2) and (it.has(.cane_of_byrna) or it.has(.cane_of_somaria))),
        .lanmolas => it.hasSword(1) or it.has(.hammer) or it.canShootArrows(1) or it.has(.fire_rod) or
            it.has(.ice_rod) or it.has(.cane_of_byrna) or it.has(.cane_of_somaria),
        .moldorm => it.hasSword(1) or it.has(.hammer),
        .agahnim, .agahnim2 => it.hasSword(1) or it.has(.hammer) or it.has(.bug_catching_net),
        .helmasaur_king => (it.canBombThings() or it.has(.hammer)) and
            (it.hasSword(2) or it.canShootArrows(1) or (!basic and it.hasSword(1))),
        .arrghus => (!basic or swordless or it.hasSword(2)) and it.has(.hookshot) and
            (it.has(.hammer) or it.hasSword(1) or
                ((it.canExtendMagic(2) or it.canShootArrows(1)) and (it.has(.fire_rod) or it.has(.ice_rod)))),
        .mothula => (!basic or it.hasSword(2) or (it.canExtendMagic(2) and it.has(.fire_rod))) and
            (it.hasSword(1) or it.has(.hammer) or
                (it.canExtendMagic(2) and (it.has(.fire_rod) or it.has(.cane_of_somaria) or it.has(.cane_of_byrna))) or
                it.canGetGoodBee()),
        .blind => (!basic or swordless or (it.hasSword(1) and (it.has(.cape) or it.has(.cane_of_byrna)))) and
            (it.hasSword(1) or it.has(.hammer) or it.has(.cane_of_somaria) or it.has(.cane_of_byrna)),
        .kholdstare => (!basic or it.hasSword(2) or (it.canExtendMagic(3) and it.has(.fire_rod)) or
            (it.has(.bombos) and (swordless or it.hasSword(1)) and it.canExtendMagic(2) and it.has(.fire_rod))) and
            it.canMeltThings() and
            (it.has(.hammer) or it.hasSword(1) or (it.canExtendMagic(3) and it.has(.fire_rod)) or
                (it.canExtendMagic(2) and it.has(.fire_rod) and it.has(.bombos) and swordless)),
        .vitreous => (!basic or it.hasSword(2) or it.canShootArrows(1)) and
            (it.has(.hammer) or it.hasSword(1) or it.canShootArrows(1)),
        .trinexx => it.has(.fire_rod) and it.has(.ice_rod) and
            (!basic or swordless or it.hasSword(3) or (it.canExtendMagic(2) and it.hasSword(2))) and
            (it.hasSword(3) or it.has(.hammer) or (it.canExtendMagic(2) and it.hasSword(2)) or
                (it.canExtendMagic(4) and it.hasSword(1))),
    };
}

/// The shops that can sell Retro's keys and arrows: those that aren't an
/// old man's take-any cave or the capacity upgrade fairy, from the region
/// files' ShopCollections. Randomizer.setShops picks five of them to sell
/// a key, arrows and bombs (fill.zig, kept in World.retro_shops), and the
/// Dark World Forest Shop sells arrows besides.
pub const Shop = enum {
    light_world_kakariko,
    light_world_lake_hylia,
    light_world_death_mountain,
    dark_world_forest,
    dark_world_lumberjack_hut,
    dark_world_outcasts,
    dark_world_lake_hylia,
    dark_world_potion,
    dark_world_death_mountain,

    pub fn region(s: Shop) Region {
        return switch (s) {
            .light_world_kakariko => .north_west_light_world,
            .light_world_lake_hylia => .south_light_world,
            .light_world_death_mountain => .east_death_mountain,
            .dark_world_forest, .dark_world_lumberjack_hut, .dark_world_outcasts => .north_west_dark_world,
            .dark_world_lake_hylia => .south_dark_world,
            .dark_world_potion => .north_east_dark_world,
            .dark_world_death_mountain => .east_dark_world_death_mountain,
        };
    }

    /// Whether Link can shop there with `it`: its region, and the shop's
    /// own requirements as the Open world's region files set them, without
    /// their glitches. Inverted's shops with requirements of their own are
    /// taken as out of reach, which only ever asks more of the fill.
    pub fn canShop(s: Shop, w: *const World, it: *const Items) bool {
        if (w.cfg.noLogic()) return true;
        // Entrance shuffle: wherever the shop's door is now (rando/er).
        if (er.on(w.cfg)) return er.canShop(w, s, it);
        if (!w.canEnter(s.region(), it)) return false;
        return switch (s) {
            .dark_world_outcasts => !w.cfg.inverted() and it.has(.hammer) and it.has(.moon_pearl),
            .dark_world_potion => !w.cfg.inverted() and it.has(.moon_pearl) and
                (it.has(.hammer) or it.has(.flippers) or it.canLiftRocks()),
            .light_world_death_mountain => !w.cfg.inverted() and it.canBombThings(),
            else => true,
        };
    }
};

pub const World = struct {
    cfg: Config = .{},
    /// What's in each location, once placed.
    placed: [kLocCount]?Item = @splat(null),
    /// Locations already searched by the current sweep (VT's
    /// collected_locations).
    collected: [kLocCount]bool = @splat(false),
    /// Items Link starts with: in Open mode, Zelda's already rescued.
    pre_collected: Items = .{},
    /// Which boss is in each arena (Randomizer.placeBosses).
    bosses: [kVanillaBosses.len]Boss = kVanillaBosses,
    /// Retro: the shops that sell a key, arrows and bombs
    /// (Randomizer.setShops). Empty otherwise.
    retro_shops: std.EnumSet(Shop) = .empty,
    /// Entrance shuffle: where every entrance leads (rando/er). Unused
    /// otherwise.
    er: er.Links = .{},
    /// Entrance shuffle with Retro: the Entrance Randomizer's take-any
    /// caves (shops.zig's Plan.er_regions), whose doors its hints name
    /// as "the sword cave" and "a cave of choice"; and whether the old man's
    /// holds a sword, which ER's logic counts once his cave's reached
    /// (ItemList.py's set_up_take_anys takes it out of the pool, twenty
    /// rupees in its place, and create_dynamic_shop_locations makes it a
    /// location of his cave). All null otherwise.
    er_take_anys: [5]?er.data.Region = @splat(null),
    er_sword_cave: bool = false,
    /// Whether the current sweep has the old man's sword.
    er_sword_collected: bool = false,

    /// The boss in `slot`'s arena.
    pub fn boss(w: *const World, slot: BossSlot) Boss {
        return w.bosses[@backingInt(slot)];
    }

    pub fn init(cfg: Config) World {
        var w = World{ .cfg = cfg };
        for (rules.kPreplaced) |pp| w.placed[@backingInt(pp.loc)] = pp.item;
        return w;
    }

    pub fn info(loc: Loc) locs.LocInfo {
        return locs.kLocs[@backingInt(loc)];
    }

    /// Points items.zig's helpers at this world's settings, before any rule
    /// is asked (items.Logic).
    fn useLogic(w: *const World) void {
        items_mod.logic = .{
            .swordless = w.cfg.swordless(),
            .rupee_bow = w.cfg.rupeeBow(),
            .inverted = w.cfg.inverted(),
            .bottle_magic = w.cfg.bottleMagic(),
            .enemy_health_default = w.cfg.enemy_health == .default,
        };
    }

    /// Region.canEnter. Under No Logic VT never initializes the regions, so
    /// nothing has a rule: every region opens, every location's in reach.
    pub fn canEnter(w: *const World, reg: Region, it: *const Items) bool {
        if (w.cfg.noLogic()) return true;
        // Entrance shuffle asks the Entrance Randomizer's logic (rando/er).
        if (er.on(w.cfg)) return er.canEnterVt(w, reg, it);
        const f = rules.kEnter[@backingInt(reg)] orelse return true;
        w.useLogic();
        return f(w, it);
    }

    pub fn canComplete(w: *const World, reg: Region, it: *const Items) bool {
        if (w.cfg.noLogic()) return true;
        const f = rules.kComplete[@backingInt(reg)] orelse return true;
        w.useLogic();
        return f(w, it);
    }

    /// Location.canAccess: its region can be entered, and its own rule's
    /// met. Its region is the mode's: Inverted moves a few
    /// (locations.regionIn).
    pub fn canAccess(w: *const World, loc: Loc, it: *const Items) bool {
        if (w.cfg.noLogic()) return true;
        if (er.on(w.cfg)) return er.canAccess(w, loc, it);
        if (!w.canEnter(locs.regionIn(loc, w.cfg.inverted()), it)) return false;
        const f = rules.kReq[@backingInt(loc)] orelse return true;
        w.useLogic();
        return f(w, it);
    }

    pub fn hasItemAt(w: *const World, loc: Loc, item: Item) bool {
        return w.placed[@backingInt(loc)] == item;
    }

    pub fn itemAt(w: *const World, loc: Loc) ?Item {
        return w.placed[@backingInt(loc)];
    }

    /// The lamp, as many as the logic wants.
    pub fn lamp(w: *const World, it: *const Items) bool {
        return it.hasN(.lamp, w.cfg.lamp_required);
    }

    /// Region.canFill: a dungeon's own items only go in that dungeon,
    /// unless they're let loose.
    /// Standard's escape keeps its key, wild keys or not, unless there's no
    /// logic to keep it there for.
    pub fn regionCanFill(w: *const World, reg: Region, item: Item) bool {
        if (item == .key_h2 and w.cfg.mode == .standard and !w.cfg.noLogic()) {
            for (rules.kRegionItems[@backingInt(reg)]) |ri| {
                if (ri == item) return true;
            }
            return false;
        }
        const loose = switch (items_mod.kind(item)) {
            .key => w.cfg.wildKeys(),
            .big_key => w.cfg.wildBigKeys(),
            .map => w.cfg.wildMaps(),
            .compass => w.cfg.wildCompasses(),
            else => return true,
        };
        if (loose) return true;
        for (rules.kRegionItems[@backingInt(reg)]) |ri| {
            if (ri == item) return true;
        }
        return false;
    }

    /// Location.canFill: whether `item` may go in `loc`, with `it` assumed
    /// collected. The rules see the item in place while they're asked, as
    /// VT's do, which is how a key behind its own door is worked out.
    pub fn canFill(w: *World, loc: Loc, item: Item, it: *const Items, check_access: bool) bool {
        const i = @backingInt(loc);
        const old = w.placed[i];
        w.placed[i] = item;
        defer w.placed[i] = old;
        // No Logic: no region's initialized, so only its items' homes hold.
        if (w.cfg.noLogic()) return w.regionCanFill(info(loc).region, item);
        if (er.on(w.cfg)) return er.canFill(w, loc, item, it, check_access);
        w.useLogic();
        if (rules.kAlways[i]) |a| {
            if (a(w, item, it)) return true;
        }
        if (!w.regionCanFill(info(loc).region, item)) return false;
        if (rules.kFill[i]) |f| {
            if (!f(w, item, it)) return false;
        }
        return !check_access or w.canAccess(loc, it);
    }

    /// Medallions and fountains say how things open, not what's found.
    fn collectable(loc: Loc) bool {
        return switch (info(loc).kind) {
            .medallion, .fountain => false,
            else => true,
        };
    }

    pub fn resetCollected(w: *World) void {
        w.collected = @splat(false);
        w.er_sword_collected = false;
    }

    /// World.collectItems: `start`, what Link starts with, and everything
    /// more that turns up, sweeping until nothing new does. Locations an
    /// earlier sweep already collected are passed over, items and all, as in
    /// VT; reset first for a fresh look.
    pub fn collectItems(w: *World, start: Items) Items {
        var mine = start;
        mine.merge(&w.pre_collected);
        const more = w.collectOtherItems(&mine);
        mine.merge(&more);
        return mine;
    }

    /// World.collectOtherItems: what more turns up from `have`, not counting
    /// what's already been collected this sweep.
    pub fn collectOtherItems(w: *World, have: *const Items) Items {
        var mine = have.*;
        var found_items = Items{};
        while (true) {
            var batch = Items{};
            var any = false;
            for (0..kLocCount) |i| {
                const loc: Loc = @fromBackingInt(@intCast(i));
                if (w.collected[i] or !collectable(loc)) continue;
                const item = w.placed[i] orelse continue;
                if (!w.canAccess(loc, &mine)) continue;
                w.collected[i] = true;
                batch.add(item);
                any = true;
            }
            // Retro's shops, which VT collects as locations: a key and
            // arrows from any of the five that sell them, arrows from the
            // Dark World Forest Shop too.
            if (w.cfg.retro()) {
                if (!mine.has(.shop_key) and w.canShopAny(w.retro_shops, &mine)) {
                    batch.add(.shop_key);
                    any = true;
                }
                var arrow_shops = w.retro_shops;
                arrow_shops.insert(.dark_world_forest);
                if (!mine.has(.shop_arrow) and w.canShopAny(arrow_shops, &mine)) {
                    batch.add(.shop_arrow);
                    any = true;
                }
            }
            // Entrance shuffle: the old man's sword, once his cave's in
            // reach (an event location of ER's, as its sweep collects it).
            if (w.er_sword_cave and !w.er_sword_collected) {
                if (w.cfg.noLogic() or er.logic.canReachRegion(w, w.er_take_anys[4].?, &mine)) {
                    w.er_sword_collected = true;
                    batch.add(.progressive_sword);
                    any = true;
                }
            }
            if (!any) break;
            mine.merge(&batch);
            found_items.merge(&batch);
        }
        return found_items;
    }

    fn canShopAny(w: *const World, shops: std.EnumSet(Shop), it: *const Items) bool {
        var iter = shops.iterator();
        while (iter.next()) |s| {
            if (s.canShop(w, it)) return true;
        }
        return false;
    }

    /// World.collectItems from nothing but `start` and what Link starts
    /// with, without touching this world's own sweep: for a rule that asks
    /// what the world as placed gives (Standard's uncle asks it of
    /// Sanctuary).
    pub fn reachable(w: *const World, start: Items) Items {
        var copy = w.*;
        copy.resetCollected();
        return copy.collectItems(start);
    }

    pub fn collectedCount(w: *const World) usize {
        var n: usize = 0;
        for (w.collected) |b| n += @intFromBool(b);
        return n;
    }

    /// World.checkWinCondition: the goal met once everything reachable from
    /// `have` is. VT's win_condition is the Triforce in hand (Ganon's or
    /// the pedestal's, as prepareWorld places it), or for the Triforce Hunt
    /// the pieces Murahdahla wants, taken to him. The Ganon location's own
    /// goal checks (ganonVulnerable) are asked here too, so a goal holds
    /// whatever its rule file says; and completionist wants every placed
    /// item found, as its Ganon does.
    pub fn won(w: *World, have: Items) bool {
        const got = w.collectItems(have);
        const pieces = w.cfg.triforcePieces();
        return switch (w.cfg.goal) {
            .triforce_hunt => got.has(.triforce) or
                (got.hasN(.triforce_piece, pieces.required) and w.canEnter(.north_east_light_world, &got)),
            .ganon, .fast_ganon, .pedestal => got.has(.triforce),
            .dungeons, .ganonhunt => got.has(.triforce) and w.ganonVulnerable(&got),
            .completionist => got.has(.triforce) and w.allCollected(),
        };
    }

    /// Whether this sweep has found every placed item. The fat fairy's
    /// trades aren't the seed's to find (swordless has no sword to trade).
    fn allCollected(w: *const World) bool {
        for (0..kLocCount) |i| {
            const loc: Loc = @fromBackingInt(@intCast(i));
            if (info(loc).kind == .trade) continue;
            if (!w.collected[i] and collectable(loc) and w.placed[i] != null) return false;
        }
        return true;
    }

    /// The goal's half of VT's Ganon location rule (Region\..\DarkWorld\
    /// NorthEast's prize_location requirements): what the goal asks before
    /// Ganon can be fought, on top of getting to him and the weapons to win.
    /// Ganonhunt wants its Triforce pieces, All Dungeons every pendant,
    /// crystal and Agahnim, Defeat Ganon and Fast Ganon the Ganon crystals;
    /// and every goal but Fast Ganon and Ganonhunt (whose pyramid starts
    /// open) Agahnim's second round.
    pub fn ganonVulnerable(w: *const World, it: *const Items) bool {
        switch (w.cfg.goal) {
            .ganonhunt => if (!it.hasN(.triforce_piece, w.cfg.triforcePieces().required)) return false,
            .dungeons => {
                inline for (.{ .pendant_of_courage, .pendant_of_power, .pendant_of_wisdom, .defeat_agahnim, .defeat_agahnim2 }) |p| {
                    if (!it.has(p)) return false;
                }
                if (it.crystalCount() < 7) return false;
            },
            .ganon, .fast_ganon => if (it.crystalCount() < w.cfg.crystals_ganon) return false,
            else => {},
        }
        return it.has(.defeat_agahnim2) or w.cfg.goal == .fast_ganon or w.cfg.goal == .ganonhunt;
    }
};
