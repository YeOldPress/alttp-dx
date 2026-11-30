//! Enemy shuffle: which enemies each room and overworld area has, and the
//! sprite sets that make them look right. A port of Enemizer's enemy
//! randomizer (github.com/cassidoxa/Enimizer, 6.1.0.180, the version
//! alttpr.com runs), as VT asks for it (RandomizeEnemies, type Chaos):
//!
//! - SpriteGroupCollection: the 144 sprite sets (four sheets each) are
//!   loaded, the sheets that rooms and bosses need kept
//!   (SetupRequiredDungeonGroups, SetupRequiredOverworldGroups and, with
//!   boss shuffle, BossRandomizer.SetBossSpriteGroups), and every other
//!   sheet of the dungeon and overworld sets picked at random
//!   (RandomizeDungeonGroups, RandomizeOverworldGroups).
//! - RoomCollection and Room: each room but a few gets a set its
//!   unshuffled sprites, keys, shutter doors and water can live with
//!   (GetPossibleDungeonSpriteGroups), then its shuffleable sprites become
//!   ones that set can draw and the room allows (SpriteRequirement's
//!   CanSpawnInRoom): something killable in a room that must be cleared,
//!   something killable that may carry one for a sprite that drops a key,
//!   swimmers in water rooms, and now and then a Stal. Every sprite's
//!   parameters go, as Enemizer's DungeonSprite strips them, and
//!   Wallmasters become the overlord.
//! - OverworldAreaCollection and OverworldArea: the same for the overworld,
//!   one flopping fish an area at most, and each area's enemy for under its
//!   bushes. The Lost Woods' bird moves off the stump.
//!
//! The data (what each sprite needs, rooms' and areas' requirements) is
//! Enemizer's own, in rando/enemy_tables.zig. The game's data goes in
//! (Input) and the shuffled copy comes out (Plan), all from the seed: a
//! pure function, so the same seed and settings always make the same
//! enemies. Where Enemizer would throw and alttpr.com make the seed again,
//! this tries again from a fresh stream.
const std = @import("std");
const tables = @import("enemy_tables.zig");
const enemizer = @import("enemizer.zig");

const SpriteReq = tables.SpriteReq;

pub const kRoomCount = 296;
pub const kGroupCount = 144;
/// kOverworldSpriteOffs: three stages of 144 areas.
pub const kOverworldOffsCount = 144 * 3;
pub const kMaxSpriteData = 0x4000;
/// sprite_bush_spawn_table_overworld, indexed by Enemizer's area id.
pub const kBushTableSize = 0x128;

const kStal: u16 = 0xD3;
const kKey: u8 = 0xE4;
const kBigKey: u8 = 0xE5;
const kWallmaster: u8 = 0x90;
const kFloppingFish: u16 = 0xD2;
const kFallingRocks: u8 = 0xF4;
const kOverworldWallmaster: u8 = 0xFB;

/// The game's data the shuffle starts from, as the port's assets have it.
pub const Input = struct {
    /// kSpriteTilesets.
    groups: [kGroupCount][4]u8,
    /// Each room's sprite set, its header's byte 3 (as boss shuffle has it).
    room_gfx: [kRoomCount]u8,
    /// Each room's sprite list (sort byte, three-byte entries, FF), as boss
    /// shuffle has it.
    room_sprites: [kRoomCount][]const u8,
    /// kOverworldSprites and kOverworldSpriteOffs.
    ow_sprites: []const u8,
    ow_offs: []align(1) const u16,
    /// kOverworldSpriteGfx: stages 0 to 2 of the light world, then the dark.
    ow_gfx: [256]u8,
    /// kSpExit_SprGfx for areas 0x80 and 0x81.
    special_gfx: [2]u8,
    /// With boss shuffle, the sets bosses are drawn with and the sprite each
    /// is (BossRandomizer.SetBossSpriteGroups); empty without.
    boss_groups: []const BossGroup = &.{},
};

pub const BossGroup = struct { group: u8, sprite: u16 };

/// The shuffled copy of it.
pub const Plan = struct {
    groups: [kGroupCount][4]u8 = undefined,
    room_gfx: [kRoomCount]u8 = undefined,
    /// Every room's list, one after the other, and where each starts.
    room_data: [kMaxSpriteData]u8 = undefined,
    room_offs: [kRoomCount]u16 = undefined,
    /// A copy of kOverworldSprites, changed where the shuffle changes it.
    ow_data: [kMaxSpriteData]u8 = undefined,
    ow_gfx: [256]u8 = undefined,
    special_gfx: [2]u8 = undefined,
    bush: [kBushTableSize]u8 = @splat(0),
    /// How many tries it took (1 normally).
    tries: u8 = 0,
};

// ---------------------------------------------------------------------------
// The requirement lists, as SpriteRequirementCollection filters them
// ---------------------------------------------------------------------------

const ByteSet = std.StaticBitSet(256);

fn setOf(xs: []const u8) ByteSet {
    var s = ByteSet.empty;
    for (xs) |x| s.set(x);
    return s;
}

fn has16(xs: []const u16, v: u16) bool {
    for (xs) |x| if (x == v) return true;
    return false;
}

/// The first requirement listed for sprite `id`, as Enemizer's
/// FirstOrDefault finds it.
fn reqOf(id: u16) ?*const SpriteReq {
    for (&tables.kSpriteReqs) |*r| if (r.id == id) return r;
    return null;
}

/// RandomizableSprites: an id any requirement lets shuffle.
fn randomizable(id: u16) bool {
    for (&tables.kSpriteReqs) |*r| if (!r.do_not_randomize and r.id == id) return true;
    return false;
}

/// UsableEnemySprites.
fn usableEnemy(r: *const SpriteReq) bool {
    return !r.npc and r.enemy and !r.boss and !r.overlord and !r.is_object;
}

