//! The Entrance Randomizer's Rules.py and Bosses.py, translated: each of
//! its rule-setting functions builds the same rules into a Rules table,
//! and each of its lambdas is a function here. Made by a script from
//! github.com/cassidoxa/ALttPEntranceRandomizer at 8a1ac4d (MIT); edit the
//! script, not this. The rules that hang on the shuffle itself are
//! rules.zig's, by hand.
const rules = @import("rules.zig");
const hand = rules;
const S = rules.State;
const Rules = rules.Rules;
const Item = rules.Item;
const ourItem = rules.ourItem;
const lamp = rules.lamp;
const bossRule = rules.bossRule;

/// Every item Rules.py and Bosses.py name, by ER's name.
pub const ErItem = enum {
    @"Crystal 1",
    @"Crystal 2",
    @"Crystal 3",
    @"Crystal 4",
    @"Crystal 5",
    @"Crystal 6",
    @"Crystal 7",
    @"Triforce",
    @"Hammer",
    @"Beat Agahnim 1",
    @"Book of Mudora",
    @"Ocarina",
    @"Shovel",
    @"Return Smith",
    @"Pick Up Purple Chest",
    @"Flippers",
    @"Get Frog",
    @"Magic Powder",
    @"Mushroom",
    @"Red Pendant",
    @"Blue Pendant",
    @"Green Pendant",
    @"Cape",
    @"Small Key (Agahnims Tower)",
    @"Hookshot",
    @"Mirror",
    @"Fire Rod",
    @"Cane of Byrna",
    @"Pegasus Boots",
    @"Small Key (Escape)",
    @"Big Key (Eastern Palace)",
    @"Big Key (Desert Palace)",
    @"Small Key (Desert Palace)",
    @"Small Key (Tower of Hera)",
    @"Big Key (Tower of Hera)",
    @"Open Floodgate",
    @"Small Key (Swamp Palace)",
    @"Big Key (Swamp Palace)",
    @"Big Key (Thieves Town)",
    @"Small Key (Thieves Town)",
    @"Small Key (Skull Woods)",
    @"Big Key (Skull Woods)",
    @"Big Key (Ice Palace)",
    @"Small Key (Ice Palace)",
    @"Cane of Somaria",
    @"Ice Rod",
    @"Big Key (Misery Mire)",
    @"Small Key (Misery Mire)",
    @"Big Key (Turtle Rock)",
    @"Mirror Shield",
    @"Small Key (Turtle Rock)",
    @"Small Key (Palace of Darkness)",
    @"Big Key (Palace of Darkness)",
    @"Small Key (Ganons Tower)",
    @"Big Key (Ganons Tower)",
    @"Beat Agahnim 2",
    @"Tempered Sword",
    @"Golden Sword",
    @"Silver Arrows",
    @"Lamp",
    @"Triforce Piece",
    @"Bombos",
    @"Blue Boomerang",
    @"Red Boomerang",
    @"Master Sword",
    @"Bug Catching Net",
};

