//! The hints of a seed made with entrance shuffle: what the Entrance
//! Randomizer's own Rom.py write_strings writes (github.com/cassidoxa/
//! ALttPEntranceRandomizer at 8a1ac4d, MIT), since alttpr.com's entrance
//! shuffle seeds are ER's ROM, text and all, and not VT's.
//!
//! With hints on (VT passes ER --hint), twenty spots say something: the
//! fifteen telepathic tiles, the man under the tree by the Palace of
//! Darkness, and the four things the Dark Sanctuary's man can say once
//! paid. They're dealt out at random:
//!
//!   - four of the doors that are a nuisance to reach (Turtle Rock, the
//!     mire, the back of Skull Woods..., and Ganon's Tower) say where they
//!     lead: "The rows of pegs leads to a bounty of five items.";
//!   - four more from those and every other door ER names (and in
//!     Insanity the drops' caves' doors and the Sanctuary's too);
//!   - three of ER's inconvenient spots say what they hold: "The big chest
//!     in Ice Palace contains The Hammer.";
//!   - five items of ER's list of those worth knowing say where one of
//!     them is: "The Flippers can be found near the river." (the dungeon
//!     items too with keysanity);
//!   - and the rest are its jokes.
//!
//! The sign north of Link's house (the WANTED poster) says the tiles can
//! have hints. Hints on or off, Sahasrahla's errand and the bomb shop name
//! the dungeons the Pendant of Courage and Crystals 5 and 6 are in, in
//! ER's words, and Ganon, beatable but facing a bow without its silver
//! arrows, asks where they are: where the silver arrows are (or the bow
//! that gives them, with progressive bows), "my Tower" for Ganon's.
//!
//! The names come from ER (hint_data.zig: each region's, location's and
//! item's hint_text); the items are this randomizer's, each said as the ER
//! item it is. The choices are made from the seed, by a stream of random
//! numbers of their own, so the same seed always hints the same.
const std = @import("std");
const data = @import("data.zig");
const hd = @import("hint_data.zig");
const logic = @import("logic.zig");
const world_mod = @import("../world.zig");
const items = @import("../items.zig");
const locs = @import("../locations.zig");

const Item = items.Item;
const Loc = locs.Loc;
const World = world_mod.World;
const Ent = data.Ent;
const ErLoc = data.ErLoc;
const Region = data.Region;
const kLocCount = locs.kLocs.len;

/// What's in every location, as the world placed it.
pub const Placed = [kLocCount]?Item;

/// The messages ER deals its hints out to (Rom.py's HintLocations), by the
/// US message number (ER's text table's index plus three, as VT's is).
pub const kSlots = [_]u16{
    0xb4, // telepathic_tile_eastern_palace
    0xb5, // telepathic_tile_tower_of_hera_floor_4
    0xb8, // telepathic_tile_spectacle_rock
    0xb9, // telepathic_tile_swamp_entrance
    0xba, // telepathic_tile_thieves_town_upstairs
    0xbb, // telepathic_tile_misery_mire
    0xbf, // telepathic_tile_palace_of_darkness
    0xc0, // telepathic_tile_desert_bonk_torch_room
    0xc1, // telepathic_tile_castle_tower
    0xc2, // telepathic_tile_ice_large_room
    0xc3, // telepathic_tile_turtle_rock
    0xc4, // telepathic_tile_ice_entrance
    0xc5, // telepathic_tile_ice_stalfos_knights_room
    0xc6, // telepathic_tile_tower_of_hera_entrance
    0x179, // telepathic_tile_south_east_darkworld_cave
    0x149, // dark_palace_tree_dude
    0xff, // dark_sanctuary_hint_0
    0x101, // dark_sanctuary_hint_1
    0x102, // dark_sanctuary_yes
    0x103, // dark_sanctuary_hint_2
};

/// sign_north_of_links_house: the WANTED poster.
pub const kMsgSign: u16 = 0x3b;
/// sahasrahla_bring_courage.
pub const kMsgSahasrahla: u16 = 0x33;
/// bomb_shop.
pub const kMsgBombShop: u16 = 0x117;
/// Ganon falling into the dark, for his third phase (z3randomizer's
/// DialogGanon2 swaps in ganon_phase_3_no_silvers there).
pub const kMsgGanonDark: u16 = 0x170;

