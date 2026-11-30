# Shared helpers for the ER data and rules generators. They only read the
# ALttP Entrance Randomizer's sources with the ast module; none of its code
# is imported or run.
import ast, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ER = os.environ.get('ER_SRC', os.path.join(HERE, '..', 'ref', 'er'))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))


def parse(name):
    with open(os.path.join(ER, name)) as f:
        return ast.parse(f.read(), name)


def lit(node):
    return ast.literal_eval(node)


def module_assigns(tree):
    """Top-level NAME = literal assignments (and NAME = other NAME + literal)."""
    out = {}
    for st in tree.body:
        if isinstance(st, ast.AugAssign) and isinstance(st.op, ast.Add) and isinstance(st.target, ast.Name):
            out[st.target.id] = out[st.target.id] + lit(st.value)
            continue
        if isinstance(st, ast.Assign) and len(st.targets) == 1 and isinstance(st.targets[0], ast.Name):
            name = st.targets[0].id
            try:
                out[name] = lit(st.value)
                continue
            except Exception:
                pass
            v = st.value
            # defaultdict(set, {...})
            if isinstance(v, ast.Call) and getattr(v.func, 'id', None) == 'defaultdict':
                out[name] = lit(v.args[1])
                continue
            # A + B where both are names or literals
            if isinstance(v, ast.BinOp) and isinstance(v.op, ast.Add):
                def ev(n):
                    if isinstance(n, ast.Name):
                        return out[n.id]
                    if isinstance(n, ast.BinOp):
                        return ev(n.left) + ev(n.right)
                    return lit(n)
                out[name] = ev(v)
                continue
            if isinstance(v, ast.Name):
                out[name] = out[v.id]
                continue
    return out


def regions_from(tree, func):
    """The create_*_region calls of create_regions / create_inverted_regions."""
    for st in tree.body:
        if isinstance(st, ast.FunctionDef) and st.name == func:
            fn = st
            break
    else:
        raise SystemExit('no ' + func)
    regs = []
    for st in fn.body:
        if isinstance(st, ast.AugAssign):
            for call in st.value.elts:
                kind = call.func.id
                args = [None] + [lit(a) for a in call.args[1:]]
                kw = {k.arg: lit(k.value) for k in call.keywords}
                # args[0] is player
                if kind in ('create_lw_region', 'create_dw_region'):
                    name = args[1]
                    locs = args[2] if len(args) > 2 else kw.get('locations')
                    exits = args[3] if len(args) > 3 else kw.get('exits')
                    k = 'lw' if kind == 'create_lw_region' else 'dw'
                else:
                    name = args[1]
                    locs = args[3] if len(args) > 3 else kw.get('locations')
                    exits = args[4] if len(args) > 4 else kw.get('exits')
                    k = 'cave' if kind == 'create_cave_region' else 'dungeon'
                regs.append((name, k, locs or [], exits or []))
    return regs


def zstr(s):
    return '@"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