pub fn global_rules(r: *Rules) void {
    if (r.goal == .triforcehunt) {
        // for location in world.get_locations():: by hand in rules.zig
    }
    r.itemRule(.@"Ganon", item_ganon);
    if (r.mode == .standard) {
        // world.get_region('Hyrule Castle Secret Entrance', player).can_reach_private = lambda state: True: by hand in rules.zig
        // old_rule = world.get_region('Links House', player).can_reach_private: by hand in rules.zig
        // world.get_region('Links House', player).can_reach_private = lambda state: state.can_reach('Sanctuary', 'Region', player) or old_rule(state): by hand in rules.zig
    } else {
        // world.get_region('Links House', player).can_reach_private = lambda state: True: by hand in rules.zig
        // world.get_region('Sanctuary', player).can_reach_private = lambda state: True: by hand in rules.zig
    }
    // old_rule = world.get_region('Old Man House', player).can_reach_private: by hand in rules.zig
    // world.get_region('Old Man House', player).can_reach_private = lambda state: state.can_reach('Old Man', 'Location', player) or old_rule(state): by hand in rules.zig
    r.setEnt(.@"Kings Grave", ent_kings_grave);
    r.setEnt(.@"Kings Grave Outer Rocks", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Kings Grave Inner Rocks", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Kings Grave Mirror Spot", ent_kings_grave_mirror_spot);
    r.setEnt(.@"Bonk Fairy (Light)", ent_kings_grave);
    r.setLoc(.@"Sunken Treasure", loc_sunken_treasure);
    r.setEnt(.@"Bat Cave Drop Ledge", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Lumberjack Tree Tree", ent_lumberjack_tree_tree);
    r.setEnt(.@"Bonk Rock Cave", ent_kings_grave);
    r.setEnt(.@"Desert Palace Stairs", ent_desert_palace_stairs);
    r.setEnt(.@"Sanctuary Grave", ent_sanctuary_grave);
    r.setEnt(.@"20 Rupee Cave", ent_sanctuary_grave);
    r.setEnt(.@"50 Rupee Cave", ent_sanctuary_grave);
    r.setEnt(.@"Death Mountain Entrance Rock", ent_sanctuary_grave);
    r.setEnt(.@"Bumper Cave Entrance Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Flute Spot 1", ent_flute_spot_1);
    r.setEnt(.@"Lake Hylia Central Island Teleporter", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Dark Desert Teleporter", ent_dark_desert_teleporter);
    r.setEnt(.@"East Hyrule Teleporter", ent_east_hyrule_teleporter);
    r.setEnt(.@"South Hyrule Teleporter", ent_east_hyrule_teleporter);
    r.setEnt(.@"Kakariko Teleporter", ent_kakariko_teleporter);
    r.setLoc(.@"Flute Spot", loc_flute_spot);
    r.setLoc(.@"Dark Blacksmith Ruins", loc_dark_blacksmith_ruins);
    r.setLoc(.@"Purple Chest", loc_purple_chest);
    r.setLoc(.@"Zora's Ledge", loc_zora_s_ledge);
    r.setEnt(.@"Waterfall of Wishing", loc_zora_s_ledge);
    r.setLoc(.@"Frog", ent_kings_grave_outer_rocks);
    r.setLoc(.@"Missing Smith", loc_missing_smith);
    r.setLoc(.@"Blacksmith", loc_dark_blacksmith_ruins);
    r.setLoc(.@"Magic Bat", loc_magic_bat);
    r.setLoc(.@"Sick Kid", loc_sick_kid);
    r.setLoc(.@"Library", ent_kings_grave);
    r.setLoc(.@"Potion Shop", loc_potion_shop);
    r.setEnt(.@"Desert Palace Entrance (North) Rocks", ent_sanctuary_grave);
    r.setEnt(.@"Desert Ledge Return Rocks", ent_sanctuary_grave);
    r.setEnt(.@"Checkerboard Cave", ent_sanctuary_grave);
    r.setLoc(.@"Master Sword Pedestal", loc_master_sword_pedestal);
    r.setLoc(.@"Sahasrahla", loc_sahasrahla);
    r.setEnt(.@"Agahnims Tower", ent_agahnims_tower);
    r.setEnt(.@"Agahnim 1", ent_agahnim_1);
    r.setLoc(.@"Agahnim 1", bossRule(.@"Agahnim 1"));
    r.setLoc(.@"Castle Tower - Room 03", loc_castle_tower_room_03);
    r.setLoc(.@"Castle Tower - Dark Maze", loc_castle_tower_dark_maze);
    r.setEnt(.@"Top of Pyramid", ent_top_of_pyramid);
    r.setEnt(.@"Old Man Cave Exit (West)", ent_old_man_cave_exit_west);
    r.setEnt(.@"Broken Bridge (West)", ent_broken_bridge_west);
    r.setEnt(.@"Broken Bridge (East)", ent_broken_bridge_west);
    r.setEnt(.@"East Death Mountain Teleporter", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Fairy Ascension Rocks", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Paradox Cave Push Block Reverse", ent_paradox_cave_push_block_reverse);
    r.setEnt(.@"Death Mountain (Top)", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Turtle Rock Teleporter", ent_turtle_rock_teleporter);
    r.setLoc(.@"Ether Tablet", loc_ether_tablet);
    r.setEnt(.@"East Death Mountain (Top)", ent_bat_cave_drop_ledge);
    r.setLoc(.@"Catfish", ent_sanctuary_grave);
    r.setEnt(.@"Northeast Dark World Broken Bridge Pass", ent_northeast_dark_world_broken_bridge_pass);
    r.setEnt(.@"East Dark World Broken Bridge Pass", ent_east_dark_world_broken_bridge_pass);
    r.setEnt(.@"South Dark World Bridge", ent_south_dark_world_bridge);
    r.setEnt(.@"Bonk Fairy (Dark)", ent_bonk_fairy_dark);
    r.setEnt(.@"West Dark World Gap", ent_west_dark_world_gap);
    r.setEnt(.@"Palace of Darkness", ent_palace_of_darkness);
    r.setEnt(.@"Hyrule Castle Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Hyrule Castle Main Gate", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark Lake Hylia Drop (East)", ent_dark_lake_hylia_drop_east);
    r.setLoc(.@"Bombos Tablet", loc_bombos_tablet);
    r.setEnt(.@"Dark Lake Hylia Drop (South)", ent_dark_lake_hylia_drop_south);
    r.setEnt(.@"Dark Lake Hylia Ledge Fairy", ent_palace_of_darkness);
    r.setEnt(.@"Dark Lake Hylia Ledge Spike Cave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Dark Lake Hylia Teleporter", ent_dark_lake_hylia_teleporter);
    r.setEnt(.@"Village of Outcasts Heavy Rock", ent_village_of_outcasts_heavy_rock);
    r.setEnt(.@"Hype Cave", ent_palace_of_darkness);
    r.setEnt(.@"Brewery", ent_palace_of_darkness);
    r.setEnt(.@"Thieves Town", ent_palace_of_darkness);
    r.setEnt(.@"Skull Woods First Section Hole (North)", ent_palace_of_darkness);
    r.setEnt(.@"Skull Woods Second Section Hole", ent_palace_of_darkness);
    r.setEnt(.@"Maze Race Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Cave 45 Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"East Dark World Bridge", ent_east_dark_world_bridge);
    r.setEnt(.@"Lake Hylia Island Mirror Spot", ent_lake_hylia_island_mirror_spot);
    r.setEnt(.@"Lake Hylia Central Island Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"East Dark World River Pier", ent_palace_of_darkness);
    r.setEnt(.@"Graveyard Ledge Mirror Spot", ent_kings_grave_mirror_spot);
    r.setEnt(.@"Bumper Cave Entrance Rock", ent_bumper_cave_entrance_rock);
    r.setEnt(.@"Bumper Cave Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Bat Cave Drop Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark World Hammer Peg Cave", ent_east_dark_world_bridge);
    r.setEnt(.@"Village of Outcasts Eastern Rocks", ent_village_of_outcasts_heavy_rock);
    r.setEnt(.@"Peg Area Rocks", ent_village_of_outcasts_heavy_rock);
    r.setEnt(.@"Village of Outcasts Pegs", ent_east_dark_world_bridge);
    r.setEnt(.@"Grassy Lawn Pegs", ent_east_dark_world_bridge);
    r.setEnt(.@"Bumper Cave Exit (Top)", ent_bumper_cave_exit_top);
    r.setEnt(.@"Bumper Cave Exit (Bottom)", ent_bumper_cave_exit_bottom);
    r.setEnt(.@"Skull Woods Final Section", ent_skull_woods_final_section);
    r.setEnt(.@"Misery Mire", ent_misery_mire);
    r.setEnt(.@"Desert Ledge (Northeast) Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Desert Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Desert Palace Stairs Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Desert Palace Entrance (North) Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Spectacle Rock Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Hookshot Cave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"East Death Mountain (Top) Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Mimic Cave Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Spiral Cave Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Fairy Ascension Mirror Spot", ent_fairy_ascension_mirror_spot);
    r.setEnt(.@"Isolated Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Superbunny Cave Exit (Bottom)", ent_old_man_cave_exit_west);
    r.setLoc(.@"Spike Cave", loc_spike_cave);
    r.setLoc(.@"Hookshot Cave - Top Right", ent_broken_bridge_west);
    r.setLoc(.@"Hookshot Cave - Top Left", ent_broken_bridge_west);
    r.setLoc(.@"Hookshot Cave - Bottom Right", loc_hookshot_cave_bottom_right);
    r.setLoc(.@"Hookshot Cave - Bottom Left", ent_broken_bridge_west);
    r.setEnt(.@"Floating Island Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Turtle Rock", ent_turtle_rock);
    r.setLoc(.@"Mimic Cave", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Sewers Door", ent_sewers_door);
    r.setEnt(.@"Sewers Back Door", ent_sewers_door);
    r.setLoc(.@"Eastern Palace - Big Chest", loc_eastern_palace_big_chest);
    r.setLoc(.@"Eastern Palace - Boss", loc_eastern_palace_boss);
    r.setLoc(.@"Eastern Palace - Prize", loc_eastern_palace_prize);
    r.forbid(.@"Eastern Palace - Boss", ourItem(.@"Big Key (Eastern Palace)"));
    r.forbid(.@"Eastern Palace - Big Chest", ourItem(.@"Big Key (Eastern Palace)"));
    r.setLoc(.@"Desert Palace - Big Chest", loc_desert_palace_big_chest);
    r.setLoc(.@"Desert Palace - Torch", ent_kings_grave);
    r.setEnt(.@"Desert Palace East Wing", ent_desert_palace_east_wing);
    r.setLoc(.@"Desert Palace - Prize", loc_desert_palace_prize);
    r.setLoc(.@"Desert Palace - Boss", loc_desert_palace_boss);
    r.forbid(.@"Desert Palace - Boss", ourItem(.@"Big Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Big Chest", ourItem(.@"Big Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Boss", ourItem(.@"Small Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Big Key Chest", ourItem(.@"Small Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Compass Chest", ourItem(.@"Small Key (Desert Palace)"));
    if (!r.keysanity) {
        r.addLoc(.@"Desert Palace - Prize", loc_desert_palace_prize_2, .and_);
    }
    r.setEnt(.@"Tower of Hera Small Key Door", ent_tower_of_hera_small_key_door);
    r.setEnt(.@"Tower of Hera Big Key Door", ent_tower_of_hera_big_key_door);
    r.setLoc(.@"Tower of Hera - Big Chest", ent_tower_of_hera_big_key_door);
    r.setLoc(.@"Tower of Hera - Big Key Chest", loc_tower_of_hera_big_key_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Tower of Hera - Big Key Chest", always_tower_of_hera_big_key_chest);
    }
    r.setLoc(.@"Tower of Hera - Boss", bossRule(.@"Tower of Hera - Boss"));
    r.setLoc(.@"Tower of Hera - Prize", bossRule(.@"Tower of Hera - Prize"));
    r.forbid(.@"Tower of Hera - Boss", ourItem(.@"Big Key (Tower of Hera)"));
    r.forbid(.@"Tower of Hera - Big Chest", ourItem(.@"Big Key (Tower of Hera)"));
    r.forbid(.@"Tower of Hera - Compass Chest", ourItem(.@"Big Key (Tower of Hera)"));
    r.setEnt(.@"Swamp Palace Moat", ent_swamp_palace_moat);
    r.addLoc(.@"Sunken Treasure", loc_sunken_treasure_2, .and_);
    r.setEnt(.@"Swamp Palace Small Key Door", ent_swamp_palace_small_key_door);
    r.setEnt(.@"Swamp Palace (Center)", ent_bat_cave_drop_ledge);
    r.setLoc(.@"Swamp Palace - Big Chest", loc_swamp_palace_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Swamp Palace - Big Chest", always_swamp_palace_big_chest);
    }
    r.setEnt(.@"Swamp Palace (North)", ent_broken_bridge_west);
    r.setLoc(.@"Swamp Palace - Boss", bossRule(.@"Swamp Palace - Boss"));
    r.setLoc(.@"Swamp Palace - Prize", bossRule(.@"Swamp Palace - Prize"));
    r.forbid(.@"Swamp Palace - Entrance", ourItem(.@"Big Key (Swamp Palace)"));
    r.setEnt(.@"Thieves Town Big Key Door", ent_thieves_town_big_key_door);
    r.setEnt(.@"Blind Fight", ent_blind_fight);
    r.setLoc(.@"Thieves' Town - Boss", bossRule(.@"Thieves' Town - Boss"));
    r.setLoc(.@"Thieves' Town - Prize", bossRule(.@"Thieves' Town - Prize"));
    r.setLoc(.@"Thieves' Town - Big Chest", loc_thieves_town_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Thieves' Town - Big Chest", always_thieves_town_big_chest);
    }
    r.setLoc(.@"Thieves' Town - Attic", ent_blind_fight);
    r.forbid(.@"Thieves' Town - Attic", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Big Chest", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Blind's Cell", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Boss", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Attic", ourItem(.@"Small Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Boss", ourItem(.@"Small Key (Thieves Town)"));
    r.setEnt(.@"Skull Woods First Section South Door", ent_skull_woods_first_section_south_door);
    r.setEnt(.@"Skull Woods First Section (Right) North Door", ent_skull_woods_first_section_south_door);
    r.setEnt(.@"Skull Woods First Section West Door", ent_skull_woods_first_section_west_door);
    r.setEnt(.@"Skull Woods First Section (Left) Door to Exit", ent_skull_woods_first_section_west_door);
    r.setLoc(.@"Skull Woods - Big Chest", loc_skull_woods_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Skull Woods - Big Chest", always_skull_woods_big_chest);
    }
    r.setEnt(.@"Skull Woods Torch Room", ent_skull_woods_torch_room);
    r.setLoc(.@"Skull Woods - Boss", bossRule(.@"Skull Woods - Boss"));
    r.setLoc(.@"Skull Woods - Prize", bossRule(.@"Skull Woods - Prize"));
    r.forbid(.@"Skull Woods - Boss", ourItem(.@"Small Key (Skull Woods)"));
    r.setEnt(.@"Ice Palace Entrance Room", ent_ice_palace_entrance_room);
    r.setLoc(.@"Ice Palace - Big Chest", loc_ice_palace_big_chest);
    r.setEnt(.@"Ice Palace (Kholdstare)", ent_ice_palace_kholdstare);
    r.setEnt(.@"Ice Palace (East)", ent_ice_palace_east);
    r.setEnt(.@"Ice Palace (East Top)", ent_ice_palace_east_top);
    r.setLoc(.@"Ice Palace - Boss", bossRule(.@"Ice Palace - Boss"));
    r.setLoc(.@"Ice Palace - Prize", bossRule(.@"Ice Palace - Prize"));
    r.forbid(.@"Ice Palace - Big Chest", ourItem(.@"Big Key (Ice Palace)"));
    r.forbid(.@"Ice Palace - Boss", ourItem(.@"Big Key (Ice Palace)"));
    r.setEnt(.@"Misery Mire Entrance Gap", ent_misery_mire_entrance_gap);
    r.setLoc(.@"Misery Mire - Big Chest", loc_misery_mire_big_chest);
    r.setLoc(.@"Misery Mire - Spike Chest", loc_misery_mire_spike_chest);
    r.setEnt(.@"Misery Mire Big Key Door", loc_misery_mire_big_chest);
    r.setLoc(.@"Misery Mire - Map Chest", loc_misery_mire_map_chest);
    r.setLoc(.@"Misery Mire - Main Lobby", loc_misery_mire_main_lobby);
    r.setEnt(.@"Misery Mire (West)", ent_misery_mire_west);
    r.setLoc(.@"Misery Mire - Compass Chest", loc_tower_of_hera_big_key_chest);
    r.setLoc(.@"Misery Mire - Big Key Chest", loc_tower_of_hera_big_key_chest);
    r.setEnt(.@"Misery Mire (Vitreous)", ent_misery_mire_vitreous);
    r.setLoc(.@"Misery Mire - Boss", bossRule(.@"Misery Mire - Boss"));
    r.setLoc(.@"Misery Mire - Prize", bossRule(.@"Misery Mire - Prize"));
    r.forbid(.@"Misery Mire - Big Chest", ourItem(.@"Big Key (Misery Mire)"));
    r.forbid(.@"Misery Mire - Boss", ourItem(.@"Big Key (Misery Mire)"));
    r.setEnt(.@"Turtle Rock Entrance Gap", ent_misery_mire_vitreous);
    r.setEnt(.@"Turtle Rock Entrance Gap Reverse", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Compass Chest", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Roller Room - Left", loc_turtle_rock_roller_room_left);
    r.setLoc(.@"Turtle Rock - Roller Room - Right", loc_turtle_rock_roller_room_left);
    r.setLoc(.@"Turtle Rock - Big Chest", loc_turtle_rock_big_chest);
    r.setEnt(.@"Turtle Rock (Big Chest) (North)", ent_turtle_rock_big_chest_north);
    r.setEnt(.@"Turtle Rock Big Key Door", ent_turtle_rock_big_key_door);
    r.setEnt(.@"Turtle Rock (Dark Room) (North)", ent_misery_mire_vitreous);
    r.setEnt(.@"Turtle Rock (Dark Room) (South)", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Bottom Left", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Bottom Right", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Top Left", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Top Right", loc_turtle_rock_eye_bridge_bottom_left);
    r.setEnt(.@"Turtle Rock (Trinexx)", ent_turtle_rock_trinexx);
    r.setLoc(.@"Turtle Rock - Boss", bossRule(.@"Turtle Rock - Boss"));
    r.setLoc(.@"Turtle Rock - Prize", bossRule(.@"Turtle Rock - Prize"));
    r.setEnt(.@"Palace of Darkness Bonk Wall", ent_palace_of_darkness_bonk_wall);
    r.setEnt(.@"Palace of Darkness Hammer Peg Drop", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Palace of Darkness Bridge Room", ent_palace_of_darkness_bridge_room);
    r.setEnt(.@"Palace of Darkness Big Key Door", ent_palace_of_darkness_big_key_door);
    r.setEnt(.@"Palace of Darkness (North)", ent_palace_of_darkness_north);
    r.setLoc(.@"Palace of Darkness - Big Chest", loc_palace_of_darkness_big_chest);
    r.setEnt(.@"Palace of Darkness Big Key Chest Staircase", ent_palace_of_darkness_big_key_chest_staircase);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Palace of Darkness - Big Key Chest", always_palace_of_darkness_big_key_chest);
    } else {
        r.forbid(.@"Palace of Darkness - Big Key Chest", ourItem(.@"Small Key (Palace of Darkness)"));
    }
    r.setEnt(.@"Palace of Darkness Spike Statue Room Door", ent_palace_of_darkness_spike_statue_room_door);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Palace of Darkness - Harmless Hellway", always_palace_of_darkness_big_key_chest);
    } else {
        r.forbid(.@"Palace of Darkness - Harmless Hellway", ourItem(.@"Small Key (Palace of Darkness)"));
    }
    r.setEnt(.@"Palace of Darkness Maze Door", ent_palace_of_darkness_maze_door);
    r.setLoc(.@"Palace of Darkness - Boss", bossRule(.@"Palace of Darkness - Boss"));
    r.setLoc(.@"Palace of Darkness - Prize", bossRule(.@"Palace of Darkness - Prize"));
    r.setLoc(.@"Ganons Tower - Bob's Torch", ent_kings_grave);
    r.setEnt(.@"Ganons Tower (Tile Room)", ent_misery_mire_vitreous);
    r.setEnt(.@"Ganons Tower (Hookshot Room)", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Ganons Tower (Map Room)", ent_ganons_tower_map_room);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Ganons Tower - Map Chest", always_ganons_tower_map_chest);
    }
    r.setEnt(.@"Ganons Tower (Double Switch Room)", ent_ganons_tower_double_switch_room);
    r.setEnt(.@"Ganons Tower (Firesnake Room)", ent_ganons_tower_firesnake_room);
    r.setLoc(.@"Ganons Tower - Firesnake Room", loc_ganons_tower_firesnake_room);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Top Left", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Top Right", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Bottom Left", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Bottom Right", loc_ganons_tower_randomizer_room_top_left);
    r.setEnt(.@"Ganons Tower (Tile Room) Key Door", ent_ganons_tower_tile_room_key_door);
    r.setLoc(.@"Ganons Tower - Compass Room - Top Left", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Top Right", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Bottom Left", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Bottom Right", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Big Chest", loc_ganons_tower_big_chest);
    r.setLoc(.@"Ganons Tower - Big Key Room - Left", loc_ganons_tower_big_key_room_left);
    r.setLoc(.@"Ganons Tower - Big Key Chest", loc_ganons_tower_big_key_room_left);
    r.setLoc(.@"Ganons Tower - Big Key Room - Right", loc_ganons_tower_big_key_room_left);
    r.setEnt(.@"Ganons Tower Big Key Door", ent_ganons_tower_big_key_door);
    r.setEnt(.@"Ganons Tower Torch Rooms", ent_ganons_tower_torch_rooms);
    r.setLoc(.@"Ganons Tower - Pre-Moldorm Chest", ent_ganons_tower_firesnake_room);
    r.setEnt(.@"Ganons Tower Moldorm Door", ent_ganons_tower_moldorm_door);
    r.setEnt(.@"Ganons Tower Moldorm Gap", ent_ganons_tower_moldorm_gap);
    r.setLoc(.@"Agahnim 2", bossRule(.@"Agahnim 2"));
    r.setEnt(.@"Pyramid Hole", ent_pyramid_hole);
    r.forbid(.@"Ganons Tower - Big Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Mini Helmasaur Room - Left", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Mini Helmasaur Room - Right", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Pre-Moldorm Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Validation Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.setLoc(.@"Ganon", loc_ganon);
    r.setEnt(.@"Ganon Drop", ent_ganon_drop);
    r.setEnt(.@"Ganons Tower", ent_old_man_cave_exit_west);
    if (r.swords == .swordless) {
        swordless_rules(r);
    }
    hand.set_trock_key_rules(r);
    r.setEnt(.@"Ganons Tower", ent_ganons_tower);
}

pub fn inverted_rules(r: *Rules) void {
    if (r.goal == .triforcehunt) {
        // for location in world.get_locations():: by hand in rules.zig
    }
    r.itemRule(.@"Ganon", item_ganon);
    // world.get_region('Inverted Links House', player).can_reach_private = lambda state: True: by hand in rules.zig
    // world.get_region('Inverted Links House', player).entrances[0].can_reach = lambda state: True: by hand in rules.zig
    // world.get_region('Inverted Dark Sanctuary', player).entrances[0].parent_region.can_reach_private = lambda state: True: by hand in rules.zig
    // old_rule_old_man = world.get_region('Old Man House', player).can_reach_private: by hand in rules.zig
    // world.get_region('Old Man House', player).can_reach_private = lambda state: state.can_reach('Old Man', 'Location', player) or old_rule_old_man(state): by hand in rules.zig
    // old_rule_castle_ledge = world.get_region('Hyrule Castle Ledge', player).can_reach_private: by hand in rules.zig
    // world.get_region('Hyrule Castle Ledge', player).can_reach_private = lambda state: state.has_Mirror(player) and state.has('Beat Agahnim 1', player) and state.can_reach_light_world(player) or old_rule_castle_ledge(state): by hand in rules.zig
    r.setEnt(.@"Ice Rod Cave", ent_palace_of_darkness);
    r.setLoc(.@"Maze Race", ent_palace_of_darkness);
    r.setEnt(.@"Mini Moldorm Cave", ent_palace_of_darkness);
    r.setEnt(.@"Light Hype Fairy", ent_palace_of_darkness);
    r.setEnt(.@"Potion Shop Pier", ent_potion_shop_pier);
    r.setEnt(.@"Light World Pier", ent_potion_shop_pier);
    r.setEnt(.@"Kings Grave", ent_kings_grave_2);
    r.setEnt(.@"Kings Grave Outer Rocks", ent_kings_grave_outer_rocks_2);
    r.setEnt(.@"Kings Grave Inner Rocks", ent_kings_grave_outer_rocks_2);
    r.setEnt(.@"Potion Shop Inner Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Potion Shop Outer Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Potion Shop Outer Rock", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Potion Shop Inner Rock", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Graveyard Cave Inner Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Graveyard Cave Outer Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Secret Passage Inner Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Secret Passage Outer Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Bonk Fairy (Light)", ent_bonk_fairy_light);
    r.addLoc(.@"Sunken Treasure", loc_sunken_treasure_3, .and_);
    r.setEnt(.@"Bat Cave Drop Ledge", ent_south_dark_world_bridge);
    r.setEnt(.@"Lumberjack Tree Tree", ent_lumberjack_tree_tree_2);
    r.setEnt(.@"Bonk Rock Cave", ent_bonk_fairy_light);
    r.setEnt(.@"Desert Palace Stairs", ent_desert_palace_stairs);
    r.setEnt(.@"Sanctuary Grave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"20 Rupee Cave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"50 Rupee Cave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Death Mountain Entrance Rock", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Bumper Cave Entrance Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Lake Hylia Central Island Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark Lake Hylia Central Island Teleporter", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Dark Desert Teleporter", ent_dark_desert_teleporter_2);
    r.setEnt(.@"East Dark World Teleporter", ent_east_hyrule_teleporter);
    r.setEnt(.@"South Dark World Teleporter", ent_east_hyrule_teleporter);
    r.setEnt(.@"West Dark World Teleporter", ent_kakariko_teleporter);
    r.setLoc(.@"Flute Spot", loc_flute_spot_2);
    r.setLoc(.@"Dark Blacksmith Ruins", loc_dark_blacksmith_ruins);
    r.setLoc(.@"Purple Chest", loc_purple_chest);
    r.setLoc(.@"Zora's Ledge", ent_potion_shop_pier);
    r.setEnt(.@"Waterfall of Wishing", ent_potion_shop_pier);
    r.setLoc(.@"Frog", loc_frog);
    r.setLoc(.@"Missing Smith", loc_missing_smith_2);
    r.setLoc(.@"Blacksmith", loc_dark_blacksmith_ruins);
    r.setLoc(.@"Magic Bat", loc_magic_bat_2);
    r.setLoc(.@"Sick Kid", loc_sick_kid);
    r.setLoc(.@"Mushroom", ent_palace_of_darkness);
    r.setEnt(.@"Bush Covered Lawn Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Bush Covered Lawn Inner Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Bush Covered Lawn Outer Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Bomb Hut Inner Bushes", ent_palace_of_darkness);
    r.setEnt(.@"Bomb Hut Outer Bushes", ent_palace_of_darkness);
    r.setEnt(.@"North Fairy Cave Drop", ent_palace_of_darkness);
    r.setEnt(.@"Lost Woods Hideout Drop", ent_palace_of_darkness);
    r.setLoc(.@"Library", ent_kings_grave);
    r.setLoc(.@"Potion Shop", loc_potion_shop_2);
    r.setEnt(.@"Desert Palace Entrance (North) Rocks", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Desert Ledge Return Rocks", ent_dark_lake_hylia_ledge_spike_cave);
    r.setEnt(.@"Checkerboard Cave", ent_dark_lake_hylia_ledge_spike_cave);
    r.setLoc(.@"Master Sword Pedestal", loc_master_sword_pedestal);
    r.setLoc(.@"Sahasrahla", loc_sahasrahla);
    r.setEnt(.@"Agahnim 1", ent_agahnim_1);
    r.setLoc(.@"Agahnim 1", bossRule(.@"Agahnim 1"));
    r.setLoc(.@"Castle Tower - Dark Maze", loc_castle_tower_dark_maze_2);
    r.setEnt(.@"Hyrule Castle Secret Entrance Drop", ent_palace_of_darkness);
    r.setEnt(.@"Old Man Cave Exit (West)", ent_old_man_cave_exit_west);
    r.setEnt(.@"Broken Bridge (West)", ent_broken_bridge_west_2);
    r.setEnt(.@"Broken Bridge (East)", ent_broken_bridge_west_2);
    r.setEnt(.@"Dark Death Mountain Teleporter (East Bottom)", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Fairy Ascension Rocks", ent_kings_grave_outer_rocks_2);
    r.setEnt(.@"Paradox Cave Push Block Reverse", ent_paradox_cave_push_block_reverse);
    r.setEnt(.@"Death Mountain (Top)", ent_south_dark_world_bridge);
    r.setEnt(.@"Dark Death Mountain Teleporter (East)", ent_dark_death_mountain_teleporter_east);
    r.setLoc(.@"Ether Tablet", loc_ether_tablet);
    r.setEnt(.@"East Death Mountain (Top)", ent_south_dark_world_bridge);
    r.setLoc(.@"Catfish", loc_catfish);
    r.setEnt(.@"Northeast Dark World Broken Bridge Pass", ent_northeast_dark_world_broken_bridge_pass_2);
    r.setEnt(.@"East Dark World Broken Bridge Pass", ent_east_dark_world_broken_bridge_pass_2);
    r.setEnt(.@"South Dark World Bridge", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Bonk Fairy (Dark)", ent_kings_grave);
    r.setEnt(.@"West Dark World Gap", ent_broken_bridge_west);
    r.setEnt(.@"Dark Lake Hylia Drop (East)", loc_zora_s_ledge);
    r.setLoc(.@"Bombos Tablet", loc_ether_tablet);
    r.setEnt(.@"Dark Lake Hylia Drop (South)", loc_zora_s_ledge);
    r.setEnt(.@"Dark Lake Hylia Ledge Pier", loc_zora_s_ledge);
    r.setEnt(.@"Dark Lake Hylia Ledge Spike Cave", ent_sanctuary_grave);
    r.setEnt(.@"Dark Lake Hylia Teleporter", ent_dark_lake_hylia_teleporter_2);
    r.setEnt(.@"Village of Outcasts Heavy Rock", ent_kings_grave_outer_rocks);
    r.setEnt(.@"East Dark World Bridge", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Lake Hylia Central Island Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Bumper Cave Entrance Rock", ent_sanctuary_grave);
    r.setEnt(.@"Bumper Cave Ledge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Hammer Peg Area Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark World Hammer Peg Cave", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Village of Outcasts Eastern Rocks", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Peg Area Rocks", ent_kings_grave_outer_rocks);
    r.setEnt(.@"Village of Outcasts Pegs", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Grassy Lawn Pegs", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Bumper Cave Exit (Top)", ent_bumper_cave_exit_top);
    r.setEnt(.@"Bumper Cave Exit (Bottom)", ent_bumper_cave_exit_bottom);
    r.setEnt(.@"Skull Woods Final Section", ent_skull_woods_final_section_2);
    r.setEnt(.@"Misery Mire", ent_misery_mire_2);
    r.setEnt(.@"Hookshot Cave", ent_sanctuary_grave);
    r.setEnt(.@"East Death Mountain Mirror Spot (Top)", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Death Mountain (Top) Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"East Death Mountain Mirror Spot (Bottom)", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark Death Mountain Ledge Mirror Spot (East)", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Dark Death Mountain Ledge Mirror Spot (West)", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Laser Bridge Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Superbunny Cave Exit (Bottom)", ent_old_man_cave_exit_west);
    r.setEnt(.@"Waterfall Stoop", loc_zora_s_ledge);
    r.setEnt(.@"Northeast Light World", loc_zora_s_ledge);
    r.setLoc(.@"Spike Cave", loc_spike_cave);
    r.setLoc(.@"Hookshot Cave - Top Right", ent_broken_bridge_west);
    r.setLoc(.@"Hookshot Cave - Top Left", ent_broken_bridge_west);
    r.setLoc(.@"Hookshot Cave - Bottom Right", loc_hookshot_cave_bottom_right);
    r.setLoc(.@"Hookshot Cave - Bottom Left", ent_broken_bridge_west);
    r.setEnt(.@"Floating Island Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Turtle Rock", ent_turtle_rock_2);
    r.setLoc(.@"Mimic Cave", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Post Aga Teleporter", ent_top_of_pyramid);
    r.setEnt(.@"Mire Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Desert Palace Stairs Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Death Mountain Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"East Dark World Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"West Dark World Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"South Dark World Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Northeast Dark World Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Potion Shop Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Shopping Mall Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Maze Race Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Desert Palace North Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Death Mountain (Top) Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Graveyard Cave Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Bomb Hut Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"Skull Woods Mirror Spot", ent_bumper_cave_entrance_mirror_spot);
    r.setEnt(.@"DDM Flute", ent_ddm_flute);
    r.setEnt(.@"NEDW Flute", ent_ddm_flute);
    r.setEnt(.@"WDW Flute", ent_ddm_flute);
    r.setEnt(.@"SDW Flute", ent_ddm_flute);
    r.setEnt(.@"EDW Flute", ent_ddm_flute);
    r.setEnt(.@"DLHL Flute", ent_ddm_flute);
    r.setEnt(.@"DD Flute", ent_ddm_flute);
    r.setEnt(.@"EDDM Flute", ent_ddm_flute);
    r.setEnt(.@"Dark Grassy Lawn Flute", ent_ddm_flute);
    r.setEnt(.@"Hammer Peg Area Flute", ent_ddm_flute);
    r.setEnt(.@"Sewers Door", ent_sewers_door);
    r.setEnt(.@"Sewers Back Door", ent_sewers_door);
    r.setLoc(.@"Eastern Palace - Big Chest", loc_eastern_palace_big_chest);
    r.setLoc(.@"Eastern Palace - Boss", loc_eastern_palace_boss);
    r.setLoc(.@"Eastern Palace - Prize", loc_eastern_palace_prize);
    r.forbid(.@"Eastern Palace - Boss", ourItem(.@"Big Key (Eastern Palace)"));
    r.forbid(.@"Eastern Palace - Big Chest", ourItem(.@"Big Key (Eastern Palace)"));
    r.setLoc(.@"Desert Palace - Big Chest", loc_desert_palace_big_chest);
    r.setLoc(.@"Desert Palace - Torch", ent_kings_grave);
    r.setEnt(.@"Desert Palace East Wing", ent_desert_palace_east_wing);
    r.setLoc(.@"Desert Palace - Prize", loc_desert_palace_prize);
    r.setLoc(.@"Desert Palace - Boss", loc_desert_palace_boss);
    r.forbid(.@"Desert Palace - Boss", ourItem(.@"Big Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Big Chest", ourItem(.@"Big Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Boss", ourItem(.@"Small Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Big Key Chest", ourItem(.@"Small Key (Desert Palace)"));
    r.forbid(.@"Desert Palace - Compass Chest", ourItem(.@"Small Key (Desert Palace)"));
    if (!r.keysanity) {
        r.addLoc(.@"Desert Palace - Prize", loc_desert_palace_prize_2, .and_);
    }
    r.setEnt(.@"Tower of Hera Small Key Door", ent_tower_of_hera_small_key_door);
    r.setEnt(.@"Tower of Hera Big Key Door", ent_tower_of_hera_big_key_door);
    r.setLoc(.@"Tower of Hera - Big Chest", ent_tower_of_hera_big_key_door);
    r.setLoc(.@"Tower of Hera - Big Key Chest", loc_tower_of_hera_big_key_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Tower of Hera - Big Key Chest", always_tower_of_hera_big_key_chest);
    }
    r.setLoc(.@"Tower of Hera - Boss", bossRule(.@"Tower of Hera - Boss"));
    r.setLoc(.@"Tower of Hera - Prize", bossRule(.@"Tower of Hera - Prize"));
    r.forbid(.@"Tower of Hera - Boss", ourItem(.@"Big Key (Tower of Hera)"));
    r.forbid(.@"Tower of Hera - Big Chest", ourItem(.@"Big Key (Tower of Hera)"));
    r.forbid(.@"Tower of Hera - Compass Chest", ourItem(.@"Big Key (Tower of Hera)"));
    r.setEnt(.@"Swamp Palace Moat", ent_swamp_palace_moat);
    r.addLoc(.@"Sunken Treasure", loc_sunken_treasure_2, .and_);
    r.setEnt(.@"Swamp Palace Small Key Door", ent_swamp_palace_small_key_door);
    r.setEnt(.@"Swamp Palace (Center)", ent_bat_cave_drop_ledge);
    r.setLoc(.@"Swamp Palace - Big Chest", loc_swamp_palace_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Swamp Palace - Big Chest", always_swamp_palace_big_chest);
    }
    r.setEnt(.@"Swamp Palace (North)", ent_broken_bridge_west);
    r.setLoc(.@"Swamp Palace - Boss", bossRule(.@"Swamp Palace - Boss"));
    r.setLoc(.@"Swamp Palace - Prize", bossRule(.@"Swamp Palace - Prize"));
    r.forbid(.@"Swamp Palace - Entrance", ourItem(.@"Big Key (Swamp Palace)"));
    r.setEnt(.@"Thieves Town Big Key Door", ent_thieves_town_big_key_door);
    r.setEnt(.@"Blind Fight", ent_blind_fight);
    r.setLoc(.@"Thieves' Town - Boss", bossRule(.@"Thieves' Town - Boss"));
    r.setLoc(.@"Thieves' Town - Prize", bossRule(.@"Thieves' Town - Prize"));
    r.setLoc(.@"Thieves' Town - Big Chest", loc_thieves_town_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Thieves' Town - Big Chest", always_thieves_town_big_chest);
    }
    r.setLoc(.@"Thieves' Town - Attic", ent_blind_fight);
    r.forbid(.@"Thieves' Town - Attic", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Big Chest", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Blind's Cell", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Boss", ourItem(.@"Big Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Attic", ourItem(.@"Small Key (Thieves Town)"));
    r.forbid(.@"Thieves' Town - Boss", ourItem(.@"Small Key (Thieves Town)"));
    r.setEnt(.@"Skull Woods First Section South Door", ent_skull_woods_first_section_south_door);
    r.setEnt(.@"Skull Woods First Section (Right) North Door", ent_skull_woods_first_section_south_door);
    r.setEnt(.@"Skull Woods First Section West Door", ent_skull_woods_first_section_west_door);
    r.setEnt(.@"Skull Woods First Section (Left) Door to Exit", ent_skull_woods_first_section_west_door);
    r.setLoc(.@"Skull Woods - Big Chest", loc_skull_woods_big_chest);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Skull Woods - Big Chest", always_skull_woods_big_chest);
    }
    r.setEnt(.@"Skull Woods Torch Room", ent_skull_woods_torch_room);
    r.setLoc(.@"Skull Woods - Boss", bossRule(.@"Skull Woods - Boss"));
    r.setLoc(.@"Skull Woods - Prize", bossRule(.@"Skull Woods - Prize"));
    r.forbid(.@"Skull Woods - Boss", ourItem(.@"Small Key (Skull Woods)"));
    r.setEnt(.@"Ice Palace Entrance Room", ent_ice_palace_entrance_room);
    r.setLoc(.@"Ice Palace - Big Chest", loc_ice_palace_big_chest);
    r.setEnt(.@"Ice Palace (Kholdstare)", ent_ice_palace_kholdstare);
    r.setEnt(.@"Ice Palace (East)", ent_ice_palace_east);
    r.setEnt(.@"Ice Palace (East Top)", ent_ice_palace_east_top);
    r.setLoc(.@"Ice Palace - Boss", bossRule(.@"Ice Palace - Boss"));
    r.setLoc(.@"Ice Palace - Prize", bossRule(.@"Ice Palace - Prize"));
    r.forbid(.@"Ice Palace - Big Chest", ourItem(.@"Big Key (Ice Palace)"));
    r.forbid(.@"Ice Palace - Boss", ourItem(.@"Big Key (Ice Palace)"));
    r.setEnt(.@"Misery Mire Entrance Gap", ent_misery_mire_entrance_gap);
    r.setLoc(.@"Misery Mire - Big Chest", loc_misery_mire_big_chest);
    r.setLoc(.@"Misery Mire - Spike Chest", loc_misery_mire_spike_chest);
    r.setEnt(.@"Misery Mire Big Key Door", loc_misery_mire_big_chest);
    r.setLoc(.@"Misery Mire - Map Chest", loc_misery_mire_map_chest);
    r.setLoc(.@"Misery Mire - Main Lobby", loc_misery_mire_main_lobby_2);
    r.setEnt(.@"Misery Mire (West)", ent_misery_mire_west);
    r.setLoc(.@"Misery Mire - Compass Chest", loc_tower_of_hera_big_key_chest);
    r.setLoc(.@"Misery Mire - Big Key Chest", loc_tower_of_hera_big_key_chest);
    r.setEnt(.@"Misery Mire (Vitreous)", ent_misery_mire_vitreous);
    r.setLoc(.@"Misery Mire - Boss", bossRule(.@"Misery Mire - Boss"));
    r.setLoc(.@"Misery Mire - Prize", bossRule(.@"Misery Mire - Prize"));
    r.forbid(.@"Misery Mire - Big Chest", ourItem(.@"Big Key (Misery Mire)"));
    r.forbid(.@"Misery Mire - Boss", ourItem(.@"Big Key (Misery Mire)"));
    r.setEnt(.@"Turtle Rock Entrance Gap", ent_misery_mire_vitreous);
    r.setEnt(.@"Turtle Rock Entrance Gap Reverse", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Compass Chest", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Roller Room - Left", loc_turtle_rock_roller_room_left);
    r.setLoc(.@"Turtle Rock - Roller Room - Right", loc_turtle_rock_roller_room_left);
    r.setLoc(.@"Turtle Rock - Big Chest", loc_turtle_rock_big_chest);
    r.setEnt(.@"Turtle Rock (Big Chest) (North)", ent_turtle_rock_big_chest_north);
    r.setEnt(.@"Turtle Rock Big Key Door", ent_turtle_rock_big_key_door);
    r.setEnt(.@"Turtle Rock (Dark Room) (North)", ent_misery_mire_vitreous);
    r.setEnt(.@"Turtle Rock (Dark Room) (South)", ent_misery_mire_vitreous);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Bottom Left", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Bottom Right", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Top Left", loc_turtle_rock_eye_bridge_bottom_left);
    r.setLoc(.@"Turtle Rock - Eye Bridge - Top Right", loc_turtle_rock_eye_bridge_bottom_left);
    r.setEnt(.@"Turtle Rock (Trinexx)", ent_turtle_rock_trinexx);
    r.setLoc(.@"Turtle Rock - Boss", bossRule(.@"Turtle Rock - Boss"));
    r.setLoc(.@"Turtle Rock - Prize", bossRule(.@"Turtle Rock - Prize"));
    r.setEnt(.@"Palace of Darkness Bonk Wall", ent_palace_of_darkness_bonk_wall);
    r.setEnt(.@"Palace of Darkness Hammer Peg Drop", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Palace of Darkness Bridge Room", ent_palace_of_darkness_bridge_room);
    r.setEnt(.@"Palace of Darkness Big Key Door", ent_palace_of_darkness_big_key_door);
    r.setEnt(.@"Palace of Darkness (North)", ent_palace_of_darkness_north);
    r.setLoc(.@"Palace of Darkness - Big Chest", loc_palace_of_darkness_big_chest);
    r.setEnt(.@"Palace of Darkness Big Key Chest Staircase", ent_palace_of_darkness_big_key_chest_staircase);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Palace of Darkness - Big Key Chest", always_palace_of_darkness_big_key_chest);
    } else {
        r.forbid(.@"Palace of Darkness - Big Key Chest", ourItem(.@"Small Key (Palace of Darkness)"));
    }
    r.setEnt(.@"Palace of Darkness Spike Statue Room Door", ent_palace_of_darkness_spike_statue_room_door);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Palace of Darkness - Harmless Hellway", always_palace_of_darkness_big_key_chest);
    } else {
        r.forbid(.@"Palace of Darkness - Harmless Hellway", ourItem(.@"Small Key (Palace of Darkness)"));
    }
    r.setEnt(.@"Palace of Darkness Maze Door", ent_palace_of_darkness_maze_door);
    r.setLoc(.@"Palace of Darkness - Boss", bossRule(.@"Palace of Darkness - Boss"));
    r.setLoc(.@"Palace of Darkness - Prize", bossRule(.@"Palace of Darkness - Prize"));
    r.setLoc(.@"Ganons Tower - Bob's Torch", ent_kings_grave);
    r.setEnt(.@"Ganons Tower (Tile Room)", ent_misery_mire_vitreous);
    r.setEnt(.@"Ganons Tower (Hookshot Room)", ent_bat_cave_drop_ledge);
    r.setEnt(.@"Ganons Tower (Map Room)", ent_ganons_tower_map_room);
    if (!(r.accessibility == .locations)) {
        r.alwaysAllow(.@"Ganons Tower - Map Chest", always_ganons_tower_map_chest);
    }
    r.setEnt(.@"Ganons Tower (Double Switch Room)", ent_ganons_tower_double_switch_room);
    r.setEnt(.@"Ganons Tower (Firesnake Room)", ent_ganons_tower_firesnake_room);
    r.setLoc(.@"Ganons Tower - Firesnake Room", loc_ganons_tower_firesnake_room_2);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Top Left", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Top Right", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Bottom Left", loc_ganons_tower_randomizer_room_top_left);
    r.setLoc(.@"Ganons Tower - Randomizer Room - Bottom Right", loc_ganons_tower_randomizer_room_top_left);
    r.setEnt(.@"Ganons Tower (Tile Room) Key Door", ent_ganons_tower_tile_room_key_door);
    r.setLoc(.@"Ganons Tower - Compass Room - Top Left", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Top Right", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Bottom Left", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Compass Room - Bottom Right", loc_ganons_tower_compass_room_top_left);
    r.setLoc(.@"Ganons Tower - Big Chest", loc_ganons_tower_big_chest);
    r.setLoc(.@"Ganons Tower - Big Key Room - Left", loc_ganons_tower_big_key_room_left);
    r.setLoc(.@"Ganons Tower - Big Key Chest", loc_ganons_tower_big_key_room_left);
    r.setLoc(.@"Ganons Tower - Big Key Room - Right", loc_ganons_tower_big_key_room_left);
    r.setEnt(.@"Ganons Tower Big Key Door", ent_ganons_tower_big_key_door);
    r.setEnt(.@"Ganons Tower Torch Rooms", ent_ganons_tower_torch_rooms);
    r.setLoc(.@"Ganons Tower - Pre-Moldorm Chest", ent_ganons_tower_firesnake_room);
    r.setEnt(.@"Ganons Tower Moldorm Door", ent_ganons_tower_moldorm_door);
    r.setEnt(.@"Ganons Tower Moldorm Gap", ent_ganons_tower_moldorm_gap);
    r.setLoc(.@"Agahnim 2", bossRule(.@"Agahnim 2"));
    r.setEnt(.@"Inverted Pyramid Hole", ent_pyramid_hole);
    r.forbid(.@"Ganons Tower - Big Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Mini Helmasaur Room - Left", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Mini Helmasaur Room - Right", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Pre-Moldorm Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.forbid(.@"Ganons Tower - Validation Chest", ourItem(.@"Big Key (Ganons Tower)"));
    r.setLoc(.@"Ganon", loc_ganon);
    r.setEnt(.@"Ganon Drop", ent_ganon_drop);
    r.setEnt(.@"Inverted Ganons Tower", ent_old_man_cave_exit_west);
    if (r.swords == .swordless) {
        swordless_rules(r);
    }
    hand.set_trock_key_rules(r);
    r.setEnt(.@"Inverted Ganons Tower", ent_ganons_tower);
}

pub fn no_glitches_rules(r: *Rules) void {
    if (!(r.mode == .inverted)) {
        r.setEnt(.@"Zoras River", ent_zoras_river);
        r.setEnt(.@"Lake Hylia Central Island Pier", loc_zora_s_ledge);
        r.setEnt(.@"Hobo Bridge", loc_zora_s_ledge);
        r.setEnt(.@"Dark Lake Hylia Drop (East)", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Dark Lake Hylia Teleporter", ent_dark_lake_hylia_teleporter_3);
        r.setEnt(.@"Dark Lake Hylia Ledge Drop", ent_dark_lake_hylia_drop_south);
        r.addEnt(.@"East Dark World River Pier", loc_zora_s_ledge, .and_);
    } else {
        r.setEnt(.@"Zoras River", ent_zoras_river_2);
        r.setEnt(.@"Lake Hylia Central Island Pier", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Lake Hylia Island Pier", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Lake Hylia Warp", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Northeast Light World Warp", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Hobo Bridge", ent_dark_lake_hylia_drop_south);
        r.setEnt(.@"Dark Lake Hylia Drop (East)", loc_zora_s_ledge);
        r.setEnt(.@"Dark Lake Hylia Teleporter", ent_dark_lake_hylia_teleporter_2);
        r.setEnt(.@"Dark Lake Hylia Ledge Drop", loc_zora_s_ledge);
        r.setEnt(.@"East Dark World Pier", loc_zora_s_ledge);
        r.setEnt(.@"East Dark World River Pier", loc_zora_s_ledge);
    }
    r.addEnt(.@"Ganons Tower (Hookshot Room)", ent_ganons_tower_hookshot_room, .and_);
    r.addEnt(.@"Ganons Tower (Double Switch Room)", ent_broken_bridge_west, .and_);
    r.addLoc(.@"Ganons Tower - DMs Room - Top Left", ent_broken_bridge_west, .and_);
    r.addLoc(.@"Ganons Tower - DMs Room - Top Right", ent_broken_bridge_west, .and_);
    r.addLoc(.@"Ganons Tower - DMs Room - Bottom Left", ent_broken_bridge_west, .and_);
    r.addLoc(.@"Ganons Tower - DMs Room - Bottom Right", ent_broken_bridge_west, .and_);
    r.setEnt(.@"Paradox Cave Push Block Reverse", ent_old_man_cave_exit_west);
    r.setEnt(.@"Paradox Cave Bomb Jump", ent_old_man_cave_exit_west);
    r.setEnt(.@"Skull Woods First Section Bomb Jump", ent_old_man_cave_exit_west);
    // def check_is_dark_world: by hand
    // def add_conditional_lamp: by hand
    r.addEnt(.@"Misery Mire (Vitreous)", lamp, .and_);
    r.addEnt(.@"Turtle Rock (Dark Room) (North)", lamp, .and_);
    r.addEnt(.@"Turtle Rock (Dark Room) (South)", lamp, .and_);
    r.addEnt(.@"Palace of Darkness Big Key Door", lamp, .and_);
    r.addEnt(.@"Palace of Darkness Maze Door", lamp, .and_);
    r.addLoc(.@"Palace of Darkness - Dark Basement - Left", lamp, .and_);
    r.addLoc(.@"Palace of Darkness - Dark Basement - Right", lamp, .and_);
    if (!(r.mode == .inverted)) {
        r.addEnt(.@"Agahnim 1", lamp, .and_);
        r.addLoc(.@"Castle Tower - Dark Maze", lamp, .and_);
    } else {
        r.addEnt(.@"Agahnim 1", lamp, .and_);
        r.addLoc(.@"Castle Tower - Dark Maze", lamp, .and_);
    }
    r.addLoc(.@"Old Man", lamp, .and_);
    r.addEnt(.@"Old Man Cave Exit (East)", lamp, .and_);
    r.addEnt(.@"Death Mountain Return Cave Exit (East)", lamp, .and_);
    r.addEnt(.@"Death Mountain Return Cave Exit (West)", lamp, .and_);
    r.addEnt(.@"Old Man House Front to Back", lamp, .and_);
    r.addEnt(.@"Old Man House Back to Front", lamp, .and_);
    r.addLoc(.@"Eastern Palace - Big Key Chest", lamp, .and_);
    r.addLoc(.@"Eastern Palace - Boss", lamp, .and_);
    r.addLoc(.@"Eastern Palace - Prize", lamp, .and_);
    if (!r.sewer_light_cone) {
        r.addLoc(.@"Sewers - Dark Cross", lamp, .and_);
        r.addEnt(.@"Sewers Back Door", lamp, .and_);
        r.addEnt(.@"Throne Room", lamp, .and_);
    }
}

pub fn open_rules(r: *Rules) void {
    r.forbid(.@"Hyrule Castle - Boomerang Chest", ourItem(.@"Small Key (Escape)"));
    r.forbid(.@"Hyrule Castle - Zelda's Chest", ourItem(.@"Small Key (Escape)"));
    r.setLoc(.@"Hyrule Castle - Boomerang Chest", ent_sewers_door);
    r.setLoc(.@"Hyrule Castle - Zelda's Chest", ent_sewers_door);
}

pub fn swordless_rules(r: *Rules) void {
    r.setEnt(.@"Agahnim 1", ent_agahnim_1_2);
    r.setLoc(.@"Ether Tablet", loc_ether_tablet_2);
    r.setEnt(.@"Skull Woods Torch Room", ent_skull_woods_torch_room_2);
    r.setEnt(.@"Ice Palace Entrance Room", ent_ice_palace_entrance_room_2);
    r.setLoc(.@"Ganon", loc_ganon_2);
    r.setEnt(.@"Ganon Drop", ent_bat_cave_drop_ledge);
    if (!(r.mode == .inverted)) {
        r.setEnt(.@"Agahnims Tower", ent_agahnims_tower_2);
        r.setEnt(.@"Turtle Rock", ent_turtle_rock_3);
        r.setEnt(.@"Misery Mire", ent_misery_mire_3);
        r.setLoc(.@"Bombos Tablet", loc_bombos_tablet_2);
    } else {
        r.setEnt(.@"Turtle Rock", ent_turtle_rock_4);
        r.setEnt(.@"Misery Mire", ent_misery_mire_4);
        r.setLoc(.@"Bombos Tablet", loc_ether_tablet_2);
    }
}

pub fn standard_rules(r: *Rules) void {
    r.addEnt(.@"Sewers Door", ent_sewers_door_2, .and_);
    r.setEnt(.@"Hyrule Castle Exit (East)", ent_hyrule_castle_exit_east);
    r.setEnt(.@"Hyrule Castle Exit (West)", ent_hyrule_castle_exit_east);
    r.addLoc(.@"Secret Passage", ent_sewers_door_2, .and_);
    r.addLoc(.@"Hyrule Castle - Map Chest", ent_sewers_door_2, .and_);
    // def uncle_item_rule: by hand
    // add_item_rule(world.get_location("Link's Uncle", player), uncle_item_rule): by hand in rules.zig
    r.setLoc(.@"Sewers - Dark Cross", ent_sewers_door_2);
    r.setLoc(.@"Hyrule Castle - Boomerang Chest", ent_sewers_door_2);
    r.setLoc(.@"Hyrule Castle - Zelda's Chest", ent_sewers_door_2);
}

/// The locations whose items the rules above ask after (item_name and
/// item_in_locations), so reachability is worked out again when they change.
pub const kWatched = [_]rules.ErLoc{
    .@"Tower of Hera - Big Key Chest",
    .@"Swamp Palace - Big Chest",
    .@"Thieves' Town - Big Chest",
    .@"Skull Woods - Big Chest",
    .@"Ice Palace - Spike Room",
    .@"Ice Palace - Big Key Chest",
    .@"Ice Palace - Map Chest",
    .@"Misery Mire - Compass Chest",
    .@"Misery Mire - Big Key Chest",
    .@"Palace of Darkness - Big Key Chest",
    .@"Palace of Darkness - Harmless Hellway",
    .@"Ganons Tower - Map Chest",
    .@"Ganons Tower - Randomizer Room - Top Left",
    .@"Ganons Tower - Randomizer Room - Top Right",
    .@"Ganons Tower - Randomizer Room - Bottom Left",
    .@"Ganons Tower - Randomizer Room - Bottom Right",
    .@"Ganons Tower - Firesnake Room",
    .@"Ganons Tower - Compass Room - Top Left",
    .@"Ganons Tower - Compass Room - Top Right",
    .@"Ganons Tower - Compass Room - Bottom Left",
    .@"Ganons Tower - Compass Room - Bottom Right",
};

// ------------------------------------------------------------ Bosses.py

pub fn ArmosKnightsDefeatRule(s: *const S) bool {
    return (s.hasBluntWeapon() or s.canShootArrows() or (s.has(.@"Cane of Somaria", 1) and s.canExtendMagic(10, false)) or (s.has(.@"Cane of Byrna", 1) and s.canExtendMagic(16, false)) or (s.has(.@"Ice Rod", 1) and s.canExtendMagic(32, false)) or (s.has(.@"Fire Rod", 1) and s.canExtendMagic(32, false)) or s.has(.@"Blue Boomerang", 1) or s.has(.@"Red Boomerang", 1));
}

pub fn LanmolasDefeatRule(s: *const S) bool {
    return (s.hasBluntWeapon() or s.has(.@"Fire Rod", 1) or s.has(.@"Ice Rod", 1) or s.has(.@"Cane of Somaria", 1) or s.has(.@"Cane of Byrna", 1) or s.canShootArrows());
}

pub fn MoldormDefeatRule(s: *const S) bool {
    return s.hasBluntWeapon();
}

pub fn HelmasaurKingDefeatRule(s: *const S) bool {
    return (s.hasSword() or s.canShootArrows());
}

pub fn ArrghusDefeatRule(s: *const S) bool {
    if (!s.has(.@"Hookshot", 1)) return false;
    if (s.hasBluntWeapon()) return true;
    return ((s.has(.@"Fire Rod", 1) and (s.canShootArrows() or s.canExtendMagic(12, false))) or (s.has(.@"Ice Rod", 1) and (s.canShootArrows() or s.canExtendMagic(16, false))));
}

pub fn MothulaDefeatRule(s: *const S) bool {
    return (s.hasBluntWeapon() or (s.has(.@"Fire Rod", 1) and s.canExtendMagic(10, false)) or (s.has(.@"Cane of Somaria", 1) and s.canExtendMagic(16, false)) or (s.has(.@"Cane of Byrna", 1) and s.canExtendMagic(16, false)) or s.canGetGoodBee());
}

pub fn BlindDefeatRule(s: *const S) bool {
    return (s.hasBluntWeapon() or s.has(.@"Cane of Somaria", 1) or s.has(.@"Cane of Byrna", 1));
}

pub fn KholdstareDefeatRule(s: *const S) bool {
    return ((s.has(.@"Fire Rod", 1) or (s.has(.@"Bombos", 1) and (s.hasSword() or s.r.swords == .swordless))) and (s.hasBluntWeapon() or (s.has(.@"Fire Rod", 1) and s.canExtendMagic(20, false)) or (s.has(.@"Fire Rod", 1) and s.has(.@"Bombos", 1) and s.r.swords == .swordless and s.canExtendMagic(16, false))));
}

pub fn VitreousDefeatRule(s: *const S) bool {
    return (s.canShootArrows() or s.hasBluntWeapon());
}

pub fn TrinexxDefeatRule(s: *const S) bool {
    if (!(s.has(.@"Fire Rod", 1) and s.has(.@"Ice Rod", 1))) return false;
    return (s.has(.@"Hammer", 1) or s.has(.@"Tempered Sword", 1) or s.has(.@"Golden Sword", 1) or (s.has(.@"Master Sword", 1) and s.canExtendMagic(16, false)) or (s.hasSword() and s.canExtendMagic(32, false)));
}

pub fn AgahnimDefeatRule(s: *const S) bool {
    return (s.hasSword() or s.has(.@"Hammer", 1) or s.has(.@"Bug Catching Net", 1));
}

// ---------------------------------------------------------- the lambdas

fn item_ganon(item: Item) bool {
    return (item == ourItem(.@"Triforce") and true);
}

fn ent_kings_grave(s: *const S) bool {
    return s.hasBoots();
}

fn ent_kings_grave_outer_rocks(s: *const S) bool {
    return s.canLiftHeavyRocks();
}

fn ent_kings_grave_mirror_spot(s: *const S) bool {
    return (s.hasPearl() and s.hasMirror());
}

fn loc_sunken_treasure(s: *const S) bool {
    return s.reachRegion(.@"Dam");
}

fn ent_bat_cave_drop_ledge(s: *const S) bool {
    return s.has(.@"Hammer", 1);
}

fn ent_lumberjack_tree_tree(s: *const S) bool {
    return (s.hasBoots() and s.has(.@"Beat Agahnim 1", 1));
}

fn ent_desert_palace_stairs(s: *const S) bool {
    return s.has(.@"Book of Mudora", 1);
}

fn ent_sanctuary_grave(s: *const S) bool {
    return s.canLiftRocks();
}

fn ent_bumper_cave_entrance_mirror_spot(s: *const S) bool {
    return s.hasMirror();
}

fn ent_flute_spot_1(s: *const S) bool {
    return s.has(.@"Ocarina", 1);
}

fn ent_dark_desert_teleporter(s: *const S) bool {
    return (s.has(.@"Ocarina", 1) and s.canLiftHeavyRocks());
}

fn ent_east_hyrule_teleporter(s: *const S) bool {
    return (s.has(.@"Hammer", 1) and s.canLiftRocks() and s.hasPearl());
}

fn ent_kakariko_teleporter(s: *const S) bool {
    return (((s.has(.@"Hammer", 1) and s.canLiftRocks()) or s.canLiftHeavyRocks()) and s.hasPearl());
}

fn loc_flute_spot(s: *const S) bool {
    return s.has(.@"Shovel", 1);
}

fn loc_dark_blacksmith_ruins(s: *const S) bool {
    return s.has(.@"Return Smith", 1);
}

fn loc_purple_chest(s: *const S) bool {
    return s.has(.@"Pick Up Purple Chest", 1);
}

fn loc_zora_s_ledge(s: *const S) bool {
    return s.has(.@"Flippers", 1);
}

fn loc_missing_smith(s: *const S) bool {
    return s.has(.@"Get Frog", 1);
}

fn loc_magic_bat(s: *const S) bool {
    return s.has(.@"Magic Powder", 1);
}

fn loc_sick_kid(s: *const S) bool {
    return s.hasBottle();
}

fn loc_potion_shop(s: *const S) bool {
    return s.has(.@"Mushroom", 1);
}

fn loc_master_sword_pedestal(s: *const S) bool {
    return (s.has(.@"Red Pendant", 1) and s.has(.@"Blue Pendant", 1) and s.has(.@"Green Pendant", 1));
}

fn loc_sahasrahla(s: *const S) bool {
    return s.has(.@"Green Pendant", 1);
}

fn ent_agahnims_tower(s: *const S) bool {
    return (s.has(.@"Cape", 1) or s.hasBeamSword() or s.has(.@"Beat Agahnim 1", 1));
}

fn ent_agahnim_1(s: *const S) bool {
    return (s.hasSword() and s.hasKey(.@"Small Key (Agahnims Tower)", 2));
}

fn loc_castle_tower_room_03(s: *const S) bool {
    return s.canKillMostThings(8);
}

fn loc_castle_tower_dark_maze(s: *const S) bool {
    return (s.canKillMostThings(8) and s.hasKey(.@"Small Key (Agahnims Tower)", 1));
}

fn ent_top_of_pyramid(s: *const S) bool {
    return s.has(.@"Beat Agahnim 1", 1);
}

fn ent_old_man_cave_exit_west(s: *const S) bool {
    _ = s;
    return false;
}

fn ent_broken_bridge_west(s: *const S) bool {
    return s.has(.@"Hookshot", 1);
}

fn ent_paradox_cave_push_block_reverse(s: *const S) bool {
    return s.has(.@"Mirror", 1);
}

fn ent_turtle_rock_teleporter(s: *const S) bool {
    return (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1));
}

fn loc_ether_tablet(s: *const S) bool {
    return (s.has(.@"Book of Mudora", 1) and s.hasBeamSword());
}

fn ent_northeast_dark_world_broken_bridge_pass(s: *const S) bool {
    return (s.hasPearl() and (s.canLiftRocks() or s.has(.@"Hammer", 1) or s.has(.@"Flippers", 1)));
}

fn ent_east_dark_world_broken_bridge_pass(s: *const S) bool {
    return (s.hasPearl() and (s.canLiftRocks() or s.has(.@"Hammer", 1)));
}

fn ent_south_dark_world_bridge(s: *const S) bool {
    return (s.has(.@"Hammer", 1) and s.hasPearl());
}

fn ent_bonk_fairy_dark(s: *const S) bool {
    return (s.hasPearl() and s.hasBoots());
}

fn ent_west_dark_world_gap(s: *const S) bool {
    return (s.hasPearl() and s.has(.@"Hookshot", 1));
}

fn ent_palace_of_darkness(s: *const S) bool {
    return s.hasPearl();
}

fn ent_dark_lake_hylia_drop_east(s: *const S) bool {
    return ((s.hasPearl() and s.has(.@"Flippers", 1)) or s.hasMirror());
}

fn loc_bombos_tablet(s: *const S) bool {
    return (s.has(.@"Book of Mudora", 1) and s.hasBeamSword() and s.hasMirror());
}

fn ent_dark_lake_hylia_drop_south(s: *const S) bool {
    return (s.hasPearl() and s.has(.@"Flippers", 1));
}

fn ent_dark_lake_hylia_ledge_spike_cave(s: *const S) bool {
    return (s.canLiftRocks() and s.hasPearl());
}

fn ent_dark_lake_hylia_teleporter(s: *const S) bool {
    return (s.hasPearl() and (s.has(.@"Hammer", 1) or s.canLiftRocks()));
}

fn ent_village_of_outcasts_heavy_rock(s: *const S) bool {
    return (s.hasPearl() and s.canLiftHeavyRocks());
}

fn ent_east_dark_world_bridge(s: *const S) bool {
    return (s.hasPearl() and s.has(.@"Hammer", 1));
}

fn ent_lake_hylia_island_mirror_spot(s: *const S) bool {
    return (s.hasPearl() and s.hasMirror() and s.has(.@"Flippers", 1));
}

fn ent_bumper_cave_entrance_rock(s: *const S) bool {
    return (s.hasPearl() and s.canLiftRocks());
}

fn ent_bumper_cave_exit_top(s: *const S) bool {
    return s.has(.@"Cape", 1);
}

fn ent_bumper_cave_exit_bottom(s: *const S) bool {
    return (s.has(.@"Cape", 1) or s.has(.@"Hookshot", 1));
}

fn ent_skull_woods_final_section(s: *const S) bool {
    return (s.has(.@"Fire Rod", 1) and s.hasPearl());
}

fn ent_misery_mire(s: *const S) bool {
    return (s.hasPearl() and s.hasSword() and s.hasMiseryMireMedallion());
}

fn ent_fairy_ascension_mirror_spot(s: *const S) bool {
    return (s.hasMirror() and s.hasPearl());
}

fn loc_spike_cave(s: *const S) bool {
    return (s.has(.@"Hammer", 1) and s.canLiftRocks() and ((s.has(.@"Cape", 1) and s.canExtendMagic(16, true)) or (s.has(.@"Cane of Byrna", 1) and (s.canExtendMagic(12, true) or (s.r.can_take_damage and (s.hasBoots() or s.hasHearts(4)))))));
}

fn loc_hookshot_cave_bottom_right(s: *const S) bool {
    return (s.has(.@"Hookshot", 1) or s.has(.@"Pegasus Boots", 1));
}

fn ent_turtle_rock(s: *const S) bool {
    return (s.hasPearl() and s.hasSword() and s.hasTurtleRockMedallion() and s.reachRegion(.@"Turtle Rock (Top)"));
}

fn ent_sewers_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Escape)", 1);
}

fn loc_eastern_palace_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Eastern Palace)", 1);
}

fn loc_eastern_palace_boss(s: *const S) bool {
    return (s.canShootArrows() and s.has(.@"Big Key (Eastern Palace)", 1) and s.canDefeatBossAt(.@"Eastern Palace - Boss"));
}

fn loc_eastern_palace_prize(s: *const S) bool {
    return (s.canShootArrows() and s.has(.@"Big Key (Eastern Palace)", 1) and s.canDefeatBossAt(.@"Eastern Palace - Prize"));
}

fn loc_desert_palace_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Desert Palace)", 1);
}

fn ent_desert_palace_east_wing(s: *const S) bool {
    return s.hasKey(.@"Small Key (Desert Palace)", 1);
}

fn loc_desert_palace_prize(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Desert Palace)", 1) and s.has(.@"Big Key (Desert Palace)", 1) and s.hasFireSource() and s.canDefeatBossAt(.@"Desert Palace - Prize"));
}

fn loc_desert_palace_boss(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Desert Palace)", 1) and s.has(.@"Big Key (Desert Palace)", 1) and s.hasFireSource() and s.canDefeatBossAt(.@"Desert Palace - Boss"));
}

fn loc_desert_palace_prize_2(s: *const S) bool {
    return s.reachRegion(.@"Desert Palace Main (Outer)");
}

fn ent_tower_of_hera_small_key_door(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Tower of Hera)", 1) or s.itemIs(.@"Tower of Hera - Big Key Chest", .@"Small Key (Tower of Hera)"));
}

fn ent_tower_of_hera_big_key_door(s: *const S) bool {
    return s.has(.@"Big Key (Tower of Hera)", 1);
}

fn loc_tower_of_hera_big_key_chest(s: *const S) bool {
    return s.hasFireSource();
}

fn always_tower_of_hera_big_key_chest(s: *const S, item: Item) bool {
    _ = s;
    return (item == ourItem(.@"Small Key (Tower of Hera)") and true);
}

fn ent_swamp_palace_moat(s: *const S) bool {
    return (s.has(.@"Flippers", 1) and s.has(.@"Open Floodgate", 1));
}

fn loc_sunken_treasure_2(s: *const S) bool {
    return s.has(.@"Open Floodgate", 1);
}

fn ent_swamp_palace_small_key_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Swamp Palace)", 1);
}

fn loc_swamp_palace_big_chest(s: *const S) bool {
    return (s.has(.@"Big Key (Swamp Palace)", 1) or s.itemIs(.@"Swamp Palace - Big Chest", .@"Big Key (Swamp Palace)"));
}

fn always_swamp_palace_big_chest(s: *const S, item: Item) bool {
    _ = s;
    return (item == ourItem(.@"Big Key (Swamp Palace)") and true);
}

fn ent_thieves_town_big_key_door(s: *const S) bool {
    return s.has(.@"Big Key (Thieves Town)", 1);
}

fn ent_blind_fight(s: *const S) bool {
    return s.hasKey(.@"Small Key (Thieves Town)", 1);
}

fn loc_thieves_town_big_chest(s: *const S) bool {
    return ((s.hasKey(.@"Small Key (Thieves Town)", 1) or s.itemIs(.@"Thieves' Town - Big Chest", .@"Small Key (Thieves Town)")) and s.has(.@"Hammer", 1));
}

fn always_thieves_town_big_chest(s: *const S, item: Item) bool {
    return (item == ourItem(.@"Small Key (Thieves Town)") and true and s.has(.@"Hammer", 1));
}

fn ent_skull_woods_first_section_south_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Skull Woods)", 1);
}

fn ent_skull_woods_first_section_west_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Skull Woods)", 2);
}

fn loc_skull_woods_big_chest(s: *const S) bool {
    return (s.has(.@"Big Key (Skull Woods)", 1) or s.itemIs(.@"Skull Woods - Big Chest", .@"Big Key (Skull Woods)"));
}

fn always_skull_woods_big_chest(s: *const S, item: Item) bool {
    _ = s;
    return (item == ourItem(.@"Big Key (Skull Woods)") and true);
}

fn ent_skull_woods_torch_room(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Skull Woods)", 3) and s.has(.@"Fire Rod", 1) and s.hasSword());
}

fn ent_ice_palace_entrance_room(s: *const S) bool {
    return s.canMeltThings();
}

fn loc_ice_palace_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Ice Palace)", 1);
}

fn ent_ice_palace_kholdstare(s: *const S) bool {
    return (s.canLiftRocks() and s.has(.@"Hammer", 1) and s.has(.@"Big Key (Ice Palace)", 1) and (s.hasKey(.@"Small Key (Ice Palace)", 2) or (s.has(.@"Cane of Somaria", 1) and s.hasKey(.@"Small Key (Ice Palace)", 1))));
}

fn ent_ice_palace_east(s: *const S) bool {
    return ((s.has(.@"Hookshot", 1) or (s.itemInAny(.@"Big Key (Ice Palace)", &.{ .@"Ice Palace - Spike Room", .@"Ice Palace - Big Key Chest", .@"Ice Palace - Map Chest" }) and s.hasKey(.@"Small Key (Ice Palace)", 1))) and (s.r.can_take_damage or s.has(.@"Hookshot", 1) or s.has(.@"Cape", 1) or s.has(.@"Cane of Byrna", 1)));
}

fn ent_ice_palace_east_top(s: *const S) bool {
    return (s.canLiftRocks() and s.has(.@"Hammer", 1));
}

fn ent_misery_mire_entrance_gap(s: *const S) bool {
    return ((s.hasBoots() or s.has(.@"Hookshot", 1)) and (s.hasSword() or s.has(.@"Fire Rod", 1) or s.has(.@"Ice Rod", 1) or s.has(.@"Hammer", 1) or s.has(.@"Cane of Somaria", 1) or s.canShootArrows()));
}

fn loc_misery_mire_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Misery Mire)", 1);
}

fn loc_misery_mire_spike_chest(s: *const S) bool {
    return ((s.r.can_take_damage and s.hasHearts(4)) or s.has(.@"Cane of Byrna", 1) or s.has(.@"Cape", 1));
}

fn loc_misery_mire_map_chest(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Misery Mire)", 1) or s.has(.@"Big Key (Misery Mire)", 1));
}

