//! What the people who hand Link something say about it, while a randomized
//! file is played.
//!
//! Several of them name the item the game has them give: King Zora sells
//! flippers, the bottle merchant a bottle, the smiths temper Link's sword,
//! Stumpy lends his shovel, the sick kid his net, the old man gives his
//! mirror, the uncle his sword and shield, the Magic Bat halves Link's
//! magic, and the tablets and the pedestal's plaque promise their medallion
//! and the Master Sword. With the randomizer they give whatever was placed
//! there, so each of those lines is written again around the item they
//! hand over now (game.giveAt, the progressive items worked out), and the
//! lines that only make sense for the game's own item (the smiths' talk of
//! tempering, the merchant's "sold out of bottles") lose the item. VT's
//! randomizer rewrites the game's whole script and keeps most of the item
//! names as they were; naming the real one is this one's own choice, and it
//! means King Zora and the merchant say what they sell before they're paid,
//! as a shop would. The men in the Mini Moldorm and Hype Caves, who promise
//! rupees, are written again the same way.
//!
//! The lines are built when the message is opened (messaging.zig's
//! Text_LoadCharacterBuffer asks build() before it reads the dialogue
//! asset), from a sentence with the item's name put in, laid out to fit the
//! text box with the font's own widths: wrapped onto lines no wider than
//! the box, the second and third behind the game's [2] and [3], each after
//! that scrolled in, with a pause wherever a line not yet read would scroll
//! away, and a choice's two answers on the bottom two lines, as the game's
//! [Choose] wants them. Only the US text can be written this way, since the
//! names and sentences are English and the letters are the US font's; with
//! any other language the game's own lines are shown. A line that wouldn't
//! fit, which none of these do with the US font, leaves the game's own too.
const std = @import("std");
const game = @import("game.zig");
const npcs = @import("npcs.zig");
const drops = @import("drops.zig");
const receipt = @import("receipt.zig");

const Npc = npcs.Npc;

/// The game's ram, as variables.zig declares it. Only the functions that
/// run in the game reach it, so the randomizer's tests build without it.
extern var g_ram: [131072]u8;

/// Where a message's item comes from.
const Spot = enum {
    uncle,
    zora,
    merchant,
    smiths,
    bat,
    stumpy,
    sick_kid,
    old_man,
    ether_tablet,
    bombos_tablet,
    pedestal,
    /// The man at the back of the Mini Moldorm Cave or the Hype Cave; the
    /// same line is the fish's that Link throws back into a pond, which
    /// isn't one of the randomizer's.
    cave,
};

/// One of the game's messages, written again. `prose` is the text, in
/// dialogue.txt's spelling: two spaces after a sentence, [Name] for Link's
/// name, [...] for the ellipsis, and \n to start a new line. {item} is the
/// item handed over, {Item} the same starting with a capital. `done` is
/// what's said instead once the item's been given, or null for the game's
/// own line. `choice` is a choice's two answers, as the game indents them.
const Template = struct {
    msg: u16,
    spot: Spot,
    prose: []const u8,
    done: ?[]const u8 = null,
    choice: ?[2][]const u8 = null,
};