pub const kMaxText = 200;

const Line = struct {
    buf: [kMaxText]u8 = undefined,
    len: u8 = 0,

    fn set(l: *Line, text: []const u8) void {
        const n = @min(text.len, kMaxText);
        @memcpy(l.buf[0..n], text[0..n]);
        l.len = @intCast(n);
    }

    pub fn get(l: *const Line) ?[]const u8 {
        return if (l.len == 0) null else l.buf[0..l.len];
    }
};

/// A seed's texts, as ER writes them.
pub const Texts = struct {
    /// Each of kSlots', empty with hints off.
    slots: [kSlots.len]Line = @splat(.{}),
    sign: Line = .{},
    sahasrahla: Line = .{},
    bomb_shop: Line = .{},
    /// ganon_phase_3_no_silvers and ganon_phase_3_no_silvers_alt.
    no_silvers: Line = .{},
    no_silvers_alt: Line = .{},

    /// What message `msg` says, if it's one of these.
    pub fn get(t: *const Texts, msg: u16) ?[]const u8 {
        for (kSlots, 0..) |m, i| {
            if (m == msg) return t.slots[i].get();
        }
        return switch (msg) {
            kMsgSign => t.sign.get(),
            kMsgSahasrahla => t.sahasrahla.get(),
            kMsgBombShop => t.bomb_shop.get(),
            else => null,
        };
    }
};

// ------------------------------------------------------------------- names

