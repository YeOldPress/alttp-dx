# Generates src/rando/er/data.zig from the ALttP Entrance Randomizer's
# Regions.py, InvertedRegions.py, Dungeons.py and EntranceShuffle.py, read
# with the ast module only.
import ast, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *

regions_tree = parse('Regions.py')
inv_tree = parse('InvertedRegions.py')
es_tree = parse('EntranceShuffle.py')
dun_tree = parse('Dungeons.py')

open_regs = regions_from(regions_tree, 'create_regions')
inv_regs = regions_from(inv_tree, 'create_inverted_regions')
reg_assigns = module_assigns(regions_tree)
location_table = reg_assigns['location_table']
es = module_assigns(es_tree)

# ---------------------------------------------------------------- dungeons
dungeons = []  # (name, [regions], inverted?) in ER order
for st in ast.walk(dun_tree):
    if isinstance(st, ast.FunctionDef) and st.name == 'create_dungeons':
        fn = st
def walk_dungeons(body, mode):
    for st in body:
        if isinstance(st, ast.Assign) and isinstance(st.value, ast.Call) and getattr(st.value.func, 'id', '') == 'make_dungeon':
            a = st.value.args
            dungeons.append((lit(a[0]), lit(a[1]), lit(a[2]), mode))
        elif isinstance(st, ast.If):
            walk_dungeons(st.body, 'open')
            walk_dungeons(st.orelse, 'inverted')
walk_dungeons(fn.body, 'both')

# ------------------------------------------------------------- name lists
def uniq(seq):
    seen = set()
    out = []
    for x in seq:
        if x not in seen:
            seen.add(x)
            out.append(x)
    return out

region_names = uniq([r[0] for r in open_regs] + [r[0] for r in inv_regs])
ent_names = uniq([e for r in open_regs for e in r[3]] + [e for r in inv_regs for e in r[3]])
loc_names = uniq([l for r in open_regs for l in r[2]] + [l for r in inv_regs for l in r[2]])

region_set = set(region_names)
ent_set = set(ent_names)

# Every name the shuffle tables use is an entrance or a region of one mode.
def check(name, what):
    if name not in ent_set and name not in region_set:
        raise SystemExit('unknown %s %r' % (what, name))

# ------------------------------------------------------------ our locations
with open(os.path.join(REPO, 'src/rando/locations.zig')) as f:
    src = f.read()
loc_enum = re.search(r'pub const Loc = enum\(u8\) \{(.*?)\};', src, re.S).group(1)
our_locs = [l.strip().rstrip(',') for l in loc_enum.split('\n') if l.strip() and not l.strip().startswith('//')]
klocs = re.findall(r'\.\{ \.name = "((?:[^"\\]|\\.)*)", \.kind = \.(\w+), \.addr = (0x[0-9A-Fa-f]+|0), \.region = \.(\w+) \}', src)
assert len(klocs) == len(our_locs), (len(klocs), len(our_locs))
by_addr = {}
by_name = {}
for ident, (name, kind, addr, region) in zip(our_locs, klocs):
    a = int(addr, 16) if addr.startswith('0x') else 0
    if a:
        by_addr.setdefault(a, []).append(ident)
    by_name[name.replace("\\'", "'")] = ident

# ER's event locations and what they give.
events = {
    'Agahnim 1': 'agahnim',
    'Agahnim 2': 'agahnim_2',
    'Ganon': 'ganon',
    'Floodgate': None,
    'Frog': None,
    'Missing Smith': None,
    'Dark Blacksmith Ruins': None,
}

loc_map = {}
for name in loc_names:
    addr = location_table[name][0]
    if name in events:
        loc_map[name] = events[name]
        continue
    if isinstance(addr, list):
        addr = addr[0]
    cands = by_addr.get(addr, [])
    if len(cands) == 1:
        loc_map[name] = cands[0]
    elif name in by_name:
        loc_map[name] = by_name[name]
    else:
        raise SystemExit('no match for location %r %r %r' % (name, addr, cands))
# Each of ours at most once.
seen = {}
for k, v in loc_map.items():
    if v is None:
        continue
    if v in seen:
        raise SystemExit('two ER locations for %s: %s, %s' % (v, seen[v], k))
    seen[v] = k

# ----------------------------------------------------------------- output
out = []
w = out.append
w('//! The Entrance Randomizer\'s world as data: every region, entrance and')
w('//! location of its open and inverted worlds, the tables EntranceShuffle.py')
w('//! shuffles from, and the door and exit numbers it writes to the ROM.')
w('//! Generated from github.com/cassidoxa/ALttPEntranceRandomizer at')
w('//! 8a1ac4d (the build VT\'s composer.json pins as z3/entrancerandomizer')
w('//! 31.2, MIT): Regions.py, InvertedRegions.py, Dungeons.py and')
w('//! EntranceShuffle.py. Names are ER\'s own, so they can be looked up there.')
w('//! Made by a script; edit that, not this.')
w('const std = @import("std");')
w('const locs = @import("../locations.zig");')
w('')
w('/// Every region either world has.')
w('pub const Region = enum(u16) {')
for n in region_names:
    w('    %s,' % zstr(n))
