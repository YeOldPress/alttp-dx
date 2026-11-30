#!/usr/bin/env python3
"""Turn VT's PHPUnit logic tests (data providers) into Zig test tables.

Run with: python3 -I convert.py <vt_dir> <repo_dir>
"""
import os
import re
import sys

VT = sys.argv[1]
REPO = sys.argv[2]
OUT = os.path.join(REPO, "src/rando/rules")

# ------------------------------------------------------------ PHP literal parsing


def strip_comments(src):
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c in "'\"":
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == "\\":
                    j += 1
                j += 1
            out.append(src[i : j + 1])
            i = j + 1
        elif src.startswith("//", i) or c == "#":
            j = src.find("\n", i)
            if j < 0:
                j = n
            out.append(" " * (j - i))
            i = j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            seg = src[i : j + 2]
            out.append(re.sub(r"[^\n]", " ", seg))
            i = j + 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


class P:
    def __init__(self, s, pos, base_line):
        self.s = s
        self.i = pos
        self.base = base_line

    def ws(self):
        while self.i < len(self.s) and self.s[self.i] in " \t\r\n":
            self.i += 1

    def line(self):
        return self.s.count("\n", 0, self.i) + 1

    def value(self):
        self.ws()
        c = self.s[self.i]
        if c == "[":
            line = self.line()
            self.i += 1
            arr = []
            while True:
                self.ws()
                if self.s[self.i] == "]":
                    self.i += 1
                    break
                v = self.value()
                self.ws()
                if self.s.startswith("=>", self.i):
                    raise ValueError("keyed array at line %d" % self.line())
                arr.append(v)
                self.ws()
                if self.s[self.i] == ",":
                    self.i += 1
            return ("arr", line, arr)
        if c in "'\"":
            j = self.i + 1
            buf = []
            while self.s[j] != c:
                if self.s[j] == "\\":
                    j += 1
                buf.append(self.s[j])
                j += 1
            self.i = j + 1
            return "".join(buf)
        m = re.compile(r"(true|false|null|0x[0-9a-fA-F]+|-?\d+)", re.I).match(self.s, self.i)
        if m:
            self.i = m.end()
            t = m.group(1).lower()
            if t == "true":
                return True
            if t == "false":
                return False
            if t == "null":
                return None
            return int(t, 0)
        raise ValueError("bad token %r at line %d" % (self.s[self.i : self.i + 30], self.line()))


def plain(v):
    if isinstance(v, tuple):
        return [plain(x) for x in v[2]]
    return v


# ------------------------------------------------------------ port's names


def parse_port_items():
    src = open(os.path.join(REPO, "src/rando/items.zig")).read()
    m = re.search(r"pub const Item = enum\(u8\) \{(.*?)\n\};", src, re.S)
    names = re.findall(r"^\s+([a-z_0-9]+),", m.group(1), re.M)
    return set(names)


def parse_port_locs():
    src = open(os.path.join(REPO, "src/rando/locations.zig")).read()
    m = re.search(r"pub const Loc = enum\(u8\) \{(.*?)\n\};", src, re.S)
    enums = re.findall(r"^\s+([a-z_0-9]+),", m.group(1), re.M)
    m = re.search(r"pub const kLocs = \[_\]LocInfo\{(.*?)\n\};", src, re.S)
    names = re.findall(r'\.name = "((?:[^"\\]|\\.)*)"', m.group(1))
    assert len(enums) == len(names), (len(enums), len(names))
    return {n.replace('\\"', '"'): e for n, e in zip(names, enums)}


def parse_port_regions():
    src = open(os.path.join(REPO, "src/rando/locations.zig")).read()
    m = re.search(r"pub const Region = enum\(u8\) \{(.*?)\n\};", src, re.S)
    enums = re.findall(r"^\s+([a-z_0-9]+),", m.group(1), re.M)
    m = re.search(r"pub const kRegionNames = \[_\]\[\]const u8\{(.*?)\n\};", src, re.S)
    names = re.findall(r'"([^"]*)"', m.group(1))
    return dict(zip(names, enums))