/// The messages, by the game's message number (one less than the line of
/// dialogue.txt).
const kTemplates = [_]Template{
    // The uncle, in the passage to the castle (dialogue.txt line 15).
    .{
        .msg = 0x0e,
        .spot = .uncle,
        .prose = "Unnh[...] [Name], I didn't want you involved in this[...]  I told you not to leave the house[...]\nTake {item}.  [Name], you can do it![...]",
    },
    // King Zora (lines 323 to 325).
    .{
        .msg = 0x142,
        .spot = .zora,
        .prose = "Wah ha ha!  What do you want, little man?  Do you have something to ask me?",
        .choice = .{ "    >  What are you selling?", "        I just dropped by" },
    },
    .{
        .msg = 0x143,
        .spot = .zora,
        .prose = "Wah ha ha!  But I don't just give my treasure away for free.  I sell {item} for 500 Rupees.\nWhat do you do?",
        .choice = .{ "    >  Pay 500 Rupees", "        Quit after all" },
    },
    .{
        .msg = 0x144,
        .spot = .zora,
        .prose = "Wah ha ha!  {Item}, coming right up!  Pleasure doing business with you, little man!  Wah ha ha!",
    },
    // The bottle merchant (lines 210 and 213).
    .{
        .msg = 0xd1,
        .spot = .merchant,
        .prose = "You, sir!  Have you been going through life without {item}?\nWell step right up and make your life complete!  It's on sale now for the low, low price of 100 Rupees!\nWhat do you say?  Interested?",
        .choice = .{ "    > I'll take it", "       Don't need it" },
    },
    .{
        .msg = 0xd4,
        .spot = .merchant,
        .prose = "I'm all sold out.  Come back later, OK?  [...] [...] [...]",
        .done = "I'm all sold out.  Come back later, OK?  [...] [...] [...]",
    },
    // The smiths (lines 217, 218, 220, 224 and 225). Randomized, they hand
    // over their item for the 10 rupees (sprite_main.zig's Smithy_Main).
    .{
        .msg = 0xd8,
        .spot = .smiths,
        .prose = "Hey you!  Welcome!\nAsk us to do anything!",
        .done = "Hey you!  Welcome!\nAsk us to do anything!",
        .choice = .{ "    > Make me something", "       I just dropped by" },
    },
    .{
        .msg = 0xd9,
        .spot = .smiths,
        .prose = "We can make you {item}.  I'll give you a big discount!",
        .done = "I'll give you a big discount!",
        .choice = .{ "    > Deal[...] 10 Rupees", "       Wait a minute" },
    },
    .{
        .msg = 0xdb,
        .spot = .smiths,
        .prose = "Well, we can't make you anything better than that[...]  Sorry!",
        .done = "Well, we can't make you anything better than that[...]  Sorry!",
    },
    .{
        .msg = 0xdf,
        .spot = .smiths,
        .prose = "If my lost partner returns, we can make you something, but now, I can't do anything for you.",
    },
    .{
        .msg = 0xe0,
        .spot = .smiths,
        .prose = "Oh!  Happy days are here again!  You found my partner!  [...]  We are very happy now[...]\nDrop by here again!  At that time, we will make you something special!",
    },
    // The Magic Bat (line 274).
    .{
        .msg = 0x111,
        .spot = .bat,
        .prose = "Heh heh heh!  I laugh at your misfortune!  Take {item}!\nCongratulations!  Now, do your best, even though I'm sure it won't be enough!\nHave a nice day!  See you!",
    },
    // Stumpy (line 231).
    .{
        .msg = 0xe6,
        .spot = .stumpy,
        .prose = "Then take {item} with you.  Good luck!",
    },
    // The sick kid (line 262).
    .{
        .msg = 0x105,
        .spot = .sick_kid,
        .prose = "I can't go out 'cause I'm sick[...]  Cough cough[...]  People say I caught this cold from the evil air that is coming down off the mountain[...]  Sniff sniff[...]\nHere, take {item}.  I can't use it while I'm stuck in bed[...]",
    },
    // The old man, home on Death Mountain (line 158).
    .{
        .msg = 0x9d,
        .spot = .old_man,
        .prose = "The missing maidens are still alive somewhere.  I believe that a Hero will rescue them[...]  I wait for that day[...]  Uhh[...]  These are dangerous times[...]  I talked too much.\nAnyway[...]  Thank you for your kindness to an old man like me.  Uhh[...]  I wanted to give you {item}.  Take it with you.",
    },
    // The tablets, read with the Book of Mudora (lines 271 and 272).
    .{
        .msg = 0x10e,
        .spot = .ether_tablet,
        .prose = "Hold up the Master Sword and you will get {item}.",
    },
    .{
        .msg = 0x10f,
        .spot = .bombos_tablet,
        .prose = "Hold up the Master Sword and you will get {item}.",
    },
    // The pedestal's plaque, read with the Book of Mudora (line 184).
    .{
        .msg = 0xb7,
        .spot = .pedestal,
        .prose = "The Hero's triumph on Cataclysm's Eve\nWins three symbols of virtue.\n{Item} he will then retrieve,\nKeeping the Knight's line true.",
    },
    // The men at the back of the Mini Moldorm Cave and the Hype Cave (line
    // 375), who say it every time they're spoken to.
    .{
        .msg = 0x176,
        .spot = .cave,
        .prose = "Take {item}, but don't tell anyone I gave it to you.  Keep it between us, OK?",
        .done = "That's all I had.  Don't tell anyone I gave you anything.  Keep it between us, OK?",
    },
};

