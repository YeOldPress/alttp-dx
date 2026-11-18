//! The start menu's Built-in Randomizer: a seed, the settings it's made
//! with, its spoiler log, and Play, which starts the game with the seed
//! waiting for the next new file (rando/save.zig).
//!
//! The screen keeps its own state here, for as long as the menu runs, so
//! coming back to it finds the same seed. Typing a seed takes the keyboard's
//! text: menu.zig hands it over while typing() says so, and turns SDL's text
//! input on and off to match.
const std = @import("std");
const c = @import("sdl.zig").c;
const start_page = @import("start_page.zig");
const P = start_page;
const kit = @import("menu_kit.zig");
const Rect = kit.Rect;
const draw_mod = @import("tools_draw.zig");
const fileio = @import("fileio.zig");
const rando_save = @import("rando/save.zig");
const fill = @import("rando/fill.zig");
const spoiler = @import("rando/spoiler.zig");

const Settings = rando_save.Settings;

/// What the screen's rows do, top to bottom.
pub const Row = enum { roll, type_seed, placement, accessibility, spoiler, play };
const kRowCount = @typeInfo(Row).@"enum".field_names.len;

/// The seed being looked at, rolled the first time the screen opens.
var g_seed: ?u64 = null;
var g_settings: Settings = .{};
var g_row: Row = .play;
/// The row the pointer's over, so moving it doesn't fight the keys.
var g_hover: ?Row = null;
var g_typing = false;
var g_typed: [20]u8 = undefined;
var g_typed_len: usize = 0;
/// Where the last spoiler log went, to say so.
var g_saved: [1100]u8 = undefined;
var g_saved_len: usize = 0;
/// The seed and settings that log is for: another seed's isn't this one's.
var g_saved_for: ?struct { seed: u64, settings: Settings } = null;

/// What the menu is asked to do.
pub const Action = union(enum) {
    none,
    leave,
    /// Start the game with this seed waiting for the next new file.
    play: struct { seed: u64, settings: Settings },
    /// Something to say in the footer.
    status: []const u8,
};

pub const Input = struct {
    move: i32 = 0,
    adjust: i32 = 0,
    confirm: bool = false,
    back: bool = false,
    /// Start on a pad: Play, from anywhere.
    start: bool = false,
    clicked: bool = false,
    hovered: bool = false,
    x: f32 = 0,
    y: f32 = 0,
    wheel: i32 = 0,
    /// Which style's rows the pointer is over.
    modern: bool = true,
};

/// Opening the screen: the seed from last time, or a new one.
pub fn open() void {
    if (g_seed == null) g_seed = roll();
    g_typing = false;
}

pub fn seed() u64 {
    return g_seed orelse 0;
}

/// Whether a seed's being typed, so the keyboard's text comes here.
pub fn typing() bool {
    return g_typing;
}

/// A seed picked at random, kept to nine digits or so, which are easier to
/// read out and type than the twenty a u64 can run to. Any of those can be
/// typed in, though.
fn roll() u64 {
    var b: [8]u8 = undefined;
    std.Io.Threaded.global_single_threaded.io().random(&b);
    return 1 + std.mem.readInt(u64, &b, .little) % 999_999_999;
}

// ----------------------------------------------------------------- typing

/// Typed text: its digits go on the end, anything else is left out.
pub fn typeText(text: []const u8) void {
    if (!g_typing) return;
    for (text) |ch| {
        if (!std.ascii.isDigit(ch) or g_typed_len == g_typed.len) continue;
        // No leading zeros: 0 then 7 is 7.
        if (g_typed_len == 1 and g_typed[0] == '0') g_typed_len = 0;
        g_typed[g_typed_len] = ch;
        g_typed_len += 1;
    }
}

pub fn backspace() void {
    if (g_typing and g_typed_len != 0) g_typed_len -= 1;
}

fn typed() []const u8 {
    return g_typed[0..g_typed_len];
}