fn loc_misery_mire_main_lobby(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Misery Mire)", 1) or s.hasKey(.@"Big Key (Misery Mire)", 1));
}

fn ent_misery_mire_west(s: *const S) bool {
    return (if (((s.itemIs(.@"Misery Mire - Compass Chest", .@"Big Key (Misery Mire)")) or (s.itemIs(.@"Misery Mire - Big Key Chest", .@"Big Key (Misery Mire)")))) s.hasKey(.@"Small Key (Misery Mire)", 2) else s.hasKey(.@"Small Key (Misery Mire)", 3));
}

fn ent_misery_mire_vitreous(s: *const S) bool {
    return s.has(.@"Cane of Somaria", 1);
}

fn loc_turtle_rock_roller_room_left(s: *const S) bool {
    return (s.has(.@"Cane of Somaria", 1) and s.has(.@"Fire Rod", 1));
}

fn loc_turtle_rock_big_chest(s: *const S) bool {
    return (s.has(.@"Big Key (Turtle Rock)", 1) and (s.has(.@"Cane of Somaria", 1) or s.has(.@"Hookshot", 1)));
}

fn ent_turtle_rock_big_chest_north(s: *const S) bool {
    return (s.has(.@"Cane of Somaria", 1) or s.has(.@"Hookshot", 1));
}

