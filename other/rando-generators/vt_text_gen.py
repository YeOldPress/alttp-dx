#!/usr/bin/env python3
"""Writes src/rando/vt_text.zig, the script alttpr.com's ROMs carry, from VT.

VT (github.com/sporchia/alttp_vt_randomizer) writes its whole "en" text
table into every ROM it makes: app/Text.php's en() lists every message, in
the ROM's order, as the source string it encodes (with Support/Dialog.php's
convertDialogCompressed) or as raw bytes, and removeUnwanted() then blanks a
list of them to {NOTEXT}. Per seed it writes some of them again:
Rom.php's setInvertedMode, Randomizer.php's setTexts (from the strings/
files), the tablets' and the pedestal's item texts (Location/Drop/Ether.php,
Bombos.php and Location/Pedestal.php) and HintService.

This reads those files as text (no PHP is run) and writes:

  kEntries     every message: its name, the number the port opens it as
               (the US game's, or past its end z3randomizer's), the source
               string or raw bytes, the pause flag, and whether it's blanked
  kInverted    setInvertedMode's strings
  kTabletText  the tablets' item texts, kPedestalText the pedestal's
  kRegionNames each Region's getName(), by the port's Region (locations.zig)
  kUncle ...   the strings/ files setTexts picks from

rando/script.zig lays a string out and encodes it into the US text the way
convertDialogCompressed does, when the message is opened.

    python3 -I vt_text_gen.py <vt checkout> <this repo>
"""
import os
import re
import sys

# How VT's order lines up with the US game's: VT's list is the Japanese
# 1.0 game's order, whose message n is VT's entry n - 1 (the ROM's message
# 0 isn't in the list). The US game has an empty message 0 and two cursor
# messages (US 11 and 12) the Japanese hasn't, so VT's first ten entries
# are US 1 to 10 and the rest US 13 on, to 'game_digging_no_follower' at
# 0x18c, the US game's last. VT's entries past it are z3randomizer's own,
# numbered as alttpr.com's ROMs have them (VT's index plus one: 0x196 for
# 'murahdahla'), except the two whose numbers the US game already uses.

# VT names and the message each must be (the US game's: dialogue.txt's line
# less one; past its end z3randomizer's, as its dialog.asm and tables.asm
# open them).
ANCHORS = {
    'set_cursor': 0x01,
    'choice_2_2': 0x0a,
    'uncle_leaving_text': 0x0d,
    'uncle_dying_sewer': 0x0e,
    'sahasrahla_bring_courage': 0x33,
    'telepathic_tile_eastern_palace': 0xb4,
    'telepathic_tile_south_east_darkworld_cave': 0x179,
    'bomb_shop': 0x117,
    'zora_meeting': 0x142,
    'ganon_fall_in': 0x16f,
    'ganon_phase_3': 0x170,
    'game_digging_no_follower': 0x18c,
    'ganon_phase_3_alt': 0x18d,
    'sign_east_death_mountain_bridge': 0x18e,
    'fish_money': 0x18f,
    'sign_ganons_tower': 0x190,
    'sign_ganon': 0x191,
    'ganon_phase_3_no_bow': 0x192,
    'ganon_phase_3_no_silvers_alt': 0x193,
    'ganon_phase_3_no_silvers': 0x194,
    'ganon_phase_3_silvers': 0x195,
    'murahdahla': 0x196,
}

# VT's region classes (app/Region/Standard) by the port's Region.
REGION_FILES = {
    'north_east_light_world': 'LightWorld/NorthEast.php',
    'north_west_light_world': 'LightWorld/NorthWest.php',
    'south_light_world': 'LightWorld/South.php',
    'escape': 'HyruleCastleEscape.php',
    'eastern_palace': 'EasternPalace.php',
    'desert_palace': 'DesertPalace.php',
    'west_death_mountain': 'LightWorld/DeathMountain/West.php',
    'east_death_mountain': 'LightWorld/DeathMountain/East.php',
    'tower_of_hera': 'TowerOfHera.php',
    'hyrule_castle_tower': 'HyruleCastleTower.php',
    'east_dark_world_death_mountain': 'DarkWorld/DeathMountain/East.php',
    'west_dark_world_death_mountain': 'DarkWorld/DeathMountain/West.php',
    'north_east_dark_world': 'DarkWorld/NorthEast.php',
    'north_west_dark_world': 'DarkWorld/NorthWest.php',
    'south_dark_world': 'DarkWorld/South.php',
    'mire': 'DarkWorld/Mire.php',
    'palace_of_darkness': 'PalaceOfDarkness.php',
    'swamp_palace': 'SwampPalace.php',
    'skull_woods': 'SkullWoods.php',
    'thieves_town': 'ThievesTown.php',
    'ice_palace': 'IcePalace.php',
    'misery_mire': 'MiseryMire.php',
    'turtle_rock': 'TurtleRock.php',
    'ganons_tower': 'GanonsTower.php',
    'medallions': 'Medallions.php',
    'fountains': 'Fountains.php',
}

