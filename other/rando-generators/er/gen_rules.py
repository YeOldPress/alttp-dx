# Translates the ALttP Entrance Randomizer's Rules.py into Zig
# (src/rando/er/rules_gen.zig). It reads Rules.py with the ast module only.
#
# The rule-setting functions become Zig functions that build a Rules table
# at run time (so the settings' `if`s stay `if`s), and every lambda becomes a
# named Zig function over the logic's State. The few functions whose rules
# hang on the shuffled connections or on reachability while the rules are
# being made (set_rules itself, set_trock_key_rules, the big bomb and bunny
# rules, the uncle's item rule) are written by hand in rules.zig; this skips
# them.
import ast, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *

tree = parse('Rules.py')
funcs = {st.name: st for st in tree.body if isinstance(st, ast.FunctionDef)}

TRANSLATE = ['global_rules', 'inverted_rules', 'no_glitches_rules', 'open_rules', 'swordless_rules', 'standard_rules']

# The items rules.zig's hand-made rules name besides.
er_items = ['Crystal %d' % i for i in range(1, 8)]
watched = []
def watch(name):
    if name not in watched:
        watched.append(name)
    return name
def item(name):
    if name not in er_items:
        er_items.append(name)
    return '.' + zstr(name)

class Unsupported(Exception):
    pass

lambda_fns = {}   # body -> name
lambda_order = []
name_count = {}

def fn_name(spot_kind, spot_name):
    base = re.sub(r'[^a-z0-9]+', '_', spot_name.lower()).strip('_')
    base = spot_kind + '_' + base
    n = name_count.get(base, 0) + 1
    name_count[base] = n
    return base if n == 1 else '%s_%d' % (base, n)

def world_attr(node):
    """world.X or state.world.X -> name"""
    if isinstance(node, ast.Attribute):
        v = node.value
        if isinstance(v, ast.Name) and v.id == 'world':
            return node.attr
        if isinstance(v, ast.Attribute) and isinstance(v.value, ast.Name) and v.value.id == 'state' and v.attr == 'world':
            return node.attr
    return None

def cfg_value(attr, val, s):
    """world.attr == val as Zig, with `s` the State expression or None."""
    p = (s + '.r.') if s else 'r.'
    if attr == 'mode':
        return '%smode == .%s' % (p, val)
    if attr == 'goal':
        return '%sgoal == .%s' % (p, val)
    if attr == 'swords':
        return '%sswords == .%s' % (p, val)
    if attr == 'accessibility':
        return '%saccessibility == .%s' % (p, val)
    if attr == 'shuffle':
        return '%sshuffle == .%s' % (p, val)
    raise Unsupported('world.%s == %r' % (attr, val))

def cfg_bool(attr, s):
    p = (s + '.r.') if s else 'r.'
    if attr in ('keysanity', 'retro', 'can_take_damage'):
        return p + attr
    if attr in ('dark_world_light_cone', 'light_world_light_cone'):
        return 'false'
    if attr == 'sewer_light_cone':
        return p + 'sewer_light_cone'
    raise Unsupported('world.' + attr)

def cfg_num(attr, s):
    p = (s + '.r.') if s else 'r.'
    if attr in ('crystals_needed_for_ganon', 'crystals_needed_for_gt', 'treasure_hunt_count', 'lamps_needed_for_dark_rooms'):
        return p + attr
    raise Unsupported('world.' + attr)

def strval(node):
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return node.value
    raise Unsupported(ast.dump(node))

def get_spot(node, env):
    """world.get_location('X', player) / get_entrance -> ('loc'|'ent', name)"""
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr in ('get_location', 'get_entrance', 'get_region'):
        a = node.args[0]
        if isinstance(a, ast.Name):
            nm = env[a.id]
        else:
            nm = strval(a)
        return ({'get_location': 'loc', 'get_entrance': 'ent', 'get_region': 'region'}[node.func.attr], nm)
    raise Unsupported(ast.dump(node))

def loc_list(node, env):
    """A list of (name, player) tuples, or zip(names, [player]*n)."""
    if isinstance(node, ast.List):
        out = []
        for e in node.elts:
            if isinstance(e, ast.Tuple):
                out.append(strval(e.elts[0]))
            else:
                out.append(strval(e))
        return out
    if isinstance(node, ast.Call) and getattr(node.func, 'id', '') == 'zip':
        return env[node.args[0].id]
    if isinstance(node, ast.Name):
        return env[node.id]
    raise Unsupported(ast.dump(node))