fn usableDungeon(r: *const SpriteReq) bool {
    return usableEnemy(r) and !r.never_use_dungeon and !r.absorbable;
}

fn usableOverworld(r: *const SpriteReq) bool {
    return usableEnemy(r) and !r.never_use_overworld and !r.absorbable;
}

/// SpriteRequirement.CanSpawnInRoom, its precedence as Enemizer has it: the
/// Wallmaster's rooms-under-256 rule only counts when it has a room list.
fn canSpawnInRoom(r: *const SpriteReq, room: u16) bool {
    return !has16(r.excluded_rooms, room) and
        (r.spawnable_rooms.len == 0 or (has16(r.spawnable_rooms, room) and (r.id != kWallmaster or room < 256)));
}

/// SpriteRequirement.SpriteInGroup. A group's id is compared as
/// DungeonGroupId, cut to a byte, overworld sets included.
fn spriteInGroup(r: *const SpriteReq, group_id: usize, sub: [4]u8) bool {
    const dg: u8 = @truncate(group_id -% 0x40);
    if (r.groups.len > 0 and std.mem.indexOfScalar(u8, r.groups, dg) == null) return false;
    for (0..4) |i| {
        if (r.sub[i].len > 0 and std.mem.indexOfScalar(u8, r.sub[i], sub[i]) == null) return false;
    }
    return true;
}

/// The groups and sheets a list of requirements names, each list's union.
const Lists = struct {
    groups: ByteSet = ByteSet.empty,
    sub: [4]ByteSet = .{ ByteSet.empty, ByteSet.empty, ByteSet.empty, ByteSet.empty },

    fn add(l: *Lists, r: *const SpriteReq) void {
        for (r.groups) |g| l.groups.set(g);
        for (0..4) |i| for (r.sub[i]) |s| l.sub[i].set(s);
    }

    fn empty(l: *const Lists) bool {
        if (l.groups.count() > 0) return false;
        for (l.sub) |s| if (s.count() > 0) return false;
        return true;
    }

    /// Whether group `id` with sheets `sub` has any of them (by GroupId).
    fn any(l: *const Lists, id: usize, sub: [4]u8) bool {
        if (l.groups.isSet(@as(u8, @truncate(id)))) return true;
        for (0..4) |i| if (l.sub[i].isSet(sub[i])) return true;
        return false;
    }
};

const Shared = struct {
    water: Lists,
    killable: Lists,
    keys: Lists,
    /// GetPossibleDungeonSpriteGroups' sheets for a room that needs nothing:
    /// those of every non-boss enemy, less the swimmers', chickens and
    /// squirrels.
    include: Lists,

    fn make() Shared {
        var s = Shared{ .water = .{}, .killable = .{}, .keys = .{}, .include = .{} };
        for (&tables.kSpriteReqs) |*r| {
            if (r.water) s.water.add(r);
            if (r.killable and r.id != kStal) {
                s.killable.add(r);
                if (!r.cannot_have_key) s.keys.add(r);
            }
        }
        for (&tables.kSpriteReqs) |*r| {
            if (!r.enemy or r.boss) continue;
            for (r.groups) |g| if (!s.water.groups.isSet(g)) s.include.groups.set(g);
            for (0..4) |i| for (r.sub[i]) |x| {
                if (s.water.sub[i].isSet(x)) continue;
                if (i == 3 and (x == 54 or x == 80)) continue;
                s.include.sub[i].set(x);
            };
        }
        return s;
    }
};

// ---------------------------------------------------------------------------
// Sprite groups
// ---------------------------------------------------------------------------

const Group = struct {
    sub: [4]u8,
    preserve: [4]bool = @splat(false),
    /// ForceRoomsToGroup: the room lists of every requirement naming it.
    force: [4][]const u16 = .{ &.{}, &.{}, &.{}, &.{} },
    n_force: usize = 0,
};

const kPotentialSubset = [4][]const u8{
    &.{ 22, 31, 47, 14 },
    &.{ 44, 30, 32 },
    &.{ 12, 18, 23, 24, 28, 46, 34, 35, 39, 40, 38, 41, 36, 37, 42 },
    &.{ 17, 16, 27, 20, 82, 83 },
};

fn isDungeonGroup(id: usize) bool {
    return id > 0x40 and id < 0x40 + 60;
}

fn isOverworldGroup(id: usize) bool {
    return id > 0 and id < 0x40;
}

const Error = error{Unplaceable};

fn pick(r: std.Random, n: usize) Error!usize {
    if (n == 0) return error.Unplaceable;
    return r.uintLessThan(usize, n);
}

