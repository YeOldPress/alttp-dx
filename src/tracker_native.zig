//! The item tracker for the built-in randomizer (rando/game.zig), drawn by
//! tracker.zig and shown while a randomized file is being played, in the placement [Randomizer]'s
//! Tracker setting picks and T switches: over the game, in a window of its
//! own, or off. Its button (a controller trigger) brings it up over the
//! whole picture too, with the game paused under it.
//!
//! The tracker reads z3randomizer's save layout, and the game keeps its save
//! data at the same $7EF000, so most of it is already there: the inventory,
//! the room and overworld flags each spot sets (rando/npcs.zig and the rest
//! use z3randomizer's own bits for the spots the game has no flag for), the
//! tracking bits for the items that share a slot (rando/receipt.zig's track),
//! pendants, crystals and the dungeon items. Two counters z3randomizer keeps
//! that the game has no use for are worked out here from those flags each
//! frame and written where z3randomizer keeps them (fillCounters): the
//! items found ($7EF423) and the small keys found in each dungeon ($7EF4E0
//! on, by palace). What the seed says about itself for the counts and the
//! prizes (seed_info.Info, the way an alttpr.com seed's ROM says it) comes
//! from the placement (nativeInfo), and the tracker shows it as alttpr.com's
//! trackers do: a prize only once the dungeon's map is found, unless the
//! options say otherwise, and the medallions only when asked for.
//!
//! The pictures come out of the asset file: the HUD's tiles and colors and
//! the world map.
//!
//! The overlay is drawn at twice the game's size in a texture of its own,
//! which main.zig shows over the game's frame (present), so the game keeps
//! its CRT look, lighting and scaling and the tracker stays crisp, as it
//! does for a seed.
//!
//! What's in logic comes from rando/tracker_logic.zig, asked each frame
//! with the same view of the save block, and goes to the tracker as each
//! marker's checks (kMarkerLocs, kDungeonLocs). The mouse works on it
//! wherever it is: pointing at a marker or a dungeon lists its checks, a
//! click on a marker marks it done (a right click clears it), and clicks on
//! a prize or a medallion go through guesses until the real one's shown.
//! Those marks are the file's: kept beside its save in its seed's folder
//! (marksPath), and cleared when a new file's made. None of it ever
//! reaches the game.
const std = @import("std");
const c = @import("sdl.zig").c;
const tracker = @import("tracker.zig");
const data = @import("tracker_data.zig");
const seed_info = @import("seed_info.zig");
const config = @import("config.zig");
const vars = @import("variables.zig");
const game = @import("rando/game.zig");
const items = @import("rando/items.zig");
const locs = @import("rando/locations.zig");
const chests = @import("rando/chests.zig");
const drops = @import("rando/drops.zig");
const options = @import("rando/options.zig");
const er = @import("rando/er/er.zig");
const er_logic = @import("rando/er/logic.zig");
const er_data = @import("rando/er/data.zig");
const tracker_logic = @import("rando/tracker_logic.zig");
const menu = @import("menu.zig");
const rando_save = @import("rando/save.zig");
const fileio = @import("fileio.zig");

const Loc = locs.Loc;

/// Pixels to a tracker unit (a SNES pixel) in its texture and window, as
/// for a seed (rando.kScale).
pub const kScale = 2;
/// The tallest the game gets (ExtendY), in SNES pixels.
const kMaxGameH = 240;

pub var g_mode: tracker.Mode = .overlay;
/// Whether the mode's been read from the ini since the last randomized file.
var g_mode_read = false;
/// The ini's Tracker value the mode was last read from, so a change from
/// the settings menu applies while playing.
var g_ini_mode: [16]u8 = @splat(0);
var g_ini_mode_len: usize = 0;

var g_toast: []const u8 = "";
var g_toast_frames: u32 = 0;

var g_gfx: tracker.Gfx = .{};
var g_gfx_loaded = false;

/// The save block as the tracker sees it: the game's, with the room being
/// played merged in and the counters filled.
var g_view: [0x500]u8 = @splat(0);

/// Whether the tracker belongs on screen: a randomized file is being played,
/// and the game's past the file select (where the save data in work ram
/// isn't the file's yet, or is the one just left) and isn't showing its
/// attract scenes.
pub fn shown() bool {
    if (!game.active()) return false;
    const module = vars.main_module_index.*;
    return module >= 5 and module != 0x14;
}

/// Once a frame, after the game's: keeps the mode in step with the ini and
/// the file being played, and writes z3randomizer's counters into the save
/// block. Does nothing while the file isn't randomized. The mode the ini
/// gives is read again for the next randomized file; T's choice holds until
/// then.
pub fn afterFrame() void {
    if (!game.active()) g_mode_read = false;
    if (game.active()) syncMarks();
    if (!shown()) {
        if (g_window != null) closeWindow();
        g_shown = null;
        g_hover = null;
        return;
    }
    syncMode();
    if (g_mode != .window and g_window != null) closeWindow();
    fillCounters(sram(), roomMerge(), game.itemAt);
}

fn sram() *[0x500]u8 {
    return vars.g_ram[0xf000..][0..0x500];
}

/// Reads the mode from the ini when a randomized file starts, or when the
/// settings menu changes it.
fn syncMode() void {
    const ini = config.g_tracker;
    const same = std.mem.eql(u8, ini, g_ini_mode[0..g_ini_mode_len]);
    if (g_mode_read and same) return;
    const n = @min(ini.len, g_ini_mode.len);
    @memcpy(g_ini_mode[0..n], ini[0..n]);
    g_ini_mode_len = n;
    setMode(tracker.Mode.fromName(ini) orelse .overlay);
    g_mode_read = true;
}

pub fn cycleMode() void {
    setMode(g_mode.next());
}

fn setMode(mode: tracker.Mode) void {
    if (g_mode == .window and mode != .window) closeWindow();
    g_mode = mode;
    g_hover = null;
    toast(mode.label());
}

fn toast(msg: []const u8) void {
    g_toast = msg;
    g_toast_frames = 120;
}

// ---------------------------------------------------------------- state

/// The room being played, whose flags the game keeps apart from the save
/// block until Link leaves it: a chest opened there shows at once. Only in
/// a room at rest (not between rooms, when the flags are the last room's).
const RoomMerge = ?struct { room: u16, bits: u16 };

fn roomMerge() RoomMerge {
    if (vars.player_is_indoors.* == 0 or vars.main_module_index.* != 7 or vars.submodule_index.* != 0) return null;
    // The save word holds the room's flags four bits down (Dung_SaveDataForCurrentRoom):
    // the chests, the key or item, and the heart container.
    return .{ .room = vars.dungeon_room_index.*, .bits = (vars.dung_savegame_state_bits.* >> 4) & 0x0ff0 };
}

/// A location that can hold a small key, and the flag that says it's been
/// searched.
const Spot = struct { loc: Loc, check: data.Check };

fn roomCheck(room: u16, bit: u16) data.Check {
    return if (bit >= 0x100)
        .{ .off = room * 2 + 1, .mask = @intCast(bit >> 8) }
    else
        .{ .off = room * 2, .mask = @intCast(bit) };
}

fn sameCheck(a: data.Check, b: data.Check) bool {
    return a.off == b.off and a.mask == b.mask;
}

/// Every location that can hold a small key, with the flag that says it's
/// been searched: the chests (bit 4 on of the room's save word, one a chest
/// in the order the game's chest table has them), the heart container each
/// boss leaves (the room's 0x800), the Tower of Hera's caged key and the
/// torches' keys (the room's 0x400). Those in a dungeon are all of its own
/// unless its keys are shuffled, and then the chests elsewhere can hold one.
const kKeySpots = blk: {
    @setEvalBranchQuota(400000);
    var out: []const Spot = &.{};
    for (chests.kSlots) |s| out = out ++ [_]Spot{.{ .loc = s.loc, .check = roomCheck(s.room, @as(u16, 0x10) << @intCast(s.nth)) }};
    for (data.kDungeons) |d| {
        const b = d.boss orelse continue;
        if (drops.bossLoc((b.off - 1) / 2)) |loc| out = out ++ [_]Spot{.{ .loc = loc, .check = b }};
    }
    for ([_]struct { Loc, u16 }{
        .{ .tower_of_hera_basement_cage, 0x87 },
        .{ .desert_palace_torch, 0x73 },
        .{ .ganons_tower_bobs_torch, 0x8c },
    }) |e| out = out ++ [_]Spot{.{ .loc = e[0], .check = roomCheck(e[1], 0x400) }};
    const arr = out[0..out.len].*;
    break :blk arr;
};

/// The checks that aren't in kKeySpots: the items lying about outdoors
/// (the overworld screen's 0x40), the people and things that give one
/// (z3randomizer's NPC bits at 0x410 and 0x3c9, the uncle's), and the
/// items a room keeps a flag of its own for. Each with its location.
const kOtherSpots = [_]Spot{
    .{ .loc = .sunken_treasure, .check = .{ .off = 0x2bb, .mask = 0x40 } },
    .{ .loc = .spectacle_rock, .check = .{ .off = 0x283, .mask = 0x40 } },
    .{ .loc = .floating_island, .check = .{ .off = 0x285, .mask = 0x40 } },
    .{ .loc = .maze_race, .check = .{ .off = 0x2a8, .mask = 0x40 } },
    .{ .loc = .desert_ledge, .check = .{ .off = 0x2b0, .mask = 0x40 } },
    .{ .loc = .lake_hylia_island, .check = .{ .off = 0x2b5, .mask = 0x40 } },
    .{ .loc = .bumper_cave, .check = .{ .off = 0x2ca, .mask = 0x40 } },
    .{ .loc = .pyramid, .check = .{ .off = 0x2db, .mask = 0x40 } },
    .{ .loc = .digging_game, .check = .{ .off = 0x2e8, .mask = 0x40 } },
    .{ .loc = .zoras_ledge, .check = .{ .off = 0x301, .mask = 0x40 } },
    .{ .loc = .flute_spot, .check = .{ .off = 0x2aa, .mask = 0x40 } },
    .{ .loc = .master_sword_pedestal, .check = .{ .off = 0x300, .mask = 0x40 } },
    .{ .loc = .old_man, .check = .{ .off = 0x410, .mask = 0x01 } },
    .{ .loc = .king_zora, .check = .{ .off = 0x410, .mask = 0x02 } },
    .{ .loc = .sick_kid, .check = .{ .off = 0x410, .mask = 0x04 } },
    .{ .loc = .stumpy, .check = .{ .off = 0x410, .mask = 0x08 } },
    .{ .loc = .sahasrahla, .check = .{ .off = 0x410, .mask = 0x10 } },
    .{ .loc = .catfish, .check = .{ .off = 0x410, .mask = 0x20 } },
    .{ .loc = .library, .check = .{ .off = 0x410, .mask = 0x80 } },
    .{ .loc = .ether_tablet, .check = .{ .off = 0x411, .mask = 0x01 } },
    .{ .loc = .bombos_tablet, .check = .{ .off = 0x411, .mask = 0x02 } },
    .{ .loc = .blacksmith, .check = .{ .off = 0x411, .mask = 0x04 } },
    .{ .loc = .mushroom, .check = .{ .off = 0x411, .mask = 0x10 } },
    .{ .loc = .potion_shop, .check = .{ .off = 0x411, .mask = 0x20 } },
    .{ .loc = .magic_bat, .check = .{ .off = 0x411, .mask = 0x80 } },
    .{ .loc = .hobo, .check = .{ .off = 0x3c9, .mask = 0x01 } },
    .{ .loc = .bottle_merchant, .check = .{ .off = 0x3c9, .mask = 0x02 } },
    .{ .loc = .purple_chest, .check = .{ .off = 0x3c9, .mask = 0x10 } },
    .{ .loc = .links_uncle, .check = .{ .off = 0x3c6, .mask = 0x01 } },
    .{ .loc = .hype_cave_npc, .check = .{ .off = 0x23d, .mask = 0x04 } },
    .{ .loc = .mini_moldorm_cave_npc, .check = .{ .off = 0x247, .mask = 0x04 } },
    .{ .loc = .lost_woods_hideout, .check = .{ .off = 0x1c3, .mask = 0x02 } },
    .{ .loc = .lumberjack_tree, .check = .{ .off = 0x1c5, .mask = 0x02 } },
    .{ .loc = .spectacle_rock_cave, .check = .{ .off = 0x1d5, .mask = 0x04 } },
    .{ .loc = .cave_45, .check = .{ .off = 0x237, .mask = 0x04 } },
    .{ .loc = .graveyard_ledge, .check = .{ .off = 0x237, .mask = 0x02 } },
    .{ .loc = .checkerboard_cave, .check = .{ .off = 0x24d, .mask = 0x02 } },
    .{ .loc = .hammer_pegs, .check = .{ .off = 0x24f, .mask = 0x04 } },
    .{ .loc = .chest_game, .check = .{ .off = 0x20d, .mask = 0x04 } },
};