fn ent_turtle_rock_big_key_door(s: *const S) bool {
    return s.has(.@"Big Key (Turtle Rock)", 1);
}

fn loc_turtle_rock_eye_bridge_bottom_left(s: *const S) bool {
    return (s.has(.@"Cane of Byrna", 1) or s.has(.@"Cape", 1) or s.has(.@"Mirror Shield", 1));
}

fn ent_turtle_rock_trinexx(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Turtle Rock)", 4) and s.has(.@"Big Key (Turtle Rock)", 1) and s.has(.@"Cane of Somaria", 1));
}

fn ent_palace_of_darkness_bonk_wall(s: *const S) bool {
    return s.canShootArrows();
}

fn ent_palace_of_darkness_bridge_room(s: *const S) bool {
    return s.hasKey(.@"Small Key (Palace of Darkness)", 1);
}

fn ent_palace_of_darkness_big_key_door(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Palace of Darkness)", 6) and s.has(.@"Big Key (Palace of Darkness)", 1) and s.canShootArrows() and s.has(.@"Hammer", 1));
}

fn ent_palace_of_darkness_north(s: *const S) bool {
    return s.hasKey(.@"Small Key (Palace of Darkness)", 4);
}

fn loc_palace_of_darkness_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Palace of Darkness)", 1);
}