/// The ER item this randomizer's `it` is (Items.py's name), or null for one
/// ER hasn't got.
pub fn erName(it: Item) ?[]const u8 {
    return switch (it) {
        .l1_sword => "Fighter Sword",
        .l1_sword_and_shield => "Sword and Shield",
        .l2_sword, .master_sword => "Master Sword",
        .l3_sword => "Tempered Sword",
        .l4_sword => "Golden Sword",
        .progressive_sword, .uncle_sword => "Progressive Sword",
        .blue_shield => "Blue Shield",
        .red_shield => "Red Shield",
        .mirror_shield => "Mirror Shield",
        .progressive_shield => "Progressive Shield",
        .blue_mail => "Blue Mail",
        .red_mail => "Red Mail",
        .progressive_armor => "Progressive Armor",
        .fire_rod => "Fire Rod",
        .ice_rod => "Ice Rod",
        .hammer => "Hammer",
        .hookshot => "Hookshot",
        .bow, .bow_and_arrows => "Bow",
        .bow_and_silver_arrows, .silver_arrow_upgrade => "Silver Arrows",
        .progressive_bow, .progressive_bow_alternate => "Progressive Bow",
        .boomerang => "Blue Boomerang",
        .red_boomerang => "Red Boomerang",
        .powder => "Magic Powder",
        .mushroom => "Mushroom",
        .bombos => "Bombos",
        .ether => "Ether",
        .quake => "Quake",
        .lamp => "Lamp",
        .shovel => "Shovel",
        .ocarina_inactive, .ocarina_active => "Ocarina",
        .cane_of_somaria => "Cane of Somaria",
        .cane_of_byrna => "Cane of Byrna",
        .cape => "Cape",
        .magic_mirror => "Magic Mirror",
        .power_glove => "Power Glove",
        .titans_mitt => "Titans Mitts",
        .progressive_glove => "Progressive Glove",
        .book_of_mudora => "Book of Mudora",
        .flippers => "Flippers",
        .moon_pearl => "Moon Pearl",
        .bug_catching_net => "Bug Catching Net",
        .pegasus_boots => "Pegasus Boots",
        .half_magic => "Magic Upgrade (1/2)",
        .quarter_magic => "Magic Upgrade (1/4)",
        .bottle => "Bottle",
        .bottle_with_red_potion => "Bottle (Red Potion)",
        .bottle_with_green_potion => "Bottle (Green Potion)",
        .bottle_with_blue_potion => "Bottle (Blue Potion)",
        .bottle_with_bee => "Bottle (Bee)",
        .bottle_with_gold_bee => "Bottle (Good Bee)",
        .bottle_with_fairy => "Bottle (Fairy)",
        .piece_of_heart => "Piece of Heart",
        .boss_heart_container => "Boss Heart Container",
        .heart_container, .heart_container_no_animation => "Sanctuary Heart Container",
        .bomb => "Single Bomb",
        .three_bombs => "Bombs (3)",
        .ten_bombs => "Bombs (10)",
        .arrow => "Single Arrow",
        .ten_arrows => "Arrows (10)",
        .one_rupee => "Rupee (1)",
        .five_rupees => "Rupees (5)",
        .twenty_rupees, .twenty_rupees2 => "Rupees (20)",
        .fifty_rupees => "Rupees (50)",
        .one_hundred_rupees => "Rupees (100)",
        .three_hundred_rupees => "Rupees (300)",
        .bomb_upgrade5 => "Bomb Upgrade (+5)",
        .bomb_upgrade10 => "Bomb Upgrade (+10)",
        .arrow_upgrade5 => "Arrow Upgrade (+5)",
        .arrow_upgrade10 => "Arrow Upgrade (+10)",
        .rupoor => "Rupoor",
        .red_clock => "Red Clock",
        .blue_clock => "Blue Clock",
        .green_clock => "Green Clock",
        .triforce => "Triforce",
        .triforce_piece => "Triforce Piece",
        .power_star => "Power Star",
        .key_h2 => "Small Key (Escape)",
        .key_p2 => "Small Key (Desert Palace)",
        .key_p3 => "Small Key (Tower of Hera)",
        .key_a1 => "Small Key (Agahnims Tower)",
        .key_d1 => "Small Key (Palace of Darkness)",
        .key_d2 => "Small Key (Swamp Palace)",
        .key_d3 => "Small Key (Skull Woods)",
        .key_d4 => "Small Key (Thieves Town)",
        .key_d5 => "Small Key (Ice Palace)",
        .key_d6 => "Small Key (Misery Mire)",
        .key_d7 => "Small Key (Turtle Rock)",
        .key_a2 => "Small Key (Ganons Tower)",
        .key_gk => "Small Key (Universal)",
        .big_key_p1 => "Big Key (Eastern Palace)",
        .big_key_p2 => "Big Key (Desert Palace)",
        .big_key_p3 => "Big Key (Tower of Hera)",
        .big_key_d1 => "Big Key (Palace of Darkness)",
        .big_key_d2 => "Big Key (Swamp Palace)",
        .big_key_d3 => "Big Key (Skull Woods)",
        .big_key_d4 => "Big Key (Thieves Town)",
        .big_key_d5 => "Big Key (Ice Palace)",
        .big_key_d6 => "Big Key (Misery Mire)",
        .big_key_d7 => "Big Key (Turtle Rock)",
        .big_key_a2 => "Big Key (Ganons Tower)",
        .map_h2 => "Map (Escape)",
        .map_p1 => "Map (Eastern Palace)",
        .map_p2 => "Map (Desert Palace)",
        .map_p3 => "Map (Tower of Hera)",
        .map_d1 => "Map (Palace of Darkness)",
        .map_d2 => "Map (Swamp Palace)",
        .map_d3 => "Map (Skull Woods)",
        .map_d4 => "Map (Thieves Town)",
        .map_d5 => "Map (Ice Palace)",
        .map_d6 => "Map (Misery Mire)",
        .map_d7 => "Map (Turtle Rock)",
        .map_a2 => "Map (Ganons Tower)",
        .compass_p1 => "Compass (Eastern Palace)",
        .compass_p2 => "Compass (Desert Palace)",
        .compass_p3 => "Compass (Tower of Hera)",
        .compass_d1 => "Compass (Palace of Darkness)",
        .compass_d2 => "Compass (Swamp Palace)",
        .compass_d3 => "Compass (Skull Woods)",
        .compass_d4 => "Compass (Thieves Town)",
        .compass_d5 => "Compass (Ice Palace)",
        .compass_d6 => "Compass (Misery Mire)",
        .compass_d7 => "Compass (Turtle Rock)",
        .compass_a2 => "Compass (Ganons Tower)",
        .nothing => "Nothing",
        else => null,
    };
}

fn itemHintByName(name: []const u8) ?[]const u8 {
    for (hd.kItemHints) |h| {
        if (std.mem.eql(u8, h.name, name)) return h.hint;
    }
    return null;
}

