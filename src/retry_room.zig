//! Retry Room: a difficulty setting (difficulty.zig) that, when Link falls,
//! offers to go back to the moment he came into the room or area.
//!
//! Each time a new room or area has finished coming in and play is under
//! way, the whole machine is snapshotted, the way a quick save would be but
//! in memory. Game over then puts a small choice over its own: Retry Room
//! loads that snapshot, Game Over leaves the original's Continue, Save and
//! Continue and Save and Quit as they always were.
//!
//! Loading the snapshot keeps the save files as they are now, tops Link up
//! to the hearts Continue would give him, and waits for the button that
//! chose it to come up before the game sees it, so A doesn't swing a sword
//! the moment he's back.
//!
//! None of it runs during a replay, which plays someone's inputs exactly as
//! they went, game overs and all.
const std = @import("std");
const vars = @import("variables.zig");
const util = @import("util.zig");
const zelda_rtl = @import("zelda_rtl.zig");
const difficulty = @import("difficulty.zig");
const gfx = @import("game_gfx.zig");
const messaging = @import("messaging.zig");
const rumble = @import("rumble.zig");

const kModuleDungeon = 7;
const kModuleOverworld = 9;
const kModuleGameOver = 18;
/// Intro, file select, copy, erase, naming and loading a file: whatever
/// comes after one of these is another session, maybe another file.
const kLastSessionModule = 5;

var g_snapshot: util.ByteArray = .{ .data = null, .size = 0, .capacity = 0 };
/// Which room or area the snapshot is from: the room with the top bit set
/// indoors, the area outdoors. Null with no snapshot.
var g_key: ?u16 = null;
/// Retry Room was chosen; the snapshot goes back in before the next frame.
var g_pending = false;
/// After a retry, the buttons stay hidden from the game until let go.
var g_hold_buttons = false;
/// The choice has been offered for this game over already.
var g_offered = false;

var g_open = false;
var g_row: usize = 0;

/// Every button but the four directions, in the frame's input bits.
const kButtons: c_int = 0xf0f;

/// Drops the snapshot, as when a quick save is loaded or the game reset.
pub fn forget() void {
    g_key = null;
    g_pending = false;
    g_open = false;
}

fn roomKey() u16 {
    if (vars.player_is_indoors.* != 0) return 0x8000 | vars.dungeon_room_index.*;
    return vars.overworld_area_index.* & 0x7fff;
}

/// Between frames, outside replays, with the audio lock held. Takes the
/// snapshot or goes back to it, and returns the frame's inputs.
pub fn beforeFrame(inputs_in: c_int) c_int {
    var inputs = inputs_in;
    if (g_pending) {
        g_pending = false;
        restore();
    }
    if (g_hold_buttons) {
        if (inputs & kButtons == 0) g_hold_buttons = false else inputs &= ~kButtons;
    }

    const module = vars.main_module_index.*;
    if (module != kModuleGameOver) g_offered = false;
    if (module <= kLastSessionModule) {
        g_key = null;
    } else if (difficulty.retryRoom() and
        (module == kModuleDungeon or module == kModuleOverworld) and
        vars.submodule_index.* == 0)
    {
        const key = roomKey();
        if (g_key != key) {
            zelda_rtl.snapshotState(&g_snapshot);
            g_key = key;
        }
    }
    return inputs;
}

fn restore() void {
    if (g_key == null) return;
    zelda_rtl.restoreState(&g_snapshot);
    const cap = vars.link_health_capacity.*;
    const floor = messaging.kHealthAfterDeath[@min(cap >> 3, messaging.kHealthAfterDeath.len - 1)];
    if (vars.link_health_current.* < floor) vars.link_health_current.* = @min(floor, cap);
    g_hold_buttons = true;
    rumble.reset();
}

/// Called each frame of game over's choice. True while Retry Room's own
/// choice is up, and the original's waits under it.
pub fn atGameOver() bool {
    if (g_pending) return true;
    if (!g_open) {
        if (g_offered or g_key == null or !difficulty.retryRoom() or zelda_rtl.replaying()) return false;
        g_offered = true;
        g_open = true;
        g_row = 0;
        gfx.loadHudTiles();
    }
    // The press that closes it is used up here, not passed on to the
    // original's choice underneath.
    update();
    return true;
}

const kJoypadH_Start: u8 = 0x10;
const kJoypadH_Up: u8 = 0x08;
const kJoypadH_Down: u8 = 0x04;
const kJoypadH_Select: u8 = 0x20;
const kJoypadL_A: u8 = 0x80;

fn update() void {
    const pressed_h = vars.filtered_joypad_H.*;
    const pressed_l = vars.filtered_joypad_L.*;
    if (pressed_h & (kJoypadH_Up | kJoypadH_Down | kJoypadH_Select) != 0) {
        g_row ^= 1;
        vars.sound_effect_2.* = 32;
    } else if (pressed_l & kJoypadL_A != 0 or pressed_h & kJoypadH_Start != 0) {
        vars.sound_effect_1.* = 44;
        g_open = false;
        if (g_row == 0) g_pending = true;
    }
}

const kRows = [2]struct { name: []const u8, about: []const u8 }{
    .{ .name = "Retry Room", .about = "Back to where you came in" },
    .{ .name = "Game Over", .about = "Continue, save or quit" },
};

// The game over screen's palette is mostly a dark red by now, so this is
// drawn in colors of its own rather than borrowed ones.
const kFrame = 0xf8f8f8;
const kInside = 0x101828;
const kHighlight = 0x182c58;
const kTextName = [3]u32{ 0x000000, 0xffffff, 0x000000 };
const kTextPicked = [3]u32{ 0x000000, 0xf8d830, 0x000000 };
const kTextAbout = [3]u32{ 0x000000, 0x9098a8, 0x000000 };

/// Draws the choice over a finished frame while it's up.
pub fn drawOver(pixels: [*]u8, pitch: usize, width: usize, height: usize, scale: usize) void {
    if (!g_open) return;
    const cv = gfx.Canvas{ .pixels = pixels, .pitch = pitch, .width = width, .height = height, .scale = scale, .oy = 0 };
    // Over the original's three choices, centered on 128 like them.
    const x = 48;
    const y = 112;
    const w = 160;
    const h = 76;
    cv.fill(x, y, w, h, kFrame);
    cv.fill(x + 2, y + 2, w - 4, h - 4, kInside);
    for (kRows, 0..) |row, i| {
        const ry: i32 = y + 6 + @as(i32, @intCast(i)) * 34;
        const picked = i == g_row;
        if (picked) cv.fill(x + 6, ry, w - 12, 30, kHighlight);
        _ = cv.text(128 - @divTrunc(gfx.textWidth(row.name), 2), ry + 3, row.name, if (picked) kTextPicked else kTextName);
        _ = cv.text(128 - @divTrunc(gfx.textWidth(row.about), 2), ry + 16, row.about, kTextAbout);
    }
}