/// What each item receipt number is called in a sentence, with its article.
const kNames = [receipt.kReceiptCount][]const u8{
    // 0x00
    "a Sword and Shield",
    "the Master Sword",
    "the Tempered Sword",
    "the Golden Sword",
    "the Fighter's Shield",
    "the Fire Shield",
    "the Mirror Shield",
    "the Fire Rod",
    // 0x08
    "the Ice Rod",
    "the Magic Hammer",
    "the Hookshot",
    "the Bow",
    "the Boomerang",
    "the Magic Powder",
    "a Bee",
    "the Bombos Medallion",
    // 0x10
    "the Ether Medallion",
    "the Quake Medallion",
    "the Lamp",
    "the Shovel",
    "the Flute",
    "the Cane of Somaria",
    "a Bottle",
    "a Piece of Heart",
    // 0x18
    "the Cane of Byrna",
    "the Magic Cape",
    "the Magic Mirror",
    "the Power Glove",
    "the Titan's Mitt",
    "the Book of Mudora",
    "Zora's Flippers",
    "the Moon Pearl",
    // 0x20
    "a Crystal",
    "the Bug Catching Net",
    "the Blue Mail",
    "the Red Mail",
    "a Small Key",
    "the Compass",
    "a Heart Container",
    "a Bomb",
    // 0x28
    "3 Bombs",
    "the Mushroom",
    "the Magical Boomerang",
    "a Bottle of Red Potion",
    "a Bottle of Green Potion",
    "a Bottle of Blue Potion",
    "a Red Potion",
    "a Green Potion",
    // 0x30
    "a Blue Potion",
    "10 Bombs",
    "the Big Key",
    "the Map",
    "a Rupee",
    "5 Rupees",
    "20 Rupees",
    "the Pendant of Courage",
    // 0x38
    "the Pendant of Wisdom",
    "the Pendant of Power",
    "the Bow and Arrows",
    "the Silver Arrows",
    "a Bee in a Bottle",
    "a Fairy in a Bottle",
    "a Heart Container",
    "a Heart Container",
    // 0x40
    "100 Rupees",
    "50 Rupees",
    "a Heart",
    "an Arrow",
    "10 Arrows",
    "a Magic Decanter",
    "300 Rupees",
    "20 Rupees",
    // 0x48
    "a Golden Bee in a Bottle",
    "the Fighter's Sword",
    "the Flute",
    "the Pegasus Shoes",
    "a Bomb Upgrade",
    "an Arrow Upgrade",
    "Half Magic",
    "Quarter Magic",
    // 0x50
    "the Master Sword",
};

// The US text's encoding (asset_languages.zig's kAlphabet0 and
// kCommandNames0): a letter is its place in the font, a command 0x67 on.
const kCmdChoose = 0x68;
const kCmdName = 0x6a;
const kCmdScroll = 0x73;
const kCmdLine2 = 0x75;
const kCmdLine3 = 0x76;
const kCmdWaitkey = 0x7e;
const kSpace = 0x59;

/// The widest a line is allowed, in pixels. The box holds 21 tiles (168
/// pixels), which the game's own lines fill to the last; these keep a
/// little back.
const kMaxWidth = 160;
/// How wide Link's name is taken to be: six letters of the widest.
const kNameWidth = 6 * 8;
/// How many letters the renderer keeps the places of on one line.
const kMaxLetters = 63;

