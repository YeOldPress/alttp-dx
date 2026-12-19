//! Root of the Zig half of the port. Every module that has been translated from
//! C is referenced here so that its `export` symbols get linked into the
//! executable, replacing the C file of the same name.
//!
//! This lives at the repo root so that every src/ file falls inside the module
//! path. The SNES emulation is its own module, reached as `@import("snes")`.
const builtin = @import("builtin");
const std = @import("std");

/// The Switch build is freestanding as far as zig knows, so the bits of std
/// that would normally ask the OS have to be told.
const freestanding = builtin.os.tag == .freestanding;

pub const std_options: std.Options = if (freestanding) .{
    .page_size_min = 4096,
    .page_size_max = 4096,
} else .{};

/// std.debug.print goes to a log file on the Switch. See os.zig.
pub const std_options_debug_io: std.Io = if (freestanding) @import("src/os.zig").log_io else std.Options.debug_threaded_io.?.io();

comptime {
    _ = @import("snes");
    _ = @import("src/os.zig");
    _ = @import("src/util.zig");
    _ = @import("src/config.zig");
    _ = @import("src/variables.zig");
    _ = @import("src/poly.zig");
    _ = @import("src/tile_detect.zig");
    _ = @import("src/overlord.zig");
    _ = @import("src/zelda_rtl_types.zig");
    _ = @import("src/nmi.zig");
    _ = @import("src/features.zig");
    _ = @import("src/tagalong.zig");
    _ = @import("src/select_file.zig");
    _ = @import("src/difficulty.zig");
    _ = @import("src/retry_room.zig");
    _ = @import("src/audio.zig");
    _ = @import("src/zelda_cpu_infra.zig");
    _ = @import("src/main.zig");
    _ = @import("src/rumble.zig");
    _ = @import("src/settings_menu.zig");
    _ = @import("src/frame_capture.zig");
    _ = @import("src/game_gfx.zig");
    _ = @import("src/zelda_rtl.zig");
    _ = @import("src/overworld_wide.zig");
    _ = @import("src/msu_import.zig");
    _ = @import("src/msu_preview.zig");
    _ = @import("src/pad_names.zig");
    _ = @import("src/menu_window.zig");
    _ = @import("src/menu_news.zig");
    _ = @import("src/menu_rando.zig");
    _ = @import("src/menu_rando_saves.zig");
    _ = @import("src/spoiler_view.zig");
    _ = @import("src/setting_previews.zig");
    _ = @import("src/rando/test_all.zig");
    _ = @import("src/zip.zig");
    _ = @import("src/updater.zig");
    _ = @import("src/title_dx.zig");
    _ = @import("src/achievements.zig");
    _ = @import("src/crt.zig");
    _ = @import("src/crt_gpu.zig");
    _ = @import("src/lighting.zig");
    _ = @import("src/pace.zig");
    _ = @import("src/particles.zig");
    _ = @import("src/achievement_list.zig");
    _ = @import("src/misc.zig");
    _ = @import("src/attract.zig");
    _ = @import("src/player_oam.zig");
    _ = @import("src/spc_player.zig");
    _ = @import("src/hud.zig");
    _ = @import("src/load_gfx.zig");
    _ = @import("src/ending.zig");
    _ = @import("src/messaging.zig");
    _ = @import("src/overworld.zig");
    _ = @import("src/sprite.zig");
    _ = @import("src/player.zig");
    _ = @import("src/ancilla.zig");
    _ = @import("src/dungeon.zig");

    _ = @import("src/sprite_main.zig");

    // The built-in randomizer's tracker, and MSU-1.
    _ = @import("src/tracker.zig");
    _ = @import("src/menu_picture.zig");
    _ = @import("src/tracker_native.zig");
    _ = @import("src/msu1.zig");
    _ = @import("src/seed_info.zig");
    _ = @import("src/pad_art.zig");
    _ = @import("src/controls.zig");
    _ = @import("src/hud_second_item.zig");

    if (builtin.is_test) {
        if (@import("build_options").ancilla_parity) _ = @import("tests/ancilla_parity.zig");
    }
}
