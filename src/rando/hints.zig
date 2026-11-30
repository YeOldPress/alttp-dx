//! The hints a seed's telepathic tiles give, and the lines that say which
//! dungeon holds a prize. A port of the VT randomizer's
//! app/Services/HintService.php and the prize lines of
//! Randomizer::setTexts (github.com/sporchia/alttp_vt_randomizer, MIT),
//! with its hint wording (resources/lang/en/hint.php) and jokes
//! (strings/hint.txt).
//!
//! With hints on (Config.hints), each of the fifteen telepathic tiles VT
//! writes to says where something is: the Pegasus Boots first, then five
//! of ten places that are a nuisance to check (Sahasrahla, the Catfish, the
//! Pyramid Fairy...), up to four of the items that open the game up, and
//! some places picked at random from the whole seed; the tiles left over
//! tell one of VT's jokes. The choices come from the seed, by a stream of
//! random numbers of their own, so the fill's aren't disturbed and the same
//! seed always hints the same. Hints off, the tiles say what the game has
//! them say.
//!
//! Sahasrahla's errand and the bomb shop's sales pitch name the dungeons
//! the Pendant of Courage and Crystals 5 and 6 are in, as VT has them do,
//! hints on or off: the game's own lines name the dungeons those prizes
//! come from in the game, which a seed doesn't keep.
//!
//! The text is written as texts.zig's templates are (dialogue.txt's
//! spelling, [Name] for Link's name) and laid out by texts.zig into the
//! text box when the message is opened.
const std = @import("std");
const game = @import("game.zig");
const items = @import("items.zig");
const locs = @import("locations.zig");
const world_mod = @import("world.zig");

const Item = items.Item;
const Loc = locs.Loc;
const Config = world_mod.Config;
const kLocCount = locs.kLocs.len;

/// What's in every location, as the world placed it.
pub const Placed = [kLocCount]?Item;

/// The telepathic tiles VT writes a hint to, by the US message the tile
/// shows (Dungeon_GetTeleMsg; VT's text numbers are three less), in the
/// order HintService lists them.
pub const kTiles = [_]u16{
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
    0xc4, // telepathic_tile_ice_entrace
    0xc5, // telepathic_tile_ice_stalfos_knights_room
    0xc6, // telepathic_tile_tower_of_hera_entrance
    0x179, // telepathic_tile_south_east_darkworld_cave
};

/// Sahasrahla's errand: bring him the Pendant of Courage (VT's
/// sahasrahla_bring_courage).
pub const kMsgSahasrahlaCourage: u16 = 0x33;
/// The bomb shop before it has the Super Bomb (VT's bomb_shop).
pub const kMsgBombShop: u16 = 0x117;

/// The places HintService always considers, a pair hinted together.
const kNuisances = [_][]const Loc{
    &.{.sahasrahla},
    &.{.mimic_cave},
    &.{.catfish},
    &.{.graveyard_ledge},
    &.{.purple_chest},
    &.{.tower_of_hera_big_key_chest},
    &.{.swamp_palace_big_chest},
    &.{ .misery_mire_big_key_chest, .misery_mire_compass_chest },
    &.{ .swamp_palace_big_key_chest, .swamp_palace_west_chest },
    &.{ .pyramid_fairy_left, .pyramid_fairy_right },
};

/// The longest a hint gets.
pub const kMaxText = 200;

/// A seed's hints: the text for each of kTiles, or the game's own where
/// it's empty.
pub const Hints = struct {
    buf: [kTiles.len][kMaxText]u8 = undefined,
    len: [kTiles.len]u8 = @splat(0),

    /// The hint tile message `msg` gives, if it's one of them.
    pub fn get(h: *const Hints, msg: u16) ?[]const u8 {
        for (kTiles, 0..) |m, i| {
            if (m == msg and h.len[i] != 0) return h.buf[i][0..h.len[i]];
        }
        return null;
    }

    fn set(h: *Hints, tile: usize, text: []const u8) void {
        const n = @min(text.len, kMaxText);
        @memcpy(h.buf[tile][0..n], text[0..n]);
        h.len[tile] = @intCast(n);
    }
};

/// A list of locations, with room for all of them.
const LocList = struct {
    buf: [kLocCount]Loc = undefined,
    len: usize = 0,

    fn add(l: *LocList, loc: Loc) void {
        l.buf[l.len] = loc;
        l.len += 1;
    }

    fn has(l: *const LocList, loc: Loc) bool {
        return std.mem.indexOfScalar(Loc, l.buf[0..l.len], loc) != null;
    }

    fn pop(l: *LocList) ?Loc {
        if (l.len == 0) return null;
        l.len -= 1;
        return l.buf[l.len];
    }
};