/// SetupRequiredDungeonGroups.
fn setupDungeonGroups(r: std.Random, groups: *[kGroupCount]Group) Error!void {
    for (&tables.kRoomReqs) |*q| {
        const g = q.group orelse continue;
        const grp = &groups[0x40 + @as(usize, g)];
        for (0..4) |i| if (q.sub[i]) |s| {
            grp.sub[i] = s;
            grp.preserve[i] = true;
        };
        if (grp.n_force < grp.force.len) {
            grp.force[grp.n_force] = q.places;
            grp.n_force += 1;
        }
    }
    // The rooms that only want certain sheets, merged room by room in the
    // order they're first named.
    const RoomReq = struct { room: u16, sub: [4]?u8 };
    var rooms: [kRoomCount]RoomReq = undefined;
    var n: usize = 0;
    for (&tables.kRoomReqs) |*q| {
        if (q.group != null) continue;
        for (q.places) |room| {
            const at = for (rooms[0..n], 0..) |x, i| {
                if (x.room == room) break i;
            } else blk: {
                rooms[n] = .{ .room = room, .sub = q.sub };
                n += 1;
                break :blk n - 1;
            };
            for (0..4) |i| if (q.sub[i]) |s| {
                rooms[at].sub[i] = s;
            };
        }
    }
    for (rooms[0..n]) |rr| {
        const fits = for (0x41..0x40 + 60) |id| {
            const g = &groups[id];
            const ok = for (0..4) |i| {
                if (rr.sub[i]) |s| if (g.sub[i] != s or !g.preserve[i]) break false;
            } else true;
            if (ok) break true;
        } else false;
        if (fits) continue;
        var possible: [60]usize = undefined;
        var np: usize = 0;
        for (0x41..0x40 + 60) |id| {
            const g = &groups[id];
            if (g.preserve[0] and g.preserve[1] and g.preserve[2] and g.preserve[3]) continue;
            const ok = for (0..4) |i| {
                if (rr.sub[i] != null and g.preserve[i]) break false;
            } else true;
            if (!ok) continue;
            possible[np] = id;
            np += 1;
        }
        const g = &groups[possible[try pick(r, np)]];
        for (0..4) |i| if (rr.sub[i]) |s| {
            g.sub[i] = s;
            g.preserve[i] = true;
        };
    }
}

/// SetupRequiredOverworldGroups.
fn setupOverworldGroups(groups: *[kGroupCount]Group) void {
    for (&tables.kOverworldReqs) |*q| {
        const gid = q.group orelse continue;
        if (!isOverworldGroup(gid)) continue;
        const g = &groups[gid];
        if (q.sub[0] == null and q.sub[1] == null and q.sub[2] == null and q.sub[3] == null) {
            g.preserve = @splat(true);
        }
        for (0..4) |i| if (q.sub[i]) |s| {
            g.sub[i] = s;
            g.preserve[i] = true;
        };
    }
}

/// RandomizeDungeonGroups and RandomizeOverworldGroups: every sheet not kept
/// is one of Enemizer's picks for its place; the first four dungeon sets,
/// the soldiers', get one of two soldier sheets second.
fn randomizeGroups(r: std.Random, groups: *[kGroupCount]Group, dungeon: bool) void {
    for (groups, 0..) |*g, id| {
        if (dungeon and !isDungeonGroup(id)) continue;
        if (!dungeon and !isOverworldGroup(id)) continue;
        if (dungeon and !g.preserve[1] and id - 0x40 <= 4) {
            g.preserve[1] = true;
            g.sub[1] = if (r.uintLessThan(usize, 2) == 0) 73 else 13;
        }
        for (0..4) |i| if (!g.preserve[i]) {
            g.sub[i] = kPotentialSubset[i][r.uintLessThan(usize, kPotentialSubset[i].len)];
        };
    }
}

// ---------------------------------------------------------------------------
// Rooms
// ---------------------------------------------------------------------------

/// DungeonSprite: an entry of a room's list, where it is in Plan.room_data.
const DSprite = struct {
    at: u16,
    byte0: u8,
    byte1: u8,
    id: u8,
    overlord: bool,
    has_key: bool,

    fn spriteId(s: DSprite) u16 {
        return s.id + @as(u16, if (s.overlord) 0x100 else 0);
    }

    /// The SpriteId setter: a new sprite loses its parameters and is no
    /// overlord.
    fn set(s: *DSprite, id: u16) void {
        s.id = @truncate(id);
        s.byte0 &= 0x9F;
        s.byte1 &= 0x1F;
        s.overlord = false;
    }
};

const Room = struct {
    id: u16,
    gfx: u8,
    sprites: [64]DSprite = undefined,
    n: usize = 0,

    fn hasSprite(room: *const Room, id: u16) bool {
        for (room.sprites[0..room.n]) |s| if (s.spriteId() == id) return true;
        return false;
    }
};

/// Room.LoadSprites with DungeonSprite's constructor: overlords are those
/// with the top three bits of x set (and not all of the y's subtype bits),
/// every other sprite but a key and a Wallmaster loses its parameters, and
/// a sprite followed by a key marker carries the key.
fn loadRoom(id: u16, gfx: u8, data: []const u8, at: usize) Room {
    var room = Room{ .id = id, .gfx = gfx };
    var i: usize = at + 1;
    while (i + 2 < data.len and data[i] != 0xff and room.n < room.sprites.len) : (i += 3) {
        const b0 = data[i];
        const b1 = data[i + 1];
        const t = data[i + 2];
        var s = DSprite{
            .at = @intCast(i),
            .byte0 = b0,
            .byte1 = b1,
            .id = t,
            .overlord = (b1 & 0xE0) == 0xE0 and (b0 & 0x60) != 0x60,
            .has_key = i + 5 < data.len and data[i + 3] != 0xff and (data[i + 5] == kKey or data[i + 5] == kBigKey),
        };
        if (!s.overlord and t != kKey and t != kWallmaster) {
            s.byte0 &= 0x9F;
            s.byte1 &= 0x1F;
        }
        room.sprites[room.n] = s;
        room.n += 1;
    }
    return room;
}

/// GetGroupRequirementForRoom: every room requirement naming the room.
const RoomRequirement = struct {
    groups: ByteSet = ByteSet.empty,
    sub: [4]ByteSet = .{ ByteSet.empty, ByteSet.empty, ByteSet.empty, ByteSet.empty },
    none: bool = true,
};

fn roomRequirement(room: u16) RoomRequirement {
    var out = RoomRequirement{};
    for (&tables.kRoomReqs) |*q| {
        if (!has16(q.places, room)) continue;
        if (q.group) |g| {
            out.groups.set(g);
            out.none = false;
        }
        for (0..4) |i| if (q.sub[i]) |s| {
            out.sub[i].set(s);
            out.none = false;
        };
    }
    return out;
}