PORT_ITEMS = parse_port_items()
PORT_LOCS = parse_port_locs()
PORT_REGIONS = parse_port_regions()


def snake(name):
    s = re.sub(r"(?<=[a-z0-9])([A-Z])", r"_\1", name)
    return s.lower()


def port_item(vt_name):
    """The port's Item for VT's item name, or None if the port has none."""
    s = snake(vt_name)
    return s if s in PORT_ITEMS else None


# VT's Item::all(), in order, with the aliases it adds after.
def parse_vt_items():
    src = open(os.path.join(VT, "app/Item.php")).read()
    m = re.search(r"static::\$items\[\$world->id\] = new ItemCollection\(\[(.*?)\]\);", src, re.S)
    names = re.findall(r"new Item(?:\\[A-Za-z\\]+)?\('([A-Za-z0-9]+)'", m.group(1))
    aliases = re.findall(r"new ItemAlias\('([A-Za-z0-9]+)', '([A-Za-z0-9]+)'", src)
    return names, aliases


VT_ITEMS, VT_ALIASES = parse_vt_items()
VT_ALL = VT_ITEMS + [a for a, _ in VT_ALIASES]


def parse_nice():
    src = open(os.path.join(VT, "resources/lang/en/item.php")).read()
    return dict(re.findall(r"'([A-Za-z0-9]+)' => '([^']*)'", src))


NICE = parse_nice()


def vt_get(name):
    """Item::get: by name, then the first item (in Item::all's order) whose
    English nice name it is."""
    if name in VT_ALL:
        return name
    for n in VT_ALL:
        if NICE.get(n) == name:
            return n
    raise KeyError("Unknown Item: " + name)


# TestCase::allItemsExcept's groups.
GROUPS = {
    "AnySword": ["L1Sword", "L1SwordAndShield", "ProgressiveSword", "UncleSword",
                 "UncleSword", "L2Sword", "MasterSword", "L3Sword", "L4Sword"],
    "UpgradedSword": ["UncleSword", "L2Sword", "MasterSword", "L3Sword", "L4Sword"],
    "AnyBottle": ["BottleWithBee", "BottleWithFairy", "BottleWithRedPotion", "BottleWithGreenPotion",
                  "BottleWithBluePotion", "Bottle", "BottleWithGoldBee"],
    "AnyBow": ["Bow", "BowAndArrows", "BowAndSilverArrows", "ProgressiveBow"],
    "Flute": ["OcarinaActive", "OcarinaInactive"],
    "Gloves": ["ProgressiveGlove", "PowerGlove", "TitansMitt"],
}


def except_list(names):
    """The VT item names allItemsExcept takes out, groups expanded; it
    always takes out BigKey, Key and ShopKey too."""
    out = []
    for n in list(names) + ["BigKey", "Key", "ShopKey"]:
        if n in GROUPS:
            out += GROUPS[n]
        else:
            # offsetUnset by "$item:$id": a name that isn't an item's key
            # takes nothing out.
            out.append(n)
    return out


# ------------------------------------------------------------ test files

WORLD_CFG = {
    "NoGlitches": ".none",
    "OverworldGlitches": ".overworld",
    "HybridMajorGlitches": ".hybrid_major",
    "MajorGlitches": ".major",
    "NoLogic": ".no_logic",
}

problems = []  # (file, line, reason)