const Gen = struct {
    rng: std.Random.DefaultPrng,
    cfg: Config,
    placed: *const Placed,

    fn random(g: *Gen) std.Random {
        return g.rng.random();
    }

    /// get_random_int(min, max), both ends included.
    fn int(g: *Gen, min: usize, max: usize) usize {
        return g.random().intRangeAtMost(usize, min, max);
    }

    fn itemAt(g: *const Gen, loc: Loc) ?Item {
        return g.placed[@backingInt(loc)];
    }

    /// One of a name's ways of being said, at random as VT picks them.
    fn pick(g: *Gen, names: []const []const u8) []const u8 {
        if (names.len == 1) return names[0];
        return names[g.int(0, names.len - 1)];
    }

    /// Location::getHint: "<item> <where>", capitalized.
    fn hintOne(g: *Gen, loc: Loc, out: []u8) ?[]const u8 {
        const it = g.itemAt(loc) orelse return null;
        const name = g.pick(itemNames(it));
        const where = g.pick(locationNames(loc));
        return capitalize(std.fmt.bufPrint(out, "{s} {s}", .{ name, where }) catch return null);
    }

    /// LocationCollection::getHint: "<item>, <item> and <item> <where>",
    /// where the first of them with an item is.
    fn hintMany(g: *Gen, group: []const Loc, out: []u8) ?[]const u8 {
        var with: [4]Loc = undefined;
        var n: usize = 0;
        for (group) |l| {
            if (g.itemAt(l) != null and n < with.len) {
                with[n] = l;
                n += 1;
            }
        }
        switch (n) {
            0 => return null,
            1 => return g.hintOne(with[0], out),
            else => {},
        }
        var w: std.Io.Writer = .fixed(out);
        for (with[0..n], 0..) |l, i| {
            if (i > 0) w.writeAll(if (i == n - 1) " and " else ", ") catch return null;
            w.writeAll(g.pick(itemNames(g.itemAt(l).?))) catch return null;
        }
        w.print(" {s}", .{locationNames(with[0])[0]}) catch return null;
        return capitalize(w.buffered());
    }

    /// Whether a hint may say what's at `loc`: not a dungeon's prize, a
    /// medallion's lock, a fountain or the Pyramid Fairy's trades.
    fn hintable(loc: Loc) bool {
        return switch (locs.kLocs[@backingInt(loc)].kind) {
            .prize_event, .prize_pendant, .prize_crystal, .medallion, .fountain, .trade => false,
            else => true,
        };
    }

    /// The items HintService hints by name: the advancement items, less
    /// the shields, swords, bottles, dungeon items (a big key only when
    /// they're out of their dungeons) and a few that don't open much up.
    /// Basic placement counts the health and mail among them, as it puts
    /// them in with the advancement.
    fn advancement(g: *const Gen, it: Item) bool {
        return switch (it) {
            .boss_heart_container, .bombos, .book_of_mudora, .cane_of_somaria, .cape, .ether, .fire_rod, .flippers, .hammer, .hookshot, .ice_rod, .lamp, .magic_mirror, .moon_pearl, .ocarina_inactive, .ocarina_active, .pegasus_boots, .quake, .shovel, .progressive_glove, .power_glove, .titans_mitt, .progressive_bow, .bow, .bow_and_arrows, .cane_of_byrna => true,
            .heart_container, .piece_of_heart, .progressive_armor, .blue_mail, .red_mail => g.cfg.item_placement == .basic,
            .big_key_a2 => g.cfg.wildBigKeys(),
            else => false,
        };
    }

    /// Whether a hint may name what `loc` holds, among those picked at
    /// random: no small key, map or compass, nor a big key in its dungeon.
    fn worthHinting(g: *const Gen, loc: Loc) bool {
        if (!hintable(loc)) return false;
        const it = g.itemAt(loc) orelse return false;
        return switch (items.kind(it)) {
            .key, .map, .compass => false,
            .big_key => g.cfg.wildBigKeys(),
            else => true,
        };
    }

    /// A location holding `it` that a hint may name, at random.
    fn locationWith(g: *Gen, it: Item) ?Loc {
        var with = LocList{};
        for (std.enums.values(Loc)) |l| {
            if (hintable(l) and g.itemAt(l) == it) with.add(l);
        }
        if (with.len == 0) return null;
        return with.buf[g.int(0, with.len - 1)];
    }

    fn locationsWith(g: *const Gen, it: Item) usize {
        var n: usize = 0;
        for (std.enums.values(Loc)) |l| {
            if (g.itemAt(l) == it) n += 1;
        }
        return n;
    }

    /// HintService::applyHints for one world.
    fn run(g: *Gen, out: *Hints) void {
        out.* = .{};
        var tiles: [kTiles.len]usize = undefined;
        for (&tiles, 0..) |*t, i| t.* = i;
        g.random().shuffle(usize, &tiles);
        var tiles_left: usize = tiles.len;
        var nuisances: [kNuisances.len]usize = undefined;
        for (&nuisances, 0..) |*t, i| t.* = i;
        g.random().shuffle(usize, &nuisances);

        var text: [kMaxText]u8 = undefined;
        // Ganon's Tower's big key, when it could be anywhere.
        if (g.cfg.wildBigKeys()) {
            if (g.locationWith(.big_key_a2)) |l| {
                if (g.hintOne(l, &text)) |t| {
                    tiles_left -= 1;
                    out.set(tiles[tiles_left], t);
                }
            }
        }
        // The boots.
        if (g.locationWith(.pegasus_boots)) |l| {
            if (g.hintOne(l, &text)) |t| {
                tiles_left -= 1;
                out.set(tiles[tiles_left], t);
            }
        }
        // Five of the nuisances.
        var picks: [kNuisances.len]usize = undefined;
        for (&picks, 0..) |*p, i| p.* = i;
        var picks_left: usize = picks.len;
        for (0..5) |_| {
            g.random().shuffle(usize, picks[0..picks_left]);
            picks_left -= 1;
            const group = kNuisances[nuisances[picks[picks_left]]];
            const t = (if (group.len == 1) g.hintOne(group[0], &text) else g.hintMany(group, &text)) orelse continue;
            tiles_left -= 1;
            out.set(tiles[tiles_left], t);
        }

        // Up to four of the items that open things up, each where one of
        // them is.
        var pool: [256]Item = undefined;
        var pool_len: usize = 0;
        for (std.enums.values(Item)) |it| {
            if (!g.advancement(it)) continue;
            for (0..g.locationsWith(it)) |_| {
                if (pool_len < pool.len) {
                    pool[pool_len] = it;
                    pool_len += 1;
                }
            }
        }
        g.random().shuffle(Item, pool[0..pool_len]);
        var by_item = LocList{};
        for (pool[0..@min(4, tiles_left, pool_len)]) |it| {
            if (g.locationWith(it)) |l| by_item.add(l);
        }

        // Some places at random, then those: the tiles take them from the
        // end, so the items' come first.
        var anywhere = LocList{};
        for (std.enums.values(Loc)) |l| {
            if (g.worthHinting(l)) anywhere.add(l);
        }
        const room = tiles_left - by_item.len;
        const lo: usize = if (room / 2 >= 1) room / 2 - 1 else 0;
        const hi: usize = if (room >= 1) room - 1 else 0;
        var hinted = LocList{};
        var n = g.int(lo, @max(lo, hi));
        while (n > 0 and anywhere.len > 0) : (n -= 1) {
            const i = g.int(0, anywhere.len - 1);
            hinted.add(anywhere.buf[i]);
            std.mem.copyForwards(Loc, anywhere.buf[i .. anywhere.len - 1], anywhere.buf[i + 1 .. anywhere.len]);
            anywhere.len -= 1;
        }
        for (by_item.buf[0..by_item.len]) |l| {
            if (!hinted.has(l)) hinted.add(l);
        }
        for (tiles[0..tiles_left]) |tile| {
            const t = if (hinted.pop()) |l| g.hintOne(l, &text) else null;
            out.set(tile, t orelse g.pick(&kJokes));
        }
    }
};

/// The hints seed `seed`'s world gives, made with `cfg` and placed as
/// `placed`. Every tile gets one: a hint, or a joke.
pub fn generate(seed: u64, cfg: Config, placed: *const Placed, out: *Hints) void {
    var g = Gen{
        .rng = std.Random.DefaultPrng.init((seed *% 0x9E3779B97F4A7C15) ^ 0x48494E5453),
        .cfg = cfg,
        .placed = placed,
    };
    g.run(out);
}

fn capitalize(s: []u8) []u8 {
    if (s.len != 0) s[0] = std.ascii.toUpper(s[0]);
    return s;
}

/// The names `it` goes by in a hint.
pub fn itemNames(it: Item) []const []const u8 {
    return kItemNameTable[@backingInt(it)];
}

/// What `loc` is said to be, in a hint.
pub fn locationNames(loc: Loc) []const []const u8 {
    return kLocationNameTable[@backingInt(loc)];
}

const Named = struct { tag: []const u8, names: []const []const u8 };

const kItemNameTable = blk: {
    @setEvalBranchQuota(200000);
    const all = std.enums.values(Item);
    var t: [all.len][]const []const u8 = undefined;
    for (all, 0..) |it, i| {
        t[i] = &.{"Something"};
        for (kItemNames) |n| {
            if (std.mem.eql(u8, n.tag, @tagName(it))) t[i] = n.names;
        }
    }
    break :blk t;
};

const kLocationNameTable = blk: {
    @setEvalBranchQuota(400000);
    var t: [kLocCount][]const []const u8 = undefined;
    for (locs.kLocs, 0..) |info, i| {
        t[i] = &.{"is somewhere"};
        for (kLocationNames) |n| {
            if (std.mem.eql(u8, n.tag, info.name)) t[i] = n.names;
        }
    }
    break :blk t;
};

// ------------------------------------------------------------- prize lines

/// The prize locations, with the dungeon each is said to be, as VT's
/// Region getName() has it (its Region/Standard classes' $name), and its
/// palace index (prizes.zig's).
const kPrizeDungeons = [_]struct { loc: Loc, name: []const u8, palace: u8 }{
    .{ .loc = .eastern_palace_prize, .name = "Eastern Palace", .palace = 2 },
    .{ .loc = .desert_palace_prize, .name = "Desert Palace", .palace = 3 },
    .{ .loc = .tower_of_hera_prize, .name = "Tower Of Hera", .palace = 10 },
    .{ .loc = .palace_of_darkness_prize, .name = "Dark Palace", .palace = 6 },
    .{ .loc = .swamp_palace_prize, .name = "Swamp Palace", .palace = 5 },
    .{ .loc = .skull_woods_prize, .name = "Skull Woods", .palace = 8 },
    .{ .loc = .thieves_town_prize, .name = "Thieves Town", .palace = 11 },
    .{ .loc = .ice_palace_prize, .name = "Ice Palace", .palace = 9 },
    .{ .loc = .misery_mire_prize, .name = "Misery Mire", .palace = 7 },
    .{ .loc = .turtle_rock_prize, .name = "Turtle Rock", .palace = 12 },
};

fn prizeAt(placed: *const Placed, it: Item) ?@TypeOf(kPrizeDungeons[0]) {
    for (kPrizeDungeons) |d| {
        if (placed[@backingInt(d.loc)] == it) return d;
    }
    return null;
}

/// The dungeon prize `it` is in, as a sentence names it.
pub fn prizeDungeon(placed: *const Placed, it: Item) ?[]const u8 {
    return (prizeAt(placed, it) orelse return null).name;
}

/// The palace indexes of the dungeons prize line `msg` names, which the
/// world map then shows the prizes of (z3randomizer's MapReveal_Sahasrahla
/// and MapReveal_BombShop): the Pendant of Courage's, or Crystal 5's and
/// 6's.
pub fn reveals(placed: *const Placed, msg: u16) [2]?u8 {
    const which: [2]?Item = switch (msg) {
        kMsgSahasrahlaCourage => .{ .pendant_of_courage, null },
        kMsgBombShop => .{ .crystal5, .crystal6 },
        else => .{ null, null },
    };
    var out: [2]?u8 = .{ null, null };
    for (which, &out) |it, *o| {
        if (prizeAt(placed, it orelse continue)) |d| o.* = d.palace;
    }
    return out;
}

/// What the line being played's prize line `msg` reveals on the map.
pub fn revealsNow(msg: u16) [2]?u8 {
    const c = current() orelse return .{ null, null };
    return reveals(&c.placed, msg);
}