/// Item.hint_text for `it`: its ER item's, or "Something" for one ER
/// hasn't got.
pub fn itemHint(it: Item) []const u8 {
    return itemHintByName(erName(it) orelse return "Something") orelse "Something";
}

comptime {
    // Every item named is one of Items.py's.
    @setEvalBranchQuota(1000000);
    for (std.enums.values(Item)) |it| {
        if (erName(it)) |n| {
            if (itemHintByName(n) == null) @compileError("no ER item " ++ n);
        }
    }
}

// --------------------------------------------------------------- the deal

const Gen = struct {
    rng: std.Random.DefaultPrng,
    w: *const World,
    plan: *const logic.Plan,
    placed: *const Placed,
    /// The distinguished progressive bow (distinguishedBow).
    distinguished: ?Loc = null,

    fn random(g: *Gen) std.Random {
        return g.rng.random();
    }

    fn inverted(g: *const Gen) bool {
        return g.w.cfg.inverted();
    }

    /// Region.hint_text. With Retro, a take-any's door leads to the
    /// region set_up_take_anys made for it: "the sword cave", or "a cave of
    /// choice".
    fn regionHint(g: *const Gen, r: Region) []const u8 {
        for (g.w.er_take_anys, 0..) |ta, i| {
            if (ta == r) return if (i == 4) "the sword cave" else "a cave of choice";
        }
        const t = if (g.inverted()) &hd.kInvertedRegionHint else &hd.kOpenRegionHint;
        return t[@intFromEnum(r)];
    }

    /// Location.hint_text for one of ours, by its ER location.
    fn locHint(g: *const Gen, l: Loc) []const u8 {
        const el = g.plan.er_loc[@backingInt(l)];
        if (el == logic.none) return "Hyrule";
        const t = if (g.inverted()) &hd.kInvertedLocHint else &hd.kOpenLocHint;
        return t[el];
    }

    fn itemAt(g: *const Gen, l: Loc) ?Item {
        return g.placed[@backingInt(l)];
    }

    /// ER's location `name`, as ours.
    fn ours(name: []const u8) ?Loc {
        const el = std.meta.stringToEnum(ErLoc, name) orelse return null;
        return data.kOurLoc[@intFromEnum(el)];
    }

    /// hint_text(item at ER's location `name`).
    fn itemHintAt(g: *const Gen, name: []const u8) []const u8 {
        const l = ours(name) orelse return "Nothing";
        return itemHint(g.itemAt(l) orelse return "Nothing");
    }

    /// world.find_items: every location (of ER's world) holding ER item
    /// `name`, into `out`.
    fn findItems(g: *const Gen, name: []const u8, out: *[kLocCount]Loc) []Loc {
        var n: usize = 0;
        for (std.enums.values(Loc)) |l| {
            if (g.plan.er_loc[@backingInt(l)] == logic.none) continue;
            const it = g.itemAt(l) orelse continue;
            const en = erName(it) orelse continue;
            if (!std.mem.eql(u8, en, name)) continue;
            out[n] = l;
            n += 1;
        }
        return out[0..n];
    }

    fn run(g: *Gen, out: *Texts) void {
        out.* = .{};
        const cfg = g.w.cfg;
        var text: [kMaxText]u8 = undefined;
        if (cfg.hints) g.deal(out);

        // The older hints: Ganon on the silver arrows.
        var found: [kLocCount]Loc = undefined;
        const silvers = g.findItems("Silver Arrows", &found);
        g.random().shuffle(Loc, silvers);
        const no_silvers = if (silvers.len > 0) g.silverLine(silvers[0], &text) else "Did you find the silver arrows?\nI think not!";
        out.no_silvers.set(no_silvers);
        out.no_silvers_alt.set(no_silvers);
        const bows = g.findItems("Progressive Bow", &found);
        // ER's difficulty_requirements: two progressive bows in the normal
        // pool, one in the hard and expert ones.
        const progressive_silvers = cfg.item_pool == .normal or cfg.swordless();
        var rest = bows;
        // The distinguished bow (the one with item code 0x65).
        for (bows, 0..) |l, i| {
            if (g.distinguished != l) continue;
            const line = if (progressive_silvers) g.silverLine(l, &text) else "Did you find the silver arrows?\nI think not!";
            out.no_silvers.set(line);
            std.mem.copyForwards(Loc, found[i .. bows.len - 1], found[i + 1 .. bows.len]);
            rest = found[0 .. bows.len - 1];
            break;
        }
        if (rest.len > 0) {
            const pick = rest[g.random().intRangeLessThan(usize, 0, rest.len)];
            const line = if (progressive_silvers) g.silverLine(pick, &text) else "Did you find the silver arrows?\nI think not!";
            out.no_silvers_alt.set(line);
        }

        // Sahasrahla and the bomb shop, by the prizes' dungeons.
        if (g.prizeAt(.pendant_of_courage)) |l| {
            out.sahasrahla.set(std.fmt.bufPrint(&text, "I lost my family heirloom in {s}", .{g.locHint(l)}) catch "");
        }
        if (g.prizeAt(.crystal5)) |c5| if (g.prizeAt(.crystal6)) |c6| {
            out.bomb_shop.set(std.fmt.bufPrint(&text, "Big Bomb?\nMy supply is blocked until you clear {s} and {s}.", .{ g.locHint(c5), g.locHint(c6) }) catch "");
        };
    }

    fn prizeAt(g: *const Gen, it: Item) ?Loc {
        for (std.enums.values(Loc)) |l| {
            if (g.itemAt(l) == it and g.plan.er_loc[@backingInt(l)] != logic.none) return l;
        }
        return null;
    }

    /// 'Did you find the silver arrows %s?', Ganon calling his tower his.
    fn silverLine(g: *const Gen, l: Loc, buf: []u8) []const u8 {
        var where: [64]u8 = undefined;
        const hint = g.locHint(l);
        const said = if (std.mem.indexOf(u8, hint, "Ganon's")) |at|
            std.fmt.bufPrint(&where, "{s}my{s}", .{ hint[0..at], hint[at + "Ganon's".len ..] }) catch hint
        else
            hint;
        return std.fmt.bufPrint(buf, "Did you find the silver arrows {s}?", .{said}) catch "";
    }

    /// The hints, dealt to kSlots in a shuffled order.
    fn deal(g: *Gen, out: *Texts) void {
        const cfg = g.w.cfg;
        out.sign.set("> The telepathic tiles can have hints!");
        var slots: [kSlots.len]usize = undefined;
        for (&slots, 0..) |*s, i| s.* = i;
        g.random().shuffle(usize, &slots);
        var next: usize = 0;
        var text: [kMaxText]u8 = undefined;

        // Every entrance of this world, in a shuffled order.
        var all: [logic.kEnts]Ent = undefined;
        var n_all: usize = 0;
        for (std.enums.values(Ent)) |e| {
            if (g.plan.parent[@intFromEnum(e)] == logic.none) continue;
            all[n_all] = e;
            n_all += 1;
        }
        g.random().shuffle(Ent, all[0..n_all]);

        // The inconvenient doors, Ganon's Tower's with them (shuffle_ganon,
        // which VT leaves on), then those left and every other.
        var wanted: [logic.kEnts]?[]const u8 = @splat(null);
        for (hd.kInconvenientEntrances) |h| wanted[@intFromEnum(h.ent)] = h.text;
        wanted[@intFromEnum(Ent.@"Ganons Tower")] = "Ganon's Tower";
        next = g.entranceHints(out, &slots, next, all[0..n_all], &wanted, &text);
        for (hd.kOtherEntrances) |h| wanted[@intFromEnum(h.ent)] = h.text;
        if (cfg.entrance_shuffle == .insanity) {
            for (hd.kInsanityEntrances) |h| wanted[@intFromEnum(h.ent)] = h.text;
        }
        next = g.entranceHints(out, &slots, next, all[0..n_all], &wanted, &text);

        // Three of the inconvenient spots.
        var spots: [hd.kInconvenientLocations.len][]const u8 = hd.kInconvenientLocations;
        g.random().shuffle([]const u8, &spots);
        for (spots[0..3]) |spot| {
            const t = g.spotHint(spot, &text) orelse continue;
            out.slots[slots[next]].set(t);
            next += 1;
        }

        // Five of the items worth knowing about.
        var pool: [hd.kRelevantItems.len + hd.kKeysanityItems.len][]const u8 = undefined;
        var n_pool: usize = 0;
        for (hd.kRelevantItems) |name| {
            pool[n_pool] = name;
            n_pool += 1;
        }
        if (cfg.wildKeys() and cfg.wildBigKeys() and cfg.wildMaps() and cfg.wildCompasses()) {
            for (hd.kKeysanityItems) |name| {
                pool[n_pool] = name;
                n_pool += 1;
            }
        }
        g.random().shuffle([]const u8, pool[0..n_pool]);
        var count: usize = 5;
        var at: usize = 0;
        var found: [kLocCount]Loc = undefined;
        while (count > 0 and at < n_pool and next < slots.len) : (at += 1) {
            const where = g.findItems(pool[at], &found);
            // With Retro, the old man's sword is a location of his cave
            // too (null here), last of get_locations as ER makes it, whose
            // hint_text is Location's default, "Hyrule".
            var cands: [kLocCount + 1]?Loc = undefined;
            for (where, 0..) |l, i| cands[i] = l;
            var n = where.len;
            if (g.w.er_sword_cave and std.mem.eql(u8, pool[at], "Progressive Sword")) {
                cands[n] = null;
                n += 1;
            }
            if (n == 0) continue;
            g.random().shuffle(?Loc, cands[0..n]);
            const t = if (cands[0]) |l|
                std.fmt.bufPrint(&text, "{s} can be found {s}.", .{ itemHint(g.itemAt(l).?), g.locHint(l) }) catch continue
            else
                std.fmt.bufPrint(&text, "{s} can be found Hyrule.", .{itemHint(.progressive_sword)}) catch continue;
            out.slots[slots[next]].set(t);
            next += 1;
            count -= 1;
        }

        // Jokes for the rest, none twice.
        var junk: [hd.kJunk.len][]const u8 = hd.kJunk;
        g.random().shuffle([]const u8, &junk);
        var j: usize = 0;
        while (next < slots.len and j < junk.len) : ({
            next += 1;
            j += 1;
        }) out.slots[slots[next]].set(junk[j]);
    }

    /// Up to four of the doors `wanted` names, where they lead, each struck
    /// off once said.
    fn entranceHints(g: *Gen, out: *Texts, slots: []const usize, start: usize, all: []const Ent, wanted: *[logic.kEnts]?[]const u8, text: []u8) usize {
        var next = start;
        var count: usize = 4;
        for (all) |e| {
            const said = wanted[@intFromEnum(e)] orelse continue;
            if (count == 0 or next >= slots.len) break;
            const to = g.w.er.connected(e) orelse continue;
            const t = std.fmt.bufPrint(text, "{s} leads to {s}.", .{ said, g.regionHint(to) }) catch continue;
            out.slots[slots[next]].set(t);
            next += 1;
            wanted[@intFromEnum(e)] = null;
            count -= 1;
        }
        return next;
    }

    /// One of InconvenientLocations, as write_strings says it.
    fn spotHint(g: *Gen, spot: []const u8, text: []u8) ?[]const u8 {
        const pairs = [_]struct { []const u8, []const u8, []const u8, []const u8 }{
            .{ "Swamp Left", "Swamp Palace", "Swamp Palace - West Chest", "Swamp Palace - Big Key Chest" },
            .{ "Mire Left", "Misery Mire", "Misery Mire - Compass Chest", "Misery Mire - Big Key Chest" },
        };
        for (pairs) |p| {
            if (!std.mem.eql(u8, spot, p[0])) continue;
            var a = g.itemHintAt(p[2]);
            var b = g.itemHintAt(p[3]);
            if (g.random().intRangeAtMost(u8, 0, 1) != 0) std.mem.swap([]const u8, &a, &b);
            return std.fmt.bufPrint(text, "The westmost chests in {s} contain {s} and {s}.", .{ p[1], a, b }) catch null;
        }
        const it = g.itemHintAt(spot);
        const fmt: []const u8 = if (std.mem.eql(u8, spot, "Tower of Hera - Big Key Chest"))
            "Waiting in the Tower of Hera basement leads to "
        else if (std.mem.eql(u8, spot, "Ganons Tower - Big Chest"))
            "The big chest in Ganon's Tower contains "
        else if (std.mem.eql(u8, spot, "Thieves' Town - Big Chest"))
            "The big chest in Thieves' Town contains "
        else if (std.mem.eql(u8, spot, "Ice Palace - Big Chest"))
            "The big chest in Ice Palace contains "
        else if (std.mem.eql(u8, spot, "Eastern Palace - Big Key Chest"))
            "The antifairy guarded chest in Eastern Palace contains "
        else
            "";
        if (fmt.len == 0) return std.fmt.bufPrint(text, "{s} leads to {s}.", .{ spot, it }) catch null;
        return std.fmt.bufPrint(text, "{s}{s}.", .{ fmt, it }) catch null;
    }
};