/// The location a check of the tracker's is.
fn checkLoc(ck: data.Check) ?Loc {
    for (kKeySpots) |sp| if (sameCheck(sp.check, ck)) return sp.loc;
    for (kOtherSpots) |sp| if (sameCheck(sp.check, ck)) return sp.loc;
    return null;
}

/// The locations of a marker's checks, in the order it has them.
fn locsOf(comptime name: []const u8, comptime checks: []const data.Check) []const Loc {
    var out: [checks.len]Loc = undefined;
    for (checks, 0..) |ck, j| out[j] = checkLoc(ck) orelse @compileError("no location for a check of " ++ name);
    const final = out;
    return &final;
}

/// Each map marker's locations, by data.kLocations, and each dungeon's,
/// by data.kDungeons: what the logic is asked about and the tooltips name.
const kMarkerLocs = blk: {
    @setEvalBranchQuota(2000000);
    var t: [data.kLocations.len][]const Loc = undefined;
    for (data.kLocations, 0..) |l, i| t[i] = locsOf(l.name, l.checks);
    const final = t;
    break :blk final;
};
const kDungeonLocs = blk: {
    @setEvalBranchQuota(2000000);
    var t: [data.kDungeons.len][]const Loc = undefined;
    for (data.kDungeons, 0..) |d, i| t[i] = locsOf(d.name, d.checks);
    const final = t;
    break :blk final;
};

/// Which of each marker's checks `reach` has in logic.
fn logicFrom(reach: *const tracker_logic.Reach) tracker.Logic {
    var out = tracker.Logic{};
    for (kMarkerLocs, 0..) |ls, i| {
        for (ls, 0..) |l, j| {
            if (reach.loc[@backingInt(l)]) out.loc[i] |= @as(u32, 1) << @intCast(j);
        }
    }
    for (kDungeonLocs, 0..) |ls, i| {
        for (ls, 0..) |l, j| {
            if (reach.loc[@backingInt(l)]) out.dungeon[i] |= @as(u32, 1) << @intCast(j);
        }
    }
    out.prize = reach.prize;
    return out;
}

/// The tracker dungeon (data.kDungeons' order) a small key opens doors in.
fn keyDungeon(it: items.Item) ?usize {
    return switch (it) {
        .key_p2 => 1,
        .key_p3 => 2,
        .key_d1 => 3,
        .key_d2 => 4,
        .key_d3 => 5,
        .key_d4 => 6,
        .key_d5 => 7,
        .key_d6 => 8,
        .key_d7 => 9,
        .key_a2 => 10,
        .key_h2 => 11,
        .key_a1 => 12,
        else => null,
    };
}

/// Save block `block` with the flags of the room `merge` says is being
/// played.
fn merged(block: *const [0x500]u8, merge: RoomMerge) [0x500]u8 {
    var view = block.*;
    const m = merge orelse return view;
    const at = @as(usize, m.room) * 2;
    if (at + 1 < view.len) {
        view[at] |= @truncate(m.bits);
        view[at + 1] |= @truncate(m.bits >> 8);
    }
    return view;
}

fn has(block: *const [0x500]u8, ck: data.Check) bool {
    return block[ck.off] & ck.mask != 0;
}

/// How many of a seed's items saved file `block` has found, out of
/// kItemLocations.
pub fn itemsFound(block: *const [0x500]u8) u16 {
    return foundCount(block);
}

/// How many of the tracker's checks `block` has, which is how many of the
/// seed's items have been found.
fn foundCount(block: *const [0x500]u8) u16 {
    var n: u16 = 0;
    for (data.kDungeons) |d| {
        for (d.checks) |ck| n += @intFromBool(has(block, ck));
    }
    for (data.kLocations) |l| {
        for (l.checks) |ck| n += @intFromBool(has(block, ck));
    }
    return n;
}

/// Writes z3randomizer's counters into save block `block`, from its flags
/// and the room `merge` says is being played: the items found, at 0x423
/// as a word, and the small keys found in each dungeon, at its byte from
/// 0x4e0 on. `itemAt` says what was placed at a spot, and is asked only
/// about spots already searched, so the counts give nothing away.
pub fn fillCounters(block: *[0x500]u8, merge: RoomMerge, itemAt: *const fn (Loc) ?items.Item) void {
    const view = merged(block, merge);
    std.mem.writeInt(u16, block[0x423..][0..2], foundCount(&view), .little);
    var keys: [data.kDungeons.len]u8 = @splat(0);
    for (kKeySpots) |s| {
        if (!has(&view, s.check)) continue;
        const d = keyDungeon(itemAt(s.loc) orelse continue) orelse continue;
        keys[d] +|= 1;
    }
    for (data.kDungeons, keys) |d, k| block[d.keys_found] = k;
}

/// What a seed would say about itself, from the settings and the placement
/// being played: the logic, mode and goal by alttpr.com's names, the item
/// count, the crystals Ganon's Tower and Ganon want, which dungeon items
/// are shuffled, and the prizes and medallions, which the tracker shows
/// only as it would for a seed (a prize once its dungeon's map is found,
/// the medallions when the options ask).
pub fn nativeInfo(itemAt: *const fn (Loc) ?items.Item, cfg: game.Config) seed_info.Info {
    var info = seed_info.Info{};
    info.logic = switch (cfg.glitches) {
        .none => "No Glitches",
        else => options.valueName(cfg, .glitches),
    };
    info.game_type = "Item Randomizer";
    info.mode = options.valueName(cfg, .mode);
    info.goal = options.valueName(cfg, .goal);
    info.goal_count = switch (cfg.goal) {
        .triforce_hunt, .ganonhunt => cfg.triforcePieces().required,
        else => 0,
    };
    info.swordless = cfg.swordless();
    info.shuffled_maps_compasses = cfg.wildMaps() or cfg.wildCompasses();
    info.shuffled_keys = cfg.wildKeys();
    info.shuffled_big_keys = cfg.wildBigKeys();
    info.retro_keys = cfg.genericKeys();
    info.total_items = kItemLocations;
    info.tower_crystals = cfg.crystals_tower;
    info.ganon_crystals = cfg.crystals_ganon;
    info.misery_mire = medallion(itemAt(.misery_mire_medallion));
    info.turtle_rock = medallion(itemAt(.turtle_rock_medallion));
    const prize_locs = [10]Loc{
        .eastern_palace_prize, .desert_palace_prize, .tower_of_hera_prize, .palace_of_darkness_prize,
        .swamp_palace_prize,   .skull_woods_prize,   .thieves_town_prize,  .ice_palace_prize,
        .misery_mire_prize,    .turtle_rock_prize,
    };
    for (&info.prizes, prize_locs) |*p, loc| p.* = prize(itemAt(loc));
    return info;
}

/// How many locations hold one of the seed's items: every one but the
/// prizes, the events, the medallion requirements and the fairies' trades.
pub const kItemLocations: u16 = blk: {
    var n: u16 = 0;
    for (locs.kLocs) |l| switch (l.kind) {
        .prize_crystal, .prize_pendant, .prize_event, .medallion, .fountain, .trade => {},
        else => n += 1,
    };
    break :blk n;
};

fn medallion(it: ?items.Item) seed_info.Medallion {
    return switch (it orelse return .unknown) {
        .bombos => .bombos,
        .ether => .ether,
        .quake => .quake,
        else => .unknown,
    };
}

fn prize(it: ?items.Item) seed_info.Prize {
    return switch (it orelse return .unknown) {
        .pendant_of_courage => .green_pendant,
        .pendant_of_power => .blue_pendant,
        .pendant_of_wisdom => .red_pendant,
        .crystal1 => .crystal1,
        .crystal2 => .crystal2,
        .crystal3 => .crystal3,
        .crystal4 => .crystal4,
        .crystal5 => .crystal5,
        .crystal6 => .crystal6,
        .crystal7 => .crystal7,
        else => .unknown,
    };
}

var g_info: seed_info.Info = .{};

// ------------------------------------------------------ entrance shuffle

/// For each marker behind a door (tracker_data.zig's kLocations, then
/// kDungeons), one of the locations inside: with entrance shuffle the
/// marker goes where the door that leads there is now. Null for the ones
/// out in the open, which stay put.
const kLocInside = blk: {
    @setEvalBranchQuota(100000);
    const names = [_]struct { []const u8, Loc }{
        .{ "King's Tomb", .kings_tomb },
        .{ "Link's House", .links_house },
        .{ "Spiral Cave", .spiral_cave },
        .{ "Mimic Cave", .mimic_cave },
        .{ "Tavern", .kakariko_tavern },
        .{ "Chicken House", .chicken_house },
        .{ "Brewery", .brewery },
        .{ "C-Shaped House", .c_shaped_house },
        .{ "Aginah's Cave", .aginahs_cave },
        .{ "Mire Shed", .mire_shed_left },
        .{ "Superbunny Cave", .superbunny_cave_top },
        .{ "Sahasrahla's Hut", .sahasrahlas_hut_left },
        .{ "Spike Cave", .spike_cave },
        .{ "Kakariko Well", .kakariko_well_top },
        .{ "Blind's Hut", .blinds_hideout_top },
        .{ "Hype Cave", .hype_cave_top },
        .{ "Paradox Cave", .paradox_cave_lower_far_left },
        .{ "Bonk Rock", .pegasus_rocks },
        .{ "Mini Moldorm Cave", .mini_moldorm_cave_far_left },
        .{ "Ice Rod Cave", .ice_rod_cave },
        .{ "Hookshot Cave (Bottom)", .hookshot_cave_bottom_right },
        .{ "Hookshot Cave", .hookshot_cave_top_right },
        .{ "Chest Game", .chest_game },
        .{ "Sahasrahla", .sahasrahla },
        .{ "Sick Kid", .sick_kid },
        .{ "Lost Old Man", .old_man },
        .{ "Potion Shop", .potion_shop },
        .{ "Lost Woods Hideout", .lost_woods_hideout },
        .{ "Lumberjack Tree", .lumberjack_tree },
        .{ "Spectacle Rock Cave", .spectacle_rock_cave },
        .{ "Cave 45", .cave_45 },
        .{ "Graveyard Ledge", .graveyard_ledge },
        .{ "Checkerboard Cave", .checkerboard_cave },
        .{ "Hammer Pegs", .hammer_pegs },
        .{ "Library", .library },
        .{ "Link's Uncle", .links_uncle },
        .{ "Magic Bat", .magic_bat },
        .{ "Blacksmith", .blacksmith },
        .{ "Pyramid Fairy", .pyramid_fairy_left },
        .{ "Waterfall Fairy", .waterfall_fairy_left },
    };
    var t: [data.kLocations.len]?Loc = @splat(null);
    for (names) |n| {
        var found = false;
        for (data.kLocations, 0..) |l, i| {
            if (std.mem.eql(u8, l.name, n[0])) {
                t[i] = n[1];
                found = true;
            }
        }
        if (!found) @compileError("no tracker marker " ++ n[0]);
    }
    break :blk t;
};

/// The same for each dungeon (data.kDungeons' order): a location near its
/// main door.
const kDungeonInside = [data.kDungeons.len]Loc{
    .eastern_palace_compass_chest,    .desert_palace_big_chest,  .tower_of_hera_map_chest,
    .palace_of_darkness_shooter_room, .swamp_palace_entrance,    .skull_woods_boss,
    .thieves_town_map_chest,          .ice_palace_compass_chest, .misery_mire_main_lobby,
    .turtle_rock_chain_chomps,        .ganons_tower_bobs_torch,  .hyrule_castle_boomerang_chest,
    .castle_tower_room_03,
};

var g_places: tracker.Places = .{};
/// The connections g_places was worked out for (their key), or 0.
var g_places_key: u64 = 0;

/// The markers' spots for the file being played: with entrance shuffle on,
/// each cave's and dungeon's marker at the door that leads to it now, on
/// that door's map; null without it, for tracker_data.zig's.
fn places() ?*const tracker.Places {
    if (!game.active()) return null;
    const w = game.world();
    if (!er.on(w.cfg)) return null;
    if (g_places_key != w.er.key) {
        g_places = .{};
        const plan = er_logic.planFor(w);
        for (kLocInside, 0..) |maybe, i| {
            const l = maybe orelse continue;
            g_places.loc[i] = doorTo(plan, l);
        }
        for (kDungeonInside, 0..) |l, i| g_places.dungeon[i] = doorTo(plan, l);
        spread(&g_places);
        g_places_key = w.er.key;
    }
    return &g_places;
}