def num(node, env, s):
    if isinstance(node, ast.Constant):
        return str(node.value)
    a = world_attr(node)
    if a:
        return cfg_num(a, s)
    if isinstance(node, ast.Call) and getattr(node.func, 'id', '') == 'tr_big_key_chest_keys_needed':
        return 's.trBigKeyChestKeysNeeded()'
    raise Unsupported(ast.dump(node))

STATE_METHODS = {
    'has_Pearl': 'hasPearl', 'has_Mirror': 'hasMirror', 'has_Boots': 'hasBoots',
    'can_lift_rocks': 'canLiftRocks', 'can_lift_heavy_rocks': 'canLiftHeavyRocks',
    'has_sword': 'hasSword', 'has_beam_sword': 'hasBeamSword', 'has_blunt_weapon': 'hasBluntWeapon',
    'has_fire_source': 'hasFireSource', 'can_melt_things': 'canMeltThings', 'can_shoot_arrows': 'canShootArrows',
    'has_bottle': 'hasBottle', 'can_flute': 'canFlute', 'can_get_good_bee': 'canGetGoodBee',
    'can_reach_light_world': 'canReachLightWorld', 'can_reach_dark_world': 'canReachDarkWorld',
    'has_misery_mire_medallion': 'hasMiseryMireMedallion', 'has_turtle_rock_medallion': 'hasTurtleRockMedallion',
    'can_avoid_lasers': 'canAvoidLasers',
}