/// GetPossibleDungeonSpriteGroups, as written: the group's GroupId (not its
/// DungeonGroupId) is what's looked for in the group lists of sprites.
fn possibleDungeonGroups(sh: *const Shared, groups: *const [kGroupCount]Group, room: *const Room, dnu: *const Lists, dnu_count: usize, out: *[60]u8) usize {
    var needs_key = false;
    for (room.sprites[0..room.n]) |s| needs_key = needs_key or s.has_key;
    const needs_killable = has16(&tables.kShutterRooms, room.id);
    const needs_water = has16(&tables.kWaterRooms, room.id);
    const req = roomRequirement(room.id);
    const plain = !needs_key and !needs_killable and !needs_water and req.none and (dnu_count == 0 or dnu.empty());
    var n: usize = 0;
    for (0x41..0x40 + 60) |id| {
        const g = &groups[id];
        const ok = if (plain) sh.include.any(id, g.sub) else blk: {
            if (dnu.groups.count() > 0 and !dnu.groups.isSet(@as(u8, @truncate(id)))) break :blk false;
            for (0..4) |i| if (dnu.sub[i].count() > 0 and !dnu.sub[i].isSet(g.sub[i])) break :blk false;
            if (req.groups.count() > 0 and !req.groups.isSet(@as(u8, @truncate(id - 0x40)))) break :blk false;
            for (0..4) |i| if (req.sub[i].count() > 0 and !req.sub[i].isSet(g.sub[i])) break :blk false;
            if (needs_killable and !sh.killable.any(id, g.sub)) break :blk false;
            if (needs_key and !sh.keys.any(id, g.sub)) break :blk false;
            if (needs_water and !sh.water.any(id, g.sub)) break :blk false;
            break :blk true;
        };
        if (ok) {
            out[n] = @intCast(id - 0x40);
            n += 1;
        }
    }
    return n;
}

/// Room.RandomizeSprites.
fn randomizeRoom(r: std.Random, groups: *const [kGroupCount]Group, room: *Room) Error!void {
    const g = &groups[0x40 + @as(usize, room.gfx)];
    var possible: [300]u16 = undefined;
    var np: usize = 0;
    for (&tables.kSpriteReqs) |*q| {
        if (usableDungeon(q) and spriteInGroup(q, 0x40 + @as(usize, room.gfx), g.sub) and canSpawnInRoom(q, room.id)) {
            possible[np] = q.id;
            np += 1;
        }
    }
    if (np == 0) return;
    const inPossible = struct {
        fn f(list: []const u16, id: u16) bool {
            return std.mem.indexOfScalar(u16, list, id) != null;
        }
    }.f;
    var killable: [300]u16 = undefined;
    var nk: usize = 0;
    var killable_key: [300]u16 = undefined;
    var nkk: usize = 0;
    var water: [300]u16 = undefined;
    var nw: usize = 0;
    for (&tables.kSpriteReqs) |*q| {
        if (!inPossible(possible[0..np], q.id)) continue;
        if (q.killable) {
            killable[nk] = q.id;
            nk += 1;
            if (!q.cannot_have_key) {
                killable_key[nkk] = q.id;
                nkk += 1;
            }
        }
        if (q.water) {
            water[nw] = q.id;
            nw += 1;
        }
    }
    const shutter = has16(&tables.kShutterRooms, room.id);
    const water_room = has16(&tables.kWaterRooms, room.id);
    var update: [64]usize = undefined;
    var nu: usize = 0;
    var keys = false;
    var shutters = false;
    for (room.sprites[0..room.n], 0..) |s, i| {
        if (!randomizable(s.spriteId())) continue;
        update[nu] = i;
        nu += 1;
        keys = keys or s.has_key;
        shutters = shutters or (shutter and !s.has_key);
    }
    // Enemizer throws for these, and alttpr.com tries another seed.
    if (keys and nkk == 0) return error.Unplaceable;
    if (shutters and nk == 0) return error.Unplaceable;
    if (water_room and nw == 0) return error.Unplaceable;

    if (water_room) {
        for (update[0..nu]) |i| room.sprites[i].set(water[try pick(r, nw)]);
        return;
    }
    // Swimmers stay in the water.
    var j: usize = 0;
    for (possible[0..np]) |id| if (!inPossible(water[0..nw], id)) {
        possible[j] = id;
        j += 1;
    };
    np = j;
    for (update[0..nu]) |i| {
        if (room.sprites[i].has_key) continue;
        // Not in a shutter room, now and then a Stal (the cap of two never
        // bites: it only takes Stal out of the list, where it never is).
        const id = if (!shutter and r.intRangeLessThan(u8, 0, 100) <= 5) kStal else possible[try pick(r, np)];
        room.sprites[i].set(id);
    }
    for (update[0..nu]) |i| if (room.sprites[i].has_key) room.sprites[i].set(killable_key[try pick(r, nkk)]);
    if (shutter) for (update[0..nu]) |i| if (!room.sprites[i].has_key) room.sprites[i].set(killable[try pick(r, nk)]);
}

/// DungeonSprite.UpdateRom: a Wallmaster becomes overlord 9 (one that's
/// still a sprite after leaving warps wrongly), and every sprite that isn't
/// an overlord gets its position bytes written back without parameters.
fn writeRoom(room: *const Room, data: []u8) void {
    for (room.sprites[0..room.n]) |s0| {
        var s = s0;
        if (s.id == kWallmaster) {
            s.id = 9;
            s.byte1 |= 0xE0;
            s.overlord = false;
        }
        if (!s.overlord) {
            data[s.at] = s.byte0;
            data[s.at + 1] = s.byte1;
        }
        data[s.at + 2] = s.id;
    }
}