/// Where the door that leads to location `l` is in `plan`'s world: back
/// from its region through the caves' and dungeons' own passages to the
/// first way in from outdoors, a door before a drop. Null when there's
/// none with a spot on the map.
fn doorTo(plan: *const er_logic.Plan, l: Loc) ?tracker.Place {
    const el = plan.er_loc[@backingInt(l)];
    if (el == er_logic.none) return null;
    const start = plan.loc_region[el];
    if (start == er_logic.none) return null;
    var seen = std.StaticBitSet(er_logic.kRegions).empty;
    var queue: [er_logic.kRegions]u16 = undefined;
    queue[0] = start;
    seen.set(start);
    var head: usize = 0;
    var tail: usize = 1;
    while (head < tail) : (head += 1) {
        const reg = queue[head];
        var drop: ?tracker.Place = null;
        for (plan.incoming(reg)) |e| {
            const from = plan.parent[@backingInt(e)];
            const def = plan.defs[from] orelse continue;
            if (def.kind == .lw or def.kind == .dw) {
                switch (er_data.kDoorAddr[@backingInt(e)]) {
                    .door => |d| return doorPlace(d.exit),
                    .hole => |addrs| if (drop == null) {
                        drop = holePlace(addrs);
                    },
                    .none => {},
                }
            } else if (!seen.isSet(from)) {
                seen.set(from);
                queue[tail] = from;
                tail += 1;
            }
        }
        if (drop) |p| return p;
    }
    return null;
}

/// Where Link stands outside a door (its exit's spot), as a map spot: the
/// overworld is 4096 pixels on a side in both worlds.
fn doorPlace(ex: er_data.ExitData) tracker.Place {
    return .{
        .world = if (ex.area & 0x40 != 0) .dark else .light,
        .x = @as(f32, @floatFromInt(ex.link_x)) * 100.0 / 4096.0,
        .y = @as(f32, @floatFromInt(ex.link_y)) * 100.0 / 4096.0,
    };
}

/// Where a drop is, from the game's hole table (kFallHole_Area and
/// kFallHole_Pos, its area and its map16 spot there, as
/// Overworld_GetPitDestination looks it up), or null for one that isn't in
/// it.
fn holePlace(addrs: []const u32) ?tracker.Place {
    const kHoleTable: u32 = 0xDB84C;
    const main_mod = @import("main.zig");
    const areas = main_mod.g_asset_ptrs[127] orelse return null;
    const spots = main_mod.g_asset_ptrs[128] orelse return null;
    for (addrs) |a| {
        if (a < kHoleTable or a >= kHoleTable + 19) continue;
        const i = a - kHoleTable;
        const area = std.mem.readInt(u16, areas[i * 2 ..][0..2], .little);
        const pos = std.mem.readInt(u16, spots[i * 2 ..][0..2], .little);
        // The spot's map16 column twice over, and its row less 8 (as
        // asset_import.zig packs it).
        const x: u32 = (area & 7) * 512 + ((pos & 0x7f) >> 1) * 16 + 8;
        const y: u32 = ((area >> 3) & 7) * 512 + (((pos >> 7) + 8) & 0x3f) * 16 + 8;
        return .{
            .world = if (area & 0x40 != 0) .dark else .light,
            .x = @as(f32, @floatFromInt(x)) * 100.0 / 4096.0,
            .y = @as(f32, @floatFromInt(y)) * 100.0 / 4096.0,
        };
    }
    return null;
}

/// Markers that came to the same door (the hut and Sahasrahla, the Hookshot
/// Cave's two) are set one under the other, so each can be seen.
fn spread(p: *tracker.Places) void {
    var all: [data.kLocations.len + data.kDungeons.len]*?tracker.Place = undefined;
    var n: usize = 0;
    for (&p.loc) |*x| {
        all[n] = x;
        n += 1;
    }
    for (&p.dungeon) |*x| {
        all[n] = x;
        n += 1;
    }
    for (all[0..n], 0..) |a, i| {
        var tries: usize = 0;
        while (tries < 4) : (tries += 1) {
            const here = a.* orelse break;
            var clash = false;
            for (all[0..i]) |b| {
                const there = b.* orelse continue;
                if (there.world == here.world and @abs(there.x - here.x) < 2.0 and @abs(there.y - here.y) < 2.0) clash = true;
            }
            if (!clash) break;
            a.*.?.y = @min(here.y + 3.0, 99.0);
        }
    }
}

var g_reach: tracker_logic.Reach = .{};
var g_logic: tracker.Logic = .{};

/// What the tracker draws from this frame: what's in logic is asked for
/// each frame, with the view it draws from.
fn context() tracker.Context {
    if (!g_gfx_loaded) loadGfx();
    g_view = merged(sram(), roomMerge());
    fillCounters(&g_view, null, game.itemAt);
    g_info = nativeInfo(game.itemAt, game.config());
    tracker_logic.compute(&g_view, &g_reach);
    if (g_reach.known) g_logic = logicFrom(&g_reach);
    var ctx = tracker.Context{
        .gfx = &g_gfx,
        .st = .{ .save = &g_view },
        .opts = currentOpts(),
        .info = &g_info,
        .places = places(),
        .logic = if (g_reach.known) &g_logic else null,
        .marks = &g_marks,
        .hits = &g_hits,
        .hover = g_hover,
    };
    if (g_hover) |h| {
        tooltipFor(ctx, h.hit, &g_tip);
        ctx.tooltip = &g_tip;
    }
    return ctx;
}

// ---------------------------------------------------------------- marks

/// What the player's marked by hand on the file being played, and which
/// file that is: its seed, and its seed's folder (rando/save.zig's runDir,
/// empty when the run has none, as for a picture, and then they're kept
/// for as long as the game runs and no longer).
var g_marks: tracker.Marks = .{};
var g_marks_seed: u64 = 0;
var g_marks_dir: [96]u8 = undefined;
var g_marks_dir_len: usize = 0;
var g_marks_loaded = false;
/// rando/save.zig's count of new files the marks were last cleared for.
var g_marks_new_files: u32 = 0;

fn marksDir() []const u8 {
    return if (rando_save.hasRunDir()) rando_save.runDir() else "";
}

/// Where the marks of the file in seed folder `dir` are kept.
fn marksPath(buf: []u8, dir: []const u8) ?[:0]const u8 {
    if (dir.len == 0) return null;
    return std.fmt.bufPrintSentinel(buf, "{s}/tracker-marks.txt", .{dir}, 0) catch null;
}

/// Keeps the marks the file being played's: read from beside its save when
/// a file starts (or another seed's does), and cleared for a new one.
fn syncMarks() void {
    const dir = marksDir();
    const s = game.seed();
    if (rando_save.new_files != g_marks_new_files) {
        g_marks_new_files = rando_save.new_files;
        rememberFile(s, dir);
        g_marks = .{};
        saveMarks();
        return;
    }
    if (g_marks_loaded and s == g_marks_seed and std.mem.eql(u8, dir, g_marks_dir[0..g_marks_dir_len])) return;
    rememberFile(s, dir);
    g_marks = .{};
    var pbuf: [160]u8 = undefined;
    const path = marksPath(&pbuf, dir) orelse return;
    if (!fileio.exists(path)) return;
    const text = fileio.readWholeFile(std.heap.c_allocator, path) catch return;
    defer std.heap.c_allocator.free(text);
    const got = tracker.Marks.parse(text) orelse return;
    if (got.seed == s) g_marks = got.marks;
}

fn rememberFile(s: u64, dir: []const u8) void {
    g_marks_loaded = true;
    g_marks_seed = s;
    g_marks_dir_len = @min(dir.len, g_marks_dir.len);
    @memcpy(g_marks_dir[0..g_marks_dir_len], dir[0..g_marks_dir_len]);
}

fn saveMarks() void {
    var pbuf: [160]u8 = undefined;
    const path = marksPath(&pbuf, g_marks_dir[0..g_marks_dir_len]) orelse return;
    var buf: [4096]u8 = undefined;
    fileio.writeWholeFile(path, g_marks.write(g_marks_seed, &buf)) catch {};
}

// ---------------------------------------------------------------- mouse

/// Where the clickable parts of the tracker went when it was last drawn,
/// in its layout units, and the one under the pointer.
var g_hits: tracker.Hits = .{};
var g_hover: ?tracker.Region = null;
var g_tip: tracker.Tooltip = .{};

/// Where the overlay or the full-screen tracker went on the game's window last frame,
/// in its renderer's coordinates, and its texture's size and scale.
var g_shown: ?struct { to: c.SDL_FRect, w: f32, h: f32, scale: f32 } = null;

const Click = enum { left, right };

/// The pointer at `x`, `y` in the tracker's layout units, and a button
/// pressed there if one was.
fn pointAt(x: f32, y: f32, click: ?Click) void {
    // A click on the full-screen tracker's footer goes to its settings and
    // back.
    if (fullScreen() and y >= @as(f32, @floatFromInt(fullSize().h - tracker.kFooterH))) {
        g_hover = null;
        if (click != null) {
            if (g_settings) closeSettings() else openSettings();
        }
        return;
    }
    const region = g_hits.at(x, y);
    g_hover = region;
    if (region) |r| if (r.hit == .setting) {
        g_set_row = r.hit.setting;
    };
    const cl = click orelse return;
    const r = region orelse return;
    act(r.hit, cl);
}

/// What a click does: a marker marked done or cleared, a guess at a prize
/// or a medallion moved on or cleared. A prize or medallion that's known
/// takes no guesses.
fn act(hit: tracker.Hit, click: Click) void {
    const ctx = context();
    switch (hit) {
        .loc => |i| g_marks.loc[i] = click == .left and !g_marks.loc[i],
        .dungeon_marker => |i| g_marks.dungeon[i] = click == .left and !g_marks.dungeon[i],
        .prize => |i| {
            if (prizeKnown(ctx, i)) return;
            g_marks.prize[i] = if (click == .left) g_marks.prize[i].next() else .unknown;
        },
        .medallion => |i| {
            if (medallionKnown(ctx, i)) return;
            g_marks.medallion[i] = if (click == .left) tracker.nextMedallion(g_marks.medallion[i]) else .unknown;
        },
        .dungeon => return,
        .setting => |i| {
            g_set_row = i;
            changeSetting(if (click == .left) 1 else -1);
            return;
        },
    }
    saveMarks();
}

fn prizeKnown(ctx: tracker.Context, di: usize) bool {
    const info = ctx.info orelse return false;
    if (ctx.opts.prizes == .off or info.prizes[di] == .unknown) return false;
    return ctx.opts.prizes == .always or ctx.st.has(data.kDungeons[di].map);
}

fn medallionKnown(ctx: tracker.Context, mi: usize) bool {
    const info = ctx.info orelse return false;
    const m = if (mi == 0) info.misery_mire else info.turtle_rock;
    return ctx.opts.medallions and m != .unknown;
}

/// Mouse events on the game's window, `r` its renderer: those over the
/// overlay or the full-screen tracker are the tracker's, and taken (true), so none of
/// them reaches the game.
pub fn handleGameMouse(r: *c.SDL_Renderer, ev: *const c.SDL_Event) bool {
    if (!shown() or (g_mode != .overlay and !fullScreen())) return false;
    switch (ev.type) {
        c.SDL_EVENT_MOUSE_MOTION, c.SDL_EVENT_MOUSE_BUTTON_DOWN, c.SDL_EVENT_MOUSE_BUTTON_UP => {},
        c.SDL_EVENT_WINDOW_MOUSE_LEAVE => {
            g_hover = null;
            return false;
        },
        else => return false,
    }
    if (g_window) |w| if (mouseWindow(ev) == c.SDL_GetWindowID(w)) return false;
    const at = g_shown orelse return false;
    var e = ev.*;
    _ = c.SDL_ConvertEventToRenderCoordinates(r, &e);
    const p = mousePoint(&e);
    const fx = (p[0] - at.to.x) / at.to.w;
    const fy = (p[1] - at.to.y) / at.to.h;
    if (!(fx >= 0 and fy >= 0 and fx < 1 and fy < 1)) {
        g_hover = null;
        // The game's waiting under the full-screen tracker: none of it's
        // the game's.
        return fullScreen();
    }
    pointAt(fx * at.w / at.scale, fy * at.h / at.scale, clickOf(&e));
    return true;
}

fn mouseWindow(ev: *const c.SDL_Event) c.SDL_WindowID {
    return switch (ev.type) {
        c.SDL_EVENT_MOUSE_MOTION => ev.motion.windowID,
        c.SDL_EVENT_MOUSE_BUTTON_DOWN, c.SDL_EVENT_MOUSE_BUTTON_UP => ev.button.windowID,
        else => 0,
    };
}