fn startTyping() void {
    g_typing = true;
    g_typed_len = 0;
}

/// Keeps what was typed as the seed. Nothing typed keeps the seed there
/// was. A status when it isn't a seed, and typing carries on.
fn finishTyping() ?[]const u8 {
    if (g_typed_len == 0) {
        g_typing = false;
        return null;
    }
    const s = std.fmt.parseInt(u64, typed(), 10) catch return "TOO BIG: SEEDS GO UP TO 18446744073709551615";
    g_typing = false;
    g_seed = s;
    return "SEED SET";
}

/// A pad has no digits: up and down change the last one, right adds one
/// and left takes one away.
fn padType(in: Input) void {
    if (in.adjust > 0) typeText("0");
    if (in.adjust < 0) backspace();
    if (in.move != 0) {
        if (g_typed_len == 0) typeText("0");
        const last = &g_typed[g_typed_len - 1];
        const d: i32 = @as(i32, last.*) - '0';
        last.* = '0' + @as(u8, @intCast(@mod(d - in.move, 10)));
    }
}

// ----------------------------------------------------------------- doing

/// The value of enum `E` `dir` on from `v`, round at either end.
fn cycle(comptime E: type, v: E, dir: i32) E {
    const n: i32 = @typeInfo(E).@"enum".field_names.len;
    return @fromBackingInt(@intCast(@mod(@as(i32, @backingInt(v)) + dir, n)));
}

/// The choices, in the order they're stepped through: the default first.
const kPlacements = [_]Settings.ItemPlacement{ .advanced, .basic };
const kAccesses = [_]Settings.Accessibility{ .items, .locations, .none };

/// The choice `dir` on from `v` in `order`, round at either end.
fn stepIn(comptime T: type, order: []const T, v: T, dir: i32) T {
    const at = std.mem.indexOfScalar(T, order, v) orelse 0;
    const n: i32 = @intCast(order.len);
    return order[@intCast(@mod(@as(i32, @intCast(at)) + dir, n))];
}

fn stepSetting(row: Row, dir: i32) void {
    switch (row) {
        .placement => g_settings.item_placement = stepIn(Settings.ItemPlacement, &kPlacements, g_settings.item_placement, dir),
        .accessibility => g_settings.accessibility = stepIn(Settings.Accessibility, &kAccesses, g_settings.accessibility, dir),
        else => {},
    }
}

pub fn placementName(v: Settings.ItemPlacement) []const u8 {
    return switch (v) {
        .advanced => "Advanced",
        .basic => "Basic",
    };
}

pub fn accessName(v: Settings.Accessibility) []const u8 {
    return switch (v) {
        .items => "100% Inventory",
        .locations => "100% Locations",
        .none => "Beatable Only",
    };
}

/// The spoiler log's file name: the seed, and the settings when they
/// aren't the defaults, since they make another world of the same seed.
fn spoilerName(buf: []u8, s: u64, st: Settings) ![:0]const u8 {
    if (std.meta.eql(st, Settings{})) return std.mem.printSentinel(buf, "spoiler-{d}.txt", .{s}, 0);
    return std.mem.printSentinel(buf, "spoiler-{d}-{s}-{s}.txt", .{ s, @tagName(st.item_placement), @tagName(st.accessibility) }, 0);
}

