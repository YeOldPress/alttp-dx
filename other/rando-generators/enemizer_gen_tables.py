#!/usr/bin/env python3
"""Turns Enemizer's C# data (cassidoxa/Enimizer 6.1.0.180) into src/rando/enemy_tables.zig.

Reads: EnemyRandomizer/SpriteConstants.cs, SpriteRequirement.cs,
Dungeon/RoomConstants.cs, Dungeon/RoomRequirement.cs,
Overworld/OverworldGroupRequirementCollection.cs, Overworld/OverworldAreaConstants.cs,
PotListing.cs, and EnemizerCLI.Core/tiles/*.json.
"""
import json, os, re, sys

ROOT = sys.argv[1]  # .../cassidoxa-Enimizer
OUT = sys.argv[2]
LIB = os.path.join(ROOT, "EnemizerLibrary")
ER = os.path.join(LIB, "EnemyRandomizer")


def read(p):
    with open(p, encoding="utf-8-sig") as f:
        return f.read()


def strip_comments(s):
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.S)
    s = re.sub(r"//[^\n]*", "", s)
    return s


# ------------------------------------------------------------- constants
sc_src = strip_comments(read(os.path.join(ER, "SpriteConstants.cs")))
sprite_const = {}
for m in re.finditer(r"\b(\w+)\s*=\s*(0x[0-9A-Fa-f]+|\d+)\s*[,;]", sc_src):
    sprite_const[m.group(1)] = int(m.group(2), 0)
sprite_names = {}
for m in re.finditer(r'\{\s*(0x[0-9A-Fa-f]+|\d+)\s*,\s*"([^"]*)"\s*\}', read(os.path.join(ER, "SpriteConstants.cs"))):
    sprite_names.setdefault(int(m.group(1), 0), m.group(2))

rc_src = strip_comments(read(os.path.join(ER, "Dungeon", "RoomConstants.cs")))
room_const = {}
for m in re.finditer(r"\b(R\d+_\w+)\s*=\s*(\d+)", rc_src):
    room_const[m.group(1)] = int(m.group(2))

oa_src = strip_comments(read(os.path.join(ER, "Overworld", "OverworldAreaConstants.cs")))
area_const = {}
for m in re.finditer(r"\b(A[0-9A-F]{3}_\w+)\s*=\s*(0x[0-9A-Fa-f]+|\d+)", oa_src):
    area_const[m.group(1)] = int(m.group(2), 0)


def room_array(src, name):
    m = re.search(r"\b" + name + r"\s*=\s*\{(.*?)\};", src, re.S)
    return [resolve(t, src) for t in split_args(m.group(1))]


def split_args(s):
    return [t.strip() for t in s.split(",") if t.strip()]


arrays = {}


def resolve(tok, src=None):
    tok = tok.strip()
    tok = re.sub(r"^\(\w+\)", "", tok)
    if re.fullmatch(r"0x[0-9A-Fa-f]+|\d+", tok):
        return int(tok, 0)
    if tok.startswith("SpriteConstants."):
        return sprite_const[tok.split(".", 1)[1]]
    if tok.startswith("RoomIdConstants."):
        return room_const[tok.split(".", 1)[1]]
    if tok.startswith("OverworldAreaConstants."):
        return area_const[tok.split(".", 1)[1]]
    if tok in room_const:
        return room_const[tok]
    if tok in area_const:
        return area_const[tok]
    if tok in sprite_const:
        return sprite_const[tok]
    raise ValueError("can't resolve " + tok)


def resolve_list(args):
    out = []
    for t in split_args(args):
        if t in arrays:
            out.extend(arrays[t])
        else:
            out.append(resolve(t))
    return out


room_sets = {n: room_array(rc_src, n) for n in ["NeedKillable_doors", "WaterRoom", "DontRandomizeRooms", "BossRooms"]}
dont_randomize_areas = [resolve(t) for t in split_args(re.search(r"DoNotRandomizeAreas\s*=\s*\{(.*?)\};", oa_src, re.S).group(1))]

# ------------------------------------------------------ sprite requirements
sr_src = strip_comments(read(os.path.join(ER, "SpriteRequirement.cs")))
for n in ["DontUseImmovableSpritesRooms", "DontUseFlyingSprites", "DungeonRooms"]:
    arrays[n] = room_array(sr_src, n)