fn mousePoint(ev: *const c.SDL_Event) [2]f32 {
    return switch (ev.type) {
        c.SDL_EVENT_MOUSE_MOTION => .{ ev.motion.x, ev.motion.y },
        else => .{ ev.button.x, ev.button.y },
    };
}

fn clickOf(ev: *const c.SDL_Event) ?Click {
    if (ev.type != c.SDL_EVENT_MOUSE_BUTTON_DOWN) return null;
    return switch (ev.button.button) {
        c.SDL_BUTTON_LEFT => .left,
        c.SDL_BUTTON_RIGHT => .right,
        else => null,
    };
}

/// For --render: the pointer, as TRACKER_CLICK and TRACKER_HOVER give it
/// (main.zig), at points in the tracker's own layout units: up to eight
/// clicks, then where it rests.
pub const Preview = struct {
    clicks: [8]struct { x: f32, y: f32, click: Click } = undefined,
    n: usize = 0,
    hover: ?[2]f32 = null,
    /// TRACKER_FULL: the tracker up over the whole picture, and the d-pad
    /// presses (U, D, L, R) that move its cursor from nowhere.
    full: bool = false,
    moves: [16]u8 = undefined,
    moves_n: usize = 0,
    /// S: its settings page instead, with the moves after the S picking a
    /// line (U, D).
    settings: bool = false,
    set_moves: usize = 0,

    /// "1", or the cursor's moves: "RRD"; "SDD" for the settings page.
    pub fn parseFull(self: *Preview, spec: []const u8) void {
        self.full = true;
        for (spec) |ch| {
            const up = std.ascii.toUpper(ch);
            if (up == 'S') {
                self.settings = true;
                continue;
            }
            if (self.settings) {
                if (up == 'D') self.set_moves += 1;
                continue;
            }
            if (self.moves_n == self.moves.len) return;
            switch (up) {
                'U', 'D', 'L', 'R' => {
                    self.moves[self.moves_n] = up;
                    self.moves_n += 1;
                },
                else => {},
            }
        }
    }

    /// "x,y" or "x,y,right", ';' between them.
    pub fn parseClicks(self: *Preview, spec: []const u8) void {
        var it = std.mem.tokenizeScalar(u8, spec, ';');
        while (it.next()) |one| {
            if (self.n == self.clicks.len) return;
            var parts = std.mem.tokenizeScalar(u8, one, ',');
            const x = std.fmt.parseFloat(f32, parts.next() orelse continue) catch continue;
            const y = std.fmt.parseFloat(f32, parts.next() orelse continue) catch continue;
            const right = if (parts.next()) |b| std.ascii.eqlIgnoreCase(b, "right") else false;
            self.clicks[self.n] = .{ .x = x, .y = y, .click = if (right) .right else .left };
            self.n += 1;
        }
    }

    pub fn parseHover(self: *Preview, spec: []const u8) void {
        var parts = std.mem.tokenizeScalar(u8, spec, ',');
        const x = std.fmt.parseFloat(f32, parts.next() orelse return) catch return;
        const y = std.fmt.parseFloat(f32, parts.next() orelse return) catch return;
        self.hover = .{ x, y };
    }
};
pub var g_preview: Preview = .{};

/// The name of a check as a tooltip lists it: VT's, without the part that
/// names the cave or dungeon it's in when the tooltip's title does.
fn checkName(l: Loc, in_place: bool) []const u8 {
    const name = locs.kLocs[@backingInt(l)].name;
    if (!in_place) return name;
    const dash = std.mem.indexOf(u8, name, " - ") orelse return name;
    return name[dash + 3 ..];
}

/// What the tooltip by part `hit` says.
fn tooltipFor(ctx: tracker.Context, hit: tracker.Hit, tip: *tracker.Tooltip) void {
    tip.* = .{};
    var buf: [64]u8 = undefined;
    switch (hit) {
        // The settings page says what its line does under the list.
        .setting => {},
        .loc => |i| {
            const ls = kMarkerLocs[i];
            tip.setTitle(data.kLocations[i].name);
            for (ls, 0..) |l, j| tip.add(checkName(l, ls.len > 1), ctx.locCheck(i, j));
            tip.add(if (g_marks.loc[i]) "MARKED DONE - RIGHT CLICK CLEARS" else "CLICK TO MARK IT DONE", null);
        },
        .dungeon, .dungeon_marker => |i| {
            const t = ctx.dungeonTally(i);
            const title = if (ctx.logic != null and ctx.opts.logic)
                std.fmt.bufPrint(&buf, "{s}: {d} LEFT, {d} IN LOGIC", .{ data.kDungeons[i].name, t.left(), t.logic }) catch data.kDungeons[i].name
            else
                std.fmt.bufPrint(&buf, "{s}: {d} LEFT", .{ data.kDungeons[i].name, t.left() }) catch data.kDungeons[i].name;
            tip.setTitle(title);
            for (kDungeonLocs[i], 0..) |l, j| tip.add(checkName(l, true), ctx.dungeonCheck(i, j));
            if (bossLine(ctx, i)) |line| tip.add(line, null);
            if (hit == .dungeon_marker) tip.add(if (g_marks.dungeon[i]) "MARKED DONE - RIGHT CLICK CLEARS" else "CLICK TO MARK IT DONE", null);
        },
        .prize => |i| {
            tip.setTitle(std.fmt.bufPrint(&buf, "{s}'S PRIZE", .{data.kDungeons[i].name}) catch "PRIZE");
            if (bossLine(ctx, i)) |line| tip.add(line, null);
            if (prizeKnown(ctx, i)) {
                tip.add(prizeName(g_info.prizes[i]), null);
            } else {
                tip.add(guessName(g_marks.prize[i]), null);
                tip.add(if (g_marks.prize[i] == .unknown) "CLICK TO GUESS" else "CLICK: NEXT GUESS  RIGHT CLICK: CLEAR", null);
            }
        },
        .medallion => |i| {
            tip.setTitle(if (i == 0) "MISERY MIRE'S MEDALLION" else "TURTLE ROCK'S MEDALLION");
            if (medallionKnown(ctx, i)) {
                tip.add(@tagName(if (i == 0) g_info.misery_mire else g_info.turtle_rock), null);
            } else {
                const g = g_marks.medallion[i];
                tip.add(if (g == .unknown) "NOT KNOWN YET" else std.fmt.bufPrint(&buf, "GUESS: {s}", .{@tagName(g)}) catch "?", null);
                tip.add(if (g == .unknown) "CLICK TO GUESS" else "CLICK: NEXT GUESS  RIGHT CLICK: CLEAR", null);
            }
        },
    }
}

/// Whether the dungeon's prize can be had: its boss beaten, or in logic
/// or not yet. Null without logic, or for a dungeon with no boss.
fn bossLine(ctx: tracker.Context, di: usize) ?[]const u8 {
    if (!ctx.opts.logic) return null;
    const l = ctx.logic orelse return null;
    const beaten = tracker.bossBeaten(ctx.st, di) orelse return null;
    if (beaten) return "BOSS BEATEN";
    const ok = l.prize[di] orelse return null;
    return if (ok) "BOSS: IN LOGIC" else "BOSS: NOT IN LOGIC YET";
}

fn prizeName(p: seed_info.Prize) []const u8 {
    return switch (p) {
        .unknown => "NOT KNOWN YET",
        .green_pendant => "PENDANT OF COURAGE",
        .blue_pendant => "PENDANT OF POWER",
        .red_pendant => "PENDANT OF WISDOM",
        .crystal5, .crystal6 => "A RED CRYSTAL: 5 OR 6",
        else => "A CRYSTAL",
    };
}

fn guessName(g: tracker.PrizeGuess) []const u8 {
    return switch (g) {
        .unknown => "NOT KNOWN YET",
        .green_pendant => "GUESS: PENDANT OF COURAGE",
        .pendant => "GUESS: POWER OR WISDOM",
        .crystal => "GUESS: A CRYSTAL",
        .red_crystal => "GUESS: CRYSTAL 5 OR 6",
    };
}

// ------------------------------------------------------------- graphics

extern fn Decomp_spr(dst: [*]u8, gfx: c_int) c_int;

/// The pictures, from the asset file: the HUD's tiles from the same three
/// packs the game loads them from (load_gfx.zig's InitializeTilesets), its
/// colors, and the world map's tiles, tilemaps and colors.
fn loadGfx() void {
    g_gfx_loaded = true;
    const main_mod = @import("main.zig");
    const ptrs = &main_mod.g_asset_ptrs;
    const sizes = &main_mod.g_asset_sizes;
    var chr: [384 * 16]u8 = undefined;
    // Decompression can run past the 2K each pack is cut to, so it gets room.
    var scratch: [0x4000]u8 = undefined;
    for ([3]c_int{ 0x6a, 0x6b, 0x69 }, 0..) |pack, i| {
        _ = Decomp_spr(&scratch, pack);
        @memcpy(chr[i * 0x800 ..][0..0x800], scratch[0..0x800]);
    }
    var parts = tracker.Parts{ .hud_chr = &chr, .hud_pal = undefined, .map = null };
    const kHudPal = 92;
    const kMapGfx = 66;
    const kLightMap = 67;
    const kDarkMap = 68;
    const kMapPal = 93;
    const hud_pal = ptrs[kHudPal] orelse {
        tracker.loadGfxFrom(&g_gfx, .{ .hud_chr = null, .hud_pal = @splat(0), .map = null });
        return;
    };
    for (&parts.hud_pal, 0..) |*p, i| p.* = std.mem.readInt(u16, hud_pal[i * 2 ..][0..2], .little);
    if (sizes[kMapGfx] >= 0x4000 and sizes[kLightMap] >= 0x1000 and sizes[kDarkMap] >= 0x400 and sizes[kMapPal] >= 0x200) {
        parts.map = .{
            .chr = ptrs[kMapGfx].?[0..0x4000],
            .light = ptrs[kLightMap].?[0..0x1000],
            .dark = ptrs[kDarkMap].?[0..0x400],
            .pal = undefined,
        };
        const pal = ptrs[kMapPal].?;
        for (0..2) |w| {
            for (&parts.map.?.pal[w], 0..) |*p, i| p.* = std.mem.readInt(u16, pal[(w * 128 + i) * 2 ..][0..2], .little);
        }
    }
    tracker.loadGfxFrom(&g_gfx, parts);
}

/// The icons for the start menu, which runs before the game has loaded its
/// assets: the same HUD tiles and colors as loadGfx, read straight out of
/// zelda3_assets.dat (no world map). The game's own, once it has them.
/// Without the file, the tracker's plain boxes.
pub fn menuGfx() *const tracker.Gfx {
    if (g_gfx_loaded) return &g_gfx;
    if (!g_menu_gfx_tried) {
        g_menu_gfx_tried = true;
        loadMenuGfx() catch tracker.loadGfxFrom(&g_menu_gfx, .{ .hud_chr = null, .hud_pal = @splat(0), .map = null });
    }
    return &g_menu_gfx;
}
var g_menu_gfx: tracker.Gfx = .{};
var g_menu_gfx_tried = false;

extern fn Decompress(dst: [*]u8, src: [*]const u8) c_int;

fn loadMenuGfx() !void {
    const util = @import("util.zig");
    const alloc = std.heap.c_allocator;
    const bytes = try fileio.readWholeFile(alloc, "zelda3_assets.dat");
    defer alloc.free(bytes);
    var contents = try @import("asset_pack.zig").read(alloc, bytes);
    defer contents.deinit(alloc);
    // By number, as main.zig's LoadAssets has them: the sprite sheets and
    // the HUD's colors.
    const kSprGfx = 64;
    const kHudPal = 92;
    if (contents.entries.len <= kHudPal) return error.NoIcons;
    const sheets = contents.entries[kSprGfx].data;
    const pal = contents.entries[kHudPal].data;
    if (pal.len < 64) return error.NoIcons;
    var chr: [384 * 16]u8 = undefined;
    var scratch: [0x4000]u8 = undefined;
    for ([3]c_int{ 0x6a, 0x6b, 0x69 }, 0..) |pack, i| {
        const blk = util.FindIndexInMemblk(.{ .ptr = sheets.ptr, .size = sheets.len }, @intCast(pack));
        const src = blk.ptr orelse return error.NoIcons;
        // All three are past the uncompressed sheets (Decomp_spr's 103).
        _ = Decompress(&scratch, src);
        @memcpy(chr[i * 0x800 ..][0..0x800], scratch[0..0x800]);
    }
    var parts = tracker.Parts{ .hud_chr = &chr, .hud_pal = undefined, .map = null };
    for (&parts.hud_pal, 0..) |*p, i| p.* = std.mem.readInt(u16, pal[i * 2 ..][0..2], .little);
    tracker.loadGfxFrom(&g_menu_gfx, parts);
}

// --------------------------------------------------------------- layout