// ---------------------------------------------------------------------------
// Overworld areas
// ---------------------------------------------------------------------------

/// Enemizer's area ids: the first and second part's tables, 0 to 0x81 and
/// 0x90 to 0xCF.
fn areaIds() [0x82 + 0x40]u16 {
    var out: [0x82 + 0x40]u16 = undefined;
    for (0..0x82) |i| out[i] = @intCast(i);
    for (0..0x40) |i| out[0x82 + i] = @intCast(0x90 + i);
    return out;
}

/// Where area `a`'s list is in kOverworldSpriteOffs: stage 1 for the first
/// part (light and dark world, and the two special areas), stage 2 for the
/// second part's light world.
fn owOffsIndex(a: u16) usize {
    return if (a < 0x90) 144 + @as(usize, a) else 288 + @as(usize, a - 0x90);
}

/// Where area `a`'s sprite set is (OverworldArea.SetGraphicsBlockAddress):
/// an index into kOverworldSpriteGfx, or 0x100 plus one into the special
/// areas'.
fn owGfxIndex(a: u16) usize {
    if (a == 0x80 or a == 0x81) return 0x100 + @as(usize, a - 0x80);
    if (a < 0x40) return 0x40 + @as(usize, a);
    if (a < 0x80) return 0xC0 + @as(usize, a - 0x40);
    return 0x80 + @as(usize, a - 0x90);
}

const Area = struct {
    id: u16,
    gfx: u8,
    /// Where its entries start in the overworld data, and how many.
    at: usize,
    n: usize,
};

fn spritesOfArea(data: []const u8, area: Area, out: *[64]u16) usize {
    var n: usize = 0;
    for (0..area.n) |k| {
        if (n == out.len) break;
        out[n] = data[area.at + k * 3 + 2];
        n += 1;
    }
    return n;
}

/// OverworldArea.RandomizeSprites and RandomizeBushSprite.
fn randomizeArea(r: std.Random, groups: *const [kGroupCount]Group, area: Area, data: []u8, bush: *[kBushTableSize]u8) Error!void {
    if (area.gfx >= kGroupCount) return error.Unplaceable;
    const g = &groups[area.gfx];
    var possible: [300]u16 = undefined;
    var np: usize = 0;
    for (&tables.kSpriteReqs) |*q| {
        if (usableOverworld(q) and spriteInGroup(q, area.gfx, g.sub)) {
            possible[np] = q.id;
            np += 1;
        }
    }
    if (np > 0) {
        var update: [64]usize = undefined;
        var nu: usize = 0;
        for (0..area.n) |k| {
            if (randomizable(data[area.at + k * 3 + 2])) {
                update[nu] = k;
                nu += 1;
            }
        }
        for (update[0..nu]) |k| data[area.at + k * 3 + 2] = @intCast(possible[try pick(r, np)]);
        var fish: usize = 0;
        for (update[0..nu]) |k| fish += @intFromBool(data[area.at + k * 3 + 2] == kFloppingFish);
        if (fish > 1) {
            var others: [300]u16 = undefined;
            var j: usize = 0;
            for (possible[0..np]) |id| if (id != kFloppingFish) {
                others[j] = id;
                j += 1;
            };
            if (j > 0) {
                var first = true;
                for (update[0..nu]) |k| if (data[area.at + k * 3 + 2] == kFloppingFish) {
                    if (first) {
                        first = false;
                        continue;
                    }
                    data[area.at + k * 3 + 2] = @intCast(others[try pick(r, j)]);
                };
            }
        }
    }
    // Under the bushes: any of the same that isn't an overlord.
    if (np > 0 and area.id < kBushTableSize) bush[area.id] = @intCast(possible[try pick(r, np)]);
}

// ---------------------------------------------------------------------------
// The whole of it
// ---------------------------------------------------------------------------

/// The rooms being shuffled: too big for the stack.
var g_rooms: [kRoomCount]Room = undefined;