w('};')
w('')
w('/// Every entrance (ER\'s Entrance: a door, a drop, a way between two')
w('/// regions, or a cave\'s exit) either world has.')
w('pub const Ent = enum(u16) {')
for n in ent_names:
    w('    %s,' % zstr(n))
w('};')
w('')
w('/// Every location either world has, events included.')
w('pub const ErLoc = enum(u16) {')
for n in loc_names:
    w('    %s,' % zstr(n))
w('};')
w('')
w('/// The randomizer\'s location each of ER\'s is, or null for ER\'s events')
w('/// (the floodgate, the frog, the smith, the purple chest\'s pickup), which')
w('/// the logic keeps to itself.')
w('pub const kOurLoc = [_]?locs.Loc{')
for n in loc_names:
    v = loc_map[n]
    w('    %s, // %s' % ('.' + v if v else 'null', n))
w('};')
w('')
w('pub const Kind = enum(u2) { lw, dw, cave, dungeon };')
w('')
w('pub const Dungeon = enum(u8) {')
dnames = uniq([d[0].replace('Inverted ', '') for d in dungeons])
for d in dnames:
    w('    %s,' % zstr(d))
w('};')
w('')
w('pub const RegionDef = struct {')
w('    kind: Kind,')
w('    locs: []const ErLoc = &.{},')
w('    exits: []const Ent = &.{},')
w('    dungeon: ?Dungeon = null,')
w('};')
w('')

def dungeon_of(region, mode):
    for (name, boss, regs, m) in dungeons:
        if m != 'both' and m != mode:
            continue
        if region in regs:
            return name.replace('Inverted ', '')
    return None

def emit_world(name, regs, mode):
    w('pub const %s = blk: {' % name)
    w('    var t: [std.enums.values(Region).len]?RegionDef = @splat(null);')
    for (rn, k, ls, ex) in regs:
        parts = ['.kind = .%s' % k]
        if ls:
            parts.append('.locs = &.{ %s }' % ', '.join('.' + zstr(l) for l in ls))
        if ex:
            parts.append('.exits = &.{ %s }' % ', '.join('.' + zstr(e) for e in ex))
        d = dungeon_of(rn, mode)
        if d:
            parts.append('.dungeon = .%s' % zstr(d))
        w('    t[@intFromEnum(Region.%s)] = .{ %s };' % (zstr(rn), ', '.join(parts)))
    w('    break :blk t;')
    w('};')
    w('')

w('/// The open world\'s regions (Regions.py), by Region; null where it has none.')
emit_world('kOpenRegions', open_regs, 'open')
w('/// The inverted world\'s (InvertedRegions.py).')
emit_world('kInvertedRegions', inv_regs, 'inverted')

# door_addresses
w('/// An exit\'s data, as EntranceShuffle.py\'s door_addresses gives it for the')
w('/// door it comes out of (room id, overworld area, VRAM spot, scroll,')
w('/// Link\'s position, camera, the two "unknown" bytes and the two door')
w('/// overlays).')
w('pub const ExitData = struct {')
w('    room: u16,')
w('    area: u8,')
w('    vram: u16,')
w('    scroll_y: u16,')
w('    scroll_x: u16,')
w('    link_y: u16,')
w('    link_x: u16,')
w('    camera_y: u16,')
w('    camera_x: u16,')
w('    unk1: u8,')
w('    unk2: u8,')
w('    door1: u16,')
w('    door2: u16,')
w('};')
w('')
w('/// Where ER writes an entrance\'s target: an overworld door\'s index (its')
w('/// entry in the door table at 0xDBB73) and the data its exit comes out with,')
w('/// or a hole\'s ROM addresses in the hole table at 0xDB84C (and the extra')
w('/// hole at 0x180340).')
w('pub const DoorAddr = union(enum) {')
w('    none,')
w('    door: struct { index: u8, exit: ExitData },')
w('    hole: []const u32,')
w('};')
w('')
da = es['door_addresses']
w('pub const kDoorAddr = blk: {')
w('    var t: [std.enums.values(Ent).len]DoorAddr = @splat(.none);')
for n, (a, ed) in da.items():
    if n not in ent_set:
        raise SystemExit('door address for unknown entrance ' + n)
    if isinstance(a, list):
        w('    t[@intFromEnum(Ent.%s)] = .{ .hole = &.{ %s } };' % (zstr(n), ', '.join('0x%X' % x for x in a)))
    else:
        fields = ['room', 'area', 'vram', 'scroll_y', 'scroll_x', 'link_y', 'link_x', 'camera_y', 'camera_x', 'unk1', 'unk2', 'door1', 'door2']
        vals = ', '.join('.%s = 0x%X' % (f, v) for f, v in zip(fields, ed))
        w('    t[@intFromEnum(Ent.%s)] = .{ .door = .{ .index = 0x%X, .exit = .{ %s } } };' % (zstr(n), a, vals))