/// Writes the spoiler log beside zelda3.ini, which is in the working
/// directory while the menu's up.
fn saveSpoiler() []const u8 {
    const s = seed();
    const text = spoiler.text(std.heap.c_allocator, s, g_settings.config()) catch return "THIS SEED WON'T GENERATE: ROLL ANOTHER";
    defer std.heap.c_allocator.free(text);
    var name_buf: [96]u8 = undefined;
    const name = spoilerName(&name_buf, s, g_settings) catch return "COULD NOT NAME THE FILE";
    fileio.writeWholeFile(name, text) catch return "COULD NOT WRITE THE SPOILER LOG";
    var dir_buf: [1024]u8 = undefined;
    const dir = fileio.workingDirectory(&dir_buf) catch ".";
    const sep: []const u8 = if (dir.len != 0 and (dir[dir.len - 1] == '/' or dir[dir.len - 1] == '\\')) "" else if (std.mem.indexOfScalar(u8, dir, '\\') != null) "\\" else "/";
    const full = std.fmt.bufPrint(&g_saved, "{s}{s}{s}", .{ dir, sep, name }) catch blk: {
        @memcpy(g_saved[0..name.len], name);
        break :blk g_saved[0..name.len];
    };
    g_saved_len = full.len;
    g_saved_for = .{ .seed = s, .settings = g_settings };
    return "SPOILER LOG SAVED BESIDE ZELDA3.INI";
}

/// Where this seed's spoiler log was saved, if it has been.
fn savedPath() ?[]const u8 {
    const f = g_saved_for orelse return null;
    if (f.seed != seed() or !std.meta.eql(f.settings, g_settings)) return null;
    return g_saved[0..g_saved_len];
}

/// Play, once the seed's known to make a world that can be finished.
fn play() Action {
    var w = fill.generate(seed(), g_settings.config()) catch return .{ .status = "THIS SEED WON'T GENERATE: ROLL ANOTHER" };
    if (!fill.beatable(&w)) return .{ .status = "THIS SEED CAN'T BE FINISHED: ROLL ANOTHER" };
    return .{ .play = .{ .seed = seed(), .settings = g_settings } };
}

fn doRow(row: Row) Action {
    switch (row) {
        .roll => {
            g_seed = roll();
            return .{ .status = "NEW SEED" };
        },
        .type_seed => {
            startTyping();
            return .none;
        },
        .placement, .accessibility => {
            stepSetting(row, 1);
            return .none;
        },
        .spoiler => return .{ .status = saveSpoiler() },
        .play => return play(),
    }
}

// ----------------------------------------------------------------- input

pub fn input(in: Input) Action {
    const under = rowUnder(in.modern, in.x, in.y);
    const on_seed = seedRect(in.modern).contains(in.x, in.y);
    if (in.hovered and under != g_hover) {
        g_hover = under;
        if (under) |r| g_row = r;
    }

    if (g_typing) {
        if (in.clicked and on_seed) return .none;
        if (in.clicked) {
            // A click anywhere else keeps what was typed, then does what it
            // would have.
            if (finishTyping()) |said| if (g_typing) return .{ .status = said };
        } else {
            if (in.back) {
                g_typing = false;
                return .{ .status = "SEED UNCHANGED" };
            }
            if (in.confirm) {
                if (finishTyping()) |said| return .{ .status = said };
                return .none;
            }
            padType(in);
            return .none;
        }
    }

    if (in.clicked) {
        if (on_seed) {
            g_row = .type_seed;
            startTyping();
            return .none;
        }
        if (under) |r| {
            g_row = r;
            return doRow(r);
        }
    }
    if (in.back) return .leave;
    if (in.start) {
        g_row = .play;
        return play();
    }
    var move = in.move;
    if (in.wheel != 0 and move == 0) move = -std.math.sign(in.wheel);
    if (move != 0) g_row = cycle(Row, g_row, move);
    if (in.adjust != 0) stepSetting(g_row, in.adjust);
    if (in.confirm) return doRow(g_row);
    return .none;
}

// ----------------------------------------------------------------- layout

// The modern screen: the seed and its rows on the left, what the picked
// one does and what's fixed on the right.
const kLeft = Rect{ .x = 40, .y = P.kBodyTop, .w = 440, .h = P.kBodyBottom - P.kBodyTop };
const kRight = Rect{ .x = 496, .y = P.kBodyTop, .w = 424, .h = P.kBodyBottom - P.kBodyTop };
const kSeedBox = Rect{ .x = kLeft.x + 16, .y = kLeft.y + 14, .w = kLeft.w - 32, .h = 78 };
const kRowsY: f32 = kSeedBox.y + kSeedBox.h + 12;
const kRowH: f32 = 40;
const kPlayBox = Rect{ .x = kLeft.x + kLeft.w / 2 - 130, .y = kLeft.y + kLeft.h - 68, .w = 260, .h = 48 };