/// The options as the tracker's drawn now: its own window has its own
/// layout.
fn currentOpts() tracker.Options {
    if (fullScreen()) return config.g_tracker_opts.forFullScreen();
    return if (g_mode == .window) config.g_tracker_opts.forWindow() else config.g_tracker_opts;
}

/// A part of the picture, in SNES pixels.
pub const Rect = struct { x: f32, y: f32, w: f32, h: f32 };

/// Where things go in a picture whose game part is `game_w` by `game_h`
/// SNES pixels: the game, the tracker over it, and how many texture pixels
/// the tracker takes to a unit.
pub const Layout = struct { game: Rect, overlay: ?Rect = null, overlay_scale: usize = kScale };

pub fn layout(game_w: c_int, game_h: c_int) Layout {
    const gw: usize = @intCast(game_w);
    const gh: usize = @intCast(game_h);
    const opts = config.g_tracker_opts;
    var out = Layout{ .game = .{ .x = 0, .y = 0, .w = f(gw), .h = f(gh) } };
    if (!shown()) return out;
    switch (g_mode) {
        .overlay => {
            // In texture pixels, as a seed's is in its frame's.
            const sz = tracker.size(opts, false);
            const s: usize = if (opts.overlay_size == .large) kScale else 1;
            const w = @min(sz.w * s, gw * kScale - 8);
            const h = @min(sz.h * s, gh * kScale - 8);
            const x = switch (opts.corner) {
                .bottom_right, .top_right => gw * kScale - w - 4,
                .bottom_left, .top_left => 4,
            };
            const y = switch (opts.corner) {
                .bottom_right, .bottom_left => gh * kScale - h - 4,
                .top_right, .top_left => 4,
            };
            out.overlay = .{ .x = f(x) / kScale, .y = f(y) / kScale, .w = f(w) / kScale, .h = f(h) / kScale };
            out.overlay_scale = s;
        },
        .off, .window => {},
    }
    return out;
}

fn f(v: usize) f32 {
    return @floatFromInt(v);
}

// ------------------------------------------------------------- drawing

/// The overlay, the full-screen tracker or the window, in texture pixels: as big as it's
/// needed so far.
var g_px: []u32 = &.{};
var g_texture: ?*c.SDL_Texture = null;
var g_texture_renderer: ?*c.SDL_Renderer = null;
var g_texture_w: usize = 0;
var g_texture_h: usize = 0;

/// Makes g_px at least `n` pixels. False when there's no memory for it.
fn ensurePx(n: usize) bool {
    if (g_px.len >= n) return true;
    const px = std.heap.c_allocator.alloc(u32, n) catch return false;
    if (g_px.len != 0) std.heap.c_allocator.free(g_px);
    g_px = px;
    g_drawn.target = .none;
    return true;
}

/// Where g_px was last drawn for, and from what. The tracker only changes
/// when the save block, the options or the size do, and drawing it is a
/// few milliseconds of software rendering (several times that in a debug
/// build), so it's drawn again, and sent to the GPU again, only then.
const Drawn = struct {
    target: enum { none, game, window, full } = .none,
    w: usize = 0,
    h: usize = 0,
    scale: usize = 0,
    with_maps: bool = false,
    opts: tracker.Options = .{},
    seed: u64 = 0,
    view: [0x500]u8 = @splat(0),
    logic: ?tracker.Logic = null,
    marks: tracker.Marks = .{},
    hover: ?tracker.Region = null,
    /// The full-screen settings page: 0 when it's not up.
    settings: u64 = 0,
};
var g_drawn: Drawn = .{};

/// Draws the tracker into g_px, `w` by `h` texture pixels,
/// for `target`, unless it's there already. Whether it was drawn.
fn drawInto(target: @FieldType(Drawn, "target"), w: usize, h: usize, scale: usize, with_maps: bool) bool {
    const ctx = context();
    const key = Drawn{
        .target = target,
        .w = w,
        .h = h,
        .scale = scale,
        .with_maps = with_maps,
        .opts = ctx.opts,
        .seed = game.seed(),
        .view = g_view,
        .logic = if (ctx.logic) |l| l.* else null,
        .marks = g_marks,
        .hover = g_hover,
        .settings = if (g_settings) @as(u64, g_set_gen) << 16 | (g_set_row + 1) else 0,
    };
    if (!ensurePx(w * h)) return false;
    if (std.meta.eql(key, g_drawn)) return false;
    g_drawn = key;
    const cv = tracker.Canvas{ .px = g_px.ptr, .pitch = w, .w = w, .h = h, .scale = scale };
    @memset(g_px[0 .. w * h], tracker.background(ctx.opts));
    if (target == .full and g_settings) {
        drawSettingsPage(cv, ctx.opts, w / scale, h / scale - tracker.kFooterH);
    } else tracker.draw(cv, ctx, with_maps);
    if (target == .full) tracker.footer(cv, ctx.opts, h / scale - tracker.kFooterH, w / scale, fullFooter());
    return true;
}

/// Has the next drawInto draw, whatever it's for: a new texture has
/// nothing in it.
fn redrawNext() void {
    g_drawn.target = .none;
}

/// Shows the overlay, or the full-screen tracker, on `r`, over the game's
/// frame already drawn there. `k` is the renderer's units to a SNES pixel
/// in x and y.
pub fn present(r: *c.SDL_Renderer, game_w: c_int, game_h: c_int, k: [2]f32) void {
    const lay = layout(game_w, game_h);
    if (fullScreen()) return presentFull(r, lay, k);
    g_shown = null;
    const rect = lay.overlay orelse return;
    const s = lay.overlay_scale;
    const w: usize = @intFromFloat(rect.w * kScale);
    const h: usize = @intFromFloat(rect.h * kScale);
    if (w == 0 or h == 0) return;
    if (g_texture == null or g_texture_renderer != r or w > g_texture_w or h > g_texture_h) {
        if (g_texture != null and g_texture_renderer == r) c.SDL_DestroyTexture(g_texture);
        g_texture_w = @max(w, tracker.kMaxWidth * kScale);
        g_texture_h = @max(h, kMaxGameH * kScale);
        g_texture = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, @intCast(g_texture_w), @intCast(g_texture_h)) orelse return;
        g_texture_renderer = r;
        _ = c.SDL_SetTextureScaleMode(g_texture, c.SDL_SCALEMODE_NEAREST);
        redrawNext();
    }
    const tex = g_texture.?;
    if (drawInto(.game, w, h, s, false)) {
        const area = c.SDL_Rect{ .x = 0, .y = 0, .w = @intCast(w), .h = @intCast(h) };
        _ = c.SDL_UpdateTexture(tex, &area, g_px.ptr, @intCast(w * 4));
    }
    const opts = config.g_tracker_opts;
    // Blocky, as the full-screen tracker may have left it smooth.
    _ = c.SDL_SetTextureScaleMode(tex, c.SDL_SCALEMODE_NEAREST);
    _ = c.SDL_SetTextureBlendMode(tex, c.SDL_BLENDMODE_BLEND);
    _ = c.SDL_SetTextureAlphaMod(tex, @intCast(@as(u32, @max(opts.opacity, 10)) * 255 / 100));
    const from = c.SDL_FRect{ .x = 0, .y = 0, .w = @floatFromInt(w), .h = @floatFromInt(h) };
    const to = c.SDL_FRect{ .x = rect.x * k[0], .y = rect.y * k[1], .w = rect.w * k[0], .h = rect.h * k[1] };
    _ = c.SDL_RenderTexture(r, tex, &from, &to);
    g_shown = .{ .to = to, .w = from.w, .h = from.h, .scale = @floatFromInt(s) };
}

/// The mode's name for a moment after it changes, in the game's top left
/// corner: onto the game's frame, `width` by `height` SNES pixels at
/// `scale` pixels each. Call once a drawn frame.
pub fn drawToast(pixels: [*]u8, pitch_bytes: usize, width: usize, height: usize, scale: usize) void {
    if (g_toast_frames == 0 or !shown()) return;
    g_toast_frames -= 1;
    const cv = tracker.Canvas{ .px = @ptrCast(@alignCast(pixels)), .pitch = pitch_bytes / 4, .w = width * scale, .h = height * scale, .scale = scale, .alpha = 220 };
    const w = g_toast.len * 4 + 4;
    for (2..9) |yy| {
        for (2..2 + w) |xx| cv.put2(xx, yy, 0x000000);
    }
    tracker.text(cv, 4, 3, g_toast, 0xffffff);
}

/// For --render: the game's frame, `width` by `height`, at twice its size
/// with the tracker over it as the mode has it, the way a seed's
/// --emu-render draws; in the window mode, the window's picture beside the
/// game's. The caller frees what comes back.
pub fn compose(alloc: std.mem.Allocator, pixels: []const u32, width: usize, height: usize) !Composed {
    if (g_preview.full and shown()) return composeFull(alloc, pixels, width, height);
    const lay = layout(@intCast(width), @intCast(height));
    const win: ?@TypeOf(tracker.size(.{}, true)) = if (g_mode == .window) tracker.size(currentOpts(), true) else null;
    const pw: usize = if (win) |ws| ws.w + 4 else 0;
    const ph: usize = if (win) |ws| ws.h else 0;
    const out_w = (width + pw) * kScale;
    const out_h = @max(height, ph) * kScale;
    const out = try alloc.alloc(u32, out_w * out_h);
    @memset(out, 0);
    const gx: usize = @intFromFloat(lay.game.x * kScale);
    const gy: usize = @intFromFloat(lay.game.y * kScale);
    for (0..height * kScale) |y| {
        for (0..width * kScale) |x| out[(gy + y) * out_w + gx + x] = pixels[(y / kScale) * width + x / kScale];
    }
    if (win) |ws| {
        // The window's picture, to the right of the game with a gap.
        const x0 = (width + 4) * kScale;
        const cv = tracker.Canvas{ .px = out.ptr + x0, .pitch = out_w, .w = ws.w * kScale, .h = ws.h * kScale, .scale = kScale };
        previewPointer(cv, true);
        const ctx = context();
        for (0..ws.h * kScale) |y| @memset(out[y * out_w + x0 ..][0 .. ws.w * kScale], tracker.background(ctx.opts));
        tracker.draw(cv, ctx, true);
        return .{ .px = out, .w = out_w, .h = out_h };
    }
    if (lay.overlay) |o| {
        const opts = config.g_tracker_opts;
        const x0: usize = @intFromFloat(o.x * kScale);
        const y0: usize = @intFromFloat(o.y * kScale);
        const alpha: u32 = @as(u32, @max(opts.opacity, 10)) * 256 / 100;
        const cv = tracker.Canvas{ .px = out.ptr + y0 * out_w + x0, .pitch = out_w, .w = @intFromFloat(o.w * kScale), .h = @intFromFloat(o.h * kScale), .scale = lay.overlay_scale, .alpha = alpha };
        // Drawn over the game, so the pointer's worked out on a copy.
        if (g_preview.n != 0 or g_preview.hover != null) {
            const scratch = try alloc.alloc(u32, cv.w * cv.h);
            defer alloc.free(scratch);
            previewPointer(.{ .px = scratch.ptr, .pitch = cv.w, .w = cv.w, .h = cv.h, .scale = cv.scale }, false);
        }
        tracker.draw(cv, context(), false);
    }
    return .{ .px = out, .w = out_w, .h = out_h };
}

/// A picture --render saves, which the caller frees.
pub const Composed = struct { px: []u32, w: usize, h: usize };

/// For --render with TRACKER_FULL: the game's frame at twice its size,
/// dimmed, with the full-screen tracker over it at that size, its cursor
/// moved as the preview says. The picture's as big as the two need.
fn composeFull(alloc: std.mem.Allocator, pixels: []const u32, width: usize, height: usize) !Composed {
    g_full = true;
    const fs = fullSize();
    const out_w = @max(width, fs.w) * kScale;
    const out_h = @max(height, fs.h) * kScale;
    const out = try alloc.alloc(u32, out_w * out_h);
    const ctx = context();
    const bg = tracker.background(ctx.opts);
    @memset(out, bg);
    const gx = (out_w - width * kScale) / 2;
    const gy = (out_h - height * kScale) / 2;
    for (0..height * kScale) |y| {
        for (0..width * kScale) |x| {
            const p = pixels[(y / kScale) * width + x / kScale];
            out[(gy + y) * out_w + gx + x] = blendRgb(p, bg, 235);
        }
    }
    const x0 = (out_w - fs.w * kScale) / 2;
    const y0 = (out_h - fs.h * kScale) / 2;
    const cv = tracker.Canvas{ .px = out.ptr + y0 * out_w + x0, .pitch = out_w, .w = fs.w * kScale, .h = fs.h * kScale, .scale = kScale };
    // Drawn once to see where the parts go, then the cursor moved.
    tracker.draw(cv, context(), true);
    g_hover = null;
    for (g_preview.moves[0..g_preview.moves_n]) |m| {
        moveCursor(switch (m) {
            'U' => kPadUp,
            'D' => kPadDown,
            'L' => kPadLeft,
            else => kPadRight,
        });
    }
    previewPointer(cv, true);
    const ctx2 = context();
    for (0..fs.h * kScale) |y| @memset(out[(y0 + y) * out_w + x0 ..][0 .. fs.w * kScale], bg);
    if (g_preview.settings) {
        openSettings();
        g_set_row = g_preview.set_moves % kSetIndex.len;
        drawSettingsPage(cv, ctx2.opts, fs.w, fs.h - tracker.kFooterH);
    } else tracker.draw(cv, ctx2, true);
    tracker.footer(cv, ctx2.opts, fs.h - tracker.kFooterH, fs.w, fullFooter());
    return .{ .px = out, .w = out_w, .h = out_h };
}