ctor = sr_src[sr_src.index("public SpriteRequirementCollection()"):]
reqs = []
for m in re.finditer(r"SpriteRequirements\.Add\(SpriteRequirement\.New\(([^)]*)\)(.*?)\);\s*(?=SpriteRequirements\.Add|\}|$)", ctor, re.S):
    r = dict(id=resolve(m.group(1)), overlord=False, boss=False, dnr=False, killable=False, npc=False,
             never_dungeon=False, never_overworld=False, no_key=False, object=False, absorbable=False,
             water=False, enemy=True, groups=[], sub=[[], [], [], []], excluded=[], dnr_rooms=[], spawnable=[])
    for c in re.finditer(r"\.(\w+)\(([^()]*)\)", m.group(2)):
        f, a = c.group(1), c.group(2)
        if f == "SetBoss": r["boss"] = True; r["dnr"] = True
        elif f == "SetNPC": r["npc"] = True; r["dnr"] = True; r["enemy"] = False
        elif f == "SetNeverUse": r["never_dungeon"] = True; r["never_overworld"] = True
        elif f == "SetNeverUseDungeon": r["never_dungeon"] = True
        elif f == "SetNeverUseOverworld": r["never_overworld"] = True
        elif f == "SetDoNotRandomize": r["dnr"] = True
        elif f == "SetIsEnemySprite": r["enemy"] = True
        elif f == "SetNotEnemySprite": r["enemy"] = False
        elif f == "SetWaterSprite": r["water"] = True; r["no_key"] = True
        elif f == "SetOverlord": r["dnr"] = True; r["overlord"] = True
        elif f == "SetAbsorbable": r["absorbable"] = True; r["no_key"] = True
        elif f == "SetCannotHaveKey": r["no_key"] = True
        elif f == "SetIsObject": r["object"] = True; r["enemy"] = False
        elif f == "SetKillable": r["killable"] = True
        elif f == "AddGroup": r["groups"] += resolve_list(a)
        elif f.startswith("AddSubgroup"): r["sub"][int(f[-1])] += resolve_list(a)
        elif f == "AddExcludedRooms": r["excluded"] += resolve_list(a)
        elif f == "AddDontRandomizeRooms": r["dnr_rooms"] += resolve_list(a)
        elif f == "AddSpawnableRooms": r["spawnable"] += resolve_list(a)
        elif f in ("SetParameters", "IsSpecialGlitched"): pass
        else: raise ValueError("unknown call " + f)
    reqs.append(r)
assert len(reqs) == ctor.count("SpriteRequirements.Add("), (len(reqs), ctor.count("SpriteRequirements.Add("))

# ------------------------------------------------------ room requirements
rr_src = strip_comments(read(os.path.join(ER, "Dungeon", "RoomRequirement.cs")))
fill = rr_src[rr_src.index("void FillRoomRequirements()"):]
room_reqs = []
for m in re.finditer(r"new RoomGroupRequirement\((.*?)\)\);", fill, re.S):
    args = split_args(m.group(1))
    vals = [None if a == "null" else resolve(a) for a in args[:5]]
    room_reqs.append(dict(group=vals[0], sub=vals[1:5], rooms=[resolve(a) for a in args[5:]]))

og_src = strip_comments(read(os.path.join(ER, "Overworld", "OverworldGroupRequirementCollection.cs")))
ow_reqs = []
for m in re.finditer(r"new OverworldGroupRequirement\((.*?)\)\);", og_src, re.S):
    args = split_args(m.group(1))
    vals = [None if a == "null" else resolve(a) for a in args[:5]]
    ow_reqs.append(dict(group=vals[0], sub=vals[1:5], areas=[resolve(a) for a in args[5:]]))