def expr(node, env, s='s', item_var=None):
    if isinstance(node, ast.BoolOp):
        op = ' and ' if isinstance(node.op, ast.And) else ' or '
        return '(' + op.join(expr(v, env, s, item_var) for v in node.values) + ')'
    if isinstance(node, ast.UnaryOp) and isinstance(node.op, ast.Not):
        return '!' + expr(node.operand, env, s, item_var)
    if isinstance(node, ast.Constant):
        if node.value is True:
            return 'true'
        if node.value is False:
            return 'false'
        raise Unsupported(ast.dump(node))
    if isinstance(node, ast.IfExp):
        return '(if (%s) %s else %s)' % (expr(node.test, env, s, item_var), expr(node.body, env, s, item_var), expr(node.orelse, env, s, item_var))
    if isinstance(node, ast.Attribute):
        a = world_attr(node)
        if a:
            return cfg_bool(a, s)
    if isinstance(node, ast.Compare) and len(node.ops) == 1:
        l, op, r = node.left, node.ops[0], node.comparators[0]
        a = world_attr(l)
        if a and isinstance(op, (ast.Eq, ast.NotEq)):
            e = cfg_value(a, strval(r), s)
            return e if isinstance(op, ast.Eq) else '!(' + e + ')'
        if a and isinstance(op, (ast.In, ast.NotIn)):
            vals = [strval(x) for x in r.elts]
            e = '(' + ' or '.join(cfg_value(a, v, s) for v in vals) + ')'
            return e if isinstance(op, ast.In) else '!' + e
        # item_name(state, 'L', player) == ('I', player)
        if isinstance(l, ast.Call) and getattr(l.func, 'id', '') == 'item_name':
            loc = watch(strval(l.args[1]))
            if isinstance(op, ast.Eq):
                return 's.itemIs(.%s, %s)' % (zstr(loc), item(strval(r.elts[0])))
            if isinstance(op, ast.In):
                return '(' + ' or '.join('s.itemIs(.%s, %s)' % (zstr(loc), item(strval(t.elts[0]))) for t in r.elts) + ')'
        # item.name == 'X'
        if item_var and isinstance(l, ast.Attribute) and isinstance(l.value, ast.Name) and l.value.id == item_var:
            if l.attr == 'name' and isinstance(op, ast.Eq):
                return 'item == ourItem(%s)' % item(strval(r))
            if l.attr == 'player':
                return 'true'
        raise Unsupported(ast.dump(node))
    if isinstance(node, ast.Call):
        f = node.func
        # item_in_locations(state, 'Item', player, [...])
        if isinstance(f, ast.Name) and f.id == 'item_in_locations':
            names = [watch(n) for n in loc_list(node.args[3], env)]
            return 's.itemInAny(%s, &.{ %s })' % (item(strval(node.args[1])), ', '.join('.' + zstr(n) for n in names))
        if isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name) and f.value.id == 'state':
            m = f.attr
            if m == 'has':
                cnt = num(node.args[2], env, s) if len(node.args) > 2 else '1'
                return 's.has(%s, %s)' % (item(strval(node.args[0])), cnt)
            if m == 'has_key':
                cnt = num(node.args[2], env, s) if len(node.args) > 2 else '1'
                return 's.hasKey(%s, %s)' % (item(strval(node.args[0])), cnt)
            if m == 'can_reach':
                nm = strval(node.args[0])
                kind = strval(node.args[1]) if len(node.args) > 1 else 'Region'
                return {'Region': 's.reachRegion(.%s)', 'Location': 's.reachLoc(.%s)', 'Entrance': 's.reachEnt(.%s)'}[kind] % zstr(nm)
            if m == 'can_extend_magic':
                small = num(node.args[1], env, s) if len(node.args) > 1 else '16'
                full = 'true' if len(node.args) > 2 and isinstance(node.args[2], ast.Constant) and node.args[2].value else 'false'
                return 's.canExtendMagic(%s, %s)' % (small, full)
            if m == 'can_kill_most_things':
                n = num(node.args[1], env, s) if len(node.args) > 1 else '5'
                return 's.canKillMostThings(%s)' % n
            if m == 'has_hearts':
                return 's.hasHearts(%s)' % num(node.args[1], env, s)
            if m == 'has_crystals':
                return 's.hasCrystals(%s)' % num(node.args[0], env, s)
            if m == 'item_count':
                return 's.itemCount(%s)' % item(strval(node.args[0]))
            if m in STATE_METHODS:
                return 's.%s()' % STATE_METHODS[m]
            raise Unsupported('state.' + m)
        # world.get_location('X', player).parent_region.dungeon.boss.can_defeat(state)
        if isinstance(f, ast.Attribute) and f.attr == 'can_defeat':
            v = f.value
            if isinstance(v, ast.Attribute) and v.attr == 'boss':
                spot = v.value.value.value  # .parent_region.dungeon
                kind, nm = get_spot(spot, env)
                return 's.canDefeatBossAt(.%s)' % zstr(nm) if kind == 'loc' else 's.canDefeatBossAtEnt(.%s)' % zstr(nm)
            if isinstance(v, ast.Subscript) and isinstance(v.value, ast.Attribute) and v.value.attr == 'bosses':
                which = strval(v.slice)
                return 's.canDefeatGtBoss(.%s)' % which
        # state.world.get_region('X', 1).can_reach(state)
        if isinstance(f, ast.Attribute) and f.attr == 'can_reach':
            kind, nm = get_spot(f.value, env)
            if kind == 'region':
                return 's.reachRegion(.%s)' % zstr(nm)
        raise Unsupported(ast.dump(node))
    raise Unsupported(ast.dump(node))

def lambda_fn(lam, env, spot_kind, spot_name):
    args = [a.arg for a in lam.args.args]
    if args == ['state']:
        body = expr(lam.body, env)
        sig = 'fn %s(s: *const S) bool'
        key = ('req', body)
    elif args == ['state', 'item']:
        body = expr(lam.body, env, item_var='item')
        sig = 'fn %s(s: *const S, item: Item) bool'
        key = ('always', body)
    elif args == ['item']:
        body = expr(lam.body, env, item_var='item')
        sig = 'fn %s(item: Item) bool'
        key = ('item', body)
    else:
        raise Unsupported('lambda ' + str(args))
    if key in lambda_fns:
        return lambda_fns[key]
    name = fn_name(spot_kind, spot_name)
    lambda_fns[key] = name
    uses_s = re.search(r'(?<![A-Za-z0-9_"])s\.', body) is not None
    lambda_order.append((sig % name, body, key[0], uses_s))
    return name

out_fns = []

def stmts(body, env, ind):
    lines = []
    for st in body:
        lines += stmt(st, env, ind)
    return lines