/// `a` taken `t`/256 of the way to `b`.
fn blendRgb(a: u32, b: u32, t: u32) u32 {
    var out: u32 = 0;
    inline for (.{ 16, 8, 0 }) |sh| {
        const ca = (a >> sh) & 0xff;
        const cb = (b >> sh) & 0xff;
        out |= ((ca * (256 - t) + cb * t) >> 8) << sh;
    }
    return out;
}

/// For --render: the tracker drawn once onto `cv` to see where its parts
/// go, then g_preview's clicks and resting place.
fn previewPointer(cv: tracker.Canvas, with_maps: bool) void {
    if (g_preview.n == 0 and g_preview.hover == null) return;
    g_hover = null;
    tracker.draw(cv, context(), with_maps);
    for (g_preview.clicks[0..g_preview.n]) |cl| {
        pointAt(cl.x, cl.y, cl.click);
        tracker.draw(cv, context(), with_maps);
    }
    g_hover = null;
    if (g_preview.hover) |h| pointAt(h[0], h[1], null);
}

// ---------------------------------------------------------- full screen

// The pad's buttons as main.zig hands them over, a bit each.
const kPadB: u16 = 1 << 0;
const kPadY: u16 = 1 << 1;
const kPadSelect: u16 = 1 << 2;
const kPadStart: u16 = 1 << 3;
const kPadUp: u16 = 1 << 4;
const kPadDown: u16 = 1 << 5;
const kPadLeft: u16 = 1 << 6;
const kPadRight: u16 = 1 << 7;
const kPadDpad: u16 = 0xf0;
const kPadA: u16 = 1 << 8;
const kPadX: u16 = 1 << 9;
const kPadR: u16 = 1 << 11;

/// The tracker's up over the whole picture, with the game waiting under it.
var g_full = false;
/// The pad's buttons last frame, to see which have just been pressed.
var g_pad_last: u16 = 0;
/// Buttons held as the full-screen tracker went away, kept from the game
/// until they're let go, so the B that closed it isn't a sword swing.
var g_swallow: u16 = 0;
/// How long the d-pad's been held the same way, for moving on by itself.
var g_held_frames: u32 = 0;

/// Whether the tracker's up over the whole picture.
pub fn fullScreen() bool {
    return g_full and shown();
}

/// The controller's trigger (main.zig's L2 or R2): the tracker's, when
/// Options.button names it and a randomized file's being played, which
/// brings the tracker up over the whole picture or puts it away. Whether
/// it was the tracker's, so it does nothing else.
pub fn trigger(right: bool) bool {
    const mine = switch (config.g_tracker_opts.button) {
        .r2 => right,
        .l2 => !right,
        .off => false,
    };
    if (!mine or !shown()) return false;
    if (g_full) closeFull(g_pad_last) else openFull();
    return true;
}

/// The pad's buttons this frame, before the game's frame: what the game
/// gets of them, or null when it doesn't run this frame because the
/// full-screen tracker's up. With it up, the d-pad moves between the map's
/// markers, the dungeons and their prizes and medallions, A does what a
/// click does there, X or Y what a right click does, and B or Start puts
/// it away, as its trigger does. Call once a frame while the port's game
/// runs.
pub fn filterPad(pad: u16) ?u16 {
    const pressed = pad & ~g_pad_last;
    g_pad_last = pad;
    g_swallow &= pad;
    if (!shown() and g_full) closeFull(pad);
    if (!g_full) return pad & ~g_swallow;
    if (pressed & kPadStart != 0 or (!g_settings and pressed & kPadB != 0)) {
        closeFull(pad);
        return null;
    }
    const dirs = heldDirs(pad, pressed);
    if (g_settings) {
        settingsPad(pressed, dirs);
        return null;
    }
    if (pressed & (kPadX | kPadSelect) != 0) {
        openSettings();
        return null;
    }
    if (dirs != 0) moveCursor(dirs);
    if (g_hover) |h| {
        if (pressed & kPadA != 0) act(h.hit, .left);
        if (pressed & kPadY != 0) act(h.hit, .right);
    }
    return null;
}

fn openFull() void {
    g_full = true;
    g_hover = null;
    g_held_frames = 0;
    redrawNext();
}

fn closeFull(pad: u16) void {
    closeSettings();
    g_full = false;
    g_swallow = pad;
    g_hover = null;
    redrawNext();
}

/// The d-pad directions to act on this frame: once as one's pressed, then
/// on by themselves while it's held.
fn heldDirs(pad: u16, pressed: u16) u16 {
    if (pressed & kPadDpad != 0) {
        g_held_frames = 0;
        return pressed & kPadDpad;
    }
    if (pad & kPadDpad == 0) {
        g_held_frames = 0;
        return 0;
    }
    g_held_frames += 1;
    return if (g_held_frames >= 18 and (g_held_frames - 18) % 5 == 0) pad & kPadDpad else 0;
}

// ------------------------------------------------- full-screen settings

/// The full-screen tracker's settings page is up in its place: the start
/// menu's Tracker Settings, to change without leaving the game.
var g_settings = false;
var g_set_row: usize = 0;
/// Bumps with every change, so the page is drawn again.
var g_set_gen: u32 = 0;
/// zelda3.ini while the page is up, which changes go into and which is
/// saved as it goes away, as the in-game settings do theirs.
var g_ini: ?menu.Ini = null;
var g_ini_dirty = false;

/// The page's lines, by menu.kSettings: everything under the menu's
/// TRACKER heading.
const kSetIndex = blk: {
    @setEvalBranchQuota(100_000);
    var t: [menu.kControlsStart - menu.kTrackerStart]usize = undefined;
    var n: usize = 0;
    for (menu.kTrackerStart + 1..menu.kControlsStart) |i| {
        if (menu.isSection(menu.kSettings[i])) continue;
        t[n] = i;
        n += 1;
    }
    const final = t[0..n].*;
    break :blk final;
};

fn openSettings() void {
    if (g_ini == null) {
        g_ini = menu.Ini.load(std.heap.c_allocator, "zelda3.ini") catch |err| {
            std.debug.print("Could not read zelda3.ini: {s}\n", .{@errorName(err)});
            return;
        };
    }
    g_settings = true;
    g_ini_dirty = false;
    g_held_frames = 0;
    g_hover = null;
    g_set_gen +%= 1;
}

/// Puts the page away, saving what changed.
fn closeSettings() void {
    if (g_ini) |*ini| {
        if (g_ini_dirty) ini.save("zelda3.ini") catch |err| std.debug.print("Could not write zelda3.ini: {s}\n", .{@errorName(err)});
        ini.deinit();
    }
    g_ini = null;
    g_ini_dirty = false;
    if (g_settings) {
        g_settings = false;
        g_hover = null;
        redrawNext();
    }
}

/// The page's picked line one way or the other: `dir` -1 or 1. It takes at
/// once, as the menu's do.
fn changeSetting(dir: i32) void {
    const ini = &(g_ini orelse return);
    const si = kSetIndex[g_set_row];
    const st = menu.kSettings[si];
    var buf: [64]u8 = undefined;
    const next = menu.cycle(std.heap.c_allocator, &buf, st, ini.values[si] orelse "", dir) orelse return;
    ini.set(si, next) catch return;
    _ = config.applySetting(st.section, st.key, ini.values[si].?);
    g_ini_dirty = true;
    g_set_gen +%= 1;
}

/// The pad on the settings page: up and down pick a line, left and right
/// (or A) change it, B, X or Select go back to the tracker.
fn settingsPad(pressed: u16, dirs: u16) void {
    if (pressed & (kPadB | kPadX | kPadSelect) != 0) {
        closeSettings();
        return;
    }
    const n = kSetIndex.len;
    if (dirs & kPadUp != 0) g_set_row = (g_set_row + n - 1) % n;
    if (dirs & kPadDown != 0) g_set_row = (g_set_row + 1) % n;
    if (dirs & kPadLeft != 0) changeSetting(-1);
    if (dirs & kPadRight != 0 or pressed & kPadA != 0) changeSetting(1);
}

/// Draws the settings page onto `cv`, `w` by `h` units above the footer.
fn drawSettingsPage(cv: tracker.Canvas, o: tracker.Options, w: usize, h: usize) void {
    var lines: [kSetIndex.len]tracker.SettingLine = undefined;
    var bufs: [kSetIndex.len][40]u8 = undefined;
    for (kSetIndex, 0..) |si, i| {
        const st = menu.kSettings[si];
        const v = if (g_ini) |ini| ini.values[si] orelse "" else "";
        lines[i] = .{ .label = st.label, .value = menu.displayValue(&bufs[i], st, v) };
    }
    const st = menu.kSettings[kSetIndex[g_set_row]];
    const about = menu.describe(st);
    tracker.drawSettings(cv, o, w, h, &lines, g_set_row, if (about.len != 0) about else st.note, &g_hits);
}

fn center(r: tracker.Region) [2]f32 {
    return .{ @as(f32, @floatFromInt(r.x)) + @as(f32, @floatFromInt(r.w)) / 2, @as(f32, @floatFromInt(r.y)) + @as(f32, @floatFromInt(r.h)) / 2 };
}

/// The part to move to from `from` going `dir` (d-pad bits) among `parts`:
/// the nearest one that way, nearer still the more squarely that way it is.
/// None from nowhere is the first dungeon.
pub fn nextPart(parts: []const tracker.Region, from: ?tracker.Region, dir: u16) ?tracker.Region {
    const cur = from orelse {
        for (parts) |r| if (r.hit == .dungeon) return r;
        return if (parts.len != 0) parts[0] else null;
    };
    const dx: f32 = if (dir & kPadLeft != 0) -1 else if (dir & kPadRight != 0) 1 else 0;
    const dy: f32 = if (dir & kPadUp != 0) -1 else if (dir & kPadDown != 0) 1 else 0;
    if (dx == 0 and dy == 0) return cur;
    const c0 = center(cur);
    var best: ?tracker.Region = null;
    var best_score: f32 = std.math.inf(f32);
    for (parts) |r| {
        if (std.meta.eql(r, cur)) continue;
        const cr = center(r);
        const vx = cr[0] - c0[0];
        const vy = cr[1] - c0[1];
        const along = vx * dx + vy * dy;
        if (along < 1) continue;
        const across = @abs(vx * dy) + @abs(vy * dx);
        const score = along + across * 2.5;
        if (score < best_score) {
            best_score = score;
            best = r;
        }
    }
    return best orelse cur;
}

fn moveCursor(dir: u16) void {
    g_hover = nextPart(g_hits.list[0..g_hits.n], g_hover, dir);
}

/// What the full-screen tracker's footer says.
fn fullFooter() []const u8 {
    if (g_settings) return switch (config.g_tracker_opts.button) {
        .r2 => "UP/DOWN CHOOSE   LEFT/RIGHT CHANGE   B BACK TO THE TRACKER   R2 BACK TO THE GAME",
        .l2 => "UP/DOWN CHOOSE   LEFT/RIGHT CHANGE   B BACK TO THE TRACKER   L2 BACK TO THE GAME",
        .off => "UP/DOWN CHOOSE   LEFT/RIGHT CHANGE   B BACK TO THE TRACKER   START BACK TO THE GAME",
    };
    return switch (config.g_tracker_opts.button) {
        .r2 => "D-PAD MOVE   A MARK OR GUESS   Y CLEAR   X SETTINGS   R2 OR B BACK TO THE GAME",
        .l2 => "D-PAD MOVE   A MARK OR GUESS   Y CLEAR   X SETTINGS   L2 OR B BACK TO THE GAME",
        .off => "D-PAD MOVE   A MARK OR GUESS   Y CLEAR   X SETTINGS   B BACK TO THE GAME",
    };
}

