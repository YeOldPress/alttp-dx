# Generates src/rando/er/hint_data.zig from the ALttP Entrance Randomizer's
# Regions.py, InvertedRegions.py, Items.py, Rom.py and Text.py, read with
# the ast module only: what its hints call each region, location and item,
# and the lists Rom.py's write_strings picks its hints from.
import ast, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *

regions_tree = parse('Regions.py')
inv_tree = parse('InvertedRegions.py')
items_tree = parse('Items.py')
rom_tree = parse('Rom.py')
import warnings
warnings.simplefilter('ignore', SyntaxWarning)
text_tree = parse('Text.py')

with open(os.path.join(REPO, 'src/rando/er/data.zig')) as f:
    data_src = f.read()


def enum_names(name):
    body = re.search(r'pub const %s = enum\(u\d+\) \{(.*?)\n\};' % name, data_src, re.S).group(1)
    return set(re.findall(r'@"((?:[^"\\]|\\.)*)"', body))


regions = enum_names('Region')
ents = enum_names('Ent')
er_locs = enum_names('ErLoc')


def region_hints(tree, func):
    """Each region's hint_text, as _create_region gives it."""
    for st in tree.body:
        if isinstance(st, ast.FunctionDef) and st.name == func:
            fn = st
            break
    out = {}
    for st in fn.body:
        if not isinstance(st, ast.AugAssign):
            continue
        for call in st.value.elts:
            kind = call.func.id
            name = lit(call.args[1])
            if kind == 'create_lw_region':
                hint = 'Light World'
            elif kind == 'create_dw_region':
                hint = 'Dark World'
            else:
                kw = {k.arg: lit(k.value) for k in call.keywords}
                hint = lit(call.args[2]) if len(call.args) > 2 else kw.get('hint', 'Hyrule')
                if hint is None:
                    hint = 'Hyrule'
            out[name] = hint
    return out


def zs(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


open_hints = region_hints(regions_tree, 'create_regions')
inv_hints = region_hints(inv_tree, 'create_inverted_regions')
open_locs = module_assigns(regions_tree)['location_table']
inv_locs = module_assigns(inv_tree)['location_table']
item_table = module_assigns(items_tree)['item_table']
rom = module_assigns(rom_tree)
junk = next(lit(st.value) for st in text_tree.body
            if isinstance(st, ast.Assign) and getattr(st.targets[0], 'id', None) == 'junk_texts')

out = []
w = out.append
w('//! What the Entrance Randomizer\'s hints call each region, location and')
w('//! item, and the lists its Rom.py write_strings picks hints from.')
w('//! Generated from github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d')
w('//! (MIT): Regions.py, InvertedRegions.py, Items.py, Rom.py and Text.py.')
w('//! Made by a script (other/rando-generators/er/gen_hints.py); edit that,')
w('//! not this.')
w('const std = @import("std");')
w('const data = @import("data.zig");')
w('')
w('const Region = data.Region;')
w('const Ent = data.Ent;')
w('const ErLoc = data.ErLoc;')
w('')

for label, hints, doc in (('kOpenRegionHint', open_hints, 'open world\'s (Regions.py)'),
                          ('kInvertedRegionHint', inv_hints, 'Inverted world\'s (InvertedRegions.py)')):
    w('/// Each region\'s hint_text, the %s.' % doc)
    w('pub const %s = blk: {' % label)
    w('    var t: [std.enums.values(Region).len][]const u8 = @splat("Hyrule");')
    for name, hint in hints.items():
        if name not in regions:
            raise SystemExit('unknown region %r' % name)
        w('    t[@intFromEnum(Region.%s)] = %s;' % (zstr(name), zs(hint)))
    w('    break :blk t;')
    w('};')
    w('')

for label, table, doc in (('kOpenLocHint', open_locs, 'Regions.py\'s location_table'),
                          ('kInvertedLocHint', inv_locs, 'InvertedRegions.py\'s location_table')):
    w('/// Each location\'s hint_text, from %s.' % doc)
    w('pub const %s = blk: {' % label)
    w('    @setEvalBranchQuota(100000);')
    w('    var t: [std.enums.values(ErLoc).len][]const u8 = @splat("Hyrule");')
    for name, (_addr, _crystal, hint) in table.items():
        if name not in er_locs or hint is None:
            continue
        w('    t[@intFromEnum(ErLoc.%s)] = %s;' % (zstr(name), zs(hint)))
    w('    break :blk t;')
    w('};')
    w('')

w('/// An item of Items.py and its hint_text.')
w('pub const ItemHint = struct { name: []const u8, hint: []const u8 };')
w('')
w('/// Every item of Items.py\'s item_table with a hint_text.')
w('pub const kItemHints = [_]ItemHint{')
for name, row in item_table.items():
    hint = row[10]
    if hint is None:
        continue
    w('    .{ .name = %s, .hint = %s },' % (zs(name), zs(hint)))
w('};')
w('')

w('/// An entrance and what a hint calls its door.')
w('pub const EntHint = struct { ent: Ent, text: []const u8 };')
w('')
for label, key in (('kInconvenientEntrances', 'InconvenientEntrances'),
                   ('kOtherEntrances', 'OtherEntrances'),
                   ('kInsanityEntrances', 'InsanityEntrances')):
    w('/// Rom.py\'s %s.' % key)
    w('pub const %s = [_]EntHint{' % label)
    for name, text in rom[key].items():
        if name not in ents:
            raise SystemExit('unknown entrance %r' % name)
        w('    .{ .ent = .%s, .text = %s },' % (zstr(name), zs(text)))
    w('};')
    w('')

for label, key in (('kInconvenientLocations', 'InconvenientLocations'),
                   ('kRelevantItems', 'RelevantItems'),
                   ('kKeysanityItems', 'KeysanityItems')):
    w('/// Rom.py\'s %s.' % key)
    w('pub const %s = [_][]const u8{' % label)
    for name in rom[key]:
        w('    %s,' % zs(name))
    w('};')
    w('')


def junk_text(s):
    s = s.replace('{C:GREEN}\n', '')
    s = s.replace('\u2019', "'").replace('\u2026', '[...]').replace('@', '[Name]')
    s = re.sub(r'^ \n', '\n', s)
    s = re.sub(r'\n +>', '\n>', s)
    return s


w('/// Text.py\'s junk_texts, in dialogue.txt\'s spelling (the color code')
w('/// left out, [...] for the ellipsis, [Name] for Link\'s name).')
w('pub const kJunk = [_][]const u8{')
for s in junk:
    w('    %s,' % zs(junk_text(s)))
w('};')

path = os.path.join(REPO, 'src/rando/er/hint_data.zig')
with open(path, 'w') as f:
    f.write('\n'.join(out) + '\n')
print('wrote', path)