def stmt(st, env, ind):
    I = '    ' * ind
    try:
        if isinstance(st, ast.Expr) and isinstance(st.value, ast.Constant):
            return []
        if isinstance(st, ast.Expr) and isinstance(st.value, ast.Call):
            c = st.value
            f = c.func
            fname = f.id if isinstance(f, ast.Name) else None
            if fname in ('set_rule', 'add_rule'):
                kind, nm = get_spot(c.args[0], env)
                fn = lambda_fn(c.args[1], env, kind, nm)
                combine = 'and'
                if len(c.args) > 2:
                    combine = strval(c.args[2])
                for k in c.keywords:
                    if k.arg == 'combine':
                        combine = strval(k.value)
                K = 'Ent' if kind == 'ent' else 'Loc'
                if fname == 'set_rule':
                    return [I + 'r.set%s(.%s, %s);' % (K, zstr(nm), fn)]
                return [I + 'r.add%s(.%s, %s, .%s_);' % (K, zstr(nm), fn, combine)]
            if fname == 'set_defeat_dungeon_boss_rule':
                kind, nm = get_spot(c.args[0], env)
                return [I + 'r.setLoc(.%s, bossRule(.%s));' % (zstr(nm), zstr(nm))]
            if fname == 'forbid_item':
                kind, nm = get_spot(c.args[0], env)
                return [I + 'r.forbid(.%s, ourItem(%s));' % (zstr(nm), item(strval(c.args[1])))]
            if fname == 'set_always_allow':
                kind, nm = get_spot(c.args[0], env)
                fn = lambda_fn(c.args[1], env, 'always', nm)
                return [I + 'r.alwaysAllow(.%s, %s);' % (zstr(nm), fn)]
            if fname == 'add_item_rule':
                kind, nm = get_spot(c.args[0], env)
                if isinstance(c.args[1], ast.Lambda):
                    fn = lambda_fn(c.args[1], env, 'item', nm)
                    return [I + 'r.itemRule(.%s, %s);' % (zstr(nm), fn)]
                return [I + '// %s: by hand in rules.zig' % ast.unparse(st)]
            if fname == 'add_lamp_requirement':
                kind, nm = get_spot(c.args[0], env)
                K = 'Ent' if kind == 'ent' else 'Loc'
                return [I + 'r.add%s(.%s, lamp, .and_);' % (K, zstr(nm))]
            if fname == 'add_conditional_lamp':
                # Both light cones are off in ER, so the lamp is always wanted.
                nm = strval(c.args[0])
                kind = strval(c.args[2]) if len(c.args) > 2 else 'Location'
                K = 'Ent' if kind == 'Entrance' else 'Loc'
                return [I + 'r.add%s(.%s, lamp, .and_);' % (K, zstr(nm))]
            if fname in TRANSLATE:
                return [I + '%s(r);' % fname]
            if fname == 'set_trock_key_rules':
                return [I + 'hand.%s(r);' % fname]
            raise Unsupported(ast.unparse(st))
        if isinstance(st, ast.If):
            test = expr(st.test, env, s=None)
            lines = [I + 'if (%s) {' % test] + stmts(st.body, env, ind + 1)
            orelse = st.orelse
            while orelse:
                if len(orelse) == 1 and isinstance(orelse[0], ast.If):
                    e = orelse[0]
                    lines.append(I + '} else if (%s) {' % expr(e.test, env, s=None))
                    lines += stmts(e.body, env, ind + 1)
                    orelse = e.orelse
                else:
                    lines.append(I + '} else {')
                    lines += stmts(orelse, env, ind + 1)
                    orelse = []
            lines.append(I + '}')
            return lines
        if isinstance(st, ast.For):
            var = st.target.id
            if isinstance(st.iter, ast.Call) and isinstance(st.iter.func, ast.Attribute) and st.iter.func.attr == 'get_locations':
                return [I + '// %s: by hand in rules.zig' % ast.unparse(st).split('\n')[0]]
            vals = loc_list(st.iter, env)
            lines = []
            for v in vals:
                e2 = dict(env)
                e2[var] = v
                lines += stmts(st.body, e2, ind)
            return lines
        if isinstance(st, ast.Assign):
            t = st.targets[0]
            if isinstance(t, ast.Name):
                try:
                    env[t.id] = lit(st.value)
                    return []
                except Exception:
                    return [I + '// %s: by hand in rules.zig' % ast.unparse(st)]
            return [I + '// %s: by hand in rules.zig' % ast.unparse(st)]
        if isinstance(st, ast.FunctionDef):
            return [I + '// def %s: by hand' % st.name]
    except Unsupported as e:
        return [I + '// UNSUPPORTED (%s): %s' % (e, ast.unparse(st).split('\n')[0])]
    return [I + '// UNSUPPORTED statement: %s' % ast.unparse(st).split('\n')[0]]