/// Message `msg` written for the world `placed`, if it's one of the prize
/// lines, into `buf`: VT's own (Randomizer.php's setText of
/// sahasrahla_bring_courage and bomb_shop), a line to each \n as it
/// breaks them.
pub fn prizeLine(placed: *const Placed, msg: u16, buf: []u8) ?[]const u8 {
    switch (msg) {
        kMsgSahasrahlaCourage => {
            const d = prizeDungeon(placed, .pendant_of_courage) orelse return null;
            return std.fmt.bufPrint(buf, "Want something\nfor free? Go\nearn the green\npendant in\n{s}\nand I'll give\nyou something.", .{d}) catch null;
        },
        kMsgBombShop => {
            const c5 = prizeDungeon(placed, .crystal5) orelse return null;
            const c6 = prizeDungeon(placed, .crystal6) orelse return null;
            return std.fmt.bufPrint(buf, "bring me the\ncrystals from\n{s}\nand\n{s}\nso I can make\na big bomb!", .{ c5, c6 }) catch null;
        },
        else => return null,
    }
}

// ---------------------------------------------------------- while playing

const Cache = struct { seed: u64, cfg: Config, placed: Placed, hints: Hints, er: ?er_hints.Texts = null };
const er_hints = @import("er/hints.zig");
var g_cache: ?Cache = null;

/// The world being played, its placement read off game.zig, and its hints,
/// made the first time they're asked for.
fn current() ?*Cache {
    if (!game.active()) return null;
    const seed = game.seed();
    const cfg = game.config();
    if (g_cache) |*c| {
        if (c.seed == seed and std.meta.eql(c.cfg, cfg)) return c;
    }
    g_cache = .{ .seed = seed, .cfg = cfg, .placed = undefined, .hints = .{} };
    const c = &g_cache.?;
    for (std.enums.values(Loc)) |l| c.placed[@backingInt(l)] = game.itemAt(l);
    if (cfg.entrance_shuffle != .none) {
        // Entrance shuffle: the Entrance Randomizer's texts (er/hints.zig),
        // as alttpr.com's seeds with it have.
        c.er = .{};
        er_hints.generate(game.world(), seed, &c.placed, &c.er.?);
    } else if (cfg.hints) generate(seed, cfg, &c.placed, &c.hints);
    return c;
}

/// While a randomized file is played, what message `msg` says instead, as
/// a template's prose (texts.zig lays it out), into `buf`: a telepathic
/// tile's hint, or a prize line. Null for the game's own.
pub fn prose(msg: u16, buf: []u8) ?[]const u8 {
    const c = current() orelse return null;
    if (c.er) |*t| {
        const h = t.get(msg) orelse return null;
        const window: []const u8 = if (isTile(msg)) "[Window 02]" else "";
        return std.fmt.bufPrint(buf, "{s}{s}", .{ window, h }) catch null;
    }
    if (c.hints.get(msg)) |h| {
        return std.fmt.bufPrint(buf, "[Window 02]{s}", .{h}) catch null;
    }
    return prizeLine(&c.placed, msg, buf);
}

/// With entrance shuffle, the Entrance Randomizer's texts for the world
/// being played (er/hints.zig's), or null.
pub fn erTexts() ?*const er_hints.Texts {
    const c = current() orelse return null;
    return if (c.er) |*t| t else null;
}

/// With entrance shuffle, Ganon's line falling into the dark (message
/// `msg`, asked only while he can be beaten) for a Link whose
/// z3randomizer BowTracking is `bow_tracking`: ER's silver arrows hint
/// (er/hints.zig's ganonLine). Null for the game's own.
pub fn ganonLine(msg: u16, bow_tracking: u8) ?[]const u8 {
    if (msg != er_hints.kMsgGanonDark) return null;
    const c = current() orelse return null;
    const t = &(c.er orelse return null);
    return er_hints.ganonLine(t, bow_tracking);
}

// ------------------------------------------------- alttpr.com's script
// (rando/script.zig, which lays these out as VT does, in a plain box: VT's
// setText puts no window command before a tile's hint).

/// Without entrance shuffle, message `msg` as VT writes it for the world
/// being played: a telepathic tile's hint or a prize line, into `buf`.
/// Null for the rest, and with entrance shuffle (prose() has those).
pub fn vtLine(msg: u16, buf: []u8) ?[]const u8 {
    const c = current() orelse return null;
    if (c.er != null) return null;
    if (c.hints.get(msg)) |h| return h;
    return prizeLine(&c.placed, msg, buf);
}

// -------------------------------------------------------------------------

/// Whether message `msg` is a telepathic tile's (they open in their own
/// window style).
fn isTile(msg: u16) bool {
    return std.mem.indexOfScalar(u16, &kTiles, msg) != null;
}

/// Whether prose() has something for message `msg`.
pub fn covers(msg: u16) bool {
    const c = current() orelse return false;
    if (c.er) |*t| return t.get(msg) != null;
    return c.hints.get(msg) != null or msg == kMsgSahasrahlaCourage or msg == kMsgBombShop;
}

const testing = std.testing;
const fill = @import("fill.zig");

/// Every way the hint for `loc` can be said.
fn couldSay(text: []const u8, placed: *const Placed, loc: Loc) bool {
    const it = placed[@backingInt(loc)] orelse return false;
    var buf: [kMaxText]u8 = undefined;
    for (itemNames(it)) |name| for (locationNames(loc)) |where| {
        const s = capitalize(std.fmt.bufPrint(&buf, "{s} {s}", .{ name, where }) catch continue);
        if (std.mem.eql(u8, s, text)) return true;
    };
    return false;
}

/// Every way a pair of kNuisances can be said together.
fn couldSayPair(text: []const u8, placed: *const Placed, pair: []const Loc) bool {
    const a = placed[@backingInt(pair[0])] orelse return false;
    const b = placed[@backingInt(pair[1])] orelse return false;
    var buf: [kMaxText]u8 = undefined;
    for (itemNames(a)) |na| for (itemNames(b)) |nb| {
        const s = capitalize(std.fmt.bufPrint(&buf, "{s} and {s} {s}", .{ na, nb, locationNames(pair[0])[0] }) catch continue);
        if (std.mem.eql(u8, s, text)) return true;
    };
    return false;
}

fn isJoke(text: []const u8) bool {
    for (kJokes) |j| if (std.mem.eql(u8, j, text)) return true;
    return false;
}

test "every tile says something, the same every time for a seed" {
    var seed: u64 = 1;
    while (seed <= 20) : (seed += 1) {
        const w = try fill.generate(seed, .{});
        var a: Hints = undefined;
        var b: Hints = undefined;
        generate(seed, w.cfg, &w.placed, &a);
        generate(seed, w.cfg, &w.placed, &b);
        for (kTiles) |m| try testing.expectEqualStrings(a.get(m) orelse return error.NoHint, b.get(m).?);
    }
}

test "a hint says what's where, the boots are always hinted, and the rest are jokes" {
    var seed: u64 = 1;
    var jokes: usize = 0;
    var hints: usize = 0;
    while (seed <= 30) : (seed += 1) {
        const w = try fill.generate(seed, .{});
        var h: Hints = undefined;
        generate(seed, w.cfg, &w.placed, &h);
        var boots: ?Loc = null;
        for (std.enums.values(Loc)) |l| {
            if (w.placed[@backingInt(l)] == .pegasus_boots) boots = l;
        }
        var boots_hinted = false;
        tiles: for (kTiles) |m| {
            const text = h.get(m).?;
            if (isJoke(text)) {
                jokes += 1;
                continue;
            }
            hints += 1;
            if (couldSay(text, &w.placed, boots.?)) boots_hinted = true;
            for (std.enums.values(Loc)) |l| {
                if (Gen.hintable(l) and couldSay(text, &w.placed, l)) continue :tiles;
            }
            for (kNuisances) |group| {
                if (group.len == 2 and couldSayPair(text, &w.placed, group)) continue :tiles;
            }
            std.debug.print("seed {d}: '{s}' says nothing true\n", .{ seed, text });
            return error.FalseHint;
        }
        try testing.expect(boots_hinted);
    }
    // Most tiles hint; a few tell jokes.
    try testing.expect(hints > jokes and jokes > 0);
}

test "the seed picks the hints" {
    const w = try fill.generate(5, .{});
    var a: Hints = undefined;
    var b: Hints = undefined;
    generate(5, w.cfg, &w.placed, &a);
    generate(6, w.cfg, &w.placed, &b);
    var same: usize = 0;
    for (kTiles) |m| {
        if (std.mem.eql(u8, a.get(m).?, b.get(m).?)) same += 1;
    }
    try testing.expect(same < kTiles.len);
}