def method_bodies(src, raw):
    """public function name(params) { body } for each method."""
    out = {}
    for m in re.finditer(r"public function (\w+)\(([^)]*)\)(?:\s*:\s*\w+)?\s*\{", src):
        depth = 1
        j = m.end()
        while depth:
            if src[j] == "{":
                depth += 1
            elif src[j] == "}":
                depth -= 1
            j += 1
        doc_start = raw.rfind("/**", 0, m.start())
        doc_end = raw.rfind("*/", 0, m.start())
        doc = raw[doc_start:doc_end] if doc_start >= 0 and doc_end > doc_start and raw.count("public function", doc_end, m.start()) == 0 else ""
        out[m.group(1)] = dict(params=m.group(2), body=src[m.end() : j - 1], start=m.start(), doc=doc,
                               line=src.count("\n", 0, m.start()) + 1)
    return out


def parse_config(text):
    cfg = {}
    for k, v in re.findall(r"'([\w.]+)'\s*=>\s*('[^']*'|true|false|\d+)", text):
        cfg[k] = v.strip("'") if v.startswith("'") else (v == "true" if v in ("true", "false") else int(v))
    return cfg


def world_config(mode, cfg):
    """A world.Config literal for World::factory($mode, $cfg)."""
    fields = []
    zmode = {"standard": ".standard", "open": ".open", "inverted": ".inverted", "retro": ".retro"}[mode]
    fields.append(".mode = " + zmode)
    logic = cfg.get("logic", "NoGlitches")
    fields.append(".glitches = " + WORLD_CFG[logic])
    wild = [cfg.get("region.wildKeys", False), cfg.get("region.wildBigKeys", False),
            cfg.get("region.wildMaps", False), cfg.get("region.wildCompasses", False)]
    if wild == [True, True, True, True]:
        fields.append(".dungeon_items = .full")
    elif any(wild):
        raise ValueError("partial wild config %r" % cfg)
    for k in cfg:
        if k not in ("logic", "difficulty", "region.wildKeys", "region.wildBigKeys", "region.wildMaps", "region.wildCompasses"):
            raise ValueError("unknown config " + k)
    return ".{ " + ", ".join(fields) + " }"


def zitems(names, where):
    out = []
    for n in names:
        v = vt_get(n)
        p = port_item(v)
        if p is None:
            raise KeyError("no port item for %s (%s) at %s" % (n, v, where))
        out.append("." + p)
    return "&.{ " + ", ".join(out) + " }" if out else "&.{}"


def zexcept(names):
    out = []
    for n in except_list(names):
        p = port_item(n) if n in VT_ALL else None
        if p and "." + p not in out:
            out.append("." + p)
    return "&.{ " + ", ".join(out) + " }"


class Unrep(Exception):
    pass


def loc_of(name):
    if name not in PORT_LOCS:
        raise Unrep("no port location %r" % name)
    return "." + PORT_LOCS[name]


def region_of(name):
    if name not in PORT_REGIONS:
        raise Unrep("no port region %r" % name)
    return "." + PORT_REGIONS[name]


def get_provider(src, name):
    m = re.search(r"public function %s\(\)\s*\{\s*return\s*" % name, src)
    p = P(src, m.end(), 0)
    v = p.value()
    return v


def case_items(rows_items):
    return rows_items