/// The font place of one character of a template, or null for one the US
/// font doesn't have.
fn glyph(c: u8) ?u8 {
    return switch (c) {
        'A'...'Z' => c - 'A',
        'a'...'z' => c - 'a' + 26,
        '0'...'9' => c - '0' + 52,
        '!' => 62,
        '?' => 63,
        '-' => 64,
        '.' => 65,
        ',' => 66,
        '>' => 68,
        '(' => 69,
        ')' => 70,
        '"' => 76,
        '\'' => 81,
        ' ' => kSpace,
        '<' => 90,
        else => null,
    };
}

/// The bracketed names a template can use, and what each is: a letter of
/// the font, or (as 0x100 + the command) Link's name.
const kTokens = [_]struct { name: []const u8, code: u16 }{
    .{ .name = "[...]", .code = 67 },
    .{ .name = "[A]", .code = 91 },
    .{ .name = "[B]", .code = 92 },
    .{ .name = "[X]", .code = 93 },
    .{ .name = "[Y]", .code = 94 },
    .{ .name = "[Name]", .code = 0x100 + kCmdName },
};

/// One unit of text at `s`: its code (as kTokens has them) and how many
/// bytes of `s` it takes, or null for something the font hasn't got.
fn unit(s: []const u8) ?struct { code: u16, len: usize } {
    if (s[0] == '[') {
        for (kTokens) |t| {
            if (std.mem.startsWith(u8, s, t.name)) return .{ .code = t.code, .len = t.name.len };
        }
        return null;
    }
    return .{ .code = glyph(s[0]) orelse return null, .len = 1 };
}

/// How wide `s` is drawn, in pixels, with the font's `widths`; null when
/// it has something the font hasn't.
fn width(s: []const u8, widths: []const u8) ?u32 {
    var w: u32 = 0;
    var i: usize = 0;
    while (i < s.len) {
        const u = unit(s[i..]) orelse return null;
        w += if (u.code >= 0x100) kNameWidth else if (u.code < widths.len) widths[u.code] else 8;
        i += u.len;
    }
    return w;
}

/// How many letters `s` puts on a line, Link's name as six.
fn letters(s: []const u8) usize {
    var n: usize = 0;
    var i: usize = 0;
    while (i < s.len) {
        const u = unit(s[i..]) orelse return kMaxLetters + 1;
        n += if (u.code >= 0x100) 6 else 1;
        i += u.len;
    }
    return n;
}

/// Writes `s` to `out` at `at`, encoded; false when it doesn't fit.
fn encode(s: []const u8, out: []u8, at: *usize) bool {
    var i: usize = 0;
    while (i < s.len) {
        const u = unit(s[i..]) orelse return false;
        if (!put(out, at, @truncate(u.code))) return false;
        i += u.len;
    }
    return true;
}

fn put(out: []u8, at: *usize, b: u8) bool {
    if (at.* >= out.len) return false;
    out[at.*] = b;
    at.* += 1;
    return true;
}

/// `prose` with the name put in for {item} and {Item}, into `buf`.
fn fillIn(prose: []const u8, name: []const u8, buf: []u8) ?[]const u8 {
    var n: usize = 0;
    var i: usize = 0;
    while (i < prose.len) {
        const rest = prose[i..];
        const cap = std.mem.startsWith(u8, rest, "{Item}");
        if (cap or std.mem.startsWith(u8, rest, "{item}")) {
            if (n + name.len > buf.len) return null;
            @memcpy(buf[n..][0..name.len], name);
            if (cap and name.len != 0) buf[n] = std.ascii.toUpper(buf[n]);
            n += name.len;
            i += "{item}".len;
        } else {
            if (n >= buf.len) return null;
            buf[n] = prose[i];
            n += 1;
            i += 1;
        }
    }
    return buf[0..n];
}

/// The longest any message gets, in lines.
const kMaxLines = 24;