fn ent_palace_of_darkness_big_key_chest_staircase(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Palace of Darkness)", 6) or ((s.itemIs(.@"Palace of Darkness - Big Key Chest", .@"Small Key (Palace of Darkness)")) and s.hasKey(.@"Small Key (Palace of Darkness)", 3)));
}

fn always_palace_of_darkness_big_key_chest(s: *const S, item: Item) bool {
    return (item == ourItem(.@"Small Key (Palace of Darkness)") and true and s.hasKey(.@"Small Key (Palace of Darkness)", 5));
}

fn ent_palace_of_darkness_spike_statue_room_door(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Palace of Darkness)", 6) or ((s.itemIs(.@"Palace of Darkness - Harmless Hellway", .@"Small Key (Palace of Darkness)")) and s.hasKey(.@"Small Key (Palace of Darkness)", 4)));
}

fn ent_palace_of_darkness_maze_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Palace of Darkness)", 6);
}

fn ent_ganons_tower_map_room(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Ganons Tower)", 4) or ((s.itemIs(.@"Ganons Tower - Map Chest", .@"Big Key (Ganons Tower)") or s.itemIs(.@"Ganons Tower - Map Chest", .@"Small Key (Ganons Tower)")) and s.hasKey(.@"Small Key (Ganons Tower)", 3)));
}