test "the prize lines name the dungeons the prizes are in" {
    var placed: Placed = @splat(null);
    placed[@backingInt(Loc.skull_woods_prize)] = .pendant_of_courage;
    placed[@backingInt(Loc.eastern_palace_prize)] = .crystal5;
    placed[@backingInt(Loc.misery_mire_prize)] = .crystal6;
    var buf: [400]u8 = undefined;
    const courage = prizeLine(&placed, kMsgSahasrahlaCourage, &buf).?;
    try testing.expectEqualStrings("Want something\nfor free? Go\nearn the green\npendant in\nSkull Woods\nand I'll give\nyou something.", courage);
    try testing.expectEqual([2]?u8{ 8, null }, reveals(&placed, kMsgSahasrahlaCourage));
    try testing.expectEqual([2]?u8{ 2, 7 }, reveals(&placed, kMsgBombShop));
    try testing.expectEqual([2]?u8{ null, null }, reveals(&placed, kTiles[0]));
    const bombs = prizeLine(&placed, kMsgBombShop, &buf).?;
    try testing.expectEqualStrings("bring me the\ncrystals from\nEastern Palace\nand\nMisery Mire\nso I can make\na big bomb!", bombs);
    try testing.expect(prizeLine(&placed, 0x34, &buf) == null);
}

test "while playing: hints when they're on, the game's own tiles when they're off" {
    var buf: [400]u8 = undefined;
    try testing.expect(game.start(9, .{}));
    try testing.expect(std.mem.startsWith(u8, prose(kTiles[0], &buf).?, "[Window 02]"));
    try testing.expect(prose(kMsgSahasrahlaCourage, &buf) != null);
    try testing.expect(game.start(9, .{ .hints = false }));
    try testing.expect(prose(kTiles[0], &buf) == null);
    try testing.expect(!covers(kTiles[0]));
    try testing.expect(prose(kMsgSahasrahlaCourage, &buf) != null);
    game.stop();
    try testing.expect(prose(kMsgSahasrahlaCourage, &buf) == null);
}