def convert_file(rel):
    global mode
    path = os.path.join(VT, "tests", rel)
    raw = open(path).read()
    src = strip_comments(raw)
    assert len(raw) == len(src)
    methods = method_bodies(src, raw)
    su = methods["setUp"]["body"]
    if rel == "RegionTest.php":
        # A bare `new Region($world)`: no rules and no region items, as the
        # North East Light World has none either.
        su = su.replace("$this->region = new Region(World::factory", "$this->world = World::factory").replace("]));", "]);")
        for meth in methods.values():
            meth["body"] = (meth["body"].replace("$this->region->getWorld()", "$this->world")
                            .replace("$this->region->canFill", "$this->world->getRegion('North East Light World')->canFill"))
    m = re.search(r"\$this->world = World::factory\('(\w+)', \[(.*?)\]\);", su, re.S)
    mode, cfgtext = m.group(1), m.group(2)
    cfg = parse_config(cfgtext)
    suite = dict(file=rel, cfg=world_config(mode, cfg), start=[], placed=[], dummy=None, cases=[])
    m2 = re.search(r"\$this->world_free_items = World::factory\('(\w+)', \[(.*?)\]\);", su, re.S)
    free_cfg = world_config(m2.group(1), parse_config(m2.group(2))) if m2 else None
    for am in re.finditer(r"\$this->addCollected\(\[(.*?)\]\)", su, re.S):
        suite["start"] += re.findall(r"'(\w+)'", am.group(1))
    for pm in re.finditer(r'getLocation\("([^"]+)"\)->setItem\(Item::get\(\'(\w+)\'', su):
        suite["placed"].append((loc_of(pm.group(1)), "." + port_item(pm.group(2))))
    bm = re.search(r"getRegion\('([^']+)'\)->setBoss\(new Boss\(\"Dummy Boss\"\)\)", su)
    if bm:
        suite["dummy"] = bm.group(1)
    leftover = su
    for pat in [r"parent::setUp\(\);", r"\$this->world = World::factory\(.*?\]\);", r"\$this->world_free_items = World::factory\(.*?\]\);",
                r"\$this->addCollected\(\[.*?\]\);", r"\$this->collected->setChecksForWorld\(\$this->world->id\);",
                r'\$this->world->getLocation\("[^"]+"\)->setItem\(Item::get\(\'\w+\', \$this->world\)\);',
                r"\$this->world->getRegion\('[^']+'\)->setBoss\(new Boss\(\"Dummy Boss\"\)\);"]:
        leftover = re.sub(pat, "", leftover, flags=re.S)
    if leftover.strip():
        raise ValueError("%s: setUp leftover %r" % (rel, leftover))

    for name, meth in methods.items():
        if name in ("setUp", "tearDown") or not name.startswith("test"):
            continue
        body = re.sub(r"\s+", " ", meth["body"]).strip()
        dp = re.search(r"@dataProvider (\w+)", meth["doc"])
        rows = []
        if dp:
            prov = get_provider(src, dp.group(1))
            rows = [(r[1], plain(r)) for r in prov[2]]
        kind = None
        region = None
        std_prefix = "if (count($except)) { $this->collected = $this->allItemsExcept($except); } $this->addCollected($items); "
        if body == std_prefix + "$this->assertEquals($access, $this->world->getLocation($location) ->canAccess($this->collected));":
            kind = "access"
        elif body == std_prefix + "$this->assertEquals($access, $this->world->getLocation($location) ->fill(Item::get($item, $this->world), $this->collected));":
            kind = "fill"
        elif re.fullmatch(re.escape(std_prefix) + r"\$this->assertEquals\(\$access, \$this->world->getRegion\('([^']+)'\) ?->canEnter\(\$this->world->getLocations\(\), \$this->collected\)\);", body):
            kind = "entry"
            region = re.search(r"getRegion\('([^']+)'\)", body).group(1)
        elif re.fullmatch(re.escape(std_prefix) + r"\$this->assertEquals\(\$access, \$this->world->getRegion\('([^']+)'\) ?->canComplete\(\$this->world->getLocations\(\), \$this->collected\)\);", body):
            kind = "complete"
            region = re.search(r"getRegion\('([^']+)'\)", body).group(1)
        elif re.fullmatch(r"if \(\$config\) \{ \$this->world->testSetConfig\(\$config, \$free\); \} \$this->assertEquals\(\$access, \$this->world->getRegion\('([^']+)'\)->canFill\(Item::get\(\$item_name, \$this->world\)\)\);", body):
            kind = "region_fill"
            region = re.search(r"getRegion\('([^']+)'\)", body).group(1)
        elif body == std_prefix + '$this->world->getLocation("Turtle Rock Medallion")->setItem(Item::get($medallion, $this->world)); $this->assertEquals($access, $this->world->getLocation($location) ->canAccess($this->collected));':
            kind = "access_medallion"
        elif name == "testDungeonItemWrite":
            for line, r in rows:
                problems.append((rel, line, "testDungeonItemWrite: the byte a ROM gets for %s at %s (%s); the port writes no ROM" % (r[1], r[0], "wild" if r[3] else "kept")))
            continue
        else:
            mm = re.fullmatch(r"\$this->assert(True|False)\(\$this->world->getRegion\('([^']+)'\) ?->can(Enter|Complete)\(\$this->world->getLocations\(\), \$this->(collected|allItems\(\)|allItemsExcept\(\[([^\]]*)\]\))\)\);", body)
            if not mm:
                raise ValueError("%s: unknown test body %s: %s" % (rel, name, body))
            exp = mm.group(1) == "True"
            region = mm.group(2)
            k = "entry" if mm.group(3) == "Enter" else "complete"
            src_items = mm.group(4)
            if src_items == "collected":
                exc = None
            elif src_items == "allItems()":
                exc = []
            else:
                exc = re.findall(r"'(\w+)'", mm.group(5))
            try:
                suite["cases"].append(dict(line=meth["line"], kind=k, region=region_of(region), expect=exp, items=[], exc=exc))
            except Unrep as e:
                problems.append((rel, meth["line"], str(e)))
            continue

        for line, r in rows:
            try:
                if kind == "access":
                    loc, exp, items = r[0], r[1], r[2]
                    exc = r[3] if len(r) > 3 and r[3] else None
                    if loc == "Bomb Merchant":
                        # Inverted's prize event that holds the Big Red
                        # Bomb: no location in the port, whose rules ask
                        # rules_inverted/common.zig's bigRedBomb instead.
                        c = dict(kind="bomb_merchant", expect=exp, items=items, exc=exc)
                    else:
                        c = dict(kind="access", loc=loc_of(loc), expect=exp, items=items, exc=exc)
                elif kind == "access_medallion":
                    loc, exp, med, items = r[0], r[1], r[2], r[3]
                    exc = r[4] if len(r) > 4 and r[4] else None
                    c = dict(kind="access", loc=loc_of(loc), expect=exp, items=items, exc=exc,
                             medallion="." + port_item(med))
                elif kind == "fill":
                    loc, exp, item = r[0], r[1], r[2]
                    items = r[3] if len(r) > 3 else []
                    exc = r[4] if len(r) > 4 and r[4] else None
                    p = port_item(vt_get(item))
                    if p is None:
                        raise Unrep("no port item %s" % item)
                    c = dict(kind="fill", loc=loc_of(loc), expect=exp, item="." + p, items=items, exc=exc)
                elif kind in ("entry", "complete"):
                    exp, items = r[0], r[1]
                    exc = r[2] if len(r) > 2 and r[2] else None
                    c = dict(kind=kind, region=region_of(region), expect=exp, items=items, exc=exc)
                elif kind == "region_fill":
                    exp, item = r[0], r[1]
                    free = r[2] if len(r) > 2 else None
                    conf = r[3] if len(r) > 3 else None
                    p = port_item(vt_get(item))
                    if p is None:
                        raise Unrep("region canFill of %s, an item the port doesn't have" % item)
                    wild = None
                    if conf and free:
                        wild = {"region.wildMaps": ".mc", "region.wildCompasses": ".mc",
                                "region.wildKeys": ".mcs", "region.wildBigKeys": ".full"}[conf]
                    c = dict(kind="region_fill", region=region_of(region), expect=exp, item="." + p, items=[], exc=None, wild=wild)
                for n in c["items"]:
                    if port_item(vt_get(n)) is None:
                        raise Unrep("no port item %s" % n)
                unrepresentable(mode, suite, c, r)
                c["line"] = line
                suite["cases"].append(c)
            except Unrep as e:
                problems.append((rel, line, str(e)))
    return suite