fn always_ganons_tower_map_chest(s: *const S, item: Item) bool {
    return (item == ourItem(.@"Small Key (Ganons Tower)") and true and s.hasKey(.@"Small Key (Ganons Tower)", 3));
}

fn ent_ganons_tower_double_switch_room(s: *const S) bool {
    return s.hasKey(.@"Small Key (Ganons Tower)", 2);
}

fn ent_ganons_tower_firesnake_room(s: *const S) bool {
    return s.hasKey(.@"Small Key (Ganons Tower)", 3);
}

fn loc_ganons_tower_firesnake_room(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Ganons Tower)", 3) or ((s.itemInAny(.@"Big Key (Ganons Tower)", &.{ .@"Ganons Tower - Randomizer Room - Top Left", .@"Ganons Tower - Randomizer Room - Top Right", .@"Ganons Tower - Randomizer Room - Bottom Left", .@"Ganons Tower - Randomizer Room - Bottom Right" }) or s.itemInAny(.@"Small Key (Ganons Tower)", &.{ .@"Ganons Tower - Firesnake Room" })) and s.hasKey(.@"Small Key (Ganons Tower)", 2)));
}

fn loc_ganons_tower_randomizer_room_top_left(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Ganons Tower)", 4) or (s.itemInAny(.@"Big Key (Ganons Tower)", &.{ .@"Ganons Tower - Randomizer Room - Top Left", .@"Ganons Tower - Randomizer Room - Top Right", .@"Ganons Tower - Randomizer Room - Bottom Left", .@"Ganons Tower - Randomizer Room - Bottom Right" }) and s.hasKey(.@"Small Key (Ganons Tower)", 3)));
}