/// The full-screen tracker's size in units: the big layout with the
/// footer under it.
fn fullSize() struct { w: usize, h: usize } {
    const sz = tracker.size(config.g_tracker_opts.forFullScreen(), true);
    return .{ .w = sz.w, .h = sz.h + tracker.kFooterH };
}

/// Shows the tracker over the whole picture, the game's frame dimmed
/// under it: as big as it goes, in the
/// middle. It's drawn at the next whole number of pixels to a unit up and
/// smoothed down from there, which keeps it all but sharp.
fn presentFull(r: *c.SDL_Renderer, lay: Layout, k: [2]f32) void {
    g_shown = null;
    const total_w = lay.game.x + lay.game.w;
    const total_h = lay.game.y + lay.game.h;
    const area = c.SDL_FRect{ .x = 0, .y = 0, .w = total_w * k[0], .h = total_h * k[1] };
    // The screen's pixels to a unit of the renderer's coordinates.
    var lw: c_int = 0;
    var lh: c_int = 0;
    var mode: c.SDL_RendererLogicalPresentation = c.SDL_LOGICAL_PRESENTATION_DISABLED;
    _ = c.SDL_GetRenderLogicalPresentation(r, &lw, &lh, &mode);
    var px: f32 = 1;
    if (mode != c.SDL_LOGICAL_PRESENTATION_DISABLED and lw > 0) {
        var pr: c.SDL_FRect = undefined;
        if (c.SDL_GetRenderLogicalPresentationRect(r, &pr)) px = pr.w / @as(f32, @floatFromInt(lw));
    }
    const sz = fullSize();
    const fit = @min(area.w * px / @as(f32, @floatFromInt(sz.w)), area.h * px / @as(f32, @floatFromInt(sz.h)));
    const s: usize = std.math.clamp(@as(usize, @intFromFloat(@ceil(fit))), 1, 8);
    const w = sz.w * s;
    const h = sz.h * s;
    if (g_texture == null or g_texture_renderer != r or w > g_texture_w or h > g_texture_h) {
        if (g_texture != null and g_texture_renderer == r) c.SDL_DestroyTexture(g_texture);
        g_texture_w = @max(w, tracker.kMaxWidth * kScale);
        g_texture_h = @max(h, kMaxGameH * kScale);
        g_texture = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, @intCast(g_texture_w), @intCast(g_texture_h)) orelse return;
        g_texture_renderer = r;
        _ = c.SDL_SetTextureScaleMode(g_texture, c.SDL_SCALEMODE_NEAREST);
        redrawNext();
    }
    const tex = g_texture.?;
    if (drawInto(.full, w, h, s, true)) {
        const rect = c.SDL_Rect{ .x = 0, .y = 0, .w = @intCast(w), .h = @intCast(h) };
        _ = c.SDL_UpdateTexture(tex, &rect, g_px.ptr, @intCast(w * 4));
    }
    const bg = tracker.background(currentOpts());
    _ = c.SDL_SetRenderDrawBlendMode(r, c.SDL_BLENDMODE_BLEND);
    _ = c.SDL_SetRenderDrawColor(r, @truncate(bg >> 16), @truncate(bg >> 8), @truncate(bg), 235);
    _ = c.SDL_RenderFillRect(r, &area);
    _ = c.SDL_SetRenderDrawBlendMode(r, c.SDL_BLENDMODE_NONE);
    _ = c.SDL_SetTextureBlendMode(tex, c.SDL_BLENDMODE_NONE);
    _ = c.SDL_SetTextureAlphaMod(tex, 255);
    const shrink = @min(fit / @as(f32, @floatFromInt(s)), 1);
    _ = c.SDL_SetTextureScaleMode(tex, if (shrink < 1) c.SDL_SCALEMODE_LINEAR else c.SDL_SCALEMODE_NEAREST);
    const dw = @as(f32, @floatFromInt(w)) * shrink / px;
    const dh = @as(f32, @floatFromInt(h)) * shrink / px;
    const to = c.SDL_FRect{ .x = @round((area.w - dw) / 2 * px) / px, .y = @round((area.h - dh) / 2 * px) / px, .w = dw, .h = dh };
    const from = c.SDL_FRect{ .x = 0, .y = 0, .w = @floatFromInt(w), .h = @floatFromInt(h) };
    _ = c.SDL_RenderTexture(r, tex, &from, &to);
    g_shown = .{ .to = to, .w = from.w, .h = from.h, .scale = @floatFromInt(s) };
}

// ------------------------------------------------------ its own window

var g_window: ?*c.SDL_Window = null;
var g_renderer: ?*c.SDL_Renderer = null;
var g_window_texture: ?*c.SDL_Texture = null;
/// The layout's size in the window, in units, and how many of the window's
/// pixels it's drawn at to a unit: as many whole ones as fit, so it stays
/// sharp however big the window's made, letterboxed by the rest.
var g_window_lw: usize = 0;
var g_window_lh: usize = 0;
var g_window_scale: usize = 0;
/// The window needs showing again though the tracker hasn't changed: it's
/// just opened, or been uncovered, resized or moved to another display.
var g_window_stale = true;

fn closeWindow() void {
    const had = g_window != null;
    if (g_window_texture) |t| c.SDL_DestroyTexture(t);
    if (g_renderer) |r| c.SDL_DestroyRenderer(r);
    if (g_window) |w| c.SDL_DestroyWindow(w);
    g_window_texture = null;
    g_renderer = null;
    g_window = null;
    g_window_scale = 0;
    // The window that had the keyboard is gone; the game takes it back,
    // rather than whatever the system hands it to next.
    if (had) @import("main.zig").focusGameWindow();
}

fn openWindow() bool {
    if (g_window != null) return true;
    const sz = tracker.size(currentOpts(), true);
    // Twice its size, or less if that's taller than the screen has room for.
    var s: usize = kScale + 1;
    var bounds: c.SDL_Rect = undefined;
    const screen = c.SDL_GetPrimaryDisplay();
    while (s > 1) : (s -= 1) {
        if (screen == 0 or !c.SDL_GetDisplayUsableBounds(screen, &bounds)) {
            s = kScale;
            break;
        }
        if (sz.h * s + 40 <= @as(usize, @intCast(@max(bounds.h, 0)))) break;
    }
    // Shown beside the game's, without taking the keyboard from it.
    _ = c.SDL_SetHint(c.SDL_HINT_WINDOW_ACTIVATE_WHEN_SHOWN, "0");
    defer _ = c.SDL_ResetHint(c.SDL_HINT_WINDOW_ACTIVATE_WHEN_SHOWN);
    const spot = spotBesideGame(@intCast(sz.w * s), @intCast(sz.h * s));
    const ww: c_int = if (spot) |p| p.w else @intCast(sz.w * s);
    const wh: c_int = if (spot) |p| p.h else @intCast(sz.h * s);
    const w = c.SDL_CreateWindow("ALTTP-DX tracker", ww, wh, c.SDL_WINDOW_RESIZABLE | c.SDL_WINDOW_HIDDEN) orelse return false;
    const r = c.SDL_CreateRenderer(w, null) orelse {
        c.SDL_DestroyWindow(w);
        return false;
    };
    if (spot) |p| _ = c.SDL_SetWindowPosition(w, p.x, p.y);
    _ = c.SDL_ShowWindow(w);
    // Never waiting on the display: the game's window does that, and a
    // second wait a frame would cost the game its frame rate.
    _ = c.SDL_SetRenderVSync(r, 0);
    g_window = w;
    g_renderer = r;
    g_window_scale = 0;
    redrawNext();
    g_window_stale = true;
    return true;
}

/// Where a tracker window wanting to be `want_w` by `want_h` goes, beside
/// the game's window so neither covers the other: on the right if the
/// screen has room there, else the left, else shrunk (keeping its shape,
/// down to half) into whichever side has more. Null to leave it to the
/// system: there's no game window, or no room beside it at all.
pub fn spotBesideGame(want_w: c_int, want_h: c_int) ?struct { x: c_int, y: c_int, w: c_int, h: c_int } {
    const game_win = @import("main.zig").gameWindow() orelse return null;
    var gx: c_int = 0;
    var gy: c_int = 0;
    var gw: c_int = 0;
    var gh: c_int = 0;
    if (!c.SDL_GetWindowPosition(game_win, &gx, &gy) or !c.SDL_GetWindowSize(game_win, &gw, &gh)) return null;
    var b: c.SDL_Rect = undefined;
    if (!c.SDL_GetDisplayUsableBounds(c.SDL_GetDisplayForWindow(game_win), &b)) return null;
    const kGap = 8;
    // No taller than the screen, with room for a title bar.
    var w = want_w;
    var h = want_h;
    if (h > b.h - 40) {
        w = @divTrunc(w * (b.h - 40), h);
        h = b.h - 40;
    }
    const right = b.x + b.w - (gx + gw) - kGap;
    const left = gx - kGap - b.x;
    const room = @max(right, left);
    if (w > room) {
        if (room * 2 < w) return null;
        h = @divTrunc(h * room, w);
        w = room;
    }
    const x = if (w <= right) gx + gw + kGap else gx - kGap - w;
    const y = std.math.clamp(gy, b.y + 30, @max(b.y + 30, b.y + b.h - h));
    return .{ .x = x, .y = y, .w = w, .h = h };
}

/// Picks the window's scale for its size now and the layout's, and makes
/// its texture to match when either has changed: the next whole number of
/// pixels to a unit up from what fits, smoothed down to fit when that's
/// more, so the tracker fills the window and stays all but sharp. False
/// when it can't.
fn fitWindow() bool {
    const r = g_renderer orelse return false;
    const sz = tracker.size(currentOpts(), true);
    var pw: c_int = 0;
    var ph: c_int = 0;
    if (!c.SDL_GetRenderOutputSize(r, &pw, &ph) or pw <= 0 or ph <= 0) return g_window_texture != null;
    const fit = @min(@as(f32, @floatFromInt(pw)) / @as(f32, @floatFromInt(sz.w)), @as(f32, @floatFromInt(ph)) / @as(f32, @floatFromInt(sz.h)));
    const s: usize = std.math.clamp(@as(usize, @intFromFloat(@ceil(fit - 0.01))), 1, 8);
    if (s == g_window_scale and sz.w == g_window_lw and sz.h == g_window_lh and g_window_texture != null) return true;
    if (g_window_texture) |t| c.SDL_DestroyTexture(t);
    g_window_texture = c.SDL_CreateTexture(r, c.SDL_PIXELFORMAT_XRGB8888, c.SDL_TEXTUREACCESS_STREAMING, @intCast(sz.w * s), @intCast(sz.h * s));
    if (g_window_texture == null) return false;
    _ = c.SDL_SetTextureScaleMode(g_window_texture, if (fit < @as(f32, @floatFromInt(s))) c.SDL_SCALEMODE_LINEAR else c.SDL_SCALEMODE_NEAREST);
    _ = c.SDL_SetRenderLogicalPresentation(r, @intCast(sz.w * s), @intCast(sz.h * s), c.SDL_LOGICAL_PRESENTATION_LETTERBOX);
    g_window_scale = s;
    g_window_lw = sz.w;
    g_window_lh = sz.h;
    g_hover = null;
    redrawNext();
    g_window_stale = true;
    return true;
}

/// Draws the tracker's window, when that's the mode. Call once a frame.
/// It's shown again only when the tracker's changed or the window wants
/// repainting: the window keeps what it last showed, and presenting it
/// every frame as well as the game's window can cost the game frames.
pub fn presentWindow() void {
    if (!shown() or g_mode != .window) return;
    // Up over the whole picture, the tracker's there and the window waits:
    // the two would take turns drawing every frame.
    if (fullScreen()) return;
    if (!openWindow()) {
        setMode(.overlay);
        return;
    }
    if (!fitWindow()) return;
    const w = g_window_lw * g_window_scale;
    const h = g_window_lh * g_window_scale;
    const drew = drawInto(.window, w, h, g_window_scale, true);
    if (drew) _ = c.SDL_UpdateTexture(g_window_texture, null, g_px.ptr, @intCast(w * 4));
    if (!drew and !g_window_stale) return;
    g_window_stale = false;
    const bg = tracker.background(currentOpts());
    _ = c.SDL_SetRenderDrawColor(g_renderer, @truncate(bg >> 16), @truncate(bg >> 8), @truncate(bg), 255);
    _ = c.SDL_RenderClear(g_renderer);
    _ = c.SDL_RenderTexture(g_renderer, g_window_texture, null, null);
    _ = c.SDL_RenderPresent(g_renderer);
}