// Generated from VT's resources/lang/en/hint.php: the names an item goes
// by in a hint, by the Item tag VT's raw name becomes.
const kItemNames = [_]Named{
    .{ .tag = "nothing", .names = &.{"Who knows"} },
    .{ .tag = "uncle_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "l1_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "l1_sword_and_shield", .names = &.{"Something Sharp"} },
    .{ .tag = "l2_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "master_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "l3_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "l4_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "blue_shield", .names = &.{"a Shield"} },
    .{ .tag = "red_shield", .names = &.{"a Shield"} },
    .{ .tag = "mirror_shield", .names = &.{"a Shield"} },
    .{ .tag = "fire_rod", .names = &.{ "the Fire Rod", "a unique item" } },
    .{ .tag = "ice_rod", .names = &.{ "the Ice Rod", "a unique item" } },
    .{ .tag = "hammer", .names = &.{ "the Hammer", "a unique item" } },
    .{ .tag = "hookshot", .names = &.{ "the Hookshot", "a unique item" } },
    .{ .tag = "bow", .names = &.{ "the Bow", "a unique item" } },
    .{ .tag = "boomerang", .names = &.{ "the Best Boomerang", "a unique item" } },
    .{ .tag = "powder", .names = &.{ "the Magic Powder", "a unique item" } },
    .{ .tag = "bee", .names = &.{"a Beetor"} },
    .{ .tag = "bombos", .names = &.{ "Bombos", "a unique item" } },
    .{ .tag = "ether", .names = &.{ "Ether", "a unique item" } },
    .{ .tag = "quake", .names = &.{ "Quake", "a unique item" } },
    .{ .tag = "lamp", .names = &.{ "the Lamp", "a unique item" } },
    .{ .tag = "shovel", .names = &.{ "a Shovel", "a unique item" } },
    .{ .tag = "ocarina_inactive", .names = &.{ "the Flute", "a unique item" } },
    .{ .tag = "cane_of_somaria", .names = &.{ "the Cane Of Somaria", "a unique item" } },
    .{ .tag = "bottle", .names = &.{"a Bottle"} },
    .{ .tag = "piece_of_heart", .names = &.{"a Piece Of Heart"} },
    .{ .tag = "cane_of_byrna", .names = &.{ "the Cane Of Byrna", "a unique item" } },
    .{ .tag = "cape", .names = &.{ "the Magic Cape", "a unique item" } },
    .{ .tag = "magic_mirror", .names = &.{ "the Magic Mirror", "a unique item" } },
    .{ .tag = "power_glove", .names = &.{ "the Power Glove", "a unique item" } },
    .{ .tag = "titans_mitt", .names = &.{ "the Titans Mitt", "a unique item" } },
    .{ .tag = "book_of_mudora", .names = &.{ "the Book Of Mudora", "a unique item" } },
    .{ .tag = "flippers", .names = &.{ "the Flippers", "a unique item" } },
    .{ .tag = "moon_pearl", .names = &.{ "the Moon Pearl", "a unique item" } },
    .{ .tag = "bug_catching_net", .names = &.{ "the Bug Catching Net", "a unique item" } },
    .{ .tag = "blue_mail", .names = &.{"Armor"} },
    .{ .tag = "red_mail", .names = &.{"Armor"} },
    .{ .tag = "key", .names = &.{"a Key"} },
    .{ .tag = "compass", .names = &.{"a Compass"} },
    .{ .tag = "heart_container_no_animation", .names = &.{"a Heart Container"} },
    .{ .tag = "bomb", .names = &.{"some Bombs"} },
    .{ .tag = "three_bombs", .names = &.{"some Bombs"} },
    .{ .tag = "mushroom", .names = &.{ "the Mushroom", "a unique item" } },
    .{ .tag = "red_boomerang", .names = &.{ "a Boomerang", "a unique item" } },
    .{ .tag = "bottle_with_red_potion", .names = &.{"a Bottle"} },
    .{ .tag = "bottle_with_green_potion", .names = &.{"a Bottle"} },
    .{ .tag = "bottle_with_blue_potion", .names = &.{"a Bottle"} },
    .{ .tag = "red_potion", .names = &.{"a Potion"} },
    .{ .tag = "green_potion", .names = &.{"a Potion"} },
    .{ .tag = "blue_potion", .names = &.{"a Potion"} },
    .{ .tag = "ten_bombs", .names = &.{"some Bombs"} },
    .{ .tag = "big_key", .names = &.{"a Big Key"} },
    .{ .tag = "map", .names = &.{"a Map"} },
    .{ .tag = "one_rupee", .names = &.{"some cash"} },
    .{ .tag = "five_rupees", .names = &.{"some cash"} },
    .{ .tag = "twenty_rupees", .names = &.{"some cash"} },
    .{ .tag = "pendant_of_courage", .names = &.{"a pendant"} },
    .{ .tag = "pendant_of_wisdom", .names = &.{"a pendant"} },
    .{ .tag = "pendant_of_power", .names = &.{"a pendant"} },
    .{ .tag = "bow_and_arrows", .names = &.{ "the Bow", "a unique item" } },
    .{ .tag = "bow_and_silver_arrows", .names = &.{ "the Bow", "a unique item" } },
    .{ .tag = "bottle_with_bee", .names = &.{"a Bottle"} },
    .{ .tag = "bottle_with_fairy", .names = &.{"a Bottle"} },
    .{ .tag = "boss_heart_container", .names = &.{"a Heart Container"} },
    .{ .tag = "heart_container", .names = &.{"the Heart Container"} },
    .{ .tag = "one_hundred_rupees", .names = &.{"some cash"} },
    .{ .tag = "fifty_rupees", .names = &.{"some cash"} },
    .{ .tag = "heart", .names = &.{"a Small Heart"} },
    .{ .tag = "arrow", .names = &.{ "the Single Arrow", "a unique item" } },
    .{ .tag = "ten_arrows", .names = &.{"some Arrows"} },
    .{ .tag = "small_magic", .names = &.{"Small Magic"} },
    .{ .tag = "three_hundred_rupees", .names = &.{"some cash"} },
    .{ .tag = "twenty_rupees2", .names = &.{"some cash"} },
    .{ .tag = "bottle_with_gold_bee", .names = &.{"a Bottle"} },
    .{ .tag = "ocarina_active", .names = &.{ "the Flute", "a unique item" } },
    .{ .tag = "pegasus_boots", .names = &.{ "the Boots", "a unique item" } },
    .{ .tag = "bomb_upgrade5", .names = &.{"a bomb bag"} },
    .{ .tag = "bomb_upgrade10", .names = &.{"a bomb bag"} },
    .{ .tag = "bomb_upgrade50", .names = &.{"a bomb bag"} },
    .{ .tag = "arrow_upgrade5", .names = &.{"a larger quiver"} },
    .{ .tag = "arrow_upgrade10", .names = &.{"a larger quiver"} },
    .{ .tag = "arrow_upgrade70", .names = &.{"a larger quiver"} },
    .{ .tag = "half_magic", .names = &.{ "Half Magic", "a unique item" } },
    .{ .tag = "quarter_magic", .names = &.{ "Quarter Magic", "a unique item" } },
    .{ .tag = "programmable1", .names = &.{"Something"} },
    .{ .tag = "programmable2", .names = &.{"Something"} },
    .{ .tag = "programmable3", .names = &.{"Something"} },
    .{ .tag = "silver_arrow_upgrade", .names = &.{ "Silver Arrows", "a unique item" } },
    .{ .tag = "rupoor", .names = &.{"some Cash"} },
    .{ .tag = "red_clock", .names = &.{"a Clock"} },
    .{ .tag = "blue_clock", .names = &.{"a Clock"} },
    .{ .tag = "green_clock", .names = &.{"a Clock"} },
    .{ .tag = "progressive_sword", .names = &.{"Something Sharp"} },
    .{ .tag = "progressive_shield", .names = &.{"a Shield"} },
    .{ .tag = "progressive_armor", .names = &.{"Armor"} },
    .{ .tag = "progressive_glove", .names = &.{ "a Glove", "a unique item" } },
    .{ .tag = "single_rng", .names = &.{"Something"} },
    .{ .tag = "multi_rng", .names = &.{"Something"} },
    .{ .tag = "progressive_bow", .names = &.{ "a Bow", "a unique item" } },
    .{ .tag = "progressive_bow_alternate", .names = &.{ "a Bow", "a unique item" } },
    .{ .tag = "triforce", .names = &.{"the Triforce"} },
    .{ .tag = "power_star", .names = &.{"a Power Star"} },
    .{ .tag = "triforce_piece", .names = &.{"a Triforce Piece"} },
    .{ .tag = "map_lw", .names = &.{"a map"} },
    .{ .tag = "map_dw", .names = &.{"a map"} },
    .{ .tag = "map_a2", .names = &.{"a map"} },
    .{ .tag = "map_d7", .names = &.{"a map"} },
    .{ .tag = "map_d4", .names = &.{"a map"} },
    .{ .tag = "map_p3", .names = &.{"a map"} },
    .{ .tag = "map_d5", .names = &.{"a map"} },
    .{ .tag = "map_d3", .names = &.{"a map"} },
    .{ .tag = "map_d6", .names = &.{"a map"} },
    .{ .tag = "map_d1", .names = &.{"a map"} },
    .{ .tag = "map_d2", .names = &.{"a map"} },
    .{ .tag = "map_a1", .names = &.{"a map"} },
    .{ .tag = "map_p2", .names = &.{"a map"} },
    .{ .tag = "map_p1", .names = &.{"a map"} },
    .{ .tag = "map_h1", .names = &.{"a map"} },
    .{ .tag = "map_h2", .names = &.{"a map"} },
    .{ .tag = "compass_a2", .names = &.{"a compass"} },
    .{ .tag = "compass_d7", .names = &.{"a compass"} },
    .{ .tag = "compass_d4", .names = &.{"a compass"} },
    .{ .tag = "compass_p3", .names = &.{"a compass"} },
    .{ .tag = "compass_d5", .names = &.{"a compass"} },
    .{ .tag = "compass_d3", .names = &.{"a compass"} },
    .{ .tag = "compass_d6", .names = &.{"a compass"} },
    .{ .tag = "compass_d1", .names = &.{"a compass"} },
    .{ .tag = "compass_d2", .names = &.{"a compass"} },
    .{ .tag = "compass_a1", .names = &.{"a compass"} },
    .{ .tag = "compass_p2", .names = &.{"a compass"} },
    .{ .tag = "compass_p1", .names = &.{"a compass"} },
    .{ .tag = "compass_h1", .names = &.{"a compass"} },
    .{ .tag = "compass_h2", .names = &.{"a compass"} },
    .{ .tag = "big_key_a2", .names = &.{"the Big Key of evils bane"} },
    .{ .tag = "big_key_d7", .names = &.{"the Turtle Rock Big Key"} },
    .{ .tag = "big_key_d4", .names = &.{"the Thieves Town Big Key"} },
    .{ .tag = "big_key_p3", .names = &.{"the Tower of Hera Big Key"} },
    .{ .tag = "big_key_d5", .names = &.{"the Ice Palace Big Key"} },
    .{ .tag = "big_key_d3", .names = &.{"the Skull Woods Big Key"} },
    .{ .tag = "big_key_d6", .names = &.{"the Misery Mire Big Key"} },
    .{ .tag = "big_key_d1", .names = &.{"the Palace of Darkness Big Key"} },
    .{ .tag = "big_key_d2", .names = &.{"the Swamp Palace Big Key"} },
    .{ .tag = "big_key_a1", .names = &.{"the Agahnims Tower Big Key"} },
    .{ .tag = "big_key_p2", .names = &.{"the Desert Palace Big Key"} },
    .{ .tag = "big_key_p1", .names = &.{"the Eastern Palace Big Key"} },
    .{ .tag = "big_key_h1", .names = &.{"the Hyrule Castle Big Key"} },
    .{ .tag = "big_key_h2", .names = &.{"the Sewers Big Key"} },
    .{ .tag = "key_h2", .names = &.{"a Sewers Key"} },
    .{ .tag = "key_h1", .names = &.{"a Hyrule Castle Key"} },
    .{ .tag = "key_p1", .names = &.{"a Eastern Palace Key"} },
    .{ .tag = "key_p2", .names = &.{"a Desert Palace Key"} },
    .{ .tag = "key_a1", .names = &.{"a Agahnims Tower Key"} },
    .{ .tag = "key_d2", .names = &.{"a Swamp Palace Key"} },
    .{ .tag = "key_d1", .names = &.{"a Palace of Darkness Key"} },
    .{ .tag = "key_d6", .names = &.{"a Misery Mire Key"} },
    .{ .tag = "key_d3", .names = &.{"a Skull Woods Key"} },
    .{ .tag = "key_d5", .names = &.{"a Ice Palace Key"} },
    .{ .tag = "key_p3", .names = &.{"a Tower of Hera Key"} },
    .{ .tag = "key_d4", .names = &.{"a Thieves Town Key"} },
    .{ .tag = "key_d7", .names = &.{"a Turtle Rock Key"} },
    .{ .tag = "key_a2", .names = &.{"a Ganons Tower Key"} },
    .{ .tag = "key_gk", .names = &.{"a Generic Key"} },
    .{ .tag = "crystal1", .names = &.{"Crystal 1"} },
    .{ .tag = "crystal2", .names = &.{"Crystal 2"} },
    .{ .tag = "crystal3", .names = &.{"Crystal 3"} },
    .{ .tag = "crystal4", .names = &.{"Crystal 4"} },
    .{ .tag = "crystal5", .names = &.{"Crystal 5"} },
    .{ .tag = "crystal6", .names = &.{"Crystal 6"} },
    .{ .tag = "crystal7", .names = &.{"Crystal 7"} },
    .{ .tag = "rescue_zelda", .names = &.{"Rescue Zelda"} },
    .{ .tag = "defeat_agahnim", .names = &.{"Defeat Agahnim"} },
    .{ .tag = "big_red_bomb", .names = &.{"Big Red Bomb"} },
    .{ .tag = "defeat_agahnim2", .names = &.{"Defeat Agahnim 2"} },
    .{ .tag = "defeat_ganon", .names = &.{"Defeat Ganon"} },
    .{ .tag = "lanmolas", .names = &.{"Lanmolas"} },
    .{ .tag = "moldorm", .names = &.{"Moldorm"} },
    .{ .tag = "arrghus", .names = &.{"Arrghus"} },
    .{ .tag = "mothula", .names = &.{"Mothula"} },
    .{ .tag = "blind", .names = &.{"Blind"} },
    .{ .tag = "kholdstare", .names = &.{"Kholdstare"} },
    .{ .tag = "vitreous", .names = &.{"Vitreous"} },
    .{ .tag = "trinexx", .names = &.{"Trinexx"} },
    .{ .tag = "agahnim", .names = &.{"Agahnim"} },
    .{ .tag = "ganon", .names = &.{"Ganon"} },
};