# The strings/ files setTexts picks from, by the name written for them.
POOLS = [
    ('kUncle', 'uncle.txt'),
    ('kTavernMan', 'tavern_man.txt'),
    ('kBlind', 'blind.txt'),
    ('kGanon1', 'ganon_1.txt'),
    ('kGanonNoSilvers', 'ganon_phase_3_no_silvers.txt'),
    ('kTriforce', 'triforce.txt'),
]


def php_string(src, i):
    """Parses the PHP string literal at src[i]; returns (value, end)."""
    q = src[i]
    assert q in "\"'", src[i:i + 40]
    i += 1
    out = []
    while True:
        c = src[i]
        if c == q:
            return ''.join(out), i + 1
        if c == '\\':
            n = src[i + 1]
            if q == '"':
                mapping = {'n': '\n', 't': '\t', '\\': '\\', '"': '"', '$': '$', 'r': '\r'}
                if n in mapping:
                    out.append(mapping[n])
                    i += 2
                    continue
            elif n in "'\\":
                out.append(n)
                i += 2
                continue
            out.append(c)
            i += 1
            continue
        if q == '"' and c == '$':
            raise ValueError('interpolation in ' + src[i - 20:i + 20])
        out.append(c)
        i += 1


def skip_ws(src, i):
    while True:
        while i < len(src) and src[i] in ' \t\r\n':
            i += 1
        if src.startswith('//', i):
            i = src.index('\n', i)
            continue
        if src.startswith('/*', i):
            i = src.index('*/', i) + 2
            continue
        return i


def parse_concat(src, i):
    """A string expression: literals joined with '.'."""
    parts = []
    while True:
        i = skip_ws(src, i)
        s, i = php_string(src, i)
        parts.append(s)
        i = skip_ws(src, i)
        if src[i] == '.':
            i += 1
            continue
        return ''.join(parts), i


def parse_args(src, i):
    """convertDialogCompressed's (or setString's) arguments after the
    string: (pause, end)."""
    pause = True
    i = skip_ws(src, i)
    if src[i] == ',':
        i = skip_ws(src, i + 1)
        m = re.match(r'(true|false)', src[i:])
        assert m, src[i:i + 40]
        pause = m.group(1) == 'true'
        i += len(m.group(1))
        i = skip_ws(src, i)
    assert src[i] == ')', src[i:i + 40]
    return pause, i + 1


def parse_en(src):
    start = src.index('public function en()')
    i = src.index('return [', start) + len('return [')
    entries = []
    while True:
        i = skip_ws(src, i)
        if src[i] == ']':
            break
        name, i = php_string(src, i)
        i = skip_ws(src, i)
        assert src.startswith('=>', i)
        i = skip_ws(src, i + 2)
        if src[i] == '[':
            j = src.index(']', i)
            raw = [int(x, 0) for x in src[i + 1:j].split(',') if x.strip()]
            entries.append({'name': name, 'raw': raw})
            i = j + 1
        else:
            pre = '$converter->convertDialogCompressed('
            assert src.startswith(pre, i), src[i:i + 60]
            text, i = parse_concat(src, i + len(pre))
            pause, i = parse_args(src, i)
            entries.append({'name': name, 'text': text, 'pause': pause})
        i = skip_ws(src, i)
        if src[i] == ',':
            i += 1
    return entries


def parse_unwanted(src):
    start = src.index('public function removeUnwanted()')
    i = src.index('$messages_to_zero = [', start)
    j = src.index('];', i)
    body = re.sub(r'//[^\n]*', '', src[i:j])
    return re.findall(r"'([a-z0-9_]+)'", body)


def parse_inverted(src):
    """setInvertedMode's setString calls: (name, text, pause)."""
    start = src.index('public function setInvertedMode(')
    end = src.index('return $this;', start)
    out = []
    i = start
    pre = '$this->text->setString('
    while True:
        i = src.find(pre, i, end)
        if i < 0:
            return out
        i = skip_ws(src, i + len(pre))
        name, i = php_string(src, i)
        i = skip_ws(src, i)
        assert src[i] == ','
        text, i = parse_concat(src, i + 1)
        pause, i = parse_args(src, i)
        out.append((name, text, pause))