// The retro screen: the same, one thing under another, in the menu's
// 640 by 480.
const kRetroW: f32 = 640;
const kRetroSeedY: f32 = 72;
const kRetroRowsY: f32 = 104;
const kRetroRowH: f32 = 26;

fn seedRect(modern: bool) Rect {
    if (modern) return kSeedBox;
    return .{ .x = 32, .y = kRetroSeedY - 5, .w = kRetroW - 64, .h = kit.kRowH + 6 };
}

fn rowRect(modern: bool, r: Row) Rect {
    const i: f32 = @floatFromInt(@backingInt(r));
    if (modern) {
        if (r == .play) return kPlayBox;
        return .{ .x = kLeft.x + 12, .y = kRowsY + kRowH * i, .w = kLeft.w - 24, .h = kRowH - 4 };
    }
    return .{ .x = 32, .y = kRetroRowsY + kRetroRowH * i - 3, .w = kRetroW - 64, .h = kit.kRowH };
}

fn rowUnder(modern: bool, x: f32, y: f32) ?Row {
    for (0..kRowCount) |i| {
        const r: Row = @fromBackingInt(@intCast(i));
        if (rowRect(modern, r).contains(x, y)) return r;
    }
    return null;
}

fn rowLabel(r: Row) []const u8 {
    return switch (r) {
        .roll => "Roll a New Seed",
        .type_seed => "Type a Seed",
        .placement => "Item Placement",
        .accessibility => "Accessibility",
        .spoiler => "Save Spoiler Log",
        .play => "Play",
    };
}

fn rowValue(r: Row) []const u8 {
    return switch (r) {
        .placement => placementName(g_settings.item_placement),
        .accessibility => accessName(g_settings.accessibility),
        else => "",
    };
}

/// What the picked row does, for the panel beside it.
fn about(r: Row) []const u8 {
    return switch (r) {
        .roll => "A new seed, picked at random. The same seed with the same settings always makes the same world, so a friend can play the one you did.",
        .type_seed => "Type in a seed someone shared to play the world they did. Any whole number up to 18446744073709551615 works.",
        .placement => switch (g_settings.item_placement) {
            .advanced => "The logic asks only for what's strictly enough: a boss may come with just the first sword, and a dark room with the Fire Rod to light it.",
            .basic => "Gentler: bosses wait for a better sword, the late dungeons for twelve hearts and two bottles or the Blue Mail, and dark rooms for the Lamp.",
        },
        .accessibility => switch (g_settings.accessibility) {
            .items => "Every item can be had, though a location holding a key with nothing left to open may be out of reach.",
            .locations => "Every location can be reached, so every chest in the game can be opened.",
            .none => "Only beating Ganon is sure: some items and locations may never be reachable.",
        },
        .spoiler => "Writes every location and what this seed put there to a text file beside zelda3.ini, for when you're stuck, or for after.",
        .play => "Starts the game with this seed waiting. Make a new file at the file select and it's randomized with this seed and these settings. Files already made play as they were.",
    };
}

/// What v1 doesn't let be changed, as label and value.
const kFixed = [_][2][]const u8{
    .{ "Mode", "Open" },
    .{ "Logic", "No glitches" },
    .{ "Goal", "Defeat Ganon" },
    .{ "Crystals", "7 for the tower, 7 for Ganon" },
    .{ "Dungeon items", "Stay in their dungeons" },
    .{ "Prizes", "Shuffled within their kind" },
    .{ "Medallions", "Mire and Turtle Rock as usual" },
};

// ------------------------------------------------------------------ draw

fn ui_rect(r: Rect) draw_mod.Rect {
    return .{ .x = r.x, .y = r.y, .w = r.w, .h = r.h };
}