/// ER's texts for world `w` (made with entrance shuffle) of seed `seed`,
/// placed as `placed`.
pub fn generate(w: *const World, seed: u64, placed: *const Placed, out: *Texts) void {
    var g = Gen{
        .rng = std.Random.DefaultPrng.init((seed *% 0x9E3779B97F4A7C15) ^ 0x4552484E54),
        .w = w,
        .plan = logic.planFor(w),
        .placed = placed,
        .distinguished = if (w.cfg.legacy_v1) null else distinguishedBow(placed, seed),
    };
    g.run(out);
}

/// ER's distinguished progressive bow (Rom.py patch_rom's "progressive bow
/// silver arrow hint hack"): one of the progressive bows at random, once
/// there are at least two. It's handed over as item 0x65 (game.zig's
/// altBow), so picking it up sets BowTracking's 0x20, and Ganon's first
/// silver arrows line names it, the second another bow. Its own stream of
/// random numbers, so the game and the hints pick the same one.
pub fn distinguishedBow(placed: []const ?Item, seed: u64) ?Loc {
    var bows: [8]Loc = undefined;
    var n: usize = 0;
    for (placed, 0..) |it, i| {
        if (it == .progressive_bow and n < bows.len) {
            bows[n] = @enumFromInt(i);
            n += 1;
        }
    }
    if (n < 2) return null;
    var rng = std.Random.DefaultPrng.init((seed *% 0x9E3779B97F4A7C15) ^ 0x426F57);
    return bows[rng.random().intRangeLessThan(usize, 0, n)];
}