# The locations whose VT rule lights the dark with the Fire Rod only when
# `config('itemPlacement') === 'advanced'` (app/Region/Standard/
# EasternPalace.php line 87, Inverted/EasternPalace.php line 59,
# Standard/PalaceOfDarkness.php lines 130 and 136, Open/
# HyruleCastleEscape.php lines 27 to 47). Sewers' are Open's and
# Inverted's only: Standard's escape has none.
FIRE_ROD_LIGHT = {"Eastern Palace - Boss", "Palace of Darkness - Dark Basement - Left",
                  "Palace of Darkness - Dark Basement - Right"}
FIRE_ROD_LIGHT_OPEN = {"Sewers - Secret Room - Left", "Sewers - Secret Room - Middle",
                       "Sewers - Secret Room - Right", "Sewers - Dark Cross"}


def held(c, suite):
    """VT item names held, roughly: enough to tell Lamp and FireRod."""
    if c["exc"] is None:
        base = list(suite["start"])
    else:
        gone = set(except_list(c["exc"]))
        base = [n for n in VT_ALL if n not in gone]
    return base + [vt_get(n) for n in c["items"]]


def unrepresentable(mode, suite, c, row):
    loc = row[0] if c["kind"] == "access" else None
    h = held(c, suite)
    # VT's tests never set itemPlacement, so it's neither 'basic' nor
    # 'advanced': its `!== 'basic'` clauses act as advanced, but its
    # `=== 'advanced'` ones don't, and the Fire Rod lights nothing. The
    # port's placement is one or the other.
    if loc and (loc in FIRE_ROD_LIGHT or (loc in FIRE_ROD_LIGHT_OPEN and mode != "standard")):
        if "FireRod" in h and "Lamp" not in h:
            raise Unrep("%s with the Fire Rod and no Lamp: VT's tests leave itemPlacement unset, so its "
                        "`=== 'advanced'` Fire Rod light doesn't count, and the port's placement is basic or advanced" % loc)
    # Inverted's Big Red Bomb: the port has no Bomb Merchant location, and
    # its rules take the merchant's crystals as having the bomb, so a
    # collection with the crystals and not the bomb can't be had.
    if c["exc"] is not None and "BigRedBomb" in c["exc"] and mode == "inverted":
        if "Crystal5" in h and "Crystal6" in h:
            raise Unrep("%s with every item but the Big Red Bomb: the port has no Bomb Merchant location, "
                        "and holding the fifth and sixth crystals is holding the bomb" % (loc or c["kind"]))
    # A Dummy Boss (setBoss(new Boss("Dummy Boss"))) is beaten with
    # nothing; the port has no such boss. Its true rows whose items can't
    # beat the real one (Blind, under advanced placement: a sword, the
    # Hammer, or either cane) can't be asked.
    if suite["dummy"] and loc in ("Thieves' Town - Boss", "Thieves' Town - Prize") and c["expect"]:
        if not any(n in h for n in ["ProgressiveSword", "UncleSword", "L1Sword", "L1SwordAndShield", "L2Sword",
                                    "MasterSword", "L3Sword", "L4Sword", "Hammer", "CaneOfSomaria", "CaneOfByrna"]):
            raise Unrep("%s with a Dummy Boss (beaten with nothing) and nothing to beat Blind with: the port has no dummy boss" % loc)