/// Lays out `prose` (with `name` put in) and `choice`'s answers as the
/// game's text box shows them, encoded as the US dialogue asset holds a
/// message, into `out`. Null when a word is wider than a line, or anything
/// doesn't fit: the caller shows the game's own message then.
pub fn layout(prose: []const u8, name: []const u8, choice: ?[2][]const u8, widths: []const u8, out: []u8) ?[]u8 {
    var text_buf: [1024]u8 = undefined;
    const text = fillIn(prose, name, &text_buf) orelse return null;
    const space_w: u32 = if (kSpace < widths.len) widths[kSpace] else 8;

    // Wrap each paragraph onto lines: a word goes on the line it's on if
    // it fits, with the spaces before it, or starts the next.
    var lines: [kMaxLines][]const u8 = undefined;
    var n: usize = 0;
    var paragraphs = std.mem.splitScalar(u8, text, '\n');
    while (paragraphs.next()) |para| {
        var start: ?usize = null; // where the line being filled starts
        var end: usize = 0; // and its last word ends
        var line_w: u32 = 0;
        var i: usize = 0;
        while (i < para.len) {
            if (para[i] == ' ') {
                i += 1;
                continue;
            }
            const word_end = std.mem.indexOfScalarPos(u8, para, i, ' ') orelse para.len;
            const word_w = width(para[i..word_end], widths) orelse return null;
            if (word_w > kMaxWidth) return null;
            if (start) |s| {
                const gap: u32 = @intCast(i - end);
                if (line_w + gap * space_w + word_w <= kMaxWidth) {
                    line_w += gap * space_w + word_w;
                    end = word_end;
                    i = word_end;
                    continue;
                }
                if (n == kMaxLines) return null;
                lines[n] = para[s..end];
                n += 1;
            }
            start = i;
            end = word_end;
            line_w = word_w;
            i = word_end;
        }
        if (start) |s| {
            if (n == kMaxLines) return null;
            lines[n] = para[s..end];
            n += 1;
        }
    }
    if (n == 0) return null;
    const first_answer = n;
    if (choice) |c| {
        if (n + 2 > kMaxLines) return null;
        lines[n] = c[0];
        lines[n + 1] = c[1];
        n += 2;
    }

    // Write them out: the first line as it is, the second and third behind
    // [2] and [3], each after that scrolled in at the bottom. A line that
    // would scroll off the top before it's been read gets a pause first,
    // and so does a choice's first answer when its second would need one.
    var at: usize = 0;
    var read_to: isize = -1; // the last line the player's been stopped on
    for (lines[0..n], 0..) |line, i| {
        if ((width(line, widths) orelse return null) > kMaxWidth) return null;
        if (letters(line) > kMaxLetters) return null;
        const ii: isize = @intCast(i);
        var wait = i >= 3 and ii - 3 > read_to;
        if (choice != null and i == first_answer) wait = wait or ii + 1 - 3 > read_to;
        if (wait) {
            if (!put(out, &at, kCmdWaitkey)) return null;
            read_to = ii - 1;
        }
        switch (i) {
            0 => {},
            1 => if (!put(out, &at, kCmdLine2)) return null,
            2 => if (!put(out, &at, kCmdLine3)) return null,
            else => if (!put(out, &at, kCmdScroll)) return null,
        }
        if (!encode(line, out, &at)) return null;
    }
    if (choice != null and !put(out, &at, kCmdChoose)) return null;
    return out[0..at];
}

fn template(msg: u16) ?*const Template {
    for (&kTemplates) |*t| {
        if (t.msg == msg) return t;
    }
    return null;
}

/// A spot's randomizer location, and whether it's given its item.
const Where = struct { loc: game.Loc, done: bool };

