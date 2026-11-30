//! The game's own glitches that a randomized file's logic counts on, kept
//! working there where one of the port's bug fixes would take them out.
//!
//! alttpr.com's ROM (z3randomizer, MIT) fixes plenty of the game's bugs, but
//! leaves alone the ones its glitched logics expect, and VT's app/World.php
//! (writeToRom) turns some of z3randomizer's own fixes off for them: for
//! Overworld Glitches and up it sets AllowAccidentalMajorGlitch and clears
//! Bugfix_PodEG (setSQEGFix(false)). The Entrance Randomizer's Rom.py,
//! whose ROM a seed with entrance shuffle is, sets them its own way. The port's fixes (most under
//! MiscBugFixes) ask here at each such spot, and stay on in every other file,
//! randomized or not. Each glitch is the one config/logic.php names, as
//! world.Config's canX switches have them.
const std = @import("std");
const game = @import("game.zig");

const Config = game.Config;

/// The settings of the randomized file being played, or null outside one.
fn playing() ?Config {
    return if (game.active()) game.config() else null;
}

/// Water Walk (canWaterWalk, Overworld Glitches and up): with the boots,
/// leaving the edge of a hole at a dash keeps the near-a-hole state, and with
/// it Link walks over deep water. LinkState_Pits' fix clears that state.
pub fn waterWalk() bool {
    const c = playing() orelse return false;
    return c.canWaterWalk();
}

/// Dungeon bunny revival (canDungeonRevive, Overworld Glitches and up): a
/// bunny who dies in a dungeon and carries on, or whom a Wallmaster carries
/// off, starts again at the entrance as Link, since dungeons aren't in
/// either world. Link_Initialize's fix makes him a bunny again.
pub fn dungeonRevive() bool {
    const c = playing() orelse return false;
    return c.canDungeonRevive();
}

/// Overworld YBA (canOWYBA, Major Glitches and No Logic): a potion drunk on
/// the frame Link walks into a screen's edge, so the transition's submodule
/// lands on the potion's (fake flutes and the rest). PlayerHandler_00_Ground's
/// fix stops Link moving the frame a potion's drunk.
pub fn overworldYBA() bool {
    const c = playing() orelse return false;
    return c.canOWYBA();
}

/// Boots clips and super speed (canBootsClip, canSuperSpeed, Overworld
/// Glitches and up): the dash's collision with diagonal walls, as the game
/// has it. The fixes to FlagMovingIntoSlopes_X's skip while dashing with the
/// facing held, and to FlagMovingIntoSlopes_Y's slide, change how a dash
/// meets a slope, so they're left out wherever the logic dashes through
/// walls.
pub fn dashCollision() bool {
    const c = playing() orelse return false;
    return c.canBootsClip() or c.canSuperSpeed();
}

/// Screenwraps and mirror wraps (canTransitionWrapped, canMirrorWrap, Major
/// Glitches and No Logic) are the camera's auto-scroll gone wrong, so the
/// widescreen camera, which keeps its own limits and scroll targets, stays
/// off and the camera is the game's.
pub fn screenwraps() bool {
    const c = playing() orelse return false;
    return c.canTransitionWrapped() or c.canMirrorWrap();
}

/// The exploration glitch armed by a ledge jump (Save and Quit mid-jump, or
/// a jump off a dungeon ledge into a pit), which z3randomizer's
/// Bugfix_PodEG (SQEGFix) disarms: VT turns the fix off for Overworld
/// Glitches and up (setSQEGFix(false)). A seed with entrance shuffle is the
/// Entrance Randomizer's ROM, whose Rom.py keeps the fix on unless it's No
/// Logic ("enable POD EG fix": 0x1800A4 is 0x01 if world.logic !=
/// 'nologic').
pub fn explorationGlitch() bool {
    return explorationGlitchFor(playing() orelse return false);
}

fn explorationGlitchFor(c: Config) bool {
    if (erRom(c)) return c.glitches == .no_logic;
    return c.glitches != .none;
}

/// The jingle glitch, a room's tag still running on the frame a staircase
/// takes Link, which z3randomizer's FixJingleGlitch fixes unless
/// AllowAccidentalMajorGlitch is set: VT sets it for Overworld Glitches and
/// up. The Entrance Randomizer's Rom.py never writes it, so its ROM keeps
/// tables.asm's 0x00 (fixed) whatever the logic.
pub fn jingleGlitch() bool {
    return jingleGlitchFor(playing() orelse return false);
}

fn jingleGlitchFor(c: Config) bool {
    if (erRom(c)) return false;
    return c.glitches != .none;
}

/// Whether the file's ROM switches are the Entrance Randomizer's (a seed
/// with entrance shuffle, from save version 2 on).
fn erRom(c: Config) bool {
    return c.entrance_shuffle != .none and !c.legacy_v1;
}

/// The game's own dash (Overworld Glitches and up): alttpr.com has no Turn
/// While Dashing, and the logic's boots clips, super speed and Water Walk
/// setups expect the dash that keeps going once A is let go of and stops at
/// a turn, so the port's setting is off there (features.turnWhileDashing).
pub fn originalDash() bool {
    const c = playing() orelse return false;
    return c.glitches != .none;
}

test "a file that isn't randomized keeps every fix" {
    game.stop();
    try std.testing.expect(!waterWalk());
    try std.testing.expect(!dungeonRevive());
    try std.testing.expect(!overworldYBA());
    try std.testing.expect(!dashCollision());
    try std.testing.expect(!screenwraps());
    try std.testing.expect(!explorationGlitch());
    try std.testing.expect(!jingleGlitch());
    try std.testing.expect(!originalDash());
}

test "each logic keeps the glitches config/logic.php gives it" {
    const none: Config = .{};
    const owg: Config = .{ .glitches = .overworld };
    const hmg: Config = .{ .glitches = .hybrid_major };
    const mg: Config = .{ .glitches = .major };
    // The switches each predicate above reads.
    try std.testing.expect(!none.canWaterWalk() and !none.canDungeonRevive() and !none.canBootsClip());
    try std.testing.expect(owg.canWaterWalk() and owg.canDungeonRevive() and owg.canBootsClip() and owg.canSuperSpeed());
    try std.testing.expect(!owg.canOWYBA() and !owg.canMirrorWrap() and !owg.canTransitionWrapped());
    try std.testing.expect(!hmg.canOWYBA() and !hmg.canMirrorWrap());
    try std.testing.expect(mg.canOWYBA() and mg.canMirrorWrap() and mg.canTransitionWrapped());
}

test "entrance shuffle keeps the Entrance Randomizer's switches: the PoD EG fix off only for No Logic, the jingle glitch always fixed" {
    for ([_]Config.Glitches{ .none, .overworld, .hybrid_major, .major, .no_logic }) |g| {
        const vt: Config = .{ .glitches = g };
        try std.testing.expectEqual(g != .none, explorationGlitchFor(vt));
        try std.testing.expectEqual(g != .none, jingleGlitchFor(vt));
        for ([_]@FieldType(Config, "entrance_shuffle"){ .simple, .insanity }) |m| {
            const er: Config = .{ .glitches = g, .entrance_shuffle = m };
            try std.testing.expectEqual(g == .no_logic, explorationGlitchFor(er));
            try std.testing.expect(!jingleGlitchFor(er));
        }
    }
}