def emit_case(c):
    f = [".line = %d" % c["line"], ".kind = .%s" % c["kind"], ".expect = %s" % ("true" if c["expect"] else "false")]
    if "loc" in c:
        f.append(".loc = " + c["loc"])
    if "region" in c:
        f.append(".region = " + c["region"])
    if "item" in c:
        f.append(".item = " + c["item"])
    if c.get("medallion"):
        f.append(".medallion = " + c["medallion"])
    if c.get("wild"):
        f.append(".wild = " + c["wild"])
    if c["items"]:
        f.append(".items = " + zitems(c["items"], c["line"]))
    if c["exc"] is not None:
        f.append(".except = " + zexcept(c["exc"]))
    return "            .{ " + ", ".join(f) + " },\n"


def emit_suite(s):
    out = "    .{\n"
    out += '        .file = "%s",\n' % s["file"]
    out += "        .cfg = %s,\n" % s["cfg"]
    out += "        .start = %s,\n" % zitems(s["start"], s["file"])
    if s["placed"]:
        out += "        .placed = &.{ " + ", ".join(".{ .loc = %s, .item = %s }" % p for p in s["placed"]) + " },\n"
    if s["dummy"]:
        out += "        .dummy_boss = %s,\n" % region_of(s["dummy"])
    out += "        .cases = &.{\n"
    for c in s["cases"]:
        out += emit_case(c)
    out += "        },\n"
    out += "    },\n"
    return out


