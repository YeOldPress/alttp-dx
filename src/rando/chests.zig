//! Where each of the randomizer's chests is in the game: its room, and which
//! of that room's chests it is, counting in the order the game's chest table
//! lists them (asset_dungeon.buildChests keeps that order within a room).
//! Worked out from the US ROM's chest table at $01:E96E, where VT's address
//! for a chest is the start of its entry. Generated; room numbers only. The
//! Chest Game's prize isn't in the table: the minigame gives it.
//!
//! Four aren't the table's: the waterfall fairy's two chests and the pyramid
//! fairy's. Their rooms have no chests in the game, so VT and z3randomizer
//! build two into each (room 0x114 and room 0x116) and point four spare
//! table entries at them, the ones VT's addresses name (in the game's table
//! those belong to rooms 0x005, 0x13d and 0x016, which have no chests to
//! open). Here those four are listed in the rooms they're moved to, left
//! chest first as the moved entries come in the table, and the rooms
//! themselves are below (`roomLayout`). The game's chest table never lists
//! them, so a randomized file's chest code finds them here instead.
const std = @import("std");
const locs = @import("locations.zig");

pub const Slot = struct { loc: locs.Loc, room: u16, nth: u8, big: bool };

pub const kSlots = [_]Slot{
    .{ .loc = .sahasrahlas_hut_left, .room = 0x105, .nth = 0, .big = false },
    .{ .loc = .sahasrahlas_hut_middle, .room = 0x105, .nth = 1, .big = false },
    .{ .loc = .sahasrahlas_hut_right, .room = 0x105, .nth = 2, .big = false },
    .{ .loc = .waterfall_fairy_left, .room = 0x114, .nth = 0, .big = false },
    .{ .loc = .waterfall_fairy_right, .room = 0x114, .nth = 1, .big = false },
    .{ .loc = .kings_tomb, .room = 0x113, .nth = 0, .big = false },
    .{ .loc = .kakariko_tavern, .room = 0x103, .nth = 0, .big = false },
    .{ .loc = .chicken_house, .room = 0x108, .nth = 0, .big = false },
    .{ .loc = .kakariko_well_top, .room = 0x02f, .nth = 0, .big = false },
    .{ .loc = .kakariko_well_left, .room = 0x02f, .nth = 1, .big = false },
    .{ .loc = .kakariko_well_middle, .room = 0x02f, .nth = 2, .big = false },
    .{ .loc = .kakariko_well_right, .room = 0x02f, .nth = 3, .big = false },
    .{ .loc = .kakariko_well_bottom, .room = 0x02f, .nth = 4, .big = false },
    .{ .loc = .blinds_hideout_top, .room = 0x11d, .nth = 0, .big = false },
    .{ .loc = .blinds_hideout_left, .room = 0x11d, .nth = 1, .big = false },
    .{ .loc = .blinds_hideout_right, .room = 0x11d, .nth = 2, .big = false },
    .{ .loc = .blinds_hideout_far_left, .room = 0x11d, .nth = 3, .big = false },
    .{ .loc = .blinds_hideout_far_right, .room = 0x11d, .nth = 4, .big = false },
    .{ .loc = .pegasus_rocks, .room = 0x124, .nth = 0, .big = false },
    .{ .loc = .floodgate_chest, .room = 0x10b, .nth = 0, .big = false },
    .{ .loc = .links_house, .room = 0x104, .nth = 0, .big = false },
    .{ .loc = .aginahs_cave, .room = 0x10a, .nth = 0, .big = false },
    .{ .loc = .mini_moldorm_cave_far_left, .room = 0x123, .nth = 0, .big = false },
    .{ .loc = .mini_moldorm_cave_left, .room = 0x123, .nth = 1, .big = false },
    .{ .loc = .mini_moldorm_cave_right, .room = 0x123, .nth = 2, .big = false },
    .{ .loc = .mini_moldorm_cave_far_right, .room = 0x123, .nth = 3, .big = false },
    .{ .loc = .ice_rod_cave, .room = 0x120, .nth = 0, .big = false },
    .{ .loc = .sanctuary, .room = 0x012, .nth = 0, .big = false },
    .{ .loc = .sewers_secret_room_left, .room = 0x011, .nth = 0, .big = false },
    .{ .loc = .sewers_secret_room_middle, .room = 0x011, .nth = 1, .big = false },
    .{ .loc = .sewers_secret_room_right, .room = 0x011, .nth = 2, .big = false },
    .{ .loc = .sewers_dark_cross, .room = 0x032, .nth = 0, .big = false },
    .{ .loc = .hyrule_castle_boomerang_chest, .room = 0x071, .nth = 0, .big = false },
    .{ .loc = .hyrule_castle_map_chest, .room = 0x072, .nth = 0, .big = false },
    .{ .loc = .hyrule_castle_zeldas_cell, .room = 0x080, .nth = 0, .big = false },
    .{ .loc = .secret_passage, .room = 0x055, .nth = 0, .big = false },
    .{ .loc = .eastern_palace_compass_chest, .room = 0x0a8, .nth = 0, .big = false },
    .{ .loc = .eastern_palace_big_chest, .room = 0x0a9, .nth = 0, .big = true },
    .{ .loc = .eastern_palace_cannonball_chest, .room = 0x0b9, .nth = 0, .big = false },
    .{ .loc = .eastern_palace_big_key_chest, .room = 0x0b8, .nth = 0, .big = false },
    .{ .loc = .eastern_palace_map_chest, .room = 0x0aa, .nth = 0, .big = false },
    .{ .loc = .desert_palace_big_chest, .room = 0x073, .nth = 0, .big = true },
    .{ .loc = .desert_palace_map_chest, .room = 0x074, .nth = 0, .big = false },
    .{ .loc = .desert_palace_big_key_chest, .room = 0x075, .nth = 0, .big = false },
    .{ .loc = .desert_palace_compass_chest, .room = 0x085, .nth = 0, .big = false },
    .{ .loc = .spiral_cave, .room = 0x0fe, .nth = 0, .big = false },
    .{ .loc = .mimic_cave, .room = 0x10c, .nth = 0, .big = false },
    .{ .loc = .paradox_cave_lower_far_left, .room = 0x0ef, .nth = 0, .big = false },
    .{ .loc = .paradox_cave_lower_left, .room = 0x0ef, .nth = 1, .big = false },
    .{ .loc = .paradox_cave_lower_right, .room = 0x0ef, .nth = 2, .big = false },
    .{ .loc = .paradox_cave_lower_far_right, .room = 0x0ef, .nth = 3, .big = false },
    .{ .loc = .paradox_cave_lower_middle, .room = 0x0ef, .nth = 4, .big = false },
    .{ .loc = .paradox_cave_upper_left, .room = 0x0ff, .nth = 0, .big = false },
    .{ .loc = .paradox_cave_upper_right, .room = 0x0ff, .nth = 1, .big = false },
    .{ .loc = .tower_of_hera_big_key_chest, .room = 0x087, .nth = 0, .big = false },
    .{ .loc = .tower_of_hera_map_chest, .room = 0x077, .nth = 0, .big = false },
    .{ .loc = .tower_of_hera_compass_chest, .room = 0x027, .nth = 1, .big = false },
    .{ .loc = .tower_of_hera_big_chest, .room = 0x027, .nth = 0, .big = true },
    .{ .loc = .castle_tower_room_03, .room = 0x0e0, .nth = 0, .big = false },
    .{ .loc = .castle_tower_dark_maze, .room = 0x0d0, .nth = 0, .big = false },
    .{ .loc = .superbunny_cave_top, .room = 0x0f8, .nth = 0, .big = false },
    .{ .loc = .superbunny_cave_bottom, .room = 0x0f8, .nth = 1, .big = false },
    .{ .loc = .hookshot_cave_top_right, .room = 0x03c, .nth = 0, .big = false },
    .{ .loc = .hookshot_cave_top_left, .room = 0x03c, .nth = 1, .big = false },
    .{ .loc = .hookshot_cave_bottom_left, .room = 0x03c, .nth = 2, .big = false },
    .{ .loc = .hookshot_cave_bottom_right, .room = 0x03c, .nth = 3, .big = false },
    .{ .loc = .spike_cave, .room = 0x117, .nth = 0, .big = false },
    .{ .loc = .pyramid_fairy_left, .room = 0x116, .nth = 0, .big = false },
    .{ .loc = .pyramid_fairy_right, .room = 0x116, .nth = 1, .big = false },
    .{ .loc = .brewery, .room = 0x106, .nth = 0, .big = false },
    .{ .loc = .c_shaped_house, .room = 0x11c, .nth = 0, .big = false },
    .{ .loc = .hype_cave_top, .room = 0x11e, .nth = 0, .big = false },
    .{ .loc = .hype_cave_middle_right, .room = 0x11e, .nth = 1, .big = false },
    .{ .loc = .hype_cave_middle_left, .room = 0x11e, .nth = 2, .big = false },
    .{ .loc = .hype_cave_bottom, .room = 0x11e, .nth = 3, .big = false },
    .{ .loc = .mire_shed_left, .room = 0x10d, .nth = 0, .big = false },
    .{ .loc = .mire_shed_right, .room = 0x10d, .nth = 1, .big = false },
    .{ .loc = .palace_of_darkness_shooter_room, .room = 0x009, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_big_key_chest, .room = 0x03a, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_the_arena_ledge, .room = 0x02a, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_the_arena_bridge, .room = 0x02a, .nth = 1, .big = false },
    .{ .loc = .palace_of_darkness_stalfos_basement, .room = 0x00a, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_map_chest, .room = 0x02b, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_big_chest, .room = 0x01a, .nth = 0, .big = true },
    .{ .loc = .palace_of_darkness_compass_chest, .room = 0x01a, .nth = 1, .big = false },
    .{ .loc = .palace_of_darkness_harmless_hellway, .room = 0x01a, .nth = 2, .big = false },
    .{ .loc = .palace_of_darkness_dark_basement_left, .room = 0x06a, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_dark_basement_right, .room = 0x06a, .nth = 1, .big = false },
    .{ .loc = .palace_of_darkness_dark_maze_top, .room = 0x019, .nth = 0, .big = false },
    .{ .loc = .palace_of_darkness_dark_maze_bottom, .room = 0x019, .nth = 1, .big = false },
    .{ .loc = .swamp_palace_entrance, .room = 0x028, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_big_chest, .room = 0x036, .nth = 0, .big = true },
    .{ .loc = .swamp_palace_big_key_chest, .room = 0x035, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_map_chest, .room = 0x037, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_west_chest, .room = 0x034, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_compass_chest, .room = 0x046, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_flooded_room_left, .room = 0x076, .nth = 0, .big = false },
    .{ .loc = .swamp_palace_flooded_room_right, .room = 0x076, .nth = 1, .big = false },
    .{ .loc = .swamp_palace_waterfall_room, .room = 0x066, .nth = 0, .big = false },
    .{ .loc = .skull_woods_big_chest, .room = 0x058, .nth = 0, .big = true },
    .{ .loc = .skull_woods_big_key_chest, .room = 0x057, .nth = 0, .big = false },
    .{ .loc = .skull_woods_compass_chest, .room = 0x067, .nth = 0, .big = false },
    .{ .loc = .skull_woods_map_chest, .room = 0x058, .nth = 1, .big = false },
    .{ .loc = .skull_woods_bridge_room, .room = 0x059, .nth = 0, .big = false },
    .{ .loc = .skull_woods_pot_prison, .room = 0x057, .nth = 1, .big = false },
    .{ .loc = .skull_woods_pinball_room, .room = 0x068, .nth = 0, .big = false },
    .{ .loc = .thieves_town_attic, .room = 0x065, .nth = 0, .big = false },
    .{ .loc = .thieves_town_big_key_chest, .room = 0x0db, .nth = 1, .big = false },
    .{ .loc = .thieves_town_map_chest, .room = 0x0db, .nth = 0, .big = false },
    .{ .loc = .thieves_town_compass_chest, .room = 0x0dc, .nth = 0, .big = false },
    .{ .loc = .thieves_town_ambush_chest, .room = 0x0cb, .nth = 0, .big = false },
    .{ .loc = .thieves_town_big_chest, .room = 0x044, .nth = 0, .big = true },
    .{ .loc = .thieves_town_blinds_cell, .room = 0x045, .nth = 0, .big = false },
    .{ .loc = .ice_palace_big_key_chest, .room = 0x01f, .nth = 0, .big = false },
    .{ .loc = .ice_palace_compass_chest, .room = 0x02e, .nth = 0, .big = false },
    .{ .loc = .ice_palace_map_chest, .room = 0x03f, .nth = 0, .big = false },
    .{ .loc = .ice_palace_spike_room, .room = 0x05f, .nth = 0, .big = false },
    .{ .loc = .ice_palace_freezor_chest, .room = 0x07e, .nth = 0, .big = false },
    .{ .loc = .ice_palace_iced_t_room, .room = 0x0ae, .nth = 0, .big = false },
    .{ .loc = .ice_palace_big_chest, .room = 0x09e, .nth = 0, .big = true },
    .{ .loc = .misery_mire_big_chest, .room = 0x0c3, .nth = 0, .big = true },
    .{ .loc = .misery_mire_main_lobby, .room = 0x0c2, .nth = 0, .big = false },
    .{ .loc = .misery_mire_big_key_chest, .room = 0x0d1, .nth = 0, .big = false },
    .{ .loc = .misery_mire_compass_chest, .room = 0x0c1, .nth = 0, .big = false },
    .{ .loc = .misery_mire_bridge_chest, .room = 0x0a2, .nth = 0, .big = false },
    .{ .loc = .misery_mire_map_chest, .room = 0x0c3, .nth = 1, .big = false },
    .{ .loc = .misery_mire_spike_chest, .room = 0x0b3, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_chain_chomps, .room = 0x0b6, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_compass_chest, .room = 0x0d6, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_roller_room_left, .room = 0x0b7, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_roller_room_right, .room = 0x0b7, .nth = 1, .big = false },
    .{ .loc = .turtle_rock_big_chest, .room = 0x024, .nth = 0, .big = true },
    .{ .loc = .turtle_rock_big_key_chest, .room = 0x014, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_crystaroller_room, .room = 0x004, .nth = 0, .big = false },
    .{ .loc = .turtle_rock_eye_bridge_bottom_left, .room = 0x0d5, .nth = 3, .big = false },
    .{ .loc = .turtle_rock_eye_bridge_bottom_right, .room = 0x0d5, .nth = 2, .big = false },
    .{ .loc = .turtle_rock_eye_bridge_top_left, .room = 0x0d5, .nth = 1, .big = false },
    .{ .loc = .turtle_rock_eye_bridge_top_right, .room = 0x0d5, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_dms_room_top_left, .room = 0x07b, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_dms_room_top_right, .room = 0x07b, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_dms_room_bottom_left, .room = 0x07b, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_dms_room_bottom_right, .room = 0x07b, .nth = 3, .big = false },
    .{ .loc = .ganons_tower_randomizer_room_top_left, .room = 0x07c, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_randomizer_room_top_right, .room = 0x07c, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_randomizer_room_bottom_left, .room = 0x07c, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_randomizer_room_bottom_right, .room = 0x07c, .nth = 3, .big = false },
    .{ .loc = .ganons_tower_firesnake_room, .room = 0x07d, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_map_chest, .room = 0x08b, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_big_chest, .room = 0x08c, .nth = 0, .big = true },
    .{ .loc = .ganons_tower_hope_room_left, .room = 0x08c, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_hope_room_right, .room = 0x08c, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_bobs_chest, .room = 0x08c, .nth = 3, .big = false },
    .{ .loc = .ganons_tower_tile_room, .room = 0x08d, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_compass_room_top_left, .room = 0x09d, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_compass_room_top_right, .room = 0x09d, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_compass_room_bottom_left, .room = 0x09d, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_compass_room_bottom_right, .room = 0x09d, .nth = 3, .big = false },
    .{ .loc = .ganons_tower_big_key_chest, .room = 0x01c, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_big_key_room_left, .room = 0x01c, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_big_key_room_right, .room = 0x01c, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_mini_helmasaur_room_left, .room = 0x03d, .nth = 0, .big = false },
    .{ .loc = .ganons_tower_mini_helmasaur_room_right, .room = 0x03d, .nth = 1, .big = false },
    .{ .loc = .ganons_tower_pre_moldorm_chest, .room = 0x03d, .nth = 2, .big = false },
    .{ .loc = .ganons_tower_moldorm_chest, .room = 0x04d, .nth = 0, .big = false },
};