fn attempt(r: std.Random, in: *const Input, plan: *Plan) Error!void {
    const sh = Shared.make();
    var groups: [kGroupCount]Group = undefined;
    for (&groups, in.groups) |*g, s| g.* = .{ .sub = s };

    // BossRandomizer.SetBossSpriteGroups, when it ran.
    for (in.boss_groups) |b| {
        const req = reqOf(b.sprite) orelse continue;
        const g = &groups[0x40 + @as(usize, b.group)];
        for (0..4) |i| g.preserve[i] = req.sub[i].len > 0;
    }

    // --- dungeons (DungeonEnemyRandomizer)
    try setupDungeonGroups(r, &groups);
    randomizeGroups(r, &groups, true);

    const rooms = &g_rooms;
    var at: usize = 0;
    for (0..kRoomCount) |i| {
        const src = in.room_sprites[i];
        if (at + src.len > plan.room_data.len) return error.Unplaceable;
        @memcpy(plan.room_data[at..][0..src.len], src);
        plan.room_offs[i] = @intCast(at);
        rooms[i] = loadRoom(@intCast(i), in.room_gfx[i], plan.room_data[0 .. at + src.len], at);
        at += src.len;
    }

    // RandomizeRoomSpriteGroups.
    for (rooms) |*room| {
        if (has16(&tables.kDontRandomizeRooms, room.id)) continue;
        var dnu = Lists{};
        var dnu_count: usize = 0;
        for (&tables.kSpriteReqs) |*q| {
            if (!q.do_not_randomize or !canSpawnInRoom(q, room.id) or !room.hasSprite(q.id)) continue;
            dnu.add(q);
            dnu_count += 1;
        }
        var possible: [60]u8 = undefined;
        const n = possibleDungeonGroups(&sh, &groups, room, &dnu, dnu_count, &possible);
        if (n > 0) room.gfx = possible[r.uintLessThan(usize, n)];
    }
    for (&groups, 0..) |*g, id| {
        if (id < 0x40) continue;
        for (g.force[0..g.n_force]) |list| for (list) |room| if (room < kRoomCount) {
            rooms[room].gfx = @intCast(id - 0x40);
        };
    }
    for (rooms) |*room| {
        if (has16(&tables.kDontRandomizeRooms, room.id)) continue;
        if (0x40 + @as(usize, room.gfx) >= kGroupCount) return error.Unplaceable;
        try randomizeRoom(r, &groups, room);
    }
    for (rooms) |*room| {
        plan.room_gfx[room.id] = room.gfx;
        writeRoom(room, &plan.room_data);
    }

    // --- the overworld (OverworldEnemyRandomizer)
    setupOverworldGroups(&groups);
    if (in.ow_sprites.len > plan.ow_data.len) return error.Unplaceable;
    @memcpy(plan.ow_data[0..in.ow_sprites.len], in.ow_sprites);
    const ow = plan.ow_data[0..in.ow_sprites.len];
    // The bird on the Lost Woods' stump moves down a little (0x04CF4F).
    {
        const off = in.ow_offs[owOffsIndex(0)];
        if (off + 6 < ow.len and ow[off + 3] == 0x0B and ow[off + 5] == 0x00) ow[off + 3] = 0x10;
    }
    randomizeGroups(r, &groups, false);

    plan.ow_gfx = in.ow_gfx;
    plan.special_gfx = in.special_gfx;
    plan.bush = @splat(0);
    const ids = areaIds();
    var areas: [ids.len]Area = undefined;
    for (ids, &areas) |a, *area| {
        const gi = owGfxIndex(a);
        const off = in.ow_offs[owOffsIndex(a)];
        var n: usize = 0;
        while (off + n * 3 < ow.len and ow[off + n * 3] != 0xff) n += 1;
        area.* = .{ .id = a, .gfx = if (gi >= 0x100) in.special_gfx[gi - 0x100] else in.ow_gfx[gi], .at = off, .n = n };
    }
    // RandomizeAreaSpriteGroups.
    for (&areas) |*area| {
        if (has16(&tables.kDontRandomizeAreas, area.id)) continue;
        var dnu = Lists{};
        var dnu_count: usize = 0;
        var spr: [64]u16 = undefined;
        const ns = spritesOfArea(ow, area.*, &spr);
        for (&tables.kSpriteReqs) |*q| {
            if (!q.do_not_randomize or std.mem.indexOfScalar(u16, spr[0..ns], q.id) == null) continue;
            dnu.add(q);
            dnu_count += 1;
        }
        var possible: [64]u8 = undefined;
        var np: usize = 0;
        for (1..0x40) |id| {
            const g = &groups[id];
            if (dnu_count > 0) {
                if (dnu.groups.count() > 0 and !dnu.groups.isSet(@as(u8, @truncate(id)))) continue;
                const ok = for (0..4) |i| {
                    if (dnu.sub[i].count() > 0 and !dnu.sub[i].isSet(g.sub[i])) break false;
                } else true;
                if (!ok) continue;
            }
            possible[np] = @intCast(id);
            np += 1;
        }
        if (np == 0) continue;
        area.gfx = possible[r.uintLessThan(usize, np)];
    }
    for (&tables.kOverworldReqs) |*q| {
        const gid = q.group orelse continue;
        for (&areas) |*area| if (has16(q.places, area.id)) {
            area.gfx = gid;
        };
    }
    for (&areas) |*area| {
        if (has16(&tables.kDontRandomizeAreas, area.id)) continue;
        try randomizeArea(r, &groups, area.*, ow, &plan.bush);
    }
    // OverworldArea.UpdateRom: falling rocks go to the area's corner, a
    // Wallmaster is the overworld's, the one that drops Link at Houlihan.
    for (&areas) |*area| {
        const gi = owGfxIndex(area.id);
        if (gi >= 0x100) plan.special_gfx[gi - 0x100] = area.gfx else plan.ow_gfx[gi] = area.gfx;
        for (0..area.n) |k| {
            const e = ow[area.at + k * 3 ..][0..3];
            if (e[2] == kFallingRocks) {
                e[0] = 0;
                e[1] = 0;
            }
            if (e[2] == kWallmaster) e[2] = kOverworldWallmaster;
        }
    }

    for (&groups, &plan.groups) |*g, *o| o.* = g.sub;
}