def snake(raw):
    """VT's item name as the port's Item tag: BigKeyA2 -> big_key_a2."""
    return re.sub(r'(?<!^)(?=[A-Z])', '_', raw).lower()


def parse_item_text(src, fn):
    """A location's item text function (getItemText, getItemPedestalText):
    its three switches in order, as [(kind, labels, text)] where kind is
    'name' or 'class', and the default."""
    start = src.index('private function %s()' % fn)
    body = src[start:]
    out = []
    default = None
    labels = []
    kind = None
    pattern = '|'.join([
        r"case\s+'([A-Za-z0-9]+)'\s*:",
        r'case\s+Item\\(\w+)::class\s*:',
        r'default\s*:',
        r'return\s+("(?:[^"\\]|\\.)*")\s*;',
        r'^    }',
    ])
    for m in re.finditer(pattern, body, re.M):
        if m.group(1):
            labels.append(m.group(1))
            kind = 'name'
        elif m.group(2):
            labels.append(m.group(2))
            kind = 'class'
        elif m.group(0).startswith('default'):
            labels.append(None)
        elif m.group(3):
            text, _ = php_string(m.group(3), 0)
            if None in labels:
                default = text
            if labels:
                out.append((kind, [l for l in labels if l], text))
            labels = []
        else:
            break
    assert default is not None
    return out, default


def parse_pool(path):
    """Randomizer::getTextArray."""
    with open(path, encoding='utf-8') as f:
        s = f.read().replace('\r\n', '\n')
    s = re.sub(r'^-\n', '', s, count=1)
    return [x for x in s.split('\n-\n') if x != '']


def zig_string(s):
    out = ['"']
    for ch in s:
        if ch == '\n':
            out.append('\\n')
        elif ch == '"':
            out.append('\\"')
        elif ch == '\\':
            out.append('\\\\')
        elif ' ' <= ch <= '~':
            out.append(ch)
        else:
            for b in ch.encode('utf-8'):
                out.append('\\x%02x' % b)
    out.append('"')
    return ''.join(out)


def us_numbers(entries):
    """The message the port opens each entry as (see the top)."""
    index = {e['name']: k for k, e in enumerate(entries)}
    uncle = index['uncle_leaving_text']
    out = [k + 1 if k < uncle else k + 3 for k in range(len(entries))]
    last = index['game_digging_no_follower']
    for k in range(last + 1, len(entries)):
        out[k] = k + 1 if k + 1 > out[last] else None
    for name, want in ANCHORS.items():
        got = out[index[name]]
        if got != want:
            raise SystemExit('%s lands on %s, not 0x%x' % (name, got, want))
    return out