fn seedText(buf: []u8) []const u8 {
    return std.fmt.bufPrint(buf, "{d}", .{seed()}) catch "";
}

pub fn draw(page: *const P.Page, t: f32) void {
    const p = &page.paint;
    page.panel(kLeft);
    page.panel(kRight);

    // The seed, big, or what's being typed.
    const sb = kSeedBox;
    p.box(ui_rect(sb), 10, if (g_typing) 1.5 else 1, if (g_typing) P.kTeal else P.kChipLine, P.kChip);
    page.heading(sb.x + 18, sb.y + 8, sb.w - 36, 18, "Seed");
    var num_buf: [24]u8 = undefined;
    const shown = if (g_typing) typed() else seedText(&num_buf);
    const big = draw_mod.Style.headline;
    const ny = sb.y + 28 + (sb.h - 28 - p.lineHeight(big)) / 2;
    if (g_typing) {
        p.text(big, sb.x + 18, ny, P.kCream, shown);
        // The caret, blinking.
        const cx = sb.x + 18 + p.textWidth(big, shown) + 3;
        if (@mod(t, 1.0) < 0.6) p.fill(.{ .x = cx, .y = ny + 4, .w = 2, .h = p.lineHeight(big) - 8 }, P.kTeal);
        if (g_typed_len == 0) p.text(.small, cx + 12, ny + (p.lineHeight(big) - p.lineHeight(.small)) / 2, P.kDim, "Type a seed");
    } else if (!std.meta.eql(g_settings, Settings{})) {
        // Not the defaults: the same number makes another world.
        var sbuf: [64]u8 = undefined;
        const note = std.fmt.bufPrint(&sbuf, "{s}, {s}", .{ placementName(g_settings.item_placement), accessName(g_settings.accessibility) }) catch "";
        p.text(.small, sb.x + sb.w - 18 - p.textWidth(.small, note), ny + (p.lineHeight(big) - p.lineHeight(.small)) / 2, P.kTeal, note);
    }
    if (!g_typing) p.textEx(big, sb.x + 18, ny, P.kGoldHi, P.kGold, 1, shown);

    // The rows.
    for (0..kRowCount) |i| {
        const r: Row = @fromBackingInt(@intCast(i));
        const box = rowRect(true, r);
        const picked = g_row == r and !g_typing;
        if (r == .play) {
            page.playButton(box, "Play", picked, t);
            continue;
        }
        page.band(box, picked, t);
        if (!picked and g_hover == r) p.fillRound(ui_rect(box), 6, P.kCream.alpha(10));
        const ty = box.y + (box.h - p.lineHeight(.item)) / 2;
        const typing_here = r == .type_seed and g_typing;
        p.text(.item, box.x + 28, ty, if (picked or typing_here) P.kCream else P.kMuted, rowLabel(r));
        const value = rowValue(r);
        if (value.len != 0) {
            const vw = p.textWidth(.strong, value);
            const right = box.x + box.w - 14;
            const vy = box.y + (box.h - p.lineHeight(.strong)) / 2;
            p.text(.strong, right - 14 - vw, vy, if (picked) P.kGoldHi else P.kTeal, value);
            page.chevrons(right - 14 - vw - 16, right, box.y + box.h / 2, if (picked) P.kGold else P.kDim);
        } else if (typing_here) {
            p.text(.small, box.x + box.w - 14 - p.textWidth(.small, "Typing\u{2026}"), box.y + (box.h - p.lineHeight(.small)) / 2, P.kTeal, "Typing\u{2026}");
        }
    }

    // What the picked row does.
    const x = kRight.x + 24;
    const w = kRight.w - 48;
    const pick = if (g_typing) Row.type_seed else g_row;
    p.text(.subtitle, x, kRight.y + 14, P.kGoldHi, rowLabel(pick));
    var say_buf: [400]u8 = undefined;
    var say: []const u8 = about(pick);
    if (pick == .type_seed and g_typing) {
        say = std.fmt.bufPrint(&say_buf, "{s} Enter keeps it, Esc puts the old one back. On a pad, up and down change the last digit, right adds one, left takes one away.", .{say}) catch say;
    }
    var y = page.wrap(.body, x, kRight.y + 50, w, 20, P.kMuted, say, 5);
    if (pick == .spoiler) if (savedPath()) |path| {
        p.text(.small, x, y + 4, P.kTeal, "Saved to");
        _ = page.wrap(.small, x, y + 22, w, 16, P.kCream, path, 3);
    };

    // What can't be changed yet.
    y = kRight.y + 162;
    page.heading(x, y, w, 20, "Fixed for now");
    y += 26;
    for (kFixed) |f| {
        p.text(.small, x, y, P.kDim, f[0]);
        p.text(.small, x + 120, y, P.kCream.alpha(220), f[1]);
        y += 18;
    }

    // What to do once it's going.
    const next = Rect{ .x = x - 8, .y = kRight.y + kRight.h - 52, .w = w + 16, .h = 38 };
    p.fillRound(ui_rect(next), 8, P.kTeal.alpha(22));
    var next_buf: [96]u8 = undefined;
    const next_say = std.fmt.bufPrint(&next_buf, "After Play, make a new file to play seed {s}.", .{seedText(&num_buf)}) catch "";
    var fit_buf: [120]u8 = undefined;
    p.text(.body, next.x + 12, next.y + (next.h - p.lineHeight(.body)) / 2, P.kTeal, p.fit(.body, next_say, next.w - 24, &fit_buf));
}