/// The fairies' rooms with their chests, in the game's room object format
/// (what GetDungeonRoomLayout hands the room loader), for a randomized file
/// to load in place of the game's own. Null for every other room.
pub fn roomLayout(room: u16) ?[]const u8 {
    return switch (room) {
        0x114 => &kWaterfallFairyRoom,
        0x116 => &kPyramidFairyRoom,
        else => null,
    };
}

/// Room 0x114 as VT's Rom::setWishingWellChests writes it: the fountain's
/// front is moved down a little, and its two torches give way to chests at
/// (12, 49) and (18, 49). The doors are the game's.
const kWaterfallFairyRoom = [_]u8{
    0xe1, 0x00, 0x10, 0xac, 0x0d, 0x29, 0x9a, 0x01, 0x58, 0x98, 0x0f, 0x11,
    0xb1, 0x61, 0xfc, 0x4d, 0x81, 0x20, 0xda, 0x02, 0x2c, 0xe1, 0x61, 0xfc,
    0xbe, 0x81, 0x61, 0xb1, 0x62, 0x54, 0xda, 0x02, 0xfd, 0x8d, 0x83, 0x44,
    0xe1, 0x62, 0xfd, 0x1e, 0x83, 0x31, 0xa5, 0xc9, 0x31, 0xa4, 0x69, 0x31,
    0xc0, 0x22, 0x4d, 0xa4, 0x69, 0x31, 0xc6, 0xf9, 0x49, 0xc6, 0xf9, 0x10,
    0x99, 0xa0, 0x5c, 0x99, 0xa2, 0x0b, 0x98, 0x60, 0x0d, 0xe8, 0xc0, 0x55,
    0xe8, 0xc0, 0x0b, 0x92, 0x00, 0x73, 0x98, 0x60, 0xfe, 0x69, 0x00, 0x98,
    0xa3, 0x61, 0xfe, 0x6b, 0x81, 0xfe, 0xab, 0x85, 0xa9, 0xc8, 0x61, 0xfe,
    0xae, 0x81, 0xff, 0x69, 0x02, 0xd8, 0xa3, 0x62, 0xff, 0x6b, 0x83, 0xff,
    0x2b, 0x87, 0xc9, 0xc8, 0x62, 0xff, 0x2e, 0x83, 0xfe, 0xa1, 0x00, 0xaa,
    0x21, 0x61, 0xfe, 0xa6, 0x81, 0xff, 0x21, 0x02, 0xca, 0x21, 0x62, 0xff,
    0x26, 0x83, 0xbb, 0x23, 0xfa, 0xc3, 0x23, 0xfa, 0xbb, 0x2b, 0xfa, 0xc3,
    0x2b, 0xfa, 0xbb, 0x53, 0xfa, 0xc3, 0x53, 0xfa, 0xb0, 0xa0, 0x3d, 0x98,
    0x13, 0xc0, 0x98, 0x52, 0xc0, 0x88, 0x00, 0x60, 0x90, 0x00, 0x60, 0xe8,
    0x00, 0x60, 0xf0, 0x00, 0x60, 0x98, 0xca, 0xc0, 0xd8, 0xca, 0xc0, 0xd8,
    0x13, 0xc0, 0xd8, 0x52, 0xc0, 0xfc, 0xbd, 0x85, 0xfd, 0x1d, 0x87, 0xff,
    0xff, 0xff, 0xff, 0xf0, 0xff, 0x80, 0x2e, 0x61, 0x0e, 0x81, 0x0e, 0xff,
    0xff,
};