/// Ganon's line falling into the dark for a Link with `bow_tracking`
/// (z3randomizer's BowTracking, 0x80 a bow, 0x40 silver arrows), while he
/// can be beaten (DialogGanon2): with a bow but no silver arrows, where
/// they are. Null for the game's own line. z3randomizer picks the _alt
/// line once the distinguished progressive bow's been found (BowTracking's
/// 0x20, which receipt.zig sets for it).
pub fn ganonLine(t: *const Texts, bow_tracking: u8) ?[]const u8 {
    if (bow_tracking & 0x80 == 0 or bow_tracking & 0x40 != 0) return null;
    return if (bow_tracking & 0x20 != 0) t.no_silvers_alt.get() else t.no_silvers.get();
}

// ------------------------------------------------------------------- tests

const testing = std.testing;
const fill = @import("../fill.zig");

test "an entrance shuffle seed's hints: every slot says something, the same each time" {
    for ([_]@FieldType(world_mod.Config, "entrance_shuffle"){ .simple, .full, .insanity }) |m| {
        const cfg: world_mod.Config = .{ .entrance_shuffle = m };
        const w = try fill.generate(11, cfg);
        var a: Texts = undefined;
        var b: Texts = undefined;
        generate(&w, 11, &w.placed, &a);
        generate(&w, 11, &w.placed, &b);
        var entrance_hints: usize = 0;
        var junk: usize = 0;
        for (kSlots, 0..) |msg, i| {
            const s = a.get(msg) orelse return error.EmptySlot;
            try testing.expectEqualStrings(s, b.get(msg).?);
            if (std.mem.indexOf(u8, s, " leads to ") != null) entrance_hints += 1;
            for (hd.kJunk) |j| {
                if (std.mem.eql(u8, j, s)) junk += 1;
            }
            _ = i;
        }
        // Eight doors (and maybe a spot or two "leads to" as well), some
        // jokes.
        try testing.expect(entrance_hints >= 8);
        try testing.expect(junk >= 1);
        try testing.expectEqualStrings("> The telepathic tiles can have hints!", a.get(kMsgSign).?);
        try testing.expect(std.mem.startsWith(u8, a.get(kMsgSahasrahla).?, "I lost my family heirloom in "));
        try testing.expect(std.mem.startsWith(u8, a.get(kMsgBombShop).?, "Big Bomb?\nMy supply is blocked until you clear "));
        try testing.expect(std.mem.startsWith(u8, a.no_silvers.get().?, "Did you find the silver arrows"));
    }
}