w('    break :blk t;')
w('};')
w('')
ei = es['exit_ids']
w('/// exit_ids: a cave exit\'s entrance number (what a door leading to it is')
w('/// written as) and exit number (its row in the exit table at 0x15AEE).')
w('pub const ExitId = struct { entrance: ?u8, exit: u8 };')
w('pub const kExitIdEnt = blk: {')
w('    var t: [std.enums.values(Ent).len]?ExitId = @splat(null);')
for n, v in ei.items():
    if isinstance(v, tuple):
        if n not in ent_set:
            raise SystemExit('exit id for unknown exit ' + n)
        w('    t[@intFromEnum(Ent.%s)] = .{ .entrance = %s, .exit = 0x%X };' % (zstr(n), 'null' if v[0] is None else '0x%X' % v[0], v[1]))
w('    break :blk t;')
w('};')
w('/// exit_ids for a region: a single-entrance cave\'s or a drop\'s entrance')
w('/// number, which a door or hole leading there is written as.')
w('pub const kExitIdRegion = blk: {')
w('    var t: [std.enums.values(Region).len]?u8 = @splat(null);')
for n, v in ei.items():
    if not isinstance(v, tuple):
        if n not in region_set:
            raise SystemExit('exit id for unknown region ' + n)
        w('    t[@intFromEnum(Region.%s)] = 0x%X;' % (zstr(n), v))
w('    break :blk t;')
w('};')
w('')

# ------------------------------------------------------------ shuffle lists
w('// ------------------------------------------------- EntranceShuffle.py\'s lists')
w('')
w('pub const Conn = struct { Ent, Region };')
w('/// A cave in a list of them: one exit\'s name (a str in Python), or a list or')
w('/// tuple of its exits. unbias_some_entrances reorders the lists, not the')
w('/// tuples; connect_mandatory_exits never takes a single name.')
w('pub const CaveDef = struct { kind: enum { str, list, tuple }, e: []const Ent };')
w('pub const ExitPair = struct { Ent, Ent };')
w('')
for name, v in es.items():
    if name in ('door_addresses', 'exit_ids'):
        continue
    if isinstance(v, dict):
        # Must_Exit_Invalid_Connections: entrance -> set of entrances
        w('pub const %s = [_]struct { Ent, []const Ent }{' % name)
        for k, s in v.items():
            check(k, name)
            for x in s:
                check(x, name)
            w('    .{ .%s, &.{ %s } },' % (zstr(k), ', '.join('.' + zstr(x) for x in sorted(s))))
        w('};')
        continue
    if not isinstance(v, list):
        continue
    if all(isinstance(x, str) for x in v):
        for x in v:
            check(x, name)
        typ = 'Ent' if all(x in ent_set for x in v) else 'Region'
        if typ == 'Region':
            assert all(x in region_set for x in v), name
        w('pub const %s = [_]%s{ %s };' % (name, typ, ', '.join('.' + zstr(x) for x in v)))
    elif all(isinstance(x, tuple) and len(x) == 2 and x[1] in region_set and x[0] in ent_set and name.endswith('connections') for x in v):
        w('pub const %s = [_]Conn{' % name)
        for a, b in v:
            w('    .{ .%s, .%s },' % (zstr(a), zstr(b)))
        w('};')
    else:
        # caves (a name, a list or a tuple of exits) or pairs of doors
        if any(isinstance(x, (str, list)) for x in v) or name.endswith('Base'):
            w('pub const %s = [_]CaveDef{' % name)
            for x in v:
                kind = 'str' if isinstance(x, str) else 'list' if isinstance(x, list) else 'tuple'
                xs = [x] if isinstance(x, str) else list(x)
                for y in xs:
                    check(y, name)
                w('    .{ .kind = .%s, .e = &.{ %s } },' % (kind, ', '.join('.' + zstr(y) for y in xs)))
            w('};')
        else:
            w('pub const %s = [_][]const Ent{' % name)
            for x in v:
                for y in x:
                    check(y, name)
                w('    &.{ %s },' % ', '.join('.' + zstr(y) for y in x))
            w('};')
w('')

with open(os.path.join(REPO, 'src/rando/er/data.zig'), 'w') as f:
    f.write('\n'.join(out) + '\n')
print('regions', len(region_names), 'entrances', len(ent_names), 'locations', len(loc_names))
print('lists', [k for k in es])