/// Room 0x116 as VT's Rom::setPyramidFairyChests leaves it: the game's room
/// with the fountain's two torches turned into chests at (44, 49) and
/// (50, 49), the six bytes VT writes at 0x1FC16 in the Japanese ROM ($03:FC26
/// in the US one).
const kPyramidFairyRoom = [_]u8{
    0xe1, 0x18, 0x90, 0xac, 0x0d, 0xa9, 0x9a, 0x01, 0xd8, 0x98, 0x0f, 0x91,
    0xb3, 0x61, 0xfe, 0x4e, 0x81, 0xe1, 0xb3, 0x62, 0xff, 0x8e, 0x83, 0xb1,
    0xa5, 0xc9, 0xb1, 0xa4, 0x69, 0xb1, 0xc0, 0x22, 0xcd, 0xa4, 0x69, 0xb1,
    0xc6, 0xf9, 0xc9, 0xc6, 0xf9, 0x90, 0x99, 0xa0, 0x8b, 0x98, 0x60, 0xf3,
    0x98, 0x60, 0xdc, 0x99, 0xa2, 0x8b, 0x92, 0x00, 0xff, 0xff, 0xff, 0xff,
    0xf0, 0xff, 0x81, 0x0a, 0xff, 0xff,
};

/// The chests in room object data `layout`, as (x, y) tiles in the order the
/// room loader numbers them.
fn chestsIn(layout: []const u8, out: *[6][2]u8) usize {
    var n: usize = 0;
    var q: usize = 2;
    for (0..3) |_| {
        while (true) {
            const w = std.mem.readInt(u16, layout[q..][0..2], .little);
            if (w == 0xffff) {
                q += 2;
                break;
            }
            // The doors come last and aren't chests.
            if (w == 0xfff0) return n;
            const b = layout[q..][0..3];
            q += 3;
            const id = @as(u16, b[2] & 7) << 4 | @as(u16, b[1] & 3) << 2 | (b[0] & 3);
            if (b[0] < 0xfc and b[2] >= 0xf8 and id == 0x19) {
                out[n] = .{ b[0] >> 2, b[1] >> 2 };
                n += 1;
            }
        }
    }
    return n;
}

test "the fairies' rooms have a chest for each of their slots, where VT puts them" {
    var at: [6][2]u8 = undefined;
    try std.testing.expectEqual(@as(usize, 2), chestsIn(roomLayout(0x114).?, &at));
    try std.testing.expectEqualSlices(u8, &.{ 12, 49, 18, 49 }, std.mem.sliceAsBytes(at[0..2]));
    try std.testing.expectEqual(@as(usize, 2), chestsIn(roomLayout(0x116).?, &at));
    try std.testing.expectEqualSlices(u8, &.{ 44, 49, 50, 49 }, std.mem.sliceAsBytes(at[0..2]));
    for (kSlots) |s| {
        const layout = roomLayout(s.room) orelse continue;
        try std.testing.expect(s.nth < chestsIn(layout, &at));
        try std.testing.expect(!s.big);
    }
    try std.testing.expect(roomLayout(0x005) == null);
}