test "a door's hint names where it leads as ER says it" {
    const cfg: world_mod.Config = .{ .entrance_shuffle = .full };
    const w = try fill.generate(3, cfg);
    var t: Texts = undefined;
    generate(&w, 3, &w.placed, &t);
    var checked: usize = 0;
    for (kSlots) |msg| {
        const s = t.get(msg).?;
        const at = std.mem.indexOf(u8, s, " leads to ") orelse continue;
        const door = s[0..at];
        for ([_][]const hd.EntHint{ &hd.kInconvenientEntrances, &hd.kOtherEntrances }) |list| {
            for (list) |h| {
                if (!std.mem.eql(u8, h.text, door)) continue;
                const to = w.er.connected(h.ent) orelse continue;
                const want = hd.kOpenRegionHint[@intFromEnum(to)];
                if (std.mem.eql(u8, s[at + " leads to ".len .. s.len - 1], want)) checked += 1;
            }
        }
    }
    try testing.expect(checked >= 4);
}

test "hints off: no tiles, but the prize lines and Ganon's are ER's" {
    const cfg: world_mod.Config = .{ .entrance_shuffle = .simple, .hints = false };
    const w = try fill.generate(4, cfg);
    var t: Texts = undefined;
    generate(&w, 4, &w.placed, &t);
    for (kSlots) |msg| try testing.expect(t.get(msg) == null);
    try testing.expect(t.get(kMsgSign) == null);
    try testing.expect(t.get(kMsgSahasrahla) != null);
    try testing.expect(ganonLine(&t, 0x80) != null);
    try testing.expect(ganonLine(&t, 0xc0) == null);
    try testing.expect(ganonLine(&t, 0x00) == null);
}