# ------------------------------------------------------ pots
pl_src = strip_comments(read(os.path.join(LIB, "PotListing.cs")))
pots = []
for m in re.finditer(r"new GameRoom\(\s*(\d+)\s*,\s*new EmptyPot\[\]\s*\{(.*?)\}\s*,\s*new byte\[\]\s*\{(.*?)\}\s*\)", pl_src, re.S):
    ps = []
    for p in re.finditer(r"new EmptyPot\(([^)]*)\)", m.group(2)):
        a = [int(x, 0) for x in split_args(p.group(1))]
        ps.append((a[0], a[1], a[2] if len(a) > 2 else 0))
    items = [int(x, 0) for x in split_args(m.group(3))]
    pots.append(dict(room=int(m.group(1)), pots=ps, items=items))
assert len(pots) == pl_src.count("new GameRoom(")

# ------------------------------------------------------ tile patterns
tile_dir = os.path.join(ROOT, "EnemizerCLI.Core", "tiles")
tiles = []
for fn in sorted(os.listdir(tile_dir)):
    d = json.loads(read(os.path.join(tile_dir, fn)))
    tiles.append((fn[:-5], d.get("Speed", 0xE0), [(t["x"], t["y"]) for t in d["Items"]]))

# ------------------------------------------------------ write
o = []
w = o.append
w("//! Enemizer's data tables, generated from the C# of the version alttpr.com")
w("//! runs (github.com/cassidoxa/Enimizer, 6.1.0.180, WTFPL) by")
w("//! other/rando-generators/enemizer_gen_tables.py. Don't edit by hand.")
w("//!")
w("//! - kSpriteReqs: SpriteRequirementCollection (SpriteRequirement.cs), what")
w("//!   each sprite needs of a room's sprite set and where it may go.")
w("//! - kRoomReqs: RoomGroupRequirementCollection (RoomRequirement.cs).")
w("//! - kOverworldReqs: OverworldGroupRequirementCollection.")
w("//! - The room and area lists of RoomConstants.cs and OverworldAreaConstants.cs.")
w("//! - kPotRooms: PotListing.cs's roomList, every pot of a room and what's in them.")
w("//! - kTilePatterns: the tile rooms' patterns, EnemizerCLI.Core/tiles/*.json.")
w("")
w("pub const SpriteReq = struct {")
w("    /// A sprite's type, or an overlord's plus 0x100 (DungeonSprite.SpriteId).")
w("    id: u16,")
w("    overlord: bool = false,")
w("    boss: bool = false,")
w("    do_not_randomize: bool = false,")
w("    killable: bool = false,")
w("    npc: bool = false,")
w("    never_use_dungeon: bool = false,")
w("    never_use_overworld: bool = false,")
w("    cannot_have_key: bool = false,")
w("    is_object: bool = false,")
w("    absorbable: bool = false,")
w("    water: bool = false,")
w("    /// IsEnemySprite: on unless it's an NPC or an object.")
w("    enemy: bool = true,")
w("    /// The dungeon sprite groups (DungeonGroupId) it can be in, if only some.")
w("    groups: []const u8 = &.{},")
w("    /// The sheets each of a group's four subgroups must be, if only some.")
w("    sub: [4][]const u8 = .{ &.{}, &.{}, &.{}, &.{} },")
w("    excluded_rooms: []const u16 = &.{},")
w("    dont_randomize_rooms: []const u16 = &.{},")
w("    spawnable_rooms: []const u16 = &.{},")
w("};")
w("")
w("pub const GroupReq = struct {")
w("    group: ?u8,")
w("    sub: [4]?u8,")
w("    /// Rooms (or overworld areas) that must use it.")
w("    places: []const u16,")
w("};")
w("")


def zlist(t, xs):
    return "&.{" + ", ".join(str(x) for x in xs) + "}"


def opt(v):
    return "null" if v is None else str(v)


w("pub const kSpriteReqs = [_]SpriteReq{")
flags = [("overlord", "overlord"), ("boss", "boss"), ("dnr", "do_not_randomize"), ("killable", "killable"), ("npc", "npc"),
         ("never_dungeon", "never_use_dungeon"), ("never_overworld", "never_use_overworld"), ("no_key", "cannot_have_key"),
         ("object", "is_object"), ("absorbable", "absorbable"), ("water", "water")]