// And what a location is said to be, by its name.
const kLocationNames = [_]Named{
    .{ .tag = "Sahasrahla's Hut - Left", .names = &.{"is in a sages closet"} },
    .{ .tag = "Sahasrahla's Hut - Middle", .names = &.{"is in a sages closet"} },
    .{ .tag = "Sahasrahla's Hut - Right", .names = &.{"is in a sages closet"} },
    .{ .tag = "Sahasrahla", .names = &.{ "requires a green pendant", "is held by the Kakariko village elder", "held by someone friendly" } },
    .{ .tag = "King Zora", .names = &.{ "is held with a grumpy fish", "is under water", "is held with the fishes", "can be bought", "held by someone friendly" } },
    .{ .tag = "Potion Shop", .names = &.{ "is with the witch", "requires the mushroom" } },
    .{ .tag = "Zora's Ledge", .names = &.{"is in plain sight"} },
    .{ .tag = "Waterfall Fairy - Left", .names = &.{ "awaits in the waterfall", "is with a great fairy", "is under water" } },
    .{ .tag = "Waterfall Fairy - Right", .names = &.{ "awaits in the waterfall", "is with a great fairy", "is under water" } },
    .{ .tag = "Master Sword Pedestal", .names = &.{ "requires three pendants", "is in the lost woods" } },
    .{ .tag = "King's Tomb", .names = &.{ "sleeps in the Tomb", "requires the boots" } },
    .{ .tag = "Kakariko Tavern", .names = &.{"is in Kakariko Tavern"} },
    .{ .tag = "Chicken House", .names = &.{ "is with the Chickens", "requires a bomb" } },
    .{ .tag = "Kakariko Well - Top", .names = &.{ "is in Kakariko Well", "requires a bomb" } },
    .{ .tag = "Kakariko Well - Left", .names = &.{"is in Kakariko Well"} },
    .{ .tag = "Kakariko Well - Middle", .names = &.{"is in Kakariko Well"} },
    .{ .tag = "Kakariko Well - Right", .names = &.{"is in Kakariko Well"} },
    .{ .tag = "Kakariko Well - Bottom", .names = &.{"is in Kakariko Well"} },
    .{ .tag = "Blind's Hideout - Top", .names = &.{ "is in Blind's Hideout", "requires a bomb" } },
    .{ .tag = "Blind's Hideout - Left", .names = &.{"is in Blind's Hideout"} },
    .{ .tag = "Blind's Hideout - Right", .names = &.{"is in Blind's Hideout"} },
    .{ .tag = "Blind's Hideout - Far Left", .names = &.{"is in Blind's Hideout"} },
    .{ .tag = "Blind's Hideout - Far Right", .names = &.{"is in Blind's Hideout"} },
    .{ .tag = "Pegasus Rocks", .names = &.{ "is under some Rocks", "requires the boots" } },
    .{ .tag = "Bottle Merchant", .names = &.{ "can be bought", "held by someone friendly" } },
    .{ .tag = "Magic Bat", .names = &.{ "is with Magic Bat", "held by someone friendly" } },
    .{ .tag = "Sick Kid", .names = &.{ "is with Sick Kid", "requires a bottle", "held by someone friendly" } },
    .{ .tag = "Lost Woods Hideout", .names = &.{"is in the Lost Woods"} },
    .{ .tag = "Lumberjack Tree", .names = &.{ "is in plain sight", "requires the boots" } },
    .{ .tag = "Graveyard Ledge", .names = &.{ "is above the poes", "requires a bomb" } },
    .{ .tag = "Mushroom", .names = &.{ "is in the Lost Woods", "is in plain sight" } },
    .{ .tag = "Floodgate Chest", .names = &.{"is near a water switch"} },
    .{ .tag = "Link's House", .names = &.{"is in your House, numpty"} },
    .{ .tag = "Aginah's Cave", .names = &.{ "is with a hermit", "requires a bomb" } },
    .{ .tag = "Mini Moldorm Cave - Far Left", .names = &.{ "is in Mini Moldorm Cave", "requires a bomb" } },
    .{ .tag = "Mini Moldorm Cave - Left", .names = &.{ "is in Mini Moldorm Cave", "requires a bomb" } },
    .{ .tag = "Mini Moldorm Cave - Right", .names = &.{ "is in Mini Moldorm Cave", "requires a bomb" } },
    .{ .tag = "Mini Moldorm Cave - Far Right", .names = &.{ "is in Mini Moldorm Cave", "requires a bomb" } },
    .{ .tag = "Ice Rod Cave", .names = &.{ "is in a cold Cave", "requires a bomb" } },
    .{ .tag = "Hobo", .names = &.{ "is under a bridge", "held by someone friendly" } },
    .{ .tag = "Bombos Tablet", .names = &.{ "is on a Tablet", "requires the book" } },
    .{ .tag = "Cave 45", .names = &.{"is near the haunted grove"} },
    .{ .tag = "Checkerboard Cave", .names = &.{ "is under a rock in the desert", "requires a glove" } },
    .{ .tag = "Mini Moldorm Cave - NPC", .names = &.{ "is in Mini Moldorm Cave", "requires a bomb", "held by someone friendly" } },
    .{ .tag = "Library", .names = &.{ "is in plain sight", "requires the boots" } },
    .{ .tag = "Maze Race", .names = &.{"is in plain sight"} },
    .{ .tag = "Desert Ledge", .names = &.{"is in plain sight"} },
    .{ .tag = "Lake Hylia Island", .names = &.{"is in plain sight"} },
    .{ .tag = "Sunken Treasure", .names = &.{"is under water"} },
    .{ .tag = "Flute Spot", .names = &.{ "can be dug up", "requires the shovel" } },
    .{ .tag = "Sanctuary", .names = &.{"is in the Sanctuary"} },
    .{ .tag = "Sewers - Secret Room - Left", .names = &.{"is in the Sewers"} },
    .{ .tag = "Sewers - Secret Room - Middle", .names = &.{"is in the Sewers"} },
    .{ .tag = "Sewers - Secret Room - Right", .names = &.{"is in the Sewers"} },
    .{ .tag = "Sewers - Dark Cross", .names = &.{ "is in the Sewers", "is in the dark" } },
    .{ .tag = "Hyrule Castle - Boomerang Chest", .names = &.{"is in the Castle"} },
    .{ .tag = "Hyrule Castle - Map Chest", .names = &.{"is in the Castle"} },
    .{ .tag = "Hyrule Castle - Zelda's Cell", .names = &.{"is in the Castle"} },
    .{ .tag = "Link's Uncle", .names = &.{ "is on your Uncle", "held by someone friendly" } },
    .{ .tag = "Secret Passage", .names = &.{"is near your Uncle"} },
    .{ .tag = "Zelda", .names = &.{"Zelda"} },
    .{ .tag = "Eastern Palace - Compass Chest", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Eastern Palace - Big Chest", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Eastern Palace - Cannonball Chest", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Eastern Palace - Big Key Chest", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Eastern Palace - Map Chest", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Eastern Palace - Boss", .names = &.{ "is in Eastern Palace", "is on a boss" } },
    .{ .tag = "Eastern Palace - Prize", .names = &.{"is in Eastern Palace"} },
    .{ .tag = "Desert Palace - Big Chest", .names = &.{"is in Desert Palace"} },
    .{ .tag = "Desert Palace - Map Chest", .names = &.{"is in Desert Palace"} },
    .{ .tag = "Desert Palace - Torch", .names = &.{ "is in Desert Palace", "is in plain sight", "requires the boots" } },
    .{ .tag = "Desert Palace - Big Key Chest", .names = &.{"is in Desert Palace"} },
    .{ .tag = "Desert Palace - Compass Chest", .names = &.{"is in Desert Palace"} },
    .{ .tag = "Desert Palace - Boss", .names = &.{ "is in Desert Palace", "is on a boss" } },
    .{ .tag = "Desert Palace - Prize", .names = &.{"is in Desert Palace"} },
    .{ .tag = "Old Man", .names = &.{ "is held by an Old Man", "is in the dark", "held by someone friendly" } },
    .{ .tag = "Spectacle Rock Cave", .names = &.{ "is in Spectacle Rock", "is in plain sight" } },
    .{ .tag = "Ether Tablet", .names = &.{ "is on a Tablet", "requires the book" } },
    .{ .tag = "Spectacle Rock", .names = &.{ "is on Spectacle Rock", "is in plain sight" } },
    .{ .tag = "Spiral Cave", .names = &.{"is in Spiral Cave"} },
    .{ .tag = "Mimic Cave", .names = &.{ "is in Mimic Cave", "requires the hammer" } },
    .{ .tag = "Paradox Cave Lower - Far Left", .names = &.{"is in Paradox Cave"} },
    .{ .tag = "Paradox Cave Lower - Left", .names = &.{"is in Paradox Cave"} },
    .{ .tag = "Paradox Cave Lower - Right", .names = &.{"is in Paradox Cave"} },
    .{ .tag = "Paradox Cave Lower - Far Right", .names = &.{"is in Paradox Cave"} },
    .{ .tag = "Paradox Cave Lower - Middle", .names = &.{"is in Paradox Cave"} },
    .{ .tag = "Paradox Cave Upper - Left", .names = &.{ "is in Paradox Cave", "requires a bomb" } },
    .{ .tag = "Paradox Cave Upper - Right", .names = &.{ "is in Paradox Cave", "requires a bomb" } },
    .{ .tag = "Floating Island", .names = &.{ "is on Floating Island", "is in plain sight" } },
    .{ .tag = "Tower of Hera - Big Key Chest", .names = &.{ "is in Tower of Hera", "needs fire in Tower of Hera" } },
    .{ .tag = "Tower of Hera - Basement Cage", .names = &.{ "is in Tower of Hera", "is in plain sight" } },
    .{ .tag = "Tower of Hera - Map Chest", .names = &.{"is in Tower of Hera"} },
    .{ .tag = "Tower of Hera - Compass Chest", .names = &.{"is in Tower of Hera"} },
    .{ .tag = "Tower of Hera - Big Chest", .names = &.{"is in Tower of Hera"} },
    .{ .tag = "Tower of Hera - Boss", .names = &.{ "is in Tower of Hera", "is on a boss" } },
    .{ .tag = "Tower of Hera - Prize", .names = &.{"is in Tower of Hera"} },
    .{ .tag = "Castle Tower - Room 03", .names = &.{"is in Castle Tower"} },
    .{ .tag = "Castle Tower - Dark Maze", .names = &.{ "is in Castle Tower", "is in the dark" } },
    .{ .tag = "Agahnim", .names = &.{"Agahnim"} },
    .{ .tag = "Superbunny Cave - Top", .names = &.{"is in Superbunny Cave"} },
    .{ .tag = "Superbunny Cave - Bottom", .names = &.{"is in Superbunny Cave"} },
    .{ .tag = "Hookshot Cave - Top Right", .names = &.{ "is in Hookshot Cave", "requires the hookshot", "requires a glove" } },
    .{ .tag = "Hookshot Cave - Top Left", .names = &.{ "is in Hookshot Cave", "requires the hookshot", "requires a glove" } },
    .{ .tag = "Hookshot Cave - Bottom Left", .names = &.{ "is in Hookshot Cave", "requires the hookshot", "requires a glove" } },
    .{ .tag = "Hookshot Cave - Bottom Right", .names = &.{ "is in Hookshot Cave", "requires a glove" } },
    .{ .tag = "Spike Cave", .names = &.{ "is in the Spike Cave", "requires the hammer", "requires a glove" } },
    .{ .tag = "Catfish", .names = &.{ "is held with a grumpy fish", "is under water", "is held with the fishes", "held by someone friendly" } },
    .{ .tag = "Pyramid", .names = &.{"is in plain sight"} },
    .{ .tag = "Pyramid Fairy - Sword", .names = &.{ "requires a big red bomb", "is with a great fairy" } },
    .{ .tag = "Pyramid Fairy - Bow", .names = &.{ "requires a big red bomb", "is with a great fairy" } },
    .{ .tag = "Ganon", .names = &.{"Ganon"} },
    .{ .tag = "Pyramid Fairy - Left", .names = &.{ "requires a big red bomb", "is with a great fairy" } },
    .{ .tag = "Pyramid Fairy - Right", .names = &.{ "requires a big red bomb", "is with a great fairy" } },
    .{ .tag = "Brewery", .names = &.{ "is in the dark village", "requires a bomb" } },
    .{ .tag = "C-Shaped House", .names = &.{"is in the dark village"} },
    .{ .tag = "Chest Game", .names = &.{"is in the dark village"} },
    .{ .tag = "Hammer Pegs", .names = &.{ "is under a stump", "requires the Hammer" } },
    .{ .tag = "Bumper Cave", .names = &.{ "requires the cape", "is in plain sight" } },
    .{ .tag = "Blacksmith", .names = &.{ "can be forged", "held by someone friendly" } },
    .{ .tag = "Purple Chest", .names = &.{"in a chest requiring a specialist to unlock"} },
    .{ .tag = "Hype Cave - Top", .names = &.{ "is in the Hype cave", "requires a bomb" } },
    .{ .tag = "Hype Cave - Middle Right", .names = &.{ "is in the Hype cave", "requires a bomb" } },
    .{ .tag = "Hype Cave - Middle Left", .names = &.{ "is in the Hype cave", "requires a bomb" } },
    .{ .tag = "Hype Cave - Bottom", .names = &.{ "is in the Hype cave", "requires a bomb" } },
    .{ .tag = "Stumpy", .names = &.{ "can be found on a stump", "held by someone friendly" } },
    .{ .tag = "Hype Cave - NPC", .names = &.{ "is in the Hype cave", "requires a bomb", "held by someone friendly" } },
    .{ .tag = "Digging Game", .names = &.{"can be dug up"} },
    .{ .tag = "Mire Shed - Left", .names = &.{"is near Misery Mire"} },
    .{ .tag = "Mire Shed - Right", .names = &.{"is near Misery Mire"} },
    .{ .tag = "Palace of Darkness - Shooter Room", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Big Key Chest", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - The Arena - Ledge", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - The Arena - Bridge", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Stalfos Basement", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Map Chest", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Big Chest", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Compass Chest", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Harmless Hellway", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Palace of Darkness - Dark Basement - Left", .names = &.{ "is in Palace of Darkness", "is in the dark" } },
    .{ .tag = "Palace of Darkness - Dark Basement - Right", .names = &.{ "is in Palace of Darkness", "is in the dark" } },
    .{ .tag = "Palace of Darkness - Dark Maze - Top", .names = &.{ "is in Palace of Darkness", "is in the dark" } },
    .{ .tag = "Palace of Darkness - Dark Maze - Bottom", .names = &.{ "is in Palace of Darkness", "is in the dark" } },
    .{ .tag = "Palace of Darkness - Boss", .names = &.{ "is in Palace of Darkness", "requires the Hammer", "requires the bow", "is on a boss" } },
    .{ .tag = "Palace of Darkness - Prize", .names = &.{"is in Palace of Darkness"} },
    .{ .tag = "Swamp Palace - Entrance", .names = &.{"is in Swamp Palace"} },
    .{ .tag = "Swamp Palace - Big Chest", .names = &.{ "is in Swamp Palace", "is in the Big Chest Swamp Palace", "requires the Hammer" } },
    .{ .tag = "Swamp Palace - Big Key Chest", .names = &.{ "is in Swamp Palace", "is in western wing of Swamp Palace", "requires the Hammer" } },
    .{ .tag = "Swamp Palace - Map Chest", .names = &.{ "is in Swamp Palace", "requires a bomb" } },
    .{ .tag = "Swamp Palace - West Chest", .names = &.{ "is in Swamp Palace", "is in western wing of Swamp Palace", "requires the Hammer" } },
    .{ .tag = "Swamp Palace - Compass Chest", .names = &.{ "is in Swamp Palace", "requires the Hammer" } },
    .{ .tag = "Swamp Palace - Flooded Room - Left", .names = &.{ "is in Swamp Palace", "requires the hookshot", "requires the Hammer", "is under water" } },
    .{ .tag = "Swamp Palace - Flooded Room - Right", .names = &.{ "is in Swamp Palace", "requires the hookshot", "requires the Hammer", "is under water" } },
    .{ .tag = "Swamp Palace - Waterfall Room", .names = &.{ "is in Swamp Palace", "requires the hookshot", "requires the Hammer" } },
    .{ .tag = "Swamp Palace - Boss", .names = &.{ "is in Swamp Palace", "requires the hookshot", "requires the Hammer", "is on a boss" } },
    .{ .tag = "Swamp Palace - Prize", .names = &.{"is in Swamp Palace"} },
    .{ .tag = "Skull Woods - Big Chest", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Big Key Chest", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Compass Chest", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Map Chest", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Bridge Room", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Pot Prison", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Pinball Room", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Skull Woods - Boss", .names = &.{ "is in Skull Woods", "is on a boss" } },
    .{ .tag = "Skull Woods - Prize", .names = &.{"is in Skull Woods"} },
    .{ .tag = "Thieves' Town - Attic", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Big Key Chest", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Map Chest", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Compass Chest", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Ambush Chest", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Big Chest", .names = &.{ "is in Thieves' Town", "requires the Hammer" } },
    .{ .tag = "Thieves' Town - Blind's Cell", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Thieves' Town - Boss", .names = &.{ "is in Thieves' Town", "is on a boss" } },
    .{ .tag = "Thieves' Town - Prize", .names = &.{"is in Thieves' Town"} },
    .{ .tag = "Ice Palace - Big Key Chest", .names = &.{ "is in Ice Palace", "requires the Hammer", "requires a glove", "requires a bomb" } },
    .{ .tag = "Ice Palace - Compass Chest", .names = &.{"is in Ice Palace"} },
    .{ .tag = "Ice Palace - Map Chest", .names = &.{ "is in Ice Palace", "requires the Hammer", "requires a glove", "requires a bomb" } },
    .{ .tag = "Ice Palace - Spike Room", .names = &.{ "is in Ice Palace", "requires a bomb" } },
    .{ .tag = "Ice Palace - Freezor Chest", .names = &.{ "is in Ice Palace", "requires a bomb" } },
    .{ .tag = "Ice Palace - Iced T Room", .names = &.{ "is in Ice Palace", "requires a bomb" } },
    .{ .tag = "Ice Palace - Big Chest", .names = &.{ "is in Ice Palace", "requires a bomb" } },
    .{ .tag = "Ice Palace - Boss", .names = &.{ "is in Ice Palace", "requires the Hammer", "is on a boss", "requires a glove", "requires a bomb" } },
    .{ .tag = "Ice Palace - Prize", .names = &.{"is in Ice Palace"} },
    .{ .tag = "Misery Mire - Big Chest", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Misery Mire - Main Lobby", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Misery Mire - Big Key Chest", .names = &.{ "is in Misery Mire", "is fire locked in Misery Mire" } },
    .{ .tag = "Misery Mire - Compass Chest", .names = &.{ "is in Misery Mire", "is fire locked in Misery Mire" } },
    .{ .tag = "Misery Mire - Bridge Chest", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Misery Mire - Map Chest", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Misery Mire - Spike Chest", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Misery Mire - Boss", .names = &.{ "is in Misery Mire", "requires the cane of somaria", "is on a boss" } },
    .{ .tag = "Misery Mire - Prize", .names = &.{"is in Misery Mire"} },
    .{ .tag = "Turtle Rock - Chain Chomps", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Compass Chest", .names = &.{ "is in Turtle Rock", "requires the cane of somaria" } },
    .{ .tag = "Turtle Rock - Roller Room - Left", .names = &.{ "is in Turtle Rock", "requires the cane of somaria" } },
    .{ .tag = "Turtle Rock - Roller Room - Right", .names = &.{ "is in Turtle Rock", "requires the cane of somaria" } },
    .{ .tag = "Turtle Rock - Big Chest", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Big Key Chest", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Crystaroller Room", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Eye Bridge - Bottom Left", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Eye Bridge - Bottom Right", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Eye Bridge - Top Left", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Eye Bridge - Top Right", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Turtle Rock - Boss", .names = &.{ "is in Turtle Rock", "requires the cane of somaria", "is on a boss" } },
    .{ .tag = "Turtle Rock - Prize", .names = &.{"is in Turtle Rock"} },
    .{ .tag = "Ganon's Tower - Bob's Torch", .names = &.{ "is in Ganon's Tower", "is in plain sight", "requires the boots" } },
    .{ .tag = "Ganon's Tower - DMs Room - Top Left", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - DMs Room - Top Right", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - DMs Room - Bottom Left", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - DMs Room - Bottom Right", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Randomizer Room - Top Left", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires a bomb", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Randomizer Room - Top Right", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires a bomb", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Randomizer Room - Bottom Left", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires a bomb", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Randomizer Room - Bottom Right", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires a bomb", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Firesnake Room", .names = &.{ "is in Ganon's Tower", "requires the hammer", "requires the hookshot" } },
    .{ .tag = "Ganon's Tower - Map Chest", .names = &.{ "is in Ganon's Tower", "requires the hammer" } },
    .{ .tag = "Ganon's Tower - Big Chest", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Hope Room - Left", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Hope Room - Right", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Bob's Chest", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Tile Room", .names = &.{ "is in Ganon's Tower", "requires the cane of somaria" } },
    .{ .tag = "Ganon's Tower - Compass Room - Top Left", .names = &.{ "is in Ganon's Tower", "requires the cane of somaria" } },
    .{ .tag = "Ganon's Tower - Compass Room - Top Right", .names = &.{ "is in Ganon's Tower", "requires the cane of somaria" } },
    .{ .tag = "Ganon's Tower - Compass Room - Bottom Left", .names = &.{ "is in Ganon's Tower", "requires the cane of somaria" } },
    .{ .tag = "Ganon's Tower - Compass Room - Bottom Right", .names = &.{ "is in Ganon's Tower", "requires the cane of somaria" } },
    .{ .tag = "Ganon's Tower - Big Key Chest", .names = &.{ "is in Ganon's Tower", "requires a bomb" } },
    .{ .tag = "Ganon's Tower - Big Key Room - Left", .names = &.{ "is in Ganon's Tower", "requires a bomb" } },
    .{ .tag = "Ganon's Tower - Big Key Room - Right", .names = &.{ "is in Ganon's Tower", "requires a bomb" } },
    .{ .tag = "Ganon's Tower - Mini Helmasaur Room - Left", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Mini Helmasaur Room - Right", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Pre-Moldorm Chest", .names = &.{"is in Ganon's Tower"} },
    .{ .tag = "Ganon's Tower - Moldorm Chest", .names = &.{ "is in Ganon's Tower", "requires the hookshot" } },
    .{ .tag = "Agahnim 2", .names = &.{"Agahnim 2"} },
    .{ .tag = "Turtle Rock Medallion", .names = &.{ "is required to enter Turtle Rock", "am enters Turtle Rock" } },
    .{ .tag = "Misery Mire Medallion", .names = &.{"is required to enter Misery Mire"} },
    .{ .tag = "Waterfall Bottle", .names = &.{"Waterfall Bottle"} },
    .{ .tag = "Pyramid Bottle", .names = &.{"Pyramid Bottle"} },
};

// Generated from VT's strings/hint.txt: what a tile says when there's no
// hint left for it.
const kJokes = [_][]const u8{
    "It's a secret\nto everybody.\n>",
    "Dodongo\ndislikes\nsmoke.      >",
    "> Digdogger\nhates certain\nkind of sound.",
    "I bet you'd\nlike to have\nmore bombs. >",
    ">Secret power\nis said to be\nin the arrow.",
    "Aim at the\neyes of Gohma.\n>",
    "Grumble,\ngrumble[...]\n>",
    "10th enemy\nhas the bomb.\n>",
    "Go to the\nnext room.\n>",
    ">Thanks, [Name]\nYou're the\nhero of Hyrule",
    "There's always\nmoney in the\nBanana Stand>",
    "\nJust walk away\n>",
    "everybody is\nlooking for\nsomething   >",
    "Candy Is Dandy\nBut liquor\nIs quicker. >",
    "Spring Ball\nare behind\nRidley      >",
    "The gnome asks\nyou to guess\nhis name.   >",
    "I heard beans\non toast is a\ngreat meal. >",
    "> Sweetcorn\non pizza is a\ngreat choice.",
    "> race ROMs\ndon't have\nspoiler logs",
    "I bet a nice\ncup of tea\nwould help! >",
    "I bet you\nexpected help,\ndidn't you? >",
    "Learn to make\nplogues, easy\nand yummy!  >",
    "I don't know\nwhere it is\neither.  >",
    "A dog exists\nsomewhere. >",
    "If all else\nfails use\nfire.  >",
    "Items are\nrequired to\nwin.  >",
    "Did you try\nchecking\nvanilla?  >",
    "> If you find\nmy lunch,\ndon't eat it.",
    "Deadrocks are\nannoying.  >",
    "Mist Form\nis in the\nCatacombs.  >",
    "Maybe you\ncould hire a\ndetective?  >",
    ">  READ\nor the owl\nwill eat you.",
    "> Bunnies\nare cute.",
    "Pugs are the\nsuperior dog\nbreed.  >",
    "You are\nplaying\nALTTPR.    >",
    "Other randos\nexist too!\nTry some!  >",
    "The hobo's\nfire sheds\nno light.  >",
};