/// Handles events meant for the tracker's window. True when it took the
/// event: closing the window puts the tracker back beside the game.
pub fn handleEvent(ev: *const c.SDL_Event) bool {
    const win = g_window orelse return false;
    const id = c.SDL_GetWindowID(win);
    // The pointer on the tracker's window is the tracker's, whatever it does.
    if (mouseWindow(ev) == id) {
        var e = ev.*;
        if (g_renderer) |r| _ = c.SDL_ConvertEventToRenderCoordinates(r, &e);
        const p = mousePoint(&e);
        const k: f32 = @floatFromInt(@max(g_window_scale, 1));
        pointAt(p[0] / k, p[1] / k, clickOf(&e));
        return true;
    }
    if (ev.type == c.SDL_EVENT_MOUSE_WHEEL and ev.wheel.windowID == id) return true;
    if (ev.type < c.SDL_EVENT_WINDOW_FIRST or ev.type > c.SDL_EVENT_WINDOW_LAST or ev.window.windowID != id) return false;
    switch (ev.type) {
        c.SDL_EVENT_WINDOW_MOUSE_LEAVE => g_hover = null,
        // Closing the window puts the tracker away.
        c.SDL_EVENT_WINDOW_CLOSE_REQUESTED => {
            setMode(.off);
            return true;
        },
        c.SDL_EVENT_WINDOW_EXPOSED,
        c.SDL_EVENT_WINDOW_SHOWN,
        c.SDL_EVENT_WINDOW_RESTORED,
        c.SDL_EVENT_WINDOW_RESIZED,
        c.SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED,
        c.SDL_EVENT_WINDOW_DISPLAY_CHANGED,
        => g_window_stale = true,
        else => {},
    }
    return false;
}

// ---------------------------------------------------------------- tests

const testing = std.testing;

test "every chest the randomizer has is one of the tracker's checks, once" {
    for (chests.kSlots) |s| {
        const ck = roomCheck(s.room, @as(u16, 0x10) << @intCast(s.nth));
        var n: usize = 0;
        for (data.kDungeons) |d| {
            for (d.checks) |x| n += @intFromBool(sameCheck(x, ck));
        }
        for (data.kLocations) |l| {
            for (l.checks) |x| n += @intFromBool(sameCheck(x, ck));
        }
        try testing.expectEqual(@as(usize, 1), n);
    }
}

test "the tracker has a check for every item location, and no more" {
    var all: [0x500]u8 = @splat(0xff);
    try testing.expectEqual(kItemLocations, foundCount(&all));
    try testing.expectEqual(@as(u16, 216), kItemLocations);
}

var g_test_world: ?*const @import("rando/world.zig").World = null;

fn testItemAt(loc: Loc) ?items.Item {
    return g_test_world.?.placed[@backingInt(loc)];
}

test "with everything searched, each dungeon's keys found are the keys placed there" {
    const fill = @import("rando/fill.zig");
    const w = try fill.generate(5, .{});
    g_test_world = &w;
    defer g_test_world = null;
    var block: [0x500]u8 = @splat(0);
    fillCounters(&block, null, testItemAt);
    for (data.kDungeons) |d| try testing.expectEqual(@as(u8, 0), block[d.keys_found]);
    try testing.expectEqual(@as(u16, 0), std.mem.readInt(u16, block[0x423..][0..2], .little));

    var full: [0x500]u8 = @splat(0xff);
    fillCounters(&full, null, testItemAt);
    var placed: usize = 0;
    for (w.placed) |maybe| {
        if (maybe) |it| placed += @intFromBool(items.kind(it) == .key);
    }
    var found: usize = 0;
    for (data.kDungeons) |d| found += full[d.keys_found];
    try testing.expectEqual(placed, found);
    // Each dungeon's own: none in Eastern Palace, as VT has it.
    const own = [data.kDungeons.len]?items.Item{ null, .key_p2, .key_p3, .key_d1, .key_d2, .key_d3, .key_d4, .key_d5, .key_d6, .key_d7, .key_a2, .key_h2, .key_a1 };
    for (data.kDungeons, own) |d, key| {
        var n: u8 = 0;
        for (w.placed) |maybe| n += @intFromBool(key != null and maybe == key);
        try testing.expectEqual(n, full[d.keys_found]);
    }
    try testing.expectEqual(@as(u16, 216), std.mem.readInt(u16, full[0x423..][0..2], .little));
}

test "every dungeon's small key opens doors in one of the tracker's dungeons" {
    for (std.enums.values(items.Item)) |it| {
        // Retro's open any dungeon's doors, and count for none.
        if (it == .key_gk) continue;
        if (items.kind(it) == .key) try testing.expect(keyDungeon(it) != null);
    }
}

test "a chest opened in the room being played counts before Link leaves it" {
    var block: [0x500]u8 = @splat(0);
    // Eastern Palace's big chest, room 0xa9's first chest.
    fillCounters(&block, .{ .room = 0xa9, .bits = 0x0010 }, testNothing);
    try testing.expectEqual(@as(u16, 1), std.mem.readInt(u16, block[0x423..][0..2], .little));
    try testing.expectEqual(@as(u8, 0), block[0xa9 * 2]);
}

fn testNothing(_: Loc) ?items.Item {
    return null;
}

test "a seed's prizes and medallions are the placement's" {
    const fill = @import("rando/fill.zig");
    const w = try fill.generate(9, .{});
    g_test_world = &w;
    defer g_test_world = null;
    const info = nativeInfo(testItemAt, .{});
    try testing.expectEqual(@as(u16, 216), info.total_items);
    try testing.expectEqualStrings("Open", info.mode);
    try testing.expectEqualStrings("Defeat Ganon", info.goal);
    try testing.expectEqualStrings("No Glitches", info.logic);
    try testing.expect(!info.shuffled_keys and !info.shuffled_big_keys and !info.shuffled_maps_compasses);
    try testing.expectEqual(@as(u8, 7), info.tower_crystals);
    try testing.expectEqual(medallion(w.itemAt(.misery_mire_medallion)), info.misery_mire);
    try testing.expectEqual(medallion(w.itemAt(.turtle_rock_medallion)), info.turtle_rock);
    try testing.expect(info.misery_mire != .unknown and info.turtle_rock != .unknown);
    var pendants: usize = 0;
    for (info.prizes) |p| {
        try testing.expect(p != .unknown);
        pendants += @intFromBool(p == .green_pendant or p == .blue_pendant or p == .red_pendant);
    }
    try testing.expectEqual(@as(usize, 3), pendants);
}

test "the tracker is told the settings: mode, goal, crystals and which dungeon items are loose" {
    const keys = nativeInfo(testNothing, .{ .mode = .inverted, .goal = .triforce_hunt, .crystals_tower = 3, .dungeon_items = .full, .glitches = .overworld, .weapons = .swordless });
    try testing.expectEqualStrings("Inverted", keys.mode);
    try testing.expectEqualStrings("Triforce Pieces", keys.goal);
    try testing.expectEqualStrings("Overworld Glitches", keys.logic);
    try testing.expectEqual((game.Config{ .goal = .triforce_hunt }).triforcePieces().required, keys.goal_count);
    try testing.expectEqual(@as(u8, 3), keys.tower_crystals);
    try testing.expect(keys.shuffled_keys and keys.shuffled_big_keys and keys.shuffled_maps_compasses and keys.swordless);
    const mc = nativeInfo(testNothing, .{ .dungeon_items = .mc });
    try testing.expect(mc.shuffled_maps_compasses and !mc.shuffled_keys);
    const retro = nativeInfo(testNothing, .{ .mode = .retro });
    try testing.expect(retro.retro_keys and retro.shuffled_keys and !retro.shuffled_big_keys);
}

test "every item location is one marker's check, once, and the logic reaches it there" {
    var seen: [locs.kLocs.len]u8 = @splat(0);
    for (kMarkerLocs) |ls| for (ls) |l| {
        seen[@backingInt(l)] += 1;
    };
    for (kDungeonLocs) |ls| for (ls) |l| {
        seen[@backingInt(l)] += 1;
    };
    var n: u16 = 0;
    for (seen) |k| {
        try testing.expect(k <= 1);
        n += k;
    }
    try testing.expectEqual(kItemLocations, n);

    var reach = tracker_logic.Reach{ .known = true };
    reach.loc[@backingInt(Loc.sahasrahlas_hut_middle)] = true;
    reach.loc[@backingInt(Loc.ganons_tower_moldorm_chest)] = true;
    const logic = logicFrom(&reach);
    for (data.kLocations, 0..) |l, i| {
        const want: u32 = if (std.mem.eql(u8, l.name, "Sahasrahla's Hut")) 0b010 else 0;
        try testing.expectEqual(want, logic.loc[i]);
    }
    // Ganon's Tower's last chest, its 27th check.
    try testing.expectEqual(@as(u32, 1) << 26, logic.dungeon[10]);
}

test "the pointer's clicks for a picture read the way main.zig passes them" {
    var p = Preview{};
    p.parseClicks("10,118;150.5,190,right;bad;3");
    try testing.expectEqual(@as(usize, 2), p.n);
    try testing.expectEqual(Click.left, p.clicks[0].click);
    try testing.expectEqual(Click.right, p.clicks[1].click);
    try testing.expectEqual(@as(f32, 150.5), p.clicks[1].x);
    p.parseHover("45,120");
    try testing.expectEqual([2]f32{ 45, 120 }, p.hover.?);
}

test "a check's name drops the cave's or dungeon's when the tooltip has it" {
    try testing.expectEqualStrings("Left", checkName(.sahasrahlas_hut_left, true));
    try testing.expectEqualStrings("Sahasrahla's Hut - Left", checkName(.sahasrahlas_hut_left, false));
    try testing.expectEqualStrings("King's Tomb", checkName(.kings_tomb, true));
}

test "each marker's checks are the locations the logic says they are" {
    for (data.kLocations, kMarkerLocs) |l, ls| {
        for (l.checks, ls) |ck, loc| {
            const theirs = tracker_logic.checkOf(loc) orelse return error.NoCheck;
            try testing.expect(sameCheck(ck, theirs));
        }
    }
    for (data.kDungeons, kDungeonLocs) |d, ls| {
        for (d.checks, ls) |ck, loc| {
            const theirs = tracker_logic.checkOf(loc) orelse return error.NoCheck;
            try testing.expect(sameCheck(ck, theirs));
        }
    }
}

test "the d-pad moves the full-screen cursor to the nearest part that way" {
    const R = tracker.Region;
    const parts = [_]R{
        .{ .x = 0, .y = 0, .w = 10, .h = 10, .hit = .{ .loc = 0 } },
        .{ .x = 20, .y = 0, .w = 10, .h = 10, .hit = .{ .dungeon = 1 } },
        .{ .x = 20, .y = 20, .w = 10, .h = 10, .hit = .{ .loc = 2 } },
        .{ .x = 60, .y = 2, .w = 10, .h = 10, .hit = .{ .loc = 3 } },
        // Nearer, but well off to the side.
        .{ .x = 40, .y = 40, .w = 4, .h = 4, .hit = .{ .loc = 4 } },
    };
    // From nowhere: the first dungeon.
    try testing.expectEqual(tracker.Hit{ .dungeon = 1 }, nextPart(&parts, null, kPadRight).?.hit);
    try testing.expectEqual(tracker.Hit{ .loc = 3 }, nextPart(&parts, parts[1], kPadRight).?.hit);
    try testing.expectEqual(tracker.Hit{ .loc = 0 }, nextPart(&parts, parts[1], kPadLeft).?.hit);
    try testing.expectEqual(tracker.Hit{ .loc = 2 }, nextPart(&parts, parts[1], kPadDown).?.hit);
    // Nothing that way: it stays.
    try testing.expectEqual(tracker.Hit{ .dungeon = 1 }, nextPart(&parts, parts[1], kPadUp).?.hit);
}

test "the pad goes to the game whole, R and all, and a trigger's the tracker's only in a randomized file" {
    // Not playing a randomized file: everything goes through, and the
    // trigger's left for whatever it's bound to.
    try testing.expectEqual(@as(?u16, kPadR | kPadA), filterPad(kPadR | kPadA));
    try testing.expectEqual(@as(?u16, 0), filterPad(0));
    try testing.expect(!trigger(true));
    try testing.expect(!fullScreen());
}

test "the full-screen settings page lists the menu's tracker settings and nothing else" {
    var keys: [kSetIndex.len][]const u8 = undefined;
    for (kSetIndex, 0..) |si, i| {
        const st = menu.kSettings[si];
        try testing.expectEqualStrings("Randomizer", st.section);
        try testing.expect(std.mem.startsWith(u8, st.key, "Tracker"));
        keys[i] = st.key;
    }
    try testing.expectEqualStrings("Tracker", keys[0]);
    var has_button = false;
    for (keys) |k| has_button = has_button or std.mem.eql(u8, k, "TrackerButton");
    try testing.expect(has_button);
}