/// The shuffle for seed `seed`, from the game's data `in`, into `plan`.
/// False only if it never comes out, which no seed has done.
pub fn make(seed: u64, in: *const Input, plan: *Plan) bool {
    for (0..32) |t| {
        var prng = std.Random.DefaultPrng.init(seed ^ (enemizer.kEnemySalt +% @as(u64, t) *% 0x9e37_79b9_7f4a_7c15));
        attempt(prng.random(), in, plan) catch continue;
        plan.tries = @intCast(t + 1);
        return true;
    }
    return false;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

const testing = std.testing;
const gfx_tables = @import("../load_gfx_tables.zig");

fn forced(room: u16) bool {
    for (&tables.kRoomReqs) |*q| if (q.group != null and has16(q.places, room)) return true;
    return false;
}

/// A made-up world: every room with a couple of the same enemies, a key
/// drop in some, and a few overworld areas.
const TestWorld = struct {
    rooms: [kRoomCount][16]u8 = undefined,
    room_lists: [kRoomCount][]const u8 = undefined,
    ow: [1 + 7 * 8]u8 = undefined,
    offs: [kOverworldOffsCount]u16 = @splat(0),

    fn input(t: *TestWorld) Input {
        for (0..kRoomCount) |i| {
            // Three Gibdos, the second with a key, in a room that uses set
            // 4. The rooms that must have a set of their own (houses, caves)
            // have no key, as none of the game's has.
            t.rooms[i] = .{ 0, 0x05, 0x04, 0x8b, 0x06, 0x08, 0x8b, 0xfe, 0x00, 0xe4, 0x07, 0x09, 0x8b, 0xff, 0, 0 };
            if (forced(@intCast(i))) t.rooms[i][7..10].* = .{ 0x08, 0x0a, 0x8b };
            t.room_lists[i] = t.rooms[i][0..14];
        }
        t.ow[0] = 0xff;
        // Area 0x18 (Kakariko): three octoroks; area 0x29 a fish and two
        // more fish.
        const a = [_]u8{ 0x10, 0x10, 0x08, 0x12, 0x12, 0x08, 0x14, 0x14, 0x08, 0xff };
        const b = [_]u8{ 0x10, 0x10, 0xd2, 0x12, 0x12, 0xd2, 0x14, 0x14, 0xd2, 0xff };
        @memcpy(t.ow[1..][0..a.len], &a);
        @memcpy(t.ow[1 + a.len ..][0..b.len], &b);
        t.offs[owOffsIndex(0x18)] = 1;
        t.offs[owOffsIndex(0x29)] = 1 + a.len;
        var gfx: [256]u8 = @splat(7);
        gfx[0x40 + 0x18] = 7;
        return .{
            .groups = gfx_tables.kSpriteTilesets,
            .room_gfx = @splat(4),
            .room_sprites = t.room_lists,
            .ow_sprites = t.ow[0 .. 1 + a.len + b.len],
            .ow_offs = &t.offs,
            .ow_gfx = gfx,
            .special_gfx = .{ 12, 14 },
        };
    }
};

var test_plan: Plan = .{};
var test_plan2: Plan = .{};

test "the shuffle is the seed's: the same seed makes the same enemies" {
    var t = TestWorld{};
    const in = t.input();
    try testing.expect(make(5, &in, &test_plan));
    try testing.expect(make(5, &in, &test_plan2));
    try testing.expectEqualSlices(u8, &test_plan.room_data, &test_plan2.room_data);
    try testing.expectEqualSlices(u8, &test_plan.room_gfx, &test_plan2.room_gfx);
    try testing.expectEqualSlices(u8, test_plan.ow_data[0..in.ow_sprites.len], test_plan2.ow_data[0..in.ow_sprites.len]);
    try testing.expectEqualDeep(test_plan.groups, test_plan2.groups);
    try testing.expect(make(6, &in, &test_plan2));
    try testing.expect(!std.mem.eql(u8, &test_plan.room_data, &test_plan2.room_data));
}

/// Whether every sprite of room `room` fits its sprite set the way
/// Enemizer's Room.AllSpritesValid checks it.
fn roomValid(plan: *const Plan, room: usize) bool {
    const g = plan.groups[0x40 + @as(usize, plan.room_gfx[room])];
    var i: usize = plan.room_offs[room] + 1;
    while (plan.room_data[i] != 0xff) : (i += 3) {
        const id = plan.room_data[i + 2];
        if (id == kKey or id == kStal) continue;
        // Overlords (a Wallmaster turned into one among them) need no sheet.
        if (plan.room_data[i + 1] & 0xE0 == 0xE0 and plan.room_data[i] & 0x60 != 0x60) continue;
        const q = reqOf(id) orelse continue;
        for (0..4) |k| if (q.sub[k].len > 0 and std.mem.indexOfScalar(u8, q.sub[k], g[k]) == null) return false;
    }
    return true;
}

test "every shuffled room's enemies fit its sprite set and the room's rules" {
    var t = TestWorld{};
    const in = t.input();
    for (0..20) |seed| {
        try testing.expect(make(seed, &in, &test_plan));
        for (0..kRoomCount) |room| {
            if (has16(&tables.kDontRandomizeRooms, @intCast(room))) continue;
            // (A house's or a cave's set may have no enemy at all, and the
            // room keeps what it had.)
            if (!forced(@intCast(room))) try testing.expect(roomValid(&test_plan, room));
            const at = test_plan.room_offs[room];
            const d = test_plan.room_data[at..];
            // The key marker stays, and the sprite before it can carry it
            // (in a water room it's a swimmer like the rest, as Enemizer
            // has it).
            if (!forced(@intCast(room))) {
                try testing.expectEqual(kKey, d[1 + 3 * 2 + 2]);
                const keyed = reqOf(d[1 + 3 + 2]).?;
                if (!has16(&tables.kWaterRooms, @intCast(room)))
                    try testing.expect(keyed.killable and !keyed.cannot_have_key);
            }
            // Shutter rooms: everything killable (a Stal never).
            if (has16(&tables.kShutterRooms, @intCast(room)) and !has16(&tables.kWaterRooms, @intCast(room))) {
                for ([_]usize{ 1, 1 + 9 }) |e| try testing.expect(reqOf(d[e + 2]).?.killable);
            }
            // Water rooms: swimmers only.
            if (has16(&tables.kWaterRooms, @intCast(room))) {
                for ([_]usize{ 1, 1 + 3, 1 + 9 }) |e| try testing.expect(reqOf(d[e + 2]).?.water);
            }
            // Nothing a room excludes.
            for ([_]usize{ 1, 1 + 3, 1 + 9 }) |e| {
                const id = d[e + 2];
                if (id == kStal) continue;
                if (d[e + 1] & 0xE0 == 0xE0) {
                    // A Wallmaster, as the overlord, where it may go.
                    try testing.expectEqual(@as(u8, 9), id);
                    try testing.expect(canSpawnInRoom(reqOf(kWallmaster).?, @intCast(room)));
                    continue;
                }
                try testing.expect(canSpawnInRoom(reqOf(id).?, @intCast(room)));
                // Parameters are gone.
                try testing.expectEqual(@as(u8, 0), d[e] & 0x60);
                try testing.expectEqual(@as(u8, 0), d[e + 1] & 0xE0);
            }
        }
    }
}

test "rooms Enemizer leaves alone keep their enemies, and forced rooms their sets" {
    var t = TestWorld{};
    const in = t.input();
    try testing.expect(make(77, &in, &test_plan));
    for (tables.kDontRandomizeRooms) |room| {
        const at = test_plan.room_offs[room];
        try testing.expectEqual(@as(u8, 0x8b), test_plan.room_data[at + 3]);
    }
    for (&tables.kRoomReqs) |*q| {
        _ = q.group orelse continue;
        for (q.places) |room| {
            // The set with the highest id that forces the room wins.
            var last: u8 = 0;
            for (&tables.kRoomReqs) |*q2| if (q2.group != null and has16(q2.places, room)) {
                last = @max(last, q2.group.?);
            };
            try testing.expectEqual(last, test_plan.room_gfx[room]);
        }
    }
}

test "kept sheets stay, and the rest are Enemizer's picks" {
    var t = TestWorld{};
    const in = t.input();
    try testing.expect(make(3, &in, &test_plan));
    for (&tables.kRoomReqs) |*q| {
        const g = q.group orelse continue;
        for (0..4) |i| if (q.sub[i]) |s| {
            // The last requirement for a group wins.
            var want = s;
            for (&tables.kRoomReqs) |*q2| if (q2.group == g) if (q2.sub[i]) |s2| {
                want = s2;
            };
            try testing.expectEqual(want, test_plan.groups[0x40 + @as(usize, g)][i]);
        };
    }
    // Sets outside the dungeon's and overworld's ranges aren't touched.
    try testing.expectEqualDeep(gfx_tables.kSpriteTilesets[0], test_plan.groups[0]);
    for (0x40 + 60..kGroupCount) |id| try testing.expectEqualDeep(gfx_tables.kSpriteTilesets[id], test_plan.groups[id]);
}

test "overworld areas: one flopping fish, forced sets, and a bush enemy" {
    var t = TestWorld{};
    const in = t.input();
    for (0..30) |seed| {
        try testing.expect(make(seed, &in, &test_plan));
        var fish: usize = 0;
        const at = t.offs[owOffsIndex(0x29)];
        for (0..3) |k| fish += @intFromBool(test_plan.ow_data[at + k * 3 + 2] == kFloppingFish);
        // All three stay fish only when the area's set has no enemy at all.
        try testing.expect(fish <= 1 or fish == 3);
        // Every area's enemies fit the area's set.
        for ([_]u16{ 0x18, 0x29 }) |a| {
            const g = test_plan.groups[test_plan.ow_gfx[owGfxIndex(a)]];
            const o = t.offs[owOffsIndex(a)];
            for (0..3) |k| {
                // A sprite an area's set can't change stays as it was.
                if (test_plan.ow_data[o + k * 3 + 2] == t.ow[o + k * 3 + 2]) continue;
                const q = reqOf(test_plan.ow_data[o + k * 3 + 2]).?;
                try testing.expect(usableOverworld(q));
                for (0..4) |i| if (q.sub[i].len > 0) try testing.expect(std.mem.indexOfScalar(u8, q.sub[i], g[i]) != null);
            }
        }
        for (&tables.kOverworldReqs) |*q| for (q.places) |a| {
            if (a >= 0x82 and (a < 0x90 or a >= 0xD0)) continue;
            const gi = owGfxIndex(a);
            const got = if (gi >= 0x100) test_plan.special_gfx[gi - 0x100] else test_plan.ow_gfx[gi];
            var want = q.group.?;
            for (&tables.kOverworldReqs) |*q2| if (has16(q2.places, a)) {
                want = q2.group.?;
            };
            try testing.expectEqual(want, got);
        };
    }
}

test "a Wallmaster is written as the overlord, and parameters go everywhere" {
    var room = loadRoom(1, 4, &.{ 0, 0x65, 0x24, 0x90, 0x7f, 0x43, 0x85, 0xff }, 0);
    // A Wallmaster keeps its parameters until it's written.
    try testing.expectEqual(@as(u8, 0x65), room.sprites[0].byte0);
    try testing.expectEqual(@as(u8, 0x1f), room.sprites[1].byte0);
    var out: [8]u8 = .{ 0, 0x65, 0x24, 0x90, 0x7f, 0x43, 0x85, 0xff };
    writeRoom(&room, &out);
    try testing.expectEqualSlices(u8, &.{ 0, 0x65, 0xe4, 0x09, 0x1f, 0x03, 0x85, 0xff }, &out);
    room.sprites[1].set(0x8b);
    try testing.expectEqual(@as(u16, 0x8b), room.sprites[1].spriteId());
}

test "Enemizer's tables are whole" {
    // Every requirement names real sheets, and the overlords are 0x100 up.
    for (&tables.kSpriteReqs) |*q| {
        if (q.overlord and q.id < 0xF3) return error.TestUnexpectedResult;
    }
    try testing.expect(reqOf(0xB8) != null); // the Mimic
    try testing.expect(randomizable(0x8b));
    try testing.expect(!randomizable(0xE4));
    try testing.expectEqual(@as(usize, 0x56), owGfxIndex(0x16));
    try testing.expectEqual(@as(usize, 0xC2), owGfxIndex(0x42));
    try testing.expectEqual(@as(usize, 0x82), owGfxIndex(0x92));
    try testing.expectEqual(@as(usize, 144 + 0x81), owOffsIndex(0x81));
    try testing.expectEqual(@as(usize, 288 + 2), owOffsIndex(0x92));
}