test "Ganon calls his tower his own" {
    const cfg: world_mod.Config = .{ .entrance_shuffle = .simple };
    const w = try fill.generate(4, cfg);
    var g = Gen{ .rng = std.Random.DefaultPrng.init(0), .w = &w, .plan = logic.planFor(&w), .placed = &w.placed };
    var buf: [kMaxText]u8 = undefined;
    try testing.expectEqualStrings("Did you find the silver arrows in my Tower?", g.silverLine(.ganons_tower_big_chest, &buf));
}

test "Retro: a take-any's door leads to the sword cave or a cave of choice" {
    const cfg: world_mod.Config = .{ .entrance_shuffle = .full, .mode = .retro };
    const w = try fill.generate(6, cfg);
    var g = Gen{ .rng = std.Random.DefaultPrng.init(0), .w = &w, .plan = logic.planFor(&w), .placed = &w.placed };
    try testing.expectEqualStrings("the sword cave", g.regionHint(w.er_take_anys[4].?));
    try testing.expectEqualStrings("a cave of choice", g.regionHint(w.er_take_anys[0].?));
    try testing.expectEqualStrings("Light World", g.regionHint(.@"Light World"));
}

test "ER's distinguished bow: one of the two progressive bows, the same each time, and Ganon names it first" {
    const cfg: world_mod.Config = .{ .entrance_shuffle = .full };
    const w = try fill.generate(11, cfg);
    const bow = distinguishedBow(&w.placed, 11) orelse return error.NoBow;
    try testing.expectEqual(@as(?Item, .progressive_bow), w.placed[@backingInt(bow)]);
    try testing.expectEqual(@as(?Loc, bow), distinguishedBow(&w.placed, 11));
    var t: Texts = undefined;
    generate(&w, 11, &w.placed, &t);
    try testing.expect(!std.mem.eql(u8, t.no_silvers.get().?, "Did you find the silver arrows?\nI think not!"));
    try testing.expectEqualStrings(t.no_silvers.get().?, ganonLine(&t, 0x80).?);
    try testing.expectEqualStrings(t.no_silvers_alt.get().?, ganonLine(&t, 0xa0).?);
}