for name in TRANSLATE:
    fn = funcs[name]
    lines = stmts(fn.body, {}, 1)
    out_fns.append((name, lines))

# Bosses.py's defeat rules, translated the same way.
btree = parse('Bosses.py')
boss_fns = []
for st in btree.body:
    if isinstance(st, ast.FunctionDef) and st.name.endswith('DefeatRule'):
        boss_fns.append(st)

def boss_body(fn):
    # Either `return EXPR`, or a sequence of `if not X: return False` / `if X: return True` / return EXPR.
    lines = []
    for st in fn.body:
        if isinstance(st, ast.Return):
            lines.append('    return %s;' % expr(st.value, {}))
        elif isinstance(st, ast.If) and len(st.body) == 1 and isinstance(st.body[0], ast.Return) and not st.orelse:
            lines.append('    if (%s) return %s;' % (expr(st.test, {}), expr(st.body[0].value, {})))
        elif isinstance(st, ast.Expr) and isinstance(st.value, ast.Constant):
            pass
        else:
            raise Unsupported(ast.unparse(st))
    return lines

o = []
w = o.append
w('//! The Entrance Randomizer\'s Rules.py and Bosses.py, translated: each of')
w('//! its rule-setting functions builds the same rules into a Rules table,')
w('//! and each of its lambdas is a function here. Made by a script from')
w('//! github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d (MIT); edit the')
w('//! script, not this. The rules that hang on the shuffle itself are')
w('//! rules.zig\'s, by hand.')
w('const rules = @import("rules.zig");')
w('const hand = rules;')
w('const S = rules.State;')
w('const Rules = rules.Rules;')
w('const Item = rules.Item;')
w('const ourItem = rules.ourItem;')
w('const lamp = rules.lamp;')
w('const bossRule = rules.bossRule;')
w('')
w('/// Every item Rules.py and Bosses.py name, by ER\'s name.')
w('pub const ErItem = enum {')
# Collect names after everything's translated.
items_at = len(o)
w('};')
w('')
for name, lines in out_fns:
    w('pub fn %s(r: *Rules) void {' % name)
    for l in lines:
        w(l)
    if not any(l.strip() and not l.strip().startswith('//') for l in lines):
        w('    _ = r;')
    w('}')
    w('')

w('/// The locations whose items the rules above ask after (item_name and')
w('/// item_in_locations), so reachability is worked out again when they change.')
w('pub const kWatched = [_]rules.ErLoc{')
for n in watched:
    w('    .%s,' % zstr(n))
w('};')
w('')
w('// ------------------------------------------------------------ Bosses.py')
w('')
for fn in boss_fns:
    try:
        body = boss_body(fn)
    except Unsupported as e:
        body = ['    // UNSUPPORTED: %s' % e, '    return false;']
    w('pub fn %s(s: *const S) bool {' % fn.name)
    for l in body:
        w(l)
    w('}')
    w('')

w('// ---------------------------------------------------------- the lambdas')
w('')
for sig, body, kind, uses_s in lambda_order:
    w(sig + ' {')
    if kind == 'always' and 'item' not in body.replace('s.itemIs', '').replace('s.itemInAny', '').replace('ourItem', ''):
        w('    _ = item;')
    if not uses_s and kind != 'item':
        w('    _ = s;')
    w('    return %s;' % body)
    w('}')
    w('')

o[items_at:items_at] = ['    %s,' % zstr(n) for n in er_items]

with open(os.path.join(REPO, 'src/rando/er/rules_gen.zig'), 'w') as f:
    f.write('\n'.join(o) + '\n')
uns = [l for _, ls in out_fns for l in ls if 'UNSUPPORTED' in l or 'by hand' in l]
print('\n'.join(uns))
print(len(lambda_order), 'lambdas', len(er_items), 'items')