/// The footer's keys, for what's picked.
pub fn hints(out: *[5]P.Hint) []const P.Hint {
    const back = P.Hint{ .key = "B / Esc", .action = "Back" };
    const choose = P.Hint{ .key = "\xe2\x86\x91 \xe2\x86\x93", .action = "Choose" };
    const play_key = P.Hint{ .key = "Start", .action = "Play" };
    const list: []const P.Hint = if (g_typing)
        &.{ .{ .key = "0-9", .action = "Type" }, .{ .key = "\xe2\x86\x91 \xe2\x86\x93 \xe2\x86\x90 \xe2\x86\x92", .action = "Digits" }, .{ .key = "A / Enter", .action = "Keep" }, .{ .key = "B / Esc", .action = "Cancel" } }
    else switch (g_row) {
        .placement, .accessibility => &.{ choose, .{ .key = "\xe2\x86\x90 \xe2\x86\x92", .action = "Change" }, play_key, back },
        .roll => &.{ choose, .{ .key = "A / Enter", .action = "Roll" }, play_key, back },
        .type_seed => &.{ choose, .{ .key = "A / Enter", .action = "Type" }, play_key, back },
        .spoiler => &.{ choose, .{ .key = "A / Enter", .action = "Save" }, play_key, back },
        .play => &.{ choose, .{ .key = "A / Enter", .action = "Play" }, back },
    };
    @memcpy(out[0..list.len], list);
    return out[0..list.len];
}

// ----------------------------------------------------------------- retro