/// The randomizer location `spot` is right now, and whether it's given its
/// item; null for the cave line said anywhere else.
fn where(spot: Spot) ?Where {
    const r = &g_ram;
    return switch (spot) {
        .uncle => npc(.links_uncle),
        .zora => npc(.king_zora),
        .merchant => npc(.bottle_merchant),
        .smiths => npc(.blacksmith),
        .bat => npc(.magic_bat),
        .stumpy => npc(.stumpy),
        .sick_kid => npc(.sick_kid),
        .old_man => npc(.old_man),
        .ether_tablet => .{ .loc = .ether_tablet, .done = drops.taken(drops.kEtherTabletFlag) },
        .bombos_tablet => .{ .loc = .bombos_tablet, .done = drops.taken(drops.kBombosTabletFlag) },
        // The pedestal's taken once its screen's event byte has 0x40.
        .pedestal => .{ .loc = .master_sword_pedestal, .done = r[0xf280 + 0x80] & 0x40 != 0 },
        .cave => {
            // player_is_indoors, dungeon_room_index, and the room being
            // played's flags (dung_savegame_state_bits), whose 0x4000 says
            // the man's given his item.
            if (r[0x1b] == 0) return null;
            const room = std.mem.readInt(u16, r[0xa0..0xa2], .little);
            const given = std.mem.readInt(u16, r[0x402..0x404], .little) & 0x4000 != 0;
            return switch (room) {
                0x11e => .{ .loc = .hype_cave_npc, .done = given },
                0x123 => .{ .loc = .mini_moldorm_cave_npc, .done = given },
                else => null,
            };
        },
    };
}

fn npc(n: Npc) Where {
    return .{ .loc = n.loc(), .done = npcs.given(n) };
}

var g_out: [768]u8 = undefined;

/// A line opened after its item's been handed over, and the item: the Magic
/// Bat's, which he says once his item's in Link's hands, and the old man's,
/// who hands his over in the frame his line's opened. Asking game.giveAt
/// then would find the spot done, or name the next level of a progressive
/// item.
var g_noted: ?struct { msg: u16, j: u8 } = null;

/// Has message `msg` name receipt `j`, however its spot stands, the next
/// time it's built.
pub fn note(msg: u16, j: u8) void {
    g_noted = .{ .msg = msg, .j = j };
}

/// While a randomized file is played, message `msg` written again around
/// the item its spot hands over, encoded as the US dialogue asset holds a
/// message and laid out with the font's `widths`; null for the game's own.
/// The caller asks only when the game's text is the US one.
pub fn build(msg: u16, widths: []const u8) ?[]const u8 {
    if (!game.active()) return null;
    const t = template(msg) orelse return null;
    if (g_noted) |n| {
        if (n.msg == msg) {
            g_noted = null;
            return layout(t.prose, kNames[n.j], t.choice, widths, &g_out);
        }
    }
    const w = where(t.spot) orelse return null;
    const prose = if (w.done) t.done orelse return null else t.prose;
    const name = if (std.mem.indexOfScalar(u8, prose, '{') != null)
        kNames[game.giveAt(w.loc) orelse return null]
    else
        "";
    return layout(prose, name, t.choice, widths, &g_out);
}

/// Whether build() writes message `msg` again (with the US text, while
/// randomized): for a line the game's code would rather not show at all
/// than show wrong in another language.
pub fn rewrites(msg: u16) bool {
    return game.active() and template(msg) != null;
}

const testing = std.testing;

/// The US font's widths (asset_dialogue.zig's romFont: 99 bytes at
/// 0x8ecadf of the US ROM).
const kUsWidths = [99]u8{
    6, 6, 6, 6, 6, 6, 6, 6, 3, 6, 6, 6, 7, 6, 6, 6, 6, 6, 6, 7, 6, 7, 7, 7, 7,
    6, 6, 6, 6, 6, 6, 6, 6, 6, 3, 5, 6, 3, 7, 6, 6, 6, 6, 5, 6, 6, 6, 7, 7, 7,
    7, 6, 6, 4, 6, 6, 6, 6, 6, 6, 6, 6, 3, 7, 6, 4, 4, 6, 8, 6, 6, 6, 6, 6, 8,
    8, 8, 7, 7, 7, 7, 4, 8, 8, 8, 8, 8, 8, 8, 4, 8, 8, 8, 8, 8, 8, 8, 8, 4,
};

const kAscii = blk: {
    var a: [128]u8 = undefined;
    for (&a, 0..) |*x, i| x.* = @intCast(i);
    break :blk a;
};