for r in reqs:
    parts = [".id = 0x%x" % r["id"]]
    for k, n in flags:
        if r[k]: parts.append(".%s = true" % n)
    if not r["enemy"]: parts.append(".enemy = false")
    if r["groups"]: parts.append(".groups = " + zlist("u8", r["groups"]))
    if any(r["sub"]): parts.append(".sub = .{ " + ", ".join(zlist("u8", s) for s in r["sub"]) + " }")
    if r["excluded"]: parts.append(".excluded_rooms = " + zlist("u16", r["excluded"]))
    if r["dnr_rooms"]: parts.append(".dont_randomize_rooms = " + zlist("u16", r["dnr_rooms"]))
    if r["spawnable"]: parts.append(".spawnable_rooms = " + zlist("u16", r["spawnable"]))
    name = sprite_names.get(r["id"], "")
    w("    .{ " + ", ".join(parts) + " }," + (" // " + name if name else ""))
w("};")
w("")
w("pub const kRoomReqs = [_]GroupReq{")
for r in room_reqs:
    w("    .{ .group = %s, .sub = .{ %s }, .places = %s }," % (opt(r["group"]), ", ".join(opt(s) for s in r["sub"]), zlist("u16", r["rooms"])))
w("};")
w("")
w("pub const kOverworldReqs = [_]GroupReq{")
for r in ow_reqs:
    w("    .{ .group = %s, .sub = .{ %s }, .places = %s }," % (opt(r["group"]), ", ".join(opt(s) for s in r["sub"]), zlist("u16", r["areas"])))
w("};")
w("")
w("/// RoomIdConstants.NeedKillable_doors: rooms whose doors open once everything's dead.")
w("pub const kShutterRooms = [_]u16{ " + ", ".join(map(str, room_sets["NeedKillable_doors"])) + " };")
w("/// RoomIdConstants.WaterRoom.")
w("pub const kWaterRooms = [_]u16{ " + ", ".join(map(str, room_sets["WaterRoom"])) + " };")
w("/// RoomIdConstants.DontRandomizeRooms.")
w("pub const kDontRandomizeRooms = [_]u16{ " + ", ".join(map(str, room_sets["DontRandomizeRooms"])) + " };")
w("/// RoomIdConstants.BossRooms.")
w("pub const kBossRooms = [_]u16{ " + ", ".join(map(str, room_sets["BossRooms"])) + " };")
w("/// OverworldAreaConstants.DoNotRandomizeAreas.")
w("pub const kDontRandomizeAreas = [_]u16{ " + ", ".join("0x%x" % a for a in dont_randomize_areas) + " };")
w("")
w("pub const Pot = struct {")
w("    /// The pot's place, the two bytes of its entry in the room's secrets list.")
w("    x: u8,")
w("    y: u8,")
w("    /// 0 anything can go there, 1 kept for a key, 2 for a switch, 3 for a hole.")
w("    reserved: u8 = 0,")
w("};")
w("")
w("pub const PotRoom = struct {")
w("    room: u16,")
w("    pots: []const Pot,")
w("    /// What the room's pots hold, Enemizer's secret ids (0x80 a hole, 0x88 a switch).")
w("    items: []const u8,")
w("};")
w("")
w("pub const kPotRooms = [_]PotRoom{")
for p in pots:
    ps = ", ".join((".{ .x = 0x%02x, .y = 0x%02x%s }" % (x, y, (", .reserved = %d" % r) if r else "")) for x, y, r in p["pots"])
    w("    .{ .room = %d, .pots = &.{ %s }, .items = &.{ %s } }," % (p["room"], ps, ", ".join("0x%02x" % i for i in p["items"])))
w("};")
w("")
w("pub const TilePattern = struct {")
w("    name: []const u8,")
w("    speed: u8,")
w("    /// The tiles, in the order they fly, as the pattern's grid has them.")
w("    tiles: []const [2]u8,")
w("};")
w("")
w("pub const kTilePatterns = [_]TilePattern{")
for name, speed, ts in tiles:
    w('    .{ .name = "%s", .speed = %d, .tiles = &.{ %s } },' % (name, speed, ", ".join(".{ %d, %d }" % t for t in ts)))
w("};")
w("")

with open(OUT, "w") as f:
    f.write("\n".join(o))
print("sprite reqs", len(reqs), "room reqs", len(room_reqs), "ow reqs", len(ow_reqs), "pot rooms", len(pots), "tiles", len(tiles))