def item_text_zig(name, switches, default):
    lines = ['pub const %s = ItemTexts{' % name]
    lines.append('    .default = %s,' % zig_string(default))
    lines.append('    .cases = &.{')
    for kind, labels, text in switches:
        tags = ', '.join('"%s"' % (snake(l) if kind == 'name' else l) for l in labels)
        tags = tags if len(labels) == 1 else ' %s ' % tags  # as zig fmt has it
        lines.append('        .{ .by = .%s, .tags = &.{%s}, .text = %s },' % ('item' if kind == 'name' else 'class', tags, zig_string(text)))
    lines.append('    },')
    lines.append('};')
    return lines


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    vt, repo = sys.argv[1:]
    with open(os.path.join(vt, 'app', 'Text.php'), encoding='utf-8') as f:
        src = f.read()
    entries = parse_en(src)
    unwanted = set(parse_unwanted(src))
    names = {e['name'] for e in entries}
    missing = unwanted - names
    if missing:
        raise SystemExit('removeUnwanted names what en() hasn\'t: %s' % sorted(missing))
    us = us_numbers(entries)
    with open(os.path.join(vt, 'app', 'Rom.php'), encoding='utf-8') as f:
        inverted = parse_inverted(f.read())
    for name, _, _ in inverted:
        assert name in names, name

    tablets = []
    for fn_file in ('Ether.php', 'Bombos.php'):
        with open(os.path.join(vt, 'app', 'Location', 'Drop', fn_file), encoding='utf-8') as f:
            tablets.append(parse_item_text(f.read(), 'getItemText'))
    if tablets[0] != tablets[1]:
        raise SystemExit('the Ether and Bombos tablets say different things now')
    with open(os.path.join(vt, 'app', 'Location', 'Pedestal.php'), encoding='utf-8') as f:
        pedestal = parse_item_text(f.read(), 'getItemPedestalText')

    regions = []
    for tag, path in REGION_FILES.items():
        with open(os.path.join(vt, 'app', 'Region', 'Standard', path), encoding='utf-8') as f:
            m = re.search(r"protected \$name = '([^']*)';", f.read())
        regions.append((tag, m.group(1)))

    L = []
    L.append('//! Generated by other/rando-generators/vt_text_gen.py from VT')
    L.append('//! (github.com/sporchia/alttp_vt_randomizer, MIT): the "en" text table')
    L.append('//! alttpr.com writes into every ROM (app/Text.php, after removeUnwanted),')
    L.append('//! the strings it writes over some of it per seed, and what it picks them')
    L.append('//! from. Do not edit; run the script again. rando/script.zig uses it.')
    L.append('')
    L.append('pub const Entry = struct {')
    L.append('    /// VT\'s name for the message.')
    L.append('    name: []const u8,')
    L.append('    /// The message the port opens it as: the US game\'s number, or past its')
    L.append('    /// end z3randomizer\'s; null for the two z3randomizer numbers the US')
    L.append('    /// game uses for its own.')
    L.append('    msg: ?u16,')
    L.append('    /// The string convertDialogCompressed is given; null for one VT writes')
    L.append('    /// as raw bytes (`raw`, in its encoding).')
    L.append('    text: ?[]const u8 = null,')
    L.append('    /// convertDialogCompressed\'s pause flag.')
    L.append('    pause: bool = true,')
    L.append('    raw: ?[]const u8 = null,')
    L.append('    /// Whether removeUnwanted blanks it ({NOTEXT}).')
    L.append('    blanked: bool = false,')
    L.append('};')
    L.append('')
    L.append('pub const kEntries = [_]Entry{')
    for e, n in zip(entries, us):
        if e['name'] in ('terminator', 'end_pad_data'):
            continue
        parts = ['.name = "%s"' % e['name'], '.msg = %s' % ('0x%x' % n if n is not None else 'null')]
        if 'raw' in e:
            parts.append('.raw = &.{ %s }' % ', '.join('0x%02x' % b for b in e['raw']))
        else:
            parts.append('.text = ' + zig_string(e['text']))
            if not e['pause']:
                parts.append('.pause = false')
        if e['name'] in unwanted:
            parts.append('.blanked = true')
        L.append('    .{ ' + ', '.join(parts) + ' },')
    L.append('};')
    L.append('')
    L.append('/// What Rom::setInvertedMode writes over, by name.')
    L.append('pub const Override = struct { name: []const u8, text: []const u8, pause: bool = true };')
    L.append('')
    L.append('pub const kInverted = [_]Override{')
    for name, text, pause in inverted:
        L.append('    .{ .name = "%s", .text = %s%s },' % (name, zig_string(text), '' if pause else ', .pause = false'))
    L.append('};')
    L.append('')
    L.append('/// A location\'s item text: the first case that names the item (by the')
    L.append('/// port\'s Item tag) or its class (Key, BigKey, Map, Compass, Egg), in')
    L.append('/// order, else the default.')
    L.append('pub const ItemTexts = struct {')
    L.append('    default: []const u8,')
    L.append('    cases: []const struct { by: enum { item, class }, tags: []const []const u8, text: []const u8 },')
    L.append('};')
    L.append('')
    L.append('/// The Ether and Bombos tablets\' (getItemText).')
    L += item_text_zig('kTabletText', *tablets[0])
    L.append('')
    L.append('/// The Master Sword pedestal\'s (getItemPedestalText).')
    L += item_text_zig('kPedestalText', *pedestal)
    L.append('')
    L.append('/// Each Region\'s getName(), by the port\'s Region tag.')
    L.append('pub const kRegionNames = [_]struct { region: []const u8, name: []const u8 }{')
    for tag, name in regions:
        L.append('    .{ .region = "%s", .name = %s },' % (tag, zig_string(name)))
    L.append('};')
    for zname, fname in POOLS:
        pool = parse_pool(os.path.join(vt, 'strings', fname))
        L.append('')
        L.append('/// strings/%s.' % fname)
        L.append('pub const %s = [_][]const u8{' % zname)
        for s in pool:
            L.append('    %s,' % zig_string(s))
        L.append('};')
    L.append('')
    out = os.path.join(repo, 'src', 'rando', 'vt_text.zig')
    with open(out, 'w', encoding='utf-8') as f:
        f.write('\n'.join(L))
    print('wrote %d messages to %s' % (len(entries) - 2, out))


if __name__ == '__main__':
    main()