/// Decodes `msg` back into lines, the commands as dialogue.txt spells them.
fn spell(msg: []const u8, buf: []u8) []const u8 {
    var n: usize = 0;
    for (msg) |b| {
        const s: []const u8 = switch (b) {
            kCmdChoose => "[Choose]",
            kCmdName => "[Name]",
            kCmdScroll => "[Scroll]",
            kCmdLine2 => "[2]",
            kCmdLine3 => "[3]",
            kCmdWaitkey => "[Waitkey]",
            else => blk: {
                for (kTokens) |t| {
                    if (t.code == b) break :blk t.name;
                }
                for (0..128) |c| {
                    if (glyph(@intCast(c)) == b) break :blk kAscii[c..][0..1];
                }
                break :blk "#";
            },
        };
        @memcpy(buf[n..][0..s.len], s);
        n += s.len;
    }
    return buf[0..n];
}

test "every item has a name" {
    for (kNames) |name| try testing.expect(name.len > 0);
}

test "every message lays out with every item's name, in the box" {
    var out: [768]u8 = undefined;
    for (kTemplates) |t| {
        for (kNames) |name| {
            const prose = t.prose;
            const msg = layout(prose, name, t.choice, &kUsWidths, &out) orelse return error.DidNotFit;
            try testing.expect(msg.len > 0);
            // At most 63 letters on a line, the renderer's limit.
            var run: usize = 0;
            for (msg) |b| {
                if (b >= 0x67) run = 0 else run += 1;
                try testing.expect(run <= kMaxLetters);
            }
        }
        if (t.done) |d| _ = layout(d, "", t.choice, &kUsWidths, &out) orelse return error.DidNotFit;
    }
}

test "no two templates are for one message" {
    for (kTemplates, 0..) |a, i| for (kTemplates[i + 1 ..]) |b| try testing.expect(a.msg != b.msg);
}

test "a line wraps at the box's width, and a choice's answers take the bottom two lines" {
    var out: [256]u8 = undefined;
    var buf: [512]u8 = undefined;
    // One line, then the answers on the second and third.
    try testing.expectEqualStrings(
        "Pay up?[2]  > Yes[3]    No[Choose]",
        spell(layout("Pay up?", "", .{ "  > Yes", "    No" }, &kUsWidths, &out).?, &buf),
    );
    // Two lines: a pause before the answers, so the first isn't scrolled
    // away unread.
    try testing.expectEqualStrings(
        "One.[2]Two.[Waitkey][3]> A[Scroll]  B[Choose]",
        spell(layout("One.\nTwo.", "", .{ "> A", "  B" }, &kUsWidths, &out).?, &buf),
    );
    // Five lines and a choice: the pause comes before the first answer,
    // not between the two.
    try testing.expectEqualStrings(
        "A[2]B[3]C[Waitkey][Scroll]D[Scroll]E[Waitkey][Scroll]> F[Scroll]  G[Choose]",
        spell(layout("A\nB\nC\nD\nE", "", .{ "> F", "  G" }, &kUsWidths, &out).?, &buf),
    );
    // Wrapping: the item's name goes in, capitalized where asked, and a
    // line breaks at the last word that fits.
    try testing.expectEqualStrings(
        "The Hookshot, coming right[2]up!  Pleasure doing business[3]with you, little man![Waitkey][Scroll][Name]?",
        spell(layout("{Item}, coming right up!  Pleasure doing business with you, little man!\n[Name]?", "the Hookshot", null, &kUsWidths, &out).?, &buf),
    );
}

test "a word wider than the box, or a letter the font hasn't, leaves the game's line" {
    var out: [256]u8 = undefined;
    try testing.expect(layout("WWWWWWWWWWWWWWWWWWWWWWWWWWWW", "", null, &kUsWidths, &out) == null);
    try testing.expect(layout("Caf\xc3\xa9", "", null, &kUsWidths, &out) == null);
    try testing.expect(layout("Hello [Wave]", "", null, &kUsWidths, &out) == null);
}

test "the encoding is the US font's" {
    try testing.expectEqual(@as(?u8, 0), glyph('A'));
    try testing.expectEqual(@as(?u8, 26), glyph('a'));
    try testing.expectEqual(@as(?u8, 52), glyph('0'));
    try testing.expectEqual(@as(?u8, 81), glyph('\''));
    try testing.expectEqual(@as(?u8, 0x59), glyph(' '));
}