fn ent_ganons_tower_tile_room_key_door(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Ganons Tower)", 3) and s.has(.@"Fire Rod", 1));
}

fn loc_ganons_tower_compass_room_top_left(s: *const S) bool {
    return (s.has(.@"Fire Rod", 1) and (s.hasKey(.@"Small Key (Ganons Tower)", 4) or (s.itemInAny(.@"Big Key (Ganons Tower)", &.{ .@"Ganons Tower - Compass Room - Top Left", .@"Ganons Tower - Compass Room - Top Right", .@"Ganons Tower - Compass Room - Bottom Left", .@"Ganons Tower - Compass Room - Bottom Right" }) and s.hasKey(.@"Small Key (Ganons Tower)", 3))));
}

fn loc_ganons_tower_big_chest(s: *const S) bool {
    return s.has(.@"Big Key (Ganons Tower)", 1);
}

fn loc_ganons_tower_big_key_room_left(s: *const S) bool {
    return s.canDefeatGtBoss(.bottom);
}

fn ent_ganons_tower_big_key_door(s: *const S) bool {
    return (s.has(.@"Big Key (Ganons Tower)", 1) and s.canShootArrows());
}

fn ent_ganons_tower_torch_rooms(s: *const S) bool {
    return (s.hasFireSource() and s.canDefeatGtBoss(.middle));
}