/// The retro screen, in the menu's own font, under its header.
pub fn drawRetro(r: *c.SDL_Renderer, t: f32) void {
    var buf: [64]u8 = undefined;
    const x: f32 = 56;
    // The seed.
    if (g_typing) kit.fillRound(r, 32, kRetroSeedY - 5, kRetroW - 64, kit.kRowH + 6, 6, kit.kColorRowHi);
    kit.drawText(r, x, kRetroSeedY, kit.kColorTextDim, "SEED");
    var num_buf: [24]u8 = undefined;
    const shown = if (g_typing) typed() else seedText(&num_buf);
    kit.drawText(r, 160, kRetroSeedY, if (g_typing) kit.kColorText else kit.kColorSelect, shown);
    if (g_typing and @mod(t, 1.0) < 0.6) kit.drawText(r, 160 + kit.textWidth(shown, kit.kScale), kRetroSeedY, kit.kColorSelect, "_");

    for (0..kRowCount) |i| {
        const row: Row = @fromBackingInt(@intCast(i));
        const box = rowRect(false, row);
        const y = box.y + 3;
        const picked = g_row == row and !g_typing;
        if (row == .play) {
            if (picked) kit.drawRowHighlight(r, box.x, box.y, box.w, box.h);
            kit.drawTextCentered(r, kRetroW / 2, y, if (picked) kit.kColorSelect else kit.kColorOk, "PLAY THIS SEED", kit.kScale);
            continue;
        }
        if (picked) kit.drawRowHighlight(r, box.x, box.y, box.w, box.h);
        kit.drawText(r, x, y, if (picked) kit.kColorSelect else kit.kColorText, upper(&buf, rowLabel(row)));
        const value = rowValue(row);
        var vbuf: [32]u8 = undefined;
        if (value.len != 0) kit.drawText(r, 360, y, kit.kColorValue, upper(&vbuf, value));
    }

    // What the picked row does, then what's fixed, in the small type.
    var y: f32 = kRetroRowsY + kRetroRowH * kRowCount + 6;
    const pick = if (g_typing) Row.type_seed else g_row;
    var lines = Wrap{ .text = about(pick), .width = 70 };
    var n: usize = 0;
    var line_buf: [80]u8 = undefined;
    while (lines.next()) |line| : (n += 1) {
        if (n == 3) break;
        kit.drawTextScaled(r, 40, y, kit.kColorText, upper(&line_buf, line), 1);
        y += 11;
    }
    if (pick == .type_seed and g_typing) {
        kit.drawTextScaled(r, 40, y, kit.kColorTextDim, "ENTER KEEPS IT, ESC PUTS THE OLD ONE BACK. PAD: UP/DOWN CHANGE A DIGIT.", 1);
        y += 11;
    }
    if (pick == .spoiler) if (savedPath()) |path| {
        var pbuf: [80]u8 = undefined;
        const tail = if (path.len > 62) path[path.len - 62 ..] else path;
        const said = std.fmt.bufPrint(&pbuf, "SAVED: {s}", .{tail}) catch "";
        kit.drawTextScaled(r, 40, y, kit.kColorSection, said, 1);
    };
    y = kRetroRowsY + kRetroRowH * kRowCount + 52;
    kit.drawTextScaled(r, 40, y, kit.kColorSection, "FIXED FOR NOW", 1);
    y += 12;
    kit.drawTextScaled(r, 40, y, kit.kColorTextDim, "OPEN MODE - NO GLITCHES - DEFEAT GANON - 7 CRYSTALS FOR GT AND GANON", 1);
    y += 11;
    kit.drawTextScaled(r, 40, y, kit.kColorTextDim, "DUNGEON ITEMS STAY HOME - PRIZES SHUFFLED WITHIN THEIR KIND", 1);
    y += 16;
    var next_buf: [80]u8 = undefined;
    const next = std.fmt.bufPrint(&next_buf, "AFTER PLAY, MAKE A NEW FILE TO PLAY SEED {s}", .{seedText(&num_buf)}) catch "";
    kit.drawTextScaled(r, 40, y, kit.kColorOk, next, 1);
}

/// The retro footer's two lines.
pub fn retroHints() [2][]const u8 {
    if (g_typing) return .{ "TYPE 0-9   PAD UP/DOWN/LEFT/RIGHT", "KEEP A/ENTER   CANCEL B/ESC" };
    return switch (g_row) {
        .placement, .accessibility => .{ "CHANGE  LEFT/RIGHT OR A", "PLAY START   BACK B/ESC" },
        else => .{ "CHOOSE UP/DOWN   SELECT A/ENTER", "PLAY START   BACK B/ESC" },
    };
}