HEADER = """//! VT's {what}, as data.
//! Generated by a converter script from the VT randomizer's tests
//! (github.com/sporchia/alttp_vt_randomizer, MIT):
//! {dirs}.
//! One suite a PHPUnit test class, and one case a row of its data providers
//! (or one of its hand-written tests), with the row's line in its file.
//! vt_cases.zig runs them. Don't edit by hand: regenerate.
const vt = @import("vt_cases.zig");

pub const suites = [_]vt.Suite{{
"""

GROUPS_OUT = [
    ("no_glitches", "NoGlitches", "No Glitches logic tests"),
    ("overworld_glitches", "OverworldGlitches", "Overworld Glitches logic tests"),
    ("major_glitches", "MajorGlitches", "Major Glitches logic tests"),
    ("inverted", "Inverted", "Inverted logic tests"),
    ("inverted_overworld_glitches", "InvertedOverworldGlitches", "Inverted Overworld Glitches logic tests"),
    ("inverted_major_glitches", "InvertedMajorGlitches", "Inverted Major Glitches logic tests"),
]

counts = {}
for out_name, d, what in GROUPS_OUT:
    files = []
    for root, _, fs in os.walk(os.path.join(VT, "tests", d)):
        for f in fs:
            if f.endswith(".php"):
                files.append(os.path.relpath(os.path.join(root, f), os.path.join(VT, "tests")))
    files.sort()
    if d == "NoGlitches":
        files += ["RetroBowTest.php", "RegionTest.php"]
    text = HEADER.format(what=what, dirs="tests/" + d + "/" + (", RetroBowTest.php and RegionTest.php" if d == "NoGlitches" else ""))
    n = 0
    for rel in files:
        s = convert_file(rel)
        n += len(s["cases"])
        text += emit_suite(s)
    text += "};\n"
    counts[d] = n
    open(os.path.join(OUT, "vt_cases_%s.zig" % out_name), "w").write(text)

# Item::all, for allItemsExcept.
text = """//! VT's Item::all (app/Item.php, github.com/sporchia/alttp_vt_randomizer,
//! MIT), the items its tests' allItemsExcept starts from, as the port names
//! them: each one once, with every item named Key* ten times over
//! (ItemCollection.manyKeys). The items the port has no name for (MapLW,
//! KeyH1, Programmable1 and the like) ask nothing of the rules. Generated by
//! the same converter as vt_cases_*.zig.
const Item = @import("../items.zig").Item;

pub const ItemCount = struct { item: Item, count: u8 };

pub const all = [_]ItemCount{
"""
missing = []
for n in VT_ALL:
    p = port_item(n)
    if p is None:
        missing.append(n)
        continue
    text += "    .{ .item = .%s, .count = %d },\n" % (p, 10 if n.startswith("Key") else 1)
text += "};\n"
open(os.path.join(OUT, "vt_cases_items.zig"), "w").write(text)

print("counts", counts, "total", sum(counts.values()))
print("VT items with no port name:", missing)
print("problems:", len(problems))
for p in problems:
    print("  %s:%d %s" % p)