fn ent_ganons_tower_moldorm_door(s: *const S) bool {
    return s.hasKey(.@"Small Key (Ganons Tower)", 4);
}

fn ent_ganons_tower_moldorm_gap(s: *const S) bool {
    return (s.has(.@"Hookshot", 1) and s.canDefeatGtBoss(.top));
}

fn ent_pyramid_hole(s: *const S) bool {
    return s.has(.@"Beat Agahnim 2", 1);
}

fn loc_ganon(s: *const S) bool {
    return (s.hasBeamSword() and s.hasFireSource() and s.hasCrystals(s.r.crystals_needed_for_ganon) and (s.has(.@"Tempered Sword", 1) or s.has(.@"Golden Sword", 1) or (s.has(.@"Silver Arrows", 1) and s.canShootArrows()) or s.has(.@"Lamp", 1) or s.canExtendMagic(12, false)) and (if ((s.r.goal == .completionist and !(s.r.accessibility == .locations))) false else true) and (if ((s.r.goal == .ganonhunt and !s.has(.@"Triforce Piece", s.r.treasure_hunt_count))) false else true));
}

fn ent_ganon_drop(s: *const S) bool {
    return s.hasBeamSword();
}

fn ent_ganons_tower(s: *const S) bool {
    return s.hasCrystals(s.r.crystals_needed_for_gt);
}

fn ent_potion_shop_pier(s: *const S) bool {
    return (s.has(.@"Flippers", 1) and s.hasPearl());
}

fn ent_kings_grave_2(s: *const S) bool {
    return (s.hasBoots() and s.canLiftHeavyRocks() and s.hasPearl());
}

fn ent_kings_grave_outer_rocks_2(s: *const S) bool {
    return (s.canLiftHeavyRocks() and s.hasPearl());
}

fn ent_bonk_fairy_light(s: *const S) bool {
    return (s.hasBoots() and s.hasPearl());
}

fn loc_sunken_treasure_3(s: *const S) bool {
    return (s.reachRegion(.@"Light World") and s.has(.@"Open Floodgate", 1));
}

fn ent_lumberjack_tree_tree_2(s: *const S) bool {
    return (s.hasBoots() and s.hasPearl() and s.has(.@"Beat Agahnim 1", 1));
}

fn ent_dark_desert_teleporter_2(s: *const S) bool {
    return (s.canFlute() and s.canLiftHeavyRocks());
}

fn loc_flute_spot_2(s: *const S) bool {
    return (s.has(.@"Shovel", 1) and s.hasPearl());
}

fn loc_frog(s: *const S) bool {
    return ((s.canLiftHeavyRocks() and (s.hasPearl() or s.has(.@"Beat Agahnim 1", 1))) or (s.reachRegion(.@"Light World") and s.hasMirror()));
}

fn loc_missing_smith_2(s: *const S) bool {
    return (s.has(.@"Get Frog", 1) and s.reachRegion(.@"Blacksmiths Hut"));
}

fn loc_magic_bat_2(s: *const S) bool {
    return (s.has(.@"Magic Powder", 1) and s.hasPearl());
}

fn loc_potion_shop_2(s: *const S) bool {
    return (s.has(.@"Mushroom", 1) and s.reachRegion(.@"Potion Shop Area"));
}

fn loc_castle_tower_dark_maze_2(s: *const S) bool {
    return s.hasKey(.@"Small Key (Agahnims Tower)", 1);
}

fn ent_broken_bridge_west_2(s: *const S) bool {
    return (s.has(.@"Hookshot", 1) and s.hasPearl());
}

fn ent_dark_death_mountain_teleporter_east(s: *const S) bool {
    return (s.canLiftHeavyRocks() and s.has(.@"Hammer", 1) and s.hasPearl());
}

fn loc_catfish(s: *const S) bool {
    return (s.canLiftRocks() or (s.has(.@"Flippers", 1) and s.hasMirror() and s.hasPearl() and s.reachRegion(.@"Light World")));
}

fn ent_northeast_dark_world_broken_bridge_pass_2(s: *const S) bool {
    return ((s.canLiftRocks() or s.has(.@"Hammer", 1)) or s.has(.@"Flippers", 1));
}

fn ent_east_dark_world_broken_bridge_pass_2(s: *const S) bool {
    return (s.canLiftRocks() or s.has(.@"Hammer", 1));
}

fn ent_dark_lake_hylia_teleporter_2(s: *const S) bool {
    return (s.has(.@"Flippers", 1) and (s.has(.@"Hammer", 1) or s.canLiftRocks()));
}

fn ent_skull_woods_final_section_2(s: *const S) bool {
    return s.has(.@"Fire Rod", 1);
}

fn ent_misery_mire_2(s: *const S) bool {
    return (s.hasSword() and s.hasMiseryMireMedallion());
}

fn ent_turtle_rock_2(s: *const S) bool {
    return (s.hasSword() and s.hasTurtleRockMedallion() and s.reachRegion(.@"Turtle Rock (Top)"));
}

fn ent_ddm_flute(s: *const S) bool {
    return s.canFlute();
}

fn loc_misery_mire_main_lobby_2(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Misery Mire)", 2) or s.hasKey(.@"Big Key (Misery Mire)", 1));
}

fn loc_ganons_tower_firesnake_room_2(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Ganons Tower)", 3) or (s.itemInAny(.@"Big Key (Ganons Tower)", &.{ .@"Ganons Tower - Randomizer Room - Top Left", .@"Ganons Tower - Randomizer Room - Top Right", .@"Ganons Tower - Randomizer Room - Bottom Left", .@"Ganons Tower - Randomizer Room - Bottom Right" }) and s.hasKey(.@"Small Key (Ganons Tower)", 2)));
}

fn ent_zoras_river(s: *const S) bool {
    return (s.has(.@"Flippers", 1) or s.canLiftRocks());
}

fn ent_dark_lake_hylia_teleporter_3(s: *const S) bool {
    return (s.hasPearl() and s.has(.@"Flippers", 1) and (s.has(.@"Hammer", 1) or s.canLiftRocks()));
}

fn ent_zoras_river_2(s: *const S) bool {
    return (s.hasPearl() and (s.has(.@"Flippers", 1) or s.canLiftRocks()));
}

fn ent_ganons_tower_hookshot_room(s: *const S) bool {
    return (s.has(.@"Hookshot", 1) or s.hasBoots());
}

fn ent_agahnim_1_2(s: *const S) bool {
    return ((s.has(.@"Hammer", 1) or s.has(.@"Fire Rod", 1) or s.canShootArrows() or s.has(.@"Cane of Somaria", 1)) and s.hasKey(.@"Small Key (Agahnims Tower)", 2));
}

fn loc_ether_tablet_2(s: *const S) bool {
    return (s.has(.@"Book of Mudora", 1) and s.has(.@"Hammer", 1));
}

fn ent_skull_woods_torch_room_2(s: *const S) bool {
    return (s.hasKey(.@"Small Key (Skull Woods)", 3) and s.has(.@"Fire Rod", 1));
}

fn ent_ice_palace_entrance_room_2(s: *const S) bool {
    return (s.has(.@"Fire Rod", 1) or s.has(.@"Bombos", 1));
}

fn loc_ganon_2(s: *const S) bool {
    return (s.has(.@"Hammer", 1) and s.hasFireSource() and s.has(.@"Silver Arrows", 1) and s.canShootArrows() and s.hasCrystals(s.r.crystals_needed_for_ganon));
}

fn ent_agahnims_tower_2(s: *const S) bool {
    return (s.has(.@"Cape", 1) or s.has(.@"Hammer", 1) or s.has(.@"Beat Agahnim 1", 1));
}

fn ent_turtle_rock_3(s: *const S) bool {
    return (s.hasPearl() and s.hasTurtleRockMedallion() and s.reachRegion(.@"Turtle Rock (Top)"));
}

fn ent_misery_mire_3(s: *const S) bool {
    return (s.hasPearl() and s.hasMiseryMireMedallion());
}

fn loc_bombos_tablet_2(s: *const S) bool {
    return (s.has(.@"Book of Mudora", 1) and s.has(.@"Hammer", 1) and s.hasMirror());
}

fn ent_turtle_rock_4(s: *const S) bool {
    return (s.hasTurtleRockMedallion() and s.reachRegion(.@"Turtle Rock (Top)"));
}

fn ent_misery_mire_4(s: *const S) bool {
    return s.hasMiseryMireMedallion();
}

fn ent_sewers_door_2(s: *const S) bool {
    return s.canKillMostThings(5);
}

fn ent_hyrule_castle_exit_east(s: *const S) bool {
    return s.reachRegion(.@"Sanctuary");
}