fn upper(buf: []u8, s: []const u8) []const u8 {
    const n = @min(buf.len, s.len);
    for (s[0..n], 0..) |ch, i| buf[i] = std.ascii.toUpper(ch);
    return buf[0..n];
}

/// Splits text into lines of at most `width` characters, at spaces.
const Wrap = struct {
    text: []const u8,
    width: usize,
    at: usize = 0,

    fn next(self: *Wrap) ?[]const u8 {
        while (self.at < self.text.len and self.text[self.at] == ' ') self.at += 1;
        if (self.at >= self.text.len) return null;
        const rest = self.text[self.at..];
        if (rest.len <= self.width) {
            self.at = self.text.len;
            return rest;
        }
        var cut = self.width;
        while (cut > 0 and rest[cut] != ' ') cut -= 1;
        if (cut == 0) cut = self.width;
        self.at += cut;
        return rest[0..cut];
    }
};

// ------------------------------------------------------------- for shots

/// For screenshots: seed `s`, these settings, and `row` picked; typing
/// `typed_text`, when there is some.
pub fn setForShot(s: u64, st: Settings, row: ?Row, typed_text: ?[]const u8) void {
    g_seed = s;
    g_settings = st;
    if (row) |r| g_row = r;
    if (typed_text) |tt| {
        startTyping();
        typeText(tt);
    }
}

// ------------------------------------------------------------------ tests

test "typing takes digits only, and keeps a seed only when it is one" {
    g_seed = 5;
    startTyping();
    typeText("0a1b2 3");
    try std.testing.expectEqualStrings("123", typed());
    backspace();
    try std.testing.expectEqual(@as(?[]const u8, "SEED SET"), finishTyping());
    try std.testing.expectEqual(@as(u64, 12), seed());
    try std.testing.expect(!typing());

    startTyping();
    typeText("99999999999999999999");
    try std.testing.expect(finishTyping() != null);
    try std.testing.expect(typing());
    try std.testing.expectEqual(@as(u64, 12), seed());
    g_typing = false;

    // Nothing typed keeps the seed there was.
    startTyping();
    try std.testing.expectEqual(@as(?[]const u8, null), finishTyping());
    try std.testing.expectEqual(@as(u64, 12), seed());
}

test "a pad types by changing the last digit" {
    startTyping();
    padType(.{ .move = -1 });
    try std.testing.expectEqualStrings("1", typed());
    padType(.{ .adjust = 1 });
    padType(.{ .move = 1 });
    try std.testing.expectEqualStrings("19", typed());
    padType(.{ .adjust = -1 });
    try std.testing.expectEqualStrings("1", typed());
    g_typing = false;
}

test "the settings step round, and Play hands over the seed and settings" {
    g_seed = 42;
    g_settings = .{};
    stepSetting(.placement, 1);
    try std.testing.expectEqual(Settings.ItemPlacement.basic, g_settings.item_placement);
    stepSetting(.placement, 1);
    try std.testing.expectEqual(Settings.ItemPlacement.advanced, g_settings.item_placement);
    stepSetting(.accessibility, -1);
    try std.testing.expectEqual(Settings.Accessibility.none, g_settings.accessibility);
    stepSetting(.placement, -1);
    const act = play();
    try std.testing.expectEqual(@as(u64, 42), act.play.seed);
    try std.testing.expectEqual(Settings{ .item_placement = .basic, .accessibility = .none }, act.play.settings);
    g_settings = .{};
}

test "spoiler logs are named for their seed and settings" {
    var buf: [96]u8 = undefined;
    try std.testing.expectEqualStrings("spoiler-7.txt", try spoilerName(&buf, 7, .{}));
    try std.testing.expectEqualStrings("spoiler-7-basic-locations.txt", try spoilerName(&buf, 7, .{ .item_placement = .basic, .accessibility = .locations }));
}

test "rolled seeds stay short" {
    for (0..50) |_| {
        const s = roll();
        try std.testing.expect(s >= 1 and s < 1_000_000_000);
    }
}
