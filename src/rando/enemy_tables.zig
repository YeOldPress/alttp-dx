//! Enemizer's data tables, generated from the C# of the version alttpr.com
//! runs (github.com/cassidoxa/Enimizer, 6.1.0.180, WTFPL) by
//! other/rando-generators/enemizer_gen_tables.py. Don't edit by hand.
//!
//! - kSpriteReqs: SpriteRequirementCollection (SpriteRequirement.cs), what
//!   each sprite needs of a room's sprite set and where it may go.
//! - kRoomReqs: RoomGroupRequirementCollection (RoomRequirement.cs).
//! - kOverworldReqs: OverworldGroupRequirementCollection.
//! - The room and area lists of RoomConstants.cs and OverworldAreaConstants.cs.
//! - kPotRooms: PotListing.cs's roomList, every pot of a room and what's in them.
//! - kTilePatterns: the tile rooms' patterns, EnemizerCLI.Core/tiles/*.json.

pub const SpriteReq = struct {
    /// A sprite's type, or an overlord's plus 0x100 (DungeonSprite.SpriteId).
    id: u16,
    overlord: bool = false,
    boss: bool = false,
    do_not_randomize: bool = false,
    killable: bool = false,
    npc: bool = false,
    never_use_dungeon: bool = false,
    never_use_overworld: bool = false,
    cannot_have_key: bool = false,
    is_object: bool = false,
    absorbable: bool = false,
    water: bool = false,
    /// IsEnemySprite: on unless it's an NPC or an object.
    enemy: bool = true,
    /// The dungeon sprite groups (DungeonGroupId) it can be in, if only some.
    groups: []const u8 = &.{},
    /// The sheets each of a group's four subgroups must be, if only some.
    sub: [4][]const u8 = .{ &.{}, &.{}, &.{}, &.{} },
    excluded_rooms: []const u16 = &.{},
    dont_randomize_rooms: []const u16 = &.{},
    spawnable_rooms: []const u16 = &.{},
};

pub const GroupReq = struct {
    group: ?u8,
    sub: [4]?u8,
    /// Rooms (or overworld areas) that must use it.
    places: []const u16,
};

pub const kSpriteReqs = [_]SpriteReq{
    .{ .id = 0x0, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{17, 25} }, .excluded_rooms = &.{210, 268} }, // Raven
    .{ .id = 0x1, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{18}, &.{} }, .excluded_rooms = &.{210, 268} }, // Vulture
    .{ .id = 0x3, .never_use_dungeon = true, .never_use_overworld = true }, // Empty
    .{ .id = 0x4, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Pull Switch (Good)
    .{ .id = 0x6, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Pull Switch (Trap)
    .{ .id = 0x8, .killable = true, .sub = .{ &.{}, &.{}, &.{12, 24}, &.{} } }, // Octorok (One Way)
    .{ .id = 0x9, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{48}, &.{} } }, // Moldorm (Boss)
    .{ .id = 0xa, .killable = true, .sub = .{ &.{}, &.{}, &.{12}, &.{} } }, // Octorok (Four Way)
    .{ .id = 0xb, .sub = .{ &.{}, &.{}, &.{}, &.{21, 80} }, .excluded_rooms = &.{210, 268} }, // Chicken
    .{ .id = 0xd, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{17} }, .excluded_rooms = &.{268} }, // Buzzblob
    .{ .id = 0xe, .killable = true, .sub = .{ &.{22}, &.{}, &.{23}, &.{} } }, // Snapdragon
    .{ .id = 0xf, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{12}, &.{} }, .excluded_rooms = &.{210, 268} }, // Octoballoon
    .{ .id = 0x10, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{12}, &.{} } }, // Octoballoon Hatchlings
    .{ .id = 0x11, .killable = true, .sub = .{ &.{22}, &.{}, &.{}, &.{} } }, // Hinox
    .{ .id = 0x12, .killable = true, .sub = .{ &.{}, &.{}, &.{23}, &.{} } }, // Moblin
    .{ .id = 0x13, .killable = true, .sub = .{ &.{}, &.{30}, &.{}, &.{} } }, // Mini Helmasaur
    .{ .id = 0x14, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Gargoyle's Domain Gate
    .{ .id = 0x15, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} }, .excluded_rooms = &.{64, 210, 268} }, // Antifairy
    .{ .id = 0x16, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{76}, &.{} } }, // Sahasrahla / Aginah
    .{ .id = 0x17, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{17} }, .excluded_rooms = &.{268} }, // Bush Hoarder
    .{ .id = 0x18, .killable = true, .sub = .{ &.{}, &.{30}, &.{}, &.{} } }, // Mini Moldorm
    .{ .id = 0x19, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{14, 21} }, .excluded_rooms = &.{210, 268} }, // Poe
    .{ .id = 0x1a, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{77}, &.{}, &.{21} } }, // Dwarves
    .{ .id = 0x1b, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Arrow in wall?
    .{ .id = 0x1c, .do_not_randomize = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268, 63} }, // Statue
    .{ .id = 0x1d, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Weathervane
    .{ .id = 0x1e, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Crystal Switch
    .{ .id = 0x1f, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{81}, &.{}, &.{}, &.{} } }, // Bug-Catching Kid
    .{ .id = 0x20, .sub = .{ &.{}, &.{}, &.{37}, &.{} } }, // Sluggula
    .{ .id = 0x21, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{83} } }, // Push Switch
    .{ .id = 0x22, .killable = true, .sub = .{ &.{22}, &.{}, &.{}, &.{} } }, // Ropa
    .{ .id = 0x23, .killable = true, .cannot_have_key = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} }, .dont_randomize_rooms = &.{127} }, // Red Bari
    .{ .id = 0x24, .killable = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} }, .dont_randomize_rooms = &.{127} }, // Blue Bari
    .{ .id = 0x25, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{21}, &.{}, &.{}, &.{} } }, // Talking Tree
    .{ .id = 0x26, .sub = .{ &.{}, &.{30}, &.{}, &.{} } }, // Hardhat Beetle
    .{ .id = 0x27, .sub = .{ &.{}, &.{}, &.{}, &.{16} }, .excluded_rooms = &.{127, 268} }, // Deadrock
    .{ .id = 0x28, .do_not_randomize = true, .npc = true, .enemy = false }, // Storytellers
    .{ .id = 0x29, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{14, 79}, &.{}, &.{}, &.{} } }, // Blind Hideout attendant
    .{ .id = 0x2a, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Sweeping Lady
    .{ .id = 0x2b, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Multipurpose Sprite
    .{ .id = 0x2c, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{74}, &.{} } }, // Lumberjacks
    .{ .id = 0x2d, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Telepathic stones? (No idea what this actually is, likely unused)
    .{ .id = 0x2e, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Flute Boy's Notes
    .{ .id = 0x2f, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Race HP NPCs
    .{ .id = 0x30, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Person?
    .{ .id = 0x31, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{}, &.{}, &.{} } }, // Fortune Teller
    .{ .id = 0x32, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{79}, &.{}, &.{}, &.{} } }, // Angry Brothers
    .{ .id = 0x33, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Pull For Rupees Sprite
    .{ .id = 0x34, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Scared Girl 2
    .{ .id = 0x35, .do_not_randomize = true, .npc = true, .enemy = false }, // Innkeeper
    .{ .id = 0x36, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{76}, &.{} } }, // Witch
    .{ .id = 0x37, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Waterfall
    .{ .id = 0x38, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Arrow Target (Eye Statue in PoD)
    .{ .id = 0x39, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{17} } }, // Average Middle-Aged Man
    .{ .id = 0x3a, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{29} } }, // Half Magic Bat
    .{ .id = 0x3b, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Dash Item
    .{ .id = 0x3c, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Village Kid
    .{ .id = 0x3d, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Signs? Chicken lady also showed up / Scared ladies outside houses.
    .{ .id = 0x3e, .sub = .{ &.{}, &.{}, &.{}, &.{17} }, .excluded_rooms = &.{268} }, // Rock Hoarder
    .{ .id = 0x3f, .do_not_randomize = true, .npc = true, .never_use_dungeon = true, .never_use_overworld = true, .enemy = false }, // Tutorial Soldier
    .{ .id = 0x40, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{63} } }, // Lightning Lock
    .{ .id = 0x41, .killable = true, .sub = .{ &.{}, &.{13, 73}, &.{}, &.{} } }, // Blue Sword Soldier / Used by guards to detect player
    .{ .id = 0x42, .killable = true, .sub = .{ &.{}, &.{73}, &.{}, &.{} } }, // Green Sword Soldier
    .{ .id = 0x43, .killable = true, .sub = .{ &.{}, &.{13, 73}, &.{}, &.{} } }, // Red Spear Soldier
    .{ .id = 0x44, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Assault Sword Soldier
    .{ .id = 0x45, .killable = true, .sub = .{ &.{}, &.{13, 73}, &.{}, &.{} } }, // Green Spear Soldier
    .{ .id = 0x46, .killable = true, .sub = .{ &.{72}, &.{73}, &.{}, &.{} } }, // Blue Archer
    .{ .id = 0x47, .killable = true, .sub = .{ &.{72}, &.{73}, &.{}, &.{} } }, // Green Archer
    .{ .id = 0x48, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Red Javelin Soldier
    .{ .id = 0x49, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Red Javelin Soldier 2
    .{ .id = 0x4a, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Red Bomb Soldiers
    .{ .id = 0x4b, .killable = true, .sub = .{ &.{}, &.{73}, &.{19}, &.{} } }, // Green Soldier Recruits
    .{ .id = 0x4c, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{18}, &.{} }, .excluded_rooms = &.{268} }, // Geldman
    .{ .id = 0x4d, .sub = .{ &.{}, &.{}, &.{}, &.{17} } }, // Rabbit
    .{ .id = 0x4e, .killable = true, .sub = .{ &.{}, &.{44}, &.{}, &.{} } }, // Popo
    .{ .id = 0x4f, .killable = true, .sub = .{ &.{}, &.{44}, &.{}, &.{} } }, // Popo 2
    .{ .id = 0x50, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{46}, &.{} } }, // Cannon Balls
    .{ .id = 0x51, .killable = true, .sub = .{ &.{}, &.{}, &.{}, &.{16} }, .excluded_rooms = &.{268} }, // Armos
    .{ .id = 0x52, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{68} } }, // Giant Zora
    .{ .id = 0x53, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{29} } }, // Armos Knights (Boss)
    .{ .id = 0x54, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{49} } }, // Lanmolas (Boss)
    .{ .id = 0x55, .cannot_have_key = true, .water = true, .sub = .{ &.{}, &.{}, &.{12, 24}, &.{} } }, // Fireball Zora
    .{ .id = 0x56, .killable = true, .cannot_have_key = true, .water = true, .sub = .{ &.{}, &.{}, &.{12}, &.{68} } }, // Walking Zora
    .{ .id = 0x57, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{18}, &.{} } }, // Desert Palace Barriers
    .{ .id = 0x58, .killable = true, .sub = .{ &.{}, &.{}, &.{12}, &.{} } }, // Crab
    .{ .id = 0x59, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{55}, &.{54} } }, // Bird
    .{ .id = 0x5a, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{55}, &.{54} } }, // Squirrel
    .{ .id = 0x5b, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Spark (Left to Right)
    .{ .id = 0x5c, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Spark (Right to Left)
    .{ .id = 0x5d, .sub = .{ &.{}, &.{}, &.{39}, &.{} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Roller (vertical moving)
    .{ .id = 0x5e, .sub = .{ &.{}, &.{}, &.{39}, &.{} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Roller (vertical moving)
    .{ .id = 0x5f, .sub = .{ &.{}, &.{}, &.{39}, &.{} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Roller
    .{ .id = 0x60, .sub = .{ &.{}, &.{}, &.{39}, &.{} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Roller (horizontal moving)
    .{ .id = 0x61, .sub = .{ &.{}, &.{44}, &.{}, &.{} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Beamos
    .{ .id = 0x62, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{55}, &.{54} } }, // Master Sword
    .{ .id = 0x63, .killable = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Devalant (Non-shooter)
    .{ .id = 0x64, .killable = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Devalant (Shooter)
    .{ .id = 0x65, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{}, &.{}, &.{} } }, // Shooting Gallery Proprietor
    .{ .id = 0x66, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Moving Cannon Ball Shooters (Right)
    .{ .id = 0x67, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Moving Cannon Ball Shooters (Left)
    .{ .id = 0x68, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Moving Cannon Ball Shooters (Down)
    .{ .id = 0x69, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Moving Cannon Ball Shooters (Up)
    .{ .id = 0x6a, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Ball N' Chain Trooper
    .{ .id = 0x6b, .killable = true, .sub = .{ &.{70}, &.{73}, &.{}, &.{} } }, // Cannon Soldier
    .{ .id = 0x6c, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Mirror Portal
    .{ .id = 0x6d, .killable = true, .sub = .{ &.{}, &.{}, &.{28, 36}, &.{} } }, // Rat
    .{ .id = 0x6e, .killable = true, .sub = .{ &.{}, &.{}, &.{28, 36}, &.{} } }, // Rope
    .{ .id = 0x6f, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{28, 36}, &.{} } }, // Keese
    .{ .id = 0x71, .killable = true, .sub = .{ &.{47}, &.{}, &.{}, &.{} } }, // Leever
    .{ .id = 0x72, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{54} } }, // Activator for the ponds (where you throw in items)
    .{ .id = 0x73, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{71, 81}, &.{}, &.{}, &.{} } }, // Uncle / Priest
    .{ .id = 0x74, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Running Man
    .{ .id = 0x75, .do_not_randomize = true, .npc = true, .enemy = false, .groups = &.{6} }, // Bottle Salesman
    .{ .id = 0x76, .do_not_randomize = true, .npc = true, .enemy = false }, // Princess Zelda
    .{ .id = 0x78, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{77}, &.{74}, &.{} } }, // Village Elder
    .{ .id = 0x7a, .boss = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{85}, &.{26, 61}, &.{66}, &.{67} } }, // Agahnim
    .{ .id = 0x7b, .never_use_dungeon = true, .never_use_overworld = true }, // Agahnim Energy Ball
    .{ .id = 0x7c, .sub = .{ &.{31}, &.{}, &.{}, &.{} }, .excluded_rooms = &.{210, 268} }, // Floating Stalfos Head Sprite
    .{ .id = 0x7d, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} }, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Big Spike Trap
    .{ .id = 0x7e, .sub = .{ &.{31}, &.{}, &.{}, &.{} }, .dont_randomize_rooms = &.{181, 150} }, // Guruguru Bar (Clockwise)
    .{ .id = 0x7f, .sub = .{ &.{31}, &.{}, &.{}, &.{} }, .dont_randomize_rooms = &.{181, 150} }, // Guruguru Bar (Counter Clockwise)
    .{ .id = 0x80, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Winder
    .{ .id = 0x81, .cannot_have_key = true, .water = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} }, .excluded_rooms = &.{210, 268}, .dont_randomize_rooms = &.{40} }, // Water Tektite (Hover, Water Bug)
    .{ .id = 0x82, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Antifairy Circle
    .{ .id = 0x83, .killable = true, .sub = .{ &.{}, &.{}, &.{46}, &.{} }, .excluded_rooms = &.{268} }, // Green Eyegore/Mimic
    .{ .id = 0x84, .sub = .{ &.{}, &.{}, &.{46}, &.{} } }, // Red Eyegore/Mimic
    .{ .id = 0x86, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{42}, &.{} } }, // Kodongos
    .{ .id = 0x88, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{56}, &.{82} } }, // Mothula (Boss)
    .{ .id = 0x89, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{56}, &.{} } }, // Mothula's Beam
    .{ .id = 0x8a, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} }, .excluded_rooms = &.{40, 11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Spike Trap
    .{ .id = 0x8b, .killable = true, .sub = .{ &.{}, &.{}, &.{35}, &.{} } }, // Gibdo
    .{ .id = 0x8c, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{57}, &.{} } }, // Arrghus (Boss)
    .{ .id = 0x8d, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{57}, &.{} } }, // Arrghus spawn
    .{ .id = 0x8e, .sub = .{ &.{}, &.{}, &.{42}, &.{} }, .excluded_rooms = &.{268} }, // Terrorpin
    .{ .id = 0x8f, .sub = .{ &.{}, &.{32}, &.{}, &.{} } }, // Slime
    .{ .id = 0x90, .do_not_randomize = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{35}, &.{} }, .spawnable_rooms = &.{1, 2, 17, 33, 34, 50, 65, 66, 80, 81, 82, 96, 97, 98, 112, 113, 114, 128, 129, 130, 137, 153, 168, 169, 170, 184, 185, 186, 200, 201, 216, 217, 218, 51, 67, 83, 99, 115, 116, 117, 131, 132, 133, 7, 23, 39, 49, 119, 135, 167, 32, 48, 64, 176, 192, 208, 224, 9, 10, 11, 25, 26, 27, 42, 43, 58, 59, 74, 75, 90, 106, 6, 22, 38, 40, 52, 53, 54, 55, 56, 70, 84, 102, 118, 41, 57, 73, 86, 87, 88, 89, 103, 104, 68, 69, 100, 101, 171, 172, 187, 188, 203, 204, 219, 220, 14, 30, 31, 46, 62, 63, 78, 79, 94, 95, 110, 126, 127, 142, 158, 159, 174, 175, 190, 191, 206, 222, 144, 145, 146, 147, 151, 152, 160, 161, 162, 163, 177, 178, 179, 193, 194, 195, 209, 210, 4, 19, 20, 21, 35, 36, 164, 180, 181, 182, 183, 196, 197, 198, 199, 213, 214, 12, 13, 28, 29, 61, 76, 77, 91, 92, 93, 107, 108, 109, 123, 124, 125, 139, 140, 141, 149, 150, 155, 156, 157, 165, 166} }, // Wallmaster
    .{ .id = 0x91, .sub = .{ &.{}, &.{32}, &.{}, &.{} }, .excluded_rooms = &.{268} }, // Stalfos Knight
    .{ .id = 0x92, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{58}, &.{62} } }, // Helmasaur King
    .{ .id = 0x93, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Bumper
    .{ .id = 0x94, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .cannot_have_key = true, .water = true }, // Swimmers ('Evil')
    .{ .id = 0x95, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Eye Laser (Right)
    .{ .id = 0x96, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Eye Laser (Left)
    .{ .id = 0x97, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Eye Laser (Down)
    .{ .id = 0x98, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{82, 83} } }, // Eye Laser (Up)
    .{ .id = 0x99, .killable = true, .sub = .{ &.{}, &.{}, &.{38}, &.{} } }, // Pengator
    .{ .id = 0x9a, .cannot_have_key = true, .water = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} }, .excluded_rooms = &.{268}, .dont_randomize_rooms = &.{40} }, // Kyameron (Water Splash)
    .{ .id = 0x9b, .sub = .{ &.{}, &.{}, &.{37, 41}, &.{} } }, // Wizzrobe
    .{ .id = 0x9c, .do_not_randomize = true, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{32}, &.{}, &.{} } }, // Vermin Horizontal (Pirogusu)
    .{ .id = 0x9d, .do_not_randomize = true, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{32}, &.{}, &.{} } }, // Vermin Vertical (Pirogusu)
    .{ .id = 0x9e, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{78}, &.{} } }, // Ostrich (Haunted Grove)
    .{ .id = 0x9f, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Flute
    .{ .id = 0xa0, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{78}, &.{} } }, // Birds (Haunted Grove)
    .{ .id = 0xa1, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{38}, &.{} } }, // Freezor
    .{ .id = 0xa2, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{60}, &.{} } }, // Kholdstare (Boss)
    .{ .id = 0xa3, .boss = true, .do_not_randomize = true }, // Kholdstare's Shell
    .{ .id = 0xa4, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{60}, &.{} } }, // Falling Ice
    .{ .id = 0xa5, .killable = true, .sub = .{ &.{}, &.{}, &.{40}, &.{} } }, // Blue Zazak
    .{ .id = 0xa6, .killable = true, .sub = .{ &.{}, &.{}, &.{40}, &.{} } }, // Red Zazak
    .{ .id = 0xa7, .killable = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Stalfos
    .{ .id = 0xa8, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{27} }, .excluded_rooms = &.{210, 268} }, // Bomber Flying Creatures from Darkworld
    .{ .id = 0xa9, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{27} }, .excluded_rooms = &.{210, 268} }, // Bomber Flying Creatures from Darkworld
    .{ .id = 0xaa, .killable = true, .cannot_have_key = true, .sub = .{ &.{}, &.{}, &.{}, &.{27} } }, // Pikit
    .{ .id = 0xab, .do_not_randomize = true, .npc = true, .enemy = false }, // Maiden
    .{ .id = 0xac, .do_not_randomize = true, .cannot_have_key = true, .absorbable = true }, // Apple
    .{ .id = 0xad, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{70}, &.{73}, &.{28}, &.{} } }, // Lost Old Man
    .{ .id = 0xae, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Down Pipe
    .{ .id = 0xaf, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Up Pipe
    .{ .id = 0xb0, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Right Pip
    .{ .id = 0xb1, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Left Pipe
    .{ .id = 0xb2, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Good bee again?
    .{ .id = 0xb3, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Hylian Inscription
    .{ .id = 0xb4, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{21} } }, // Thief's chest (not the one that follows you, the one that you grab from the DW smithy house)
    .{ .id = 0xb5, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{77}, &.{}, &.{} } }, // Bomb Salesman
    .{ .id = 0xb6, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{25} } }, // Kiki
    .{ .id = 0xb7, .do_not_randomize = true, .npc = true, .enemy = false }, // Maiden following you in Blind Dungeon
    .{ .id = 0xb8, .sub = .{ &.{}, &.{44}, &.{}, &.{} } }, // Mimic
    .{ .id = 0xb9, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{}, &.{20} } }, // Feuding Friends on Death Mountain
    .{ .id = 0xba, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Whirlpool
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{}, &.{74}, &.{90} }, .spawnable_rooms = &.{255, 274, 287} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{77}, &.{74}, &.{90} }, .spawnable_rooms = &.{271, 272} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{77}, &.{74}, &.{90} }, .spawnable_rooms = &.{272} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{79}, &.{}, &.{74}, &.{90} }, .spawnable_rooms = &.{280} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{14}, &.{}, &.{}, &.{} }, .spawnable_rooms = &.{291, 292} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{14}, &.{}, &.{74}, &.{90} }, .spawnable_rooms = &.{291, 292} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{14}, &.{}, &.{74}, &.{80} }, .spawnable_rooms = &.{293} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbb, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{21}, &.{}, &.{}, &.{} }, .spawnable_rooms = &.{286} }, // Salesman / chestgame guy / 300 rupee giver guy / Chest game thief
    .{ .id = 0xbc, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{79}, &.{77}, &.{74}, &.{80} } }, // Drunk in the inn
    .{ .id = 0xbd, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{61} } }, // Vitreous (Large Eyeball)
    .{ .id = 0xbe, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{61} } }, // Vitreous (Small Eyeball)
    .{ .id = 0xbf, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{61} } }, // Vitreous' Lightning
    .{ .id = 0xc0, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{24}, &.{} } }, // Monster in Lake of Ill Omen / Quake Medallion
    .{ .id = 0xc1, .boss = true, .do_not_randomize = true, .sub = .{ &.{85}, &.{61}, &.{66}, &.{67} } }, // Agahnim teleporting Zelda to dark world
    .{ .id = 0xc2, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{16} } }, // Boulders
    .{ .id = 0xc3, .killable = true, .sub = .{ &.{}, &.{}, &.{40}, &.{} } }, // Gibo
    .{ .id = 0xc4, .cannot_have_key = true, .sub = .{ &.{14, 21}, &.{}, &.{}, &.{} } }, // Thief
    .{ .id = 0xc5, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Medusa
    .{ .id = 0xc6, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Four Way Fireball Spitters (spit when you use your sword)
    .{ .id = 0xc7, .sub = .{ &.{}, &.{}, &.{39}, &.{} } }, // Hokku-Bokku
    .{ .id = 0xc8, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{57}, &.{54} } }, // Big Fairy who heals you
    .{ .id = 0xc9, .killable = true, .sub = .{ &.{}, &.{}, &.{}, &.{16} } }, // Tektite
    .{ .id = 0xca, .sub = .{ &.{}, &.{}, &.{39}, &.{} } }, // Chain Chomp
    .{ .id = 0xcb, .boss = true, .do_not_randomize = true, .sub = .{ &.{64}, &.{}, &.{}, &.{63} } }, // Trinexx
    .{ .id = 0xcc, .boss = true, .do_not_randomize = true, .sub = .{ &.{64}, &.{}, &.{}, &.{63} } }, // Another part of trinexx
    .{ .id = 0xcd, .boss = true, .do_not_randomize = true, .sub = .{ &.{64}, &.{}, &.{}, &.{63} } }, // Yet another part of trinexx
    .{ .id = 0xce, .boss = true, .do_not_randomize = true, .sub = .{ &.{}, &.{44}, &.{59}, &.{} } }, // Blind The Thief (Boss)
    .{ .id = 0xcf, .cannot_have_key = true, .water = true, .sub = .{ &.{}, &.{}, &.{}, &.{25} } }, // Swamola
    .{ .id = 0xd0, .sub = .{ &.{}, &.{}, &.{}, &.{20} } }, // Lynel
    .{ .id = 0xd1, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Bunny Beam
    .{ .id = 0xd2, .do_not_randomize = true, .never_use_dungeon = true }, // Flopping fish
    .{ .id = 0xd3, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Stal
    .{ .id = 0xd4, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .excluded_rooms = &.{11, 22, 25, 30, 38, 39, 54, 63, 66, 64, 70, 73, 75, 78, 85, 87, 95, 101, 106, 116, 118, 125, 127, 131, 132, 133, 140, 141, 146, 149, 152, 155, 156, 157, 158, 160, 170, 175, 179, 186, 187, 188, 198, 203, 206, 208, 210, 213, 216, 220, 223, 228, 231, 238, 249, 253, 268} }, // Landmine
    .{ .id = 0xd5, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{}, &.{42}, &.{}, &.{} } }, // Digging Game Proprietor
    .{ .id = 0xd6, .boss = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{33}, &.{65}, &.{69}, &.{51} } }, // Ganon
    .{ .id = 0xd7, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Copy of Ganon, except invincible?
    .{ .id = 0xd8, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Heart
    .{ .id = 0xd9, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Green Rupee
    .{ .id = 0xda, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Blue Rupee
    .{ .id = 0xdb, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Red Rupee
    .{ .id = 0xdc, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Bomb Refill (1)
    .{ .id = 0xdd, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Bomb Refill (4)
    .{ .id = 0xde, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Bomb Refill (8)
    .{ .id = 0xdf, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Small Magic Refill
    .{ .id = 0xe0, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Full Magic Refill
    .{ .id = 0xe1, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Arrow Refill (5)
    .{ .id = 0xe2, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Arrow Refill (10)
    .{ .id = 0xe3, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Fairy
    .{ .id = 0xe4, .do_not_randomize = true, .never_use_overworld = true, .cannot_have_key = true, .absorbable = true }, // Key
    .{ .id = 0xe5, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Big Key
    .{ .id = 0xe6, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{27} } }, // Shield
    .{ .id = 0xe7, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{17} } }, // Mushroom
    .{ .id = 0xe8, .sub = .{ &.{}, &.{}, &.{}, &.{17} } }, // Fake Master Sword
    .{ .id = 0xe9, .do_not_randomize = true, .npc = true, .enemy = false, .sub = .{ &.{75}, &.{}, &.{}, &.{90} } }, // Magic Shop dude / His items, including the magic powder
    .{ .id = 0xea, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Heart Container
    .{ .id = 0xeb, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Heart Piece
    .{ .id = 0xec, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Bushes
    .{ .id = 0xed, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{39}, &.{} } }, // Cane Of Somaria Platform
    .{ .id = 0xee, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{93}, &.{}, &.{}, &.{} } }, // Mantle
    .{ .id = 0xef, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Cane of Somaria Platform (Unused)
    .{ .id = 0xf0, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Cane of Somaria Platform (Unused)
    .{ .id = 0xf1, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false }, // Cane of Somaria Platform (Unused)
    .{ .id = 0xf2, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .is_object = true, .enemy = false, .sub = .{ &.{}, &.{}, &.{18}, &.{} } }, // Medallion Tablet
    .{ .id = 0xf4, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .sub = .{ &.{}, &.{}, &.{}, &.{16} } }, // Falling Rocks (OW Overlord)
    .{ .id = 0x102, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{46}, &.{} } }, // Canon Balls (EP 4 Wall Canonballs)
    .{ .id = 0x103, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{46}, &.{} } }, // Canon Balls (EP Entry)
    .{ .id = 0x105, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Stalfos Head Trap
    .{ .id = 0x106, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{28, 36}, &.{} } }, // 'Bomb drop' (Ropes) trap
    .{ .id = 0x107, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Moving Floor
    .{ .id = 0x108, .overlord = true, .do_not_randomize = true, .sub = .{ &.{}, &.{32}, &.{}, &.{} } }, // 'Transformer' bunny beam
    .{ .id = 0x109, .overlord = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{35}, &.{} } }, // Wallmaster
    .{ .id = 0x10a, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{82} } }, // Floor Drop (Square)
    .{ .id = 0x10b, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{}, &.{82} } }, // Floor Drop (Path?)
    .{ .id = 0x110, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} } }, // 'Right Evil' Pirogusu spawner in Swamp (9C/9D is Pirogusu)
    .{ .id = 0x111, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} } }, // 'Left Evil' Pirogusu spawner in Swamp (9C/9D is Pirogusu)
    .{ .id = 0x112, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} } }, // 'Down Evil' Pirogusu spawner in Swamp (9C/9D is Pirogusu)
    .{ .id = 0x113, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{}, &.{34}, &.{} } }, // 'Up Evil' Pirogusu spawner in Swamp (9C/9D is Pirogusu)
    .{ .id = 0x114, .overlord = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{}, &.{82} } }, // Flying Floor Tile Trap
    .{ .id = 0x115, .overlord = true, .do_not_randomize = true, .sub = .{ &.{}, &.{}, &.{37, 41}, &.{} } }, // Wizzrobe Spawner
    .{ .id = 0x116, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{}, &.{32}, &.{}, &.{} } }, // Black spawn (Zoro) from bomb hole
    .{ .id = 0x117, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // 4 Skull Trap in PoD (Under pot)
    .{ .id = 0x118, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true, .sub = .{ &.{31}, &.{}, &.{}, &.{} } }, // Stalfos Spawn Trap (Busted on in EP)
    .{ .id = 0x119, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Armos Knights trigger?
    .{ .id = 0x11a, .overlord = true, .do_not_randomize = true, .never_use_dungeon = true, .never_use_overworld = true }, // Bomb drop (Bombs) trap
};

pub const kRoomReqs = [_]GroupReq{
    .{ .group = 1, .sub = .{ 70, 73, 28, 82 }, .places = &.{228, 240} },
    .{ .group = 5, .sub = .{ 75, 77, 74, 90 }, .places = &.{243, 265, 270, 271, 272, 273, 282, 284, 290} },
    .{ .group = null, .sub = .{ 75, null, null, null }, .places = &.{255, 274, 287} },
    .{ .group = null, .sub = .{ null, 77, null, 21 }, .places = &.{289} },
    .{ .group = 7, .sub = .{ 75, 77, 57, 54 }, .places = &.{8, 44, 276, 277} },
    .{ .group = 13, .sub = .{ 81, null, null, null }, .places = &.{85, 258, 260} },
    .{ .group = 14, .sub = .{ 71, 73, 76, 80 }, .places = &.{18, 261, 266} },
    .{ .group = null, .sub = .{ null, null, null, 80 }, .places = &.{264} },
    .{ .group = 15, .sub = .{ 79, 77, 74, 80 }, .places = &.{244, 245, 257, 259, 262, 280, 281} },
    .{ .group = 18, .sub = .{ 85, 61, 66, 67 }, .places = &.{32, 48} },
    .{ .group = 24, .sub = .{ 85, 26, 66, 67 }, .places = &.{13} },
    .{ .group = 34, .sub = .{ 33, 65, 69, 51 }, .places = &.{0} },
    .{ .group = 40, .sub = .{ 14, null, 74, 80 }, .places = &.{225, 256, 293, 292, 294} },
    .{ .group = null, .sub = .{ 14, 30, null, null }, .places = &.{291} },
    .{ .group = 23, .sub = .{ 64, null, null, 63 }, .places = &.{} },
    .{ .group = 9, .sub = .{ null, null, null, 29 }, .places = &.{227} },
    .{ .group = 11, .sub = .{ null, null, null, 61 }, .places = &.{} },
    .{ .group = 22, .sub = .{ null, null, null, 49 }, .places = &.{} },
    .{ .group = 22, .sub = .{ null, null, 60, null }, .places = &.{} },
    .{ .group = 21, .sub = .{ null, null, 58, 62 }, .places = &.{} },
    .{ .group = 28, .sub = .{ null, null, 38, 82 }, .places = &.{14, 126, 142, 158, 190} },
    .{ .group = 12, .sub = .{ null, null, 48, null }, .places = &.{} },
    .{ .group = 26, .sub = .{ null, null, 56, null }, .places = &.{} },
    .{ .group = 20, .sub = .{ null, null, 57, null }, .places = &.{} },
    .{ .group = 32, .sub = .{ null, 44, 59, null }, .places = &.{} },
    .{ .group = 3, .sub = .{ 93, null, null, null }, .places = &.{81} },
    .{ .group = 42, .sub = .{ 21, null, null, null }, .places = &.{286} },
    .{ .group = 10, .sub = .{ 47, null, 46, null }, .places = &.{92, 117, 185, 217} },
    .{ .group = null, .sub = .{ null, null, 34, null }, .places = &.{54, 70, 102, 118} },
    .{ .group = null, .sub = .{ null, 32, null, null }, .places = &.{62, 159} },
    .{ .group = null, .sub = .{ 31, null, null, null }, .places = &.{127} },
    .{ .group = null, .sub = .{ null, null, 35, null }, .places = &.{57, 73, 86, 87, 104, 141} },
    .{ .group = 37, .sub = .{ 31, null, 39, 82 }, .places = &.{36, 180, 181, 198, 199, 214} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{23, 42, 68, 76, 86, 88, 89, 103, 104, 126, 139, 235, 251} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{23, 42, 76, 89, 103, 104, 126, 139, 235, 251} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{11, 19, 27, 30, 42, 43, 49, 61, 62, 91, 107, 119, 135, 139, 145, 146, 155, 157, 161, 171, 182, 191, 193, 196, 239} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{11, 19, 27, 30, 42, 43, 49, 53, 62, 91, 107, 119, 135, 139, 145, 146, 155, 157, 161, 171, 182, 191, 193, 196, 239} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{19, 35, 150, 165, 195, 197, 213} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{19, 35, 150, 165, 197, 213} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{26, 38, 43, 64, 74, 87, 107, 123} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{38, 43, 64, 74, 87, 107, 123, 206} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{2, 88, 100, 140, 267} },
    .{ .group = null, .sub = .{ null, null, null, 82 }, .places = &.{26, 61, 68, 86, 94, 124, 149, 195} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{4, 63, 206} },
    .{ .group = null, .sub = .{ null, null, null, 83 }, .places = &.{53, 55, 118} },
    .{ .group = null, .sub = .{ null, null, 34, null }, .places = &.{40} },
    .{ .group = null, .sub = .{ null, null, 37, null }, .places = &.{151} },
};

pub const kOverworldReqs = [_]GroupReq{
    .{ .group = 7, .sub = .{ null, null, 74, null }, .places = &.{2} },
    .{ .group = 16, .sub = .{ null, null, 18, 16 }, .places = &.{3, 147} },
    .{ .group = 7, .sub = .{ null, null, null, 17 }, .places = &.{10, 154} },
    .{ .group = 4, .sub = .{ null, null, null, null }, .places = &.{15, 159} },
    .{ .group = 3, .sub = .{ null, null, null, 14 }, .places = &.{20, 164} },
    .{ .group = 1, .sub = .{ null, null, 76, 63 }, .places = &.{27, 171} },
    .{ .group = 6, .sub = .{ null, null, null, null }, .places = &.{34, 40, 178, 184} },
    .{ .group = 8, .sub = .{ null, null, 18, null }, .places = &.{48, 192} },
    .{ .group = 10, .sub = .{ null, null, null, null }, .places = &.{58, 202} },
    .{ .group = 22, .sub = .{ null, null, 24, null }, .places = &.{79, 223} },
    .{ .group = 21, .sub = .{ 21, null, null, 21 }, .places = &.{98, 242} },
    .{ .group = 27, .sub = .{ null, 42, null, null }, .places = &.{104, 248} },
    .{ .group = 13, .sub = .{ null, null, 76, null }, .places = &.{22, 166} },
    .{ .group = 29, .sub = .{ null, 77, null, 21 }, .places = &.{105, 249} },
    .{ .group = 15, .sub = .{ null, null, 78, null }, .places = &.{42, 186} },
    .{ .group = 17, .sub = .{ null, null, null, 76 }, .places = &.{106, 250} },
    .{ .group = 12, .sub = .{ null, null, 55, 54 }, .places = &.{128, 272} },
    .{ .group = 14, .sub = .{ null, null, 12, 68 }, .places = &.{129, 273} },
    .{ .group = 26, .sub = .{ 15, null, null, null }, .places = &.{146} },
    .{ .group = 23, .sub = .{ null, null, null, 25 }, .places = &.{94, 238} },
};

/// RoomIdConstants.NeedKillable_doors: rooms whose doors open once everything's dead.
pub const kShutterRooms = [_]u16{ 184, 11, 27, 75, 36, 182, 40, 46, 62, 110, 49, 135, 68, 69, 83, 117, 133, 93, 107, 109, 123, 125, 141, 165, 113, 168, 216, 176, 224, 178, 210, 239, 268, 291 };
/// RoomIdConstants.WaterRoom.
pub const kWaterRooms = [_]u16{ 22, 40, 52, 54, 56, 70, 102 };
/// RoomIdConstants.DontRandomizeRooms.
pub const kDontRandomizeRooms = [_]u16{ 0, 1, 3, 13, 20, 32, 48, 127 };
/// RoomIdConstants.BossRooms.
pub const kBossRooms = [_]u16{ 200, 51, 108, 7, 77, 90, 6, 41, 172, 222, 144, 164, 32, 13, 0 };
/// OverworldAreaConstants.DoNotRandomizeAreas.
pub const kDontRandomizeAreas = [_]u16{ 0x1, 0x4, 0x6, 0x8, 0x9, 0xb, 0xc, 0xd, 0xe, 0x19, 0x1c, 0x1f, 0x20, 0x21, 0x23, 0x24, 0x26, 0x27, 0x31, 0x36, 0x38, 0x39, 0x3d, 0x3e, 0x41, 0x44, 0x46, 0x48, 0x49, 0x4b, 0x4c, 0x4d, 0x4e, 0x59, 0x5c, 0x5f, 0x60, 0x61, 0x63, 0x64, 0x66, 0x67, 0x71, 0x76, 0x78, 0x79, 0x7d, 0x7e, 0x2a, 0x6a, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89, 0x8a, 0x8b, 0x8c, 0x8d, 0x8e, 0x8f, 0xba, 0xfa, 0x91, 0x94, 0x96, 0x98, 0x99, 0x9b, 0x9c, 0x9e, 0xa9, 0xac, 0xaf, 0xb0, 0xb1, 0xb3, 0xb4, 0xb6, 0xb7, 0xc1, 0xc6, 0xc8, 0x112, 0x113, 0x114, 0x115, 0x116, 0x117, 0x119, 0x120 };

pub const Pot = struct {
    /// The pot's place, the two bytes of its entry in the room's secrets list.
    x: u8,
    y: u8,
    /// 0 anything can go there, 1 kept for a key, 2 for a switch, 3 for a hole.
    reserved: u8 = 0,
};

pub const PotRoom = struct {
    room: u16,
    pots: []const Pot,
    /// What the room's pots hold, Enemizer's secret ids (0x80 a hole, 0x88 a switch).
    items: []const u8,
};

pub const kPotRooms = [_]PotRoom{
    .{ .room = 4, .pots = &.{ .{ .x = 0xa2, .y = 0x19 }, .{ .x = 0x98, .y = 0x19 }, .{ .x = 0x98, .y = 0x16 }, .{ .x = 0xa2, .y = 0x16 }, .{ .x = 0xf0, .y = 0x13 }, .{ .x = 0xcc, .y = 0x13 } }, .items = &.{ 0x0a, 0x0a } },
    .{ .room = 9, .pots = &.{ .{ .x = 0x0c, .y = 0x04 }, .{ .x = 0x30, .y = 0x04 }, .{ .x = 0x0c, .y = 0x0c } }, .items = &.{ 0x01, 0x0b, 0x88 } },
    .{ .room = 10, .pots = &.{ .{ .x = 0xcc, .y = 0x0b }, .{ .x = 0x9c, .y = 0x11 }, .{ .x = 0x60, .y = 0x08 }, .{ .x = 0x64, .y = 0x07 }, .{ .x = 0xa0, .y = 0x11 }, .{ .x = 0x68, .y = 0x08 }, .{ .x = 0x64, .y = 0x09 } }, .items = &.{ 0x0b, 0x0b, 0x88 } },
    .{ .room = 17, .pots = &.{ .{ .x = 0x98, .y = 0x13 }, .{ .x = 0x98, .y = 0x0f }, .{ .x = 0x90, .y = 0x0f }, .{ .x = 0x0a, .y = 0x0f }, .{ .x = 0x90, .y = 0x13 }, .{ .x = 0xa0, .y = 0x13 } }, .items = &.{ 0x0b, 0x0b, 0x0b, 0x0b } },
    .{ .room = 21, .pots = &.{ .{ .x = 0x60, .y = 0x04 }, .{ .x = 0x64, .y = 0x04 }, .{ .x = 0x68, .y = 0x04 }, .{ .x = 0x6c, .y = 0x04 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x0c, .y = 0x06 }, .{ .x = 0x10, .y = 0x06 }, .{ .x = 0x14, .y = 0x06 }, .{ .x = 0x46, .y = 0x0b } }, .items = &.{ 0x01, 0x07, 0x09, 0x09, 0x0a, 0x0b, 0x0c, 0x0c, 0x0d } },
    .{ .room = 22, .pots = &.{ .{ .x = 0xbc, .y = 0x03 }, .{ .x = 0xc0, .y = 0x03 }, .{ .x = 0xbc, .y = 0x04 }, .{ .x = 0xc0, .y = 0x04 }, .{ .x = 0xbc, .y = 0x05 }, .{ .x = 0xc0, .y = 0x05 }, .{ .x = 0xbc, .y = 0x06 }, .{ .x = 0xc0, .y = 0x06 }, .{ .x = 0xf0, .y = 0x13 } }, .items = &.{ 0x08, 0x09, 0x09, 0x0a, 0x0a, 0x0b, 0x0b, 0x0c, 0x0c } },
    .{ .room = 26, .pots = &.{ .{ .x = 0xe8, .y = 0x13 }, .{ .x = 0xd4, .y = 0x13 }, .{ .x = 0x1c, .y = 0x05 }, .{ .x = 0x20, .y = 0x05 }, .{ .x = 0x1c, .y = 0x1b }, .{ .x = 0x20, .y = 0x1b } }, .items = &.{ 0x0a, 0x0a, 0x0a, 0x0a } },
    .{ .room = 33, .pots = &.{ .{ .x = 0x64, .y = 0x1c }, .{ .x = 0xa8, .y = 0x18 }, .{ .x = 0x30, .y = 0x1c }, .{ .x = 0x52, .y = 0x1c }, .{ .x = 0xa0, .y = 0x14 }, .{ .x = 0x68, .y = 0x1c } }, .items = &.{ 0x0b, 0x0c, 0x0c } },
    .{ .room = 35, .pots = &.{ .{ .x = 0x56, .y = 0x1a }, .{ .x = 0x5a, .y = 0x1a }, .{ .x = 0x5e, .y = 0x1a }, .{ .x = 0x62, .y = 0x1a }, .{ .x = 0x66, .y = 0x1a } }, .items = &.{ 0x01, 0x0a, 0x0b } },
    .{ .room = 36, .pots = &.{ .{ .x = 0x0c, .y = 0x04 }, .{ .x = 0x30, .y = 0x04 }, .{ .x = 0x0c, .y = 0x0c }, .{ .x = 0x30, .y = 0x0c } }, .items = &.{ 0x01, 0x0b, 0x0c, 0x07 } },
    .{ .room = 38, .pots = &.{ .{ .x = 0x1c, .y = 0x04 }, .{ .x = 0x0c, .y = 0x08 }, .{ .x = 0x96, .y = 0x13, .reserved = 2 }, .{ .x = 0x16, .y = 0x1a, .reserved = 2 }, .{ .x = 0xdc, .y = 0x1a } }, .items = &.{ 0x07, 0x09, 0x0a, 0x0c, 0x88 } },
    .{ .room = 39, .pots = &.{ .{ .x = 0xd6, .y = 0x13 }, .{ .x = 0xd6, .y = 0x14 }, .{ .x = 0xa6, .y = 0x14 }, .{ .x = 0xd6, .y = 0x15 }, .{ .x = 0x28, .y = 0x1c }, .{ .x = 0x2c, .y = 0x1c }, .{ .x = 0x50, .y = 0x1c }, .{ .x = 0x54, .y = 0x1c }, .{ .x = 0x66, .y = 0x11 }, .{ .x = 0x62, .y = 0x11 }, .{ .x = 0x6a, .y = 0x11 }, .{ .x = 0xa6, .y = 0x15 }, .{ .x = 0xa6, .y = 0x13 }, .{ .x = 0x5c, .y = 0x0c }, .{ .x = 0xa0, .y = 0x0c } }, .items = &.{ 0x01, 0x01, 0x0a, 0x0b, 0x07, 0x07 } },
    .{ .room = 43, .pots = &.{ .{ .x = 0x10, .y = 0x05, .reserved = 2 }, .{ .x = 0x2c, .y = 0x05, .reserved = 2 }, .{ .x = 0x10, .y = 0x06, .reserved = 2 }, .{ .x = 0x2c, .y = 0x06, .reserved = 2 }, .{ .x = 0x10, .y = 0x07, .reserved = 2 }, .{ .x = 0x2c, .y = 0x07, .reserved = 2 }, .{ .x = 0x92, .y = 0x15 }, .{ .x = 0xaa, .y = 0x15 }, .{ .x = 0x92, .y = 0x16 }, .{ .x = 0xaa, .y = 0x16 } }, .items = &.{ 0x09, 0x09, 0x0a, 0x0a, 0x0a, 0x0a, 0x0b, 0x0b, 0x0b, 0x88 } },
    .{ .room = 47, .pots = &.{ .{ .x = 0x1c, .y = 0x07 }, .{ .x = 0x20, .y = 0x07 }, .{ .x = 0x1c, .y = 0x09 }, .{ .x = 0x20, .y = 0x09 }, .{ .x = 0xac, .y = 0x13 }, .{ .x = 0xb4, .y = 0x13 }, .{ .x = 0x68, .y = 0x1b }, .{ .x = 0x68, .y = 0x1c } }, .items = &.{ 0x07, 0x07, 0x07, 0x07, 0x0b, 0x0b, 0x0b, 0x0b } },
    .{ .room = 53, .pots = &.{ .{ .x = 0x3c, .y = 0x06, .reserved = 1 }, .{ .x = 0x14, .y = 0x08 }, .{ .x = 0x18, .y = 0x08 }, .{ .x = 0x1c, .y = 0x08 }, .{ .x = 0x20, .y = 0x08 }, .{ .x = 0x24, .y = 0x08 }, .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x4c, .y = 0x17, .reserved = 1 }, .{ .x = 0x58, .y = 0x17, .reserved = 1 }, .{ .x = 0x64, .y = 0x1b, .reserved = 1 }, .{ .x = 0xf2, .y = 0x1c, .reserved = 1 }, .{ .x = 0xf0, .y = 0x16, .reserved = 1 }, .{ .x = 0x4c, .y = 0x1c, .reserved = 1 } }, .items = &.{ 0x07, 0x07, 0x07, 0x07, 0x07, 0x08, 0x0b } },
    .{ .room = 54, .pots = &.{ .{ .x = 0x6c, .y = 0x04 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x0a, .y = 0x10 }, .{ .x = 0x72, .y = 0x10 } }, .items = &.{ 0x08, 0x0a, 0x0b } },
    .{ .room = 55, .pots = &.{ .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x3c, .y = 0x06 } }, .items = &.{ 0x08 } },
    .{ .room = 56, .pots = &.{ .{ .x = 0xa4, .y = 0x0c }, .{ .x = 0xa4, .y = 0x0d }, .{ .x = 0xa4, .y = 0x12 }, .{ .x = 0xa4, .y = 0x13 } }, .items = &.{ 0x08, 0x07, 0x0a, 0x0a } },
    .{ .room = 57, .pots = &.{ .{ .x = 0x0c, .y = 0x14 }, .{ .x = 0x64, .y = 0x16 }, .{ .x = 0x64, .y = 0x1a }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x09, 0x09, 0x0b, 0x0c } },
    .{ .room = 60, .pots = &.{ .{ .x = 0x18, .y = 0x08 }, .{ .x = 0x40, .y = 0x0c }, .{ .x = 0x14, .y = 0x0e }, .{ .x = 0x44, .y = 0x12 }, .{ .x = 0x60, .y = 0x13 }, .{ .x = 0x40, .y = 0x14 }, .{ .x = 0x40, .y = 0x1a } }, .items = &.{ 0x01, 0x07, 0x07, 0x07, 0x07, 0x0b, 0x0c } },
    .{ .room = 61, .pots = &.{ .{ .x = 0x4c, .y = 0x0c }, .{ .x = 0x70, .y = 0x0c }, .{ .x = 0x18, .y = 0x16 }, .{ .x = 0x28, .y = 0x16 }, .{ .x = 0x20, .y = 0x18 }, .{ .x = 0x14, .y = 0x1a }, .{ .x = 0x24, .y = 0x1a } }, .items = &.{ 0x09, 0x07, 0x0a, 0x0a, 0x0b, 0x0b, 0x0d } },
    .{ .room = 62, .pots = &.{ .{ .x = 0x60, .y = 0x06 }, .{ .x = 0x64, .y = 0x06 }, .{ .x = 0x58, .y = 0x0a }, .{ .x = 0x5c, .y = 0x0a } }, .items = &.{ 0x0a, 0x0b, 0x0c, 0x0c } },
    .{ .room = 63, .pots = &.{ .{ .x = 0x0c, .y = 0x19 }, .{ .x = 0x14, .y = 0x19 }, .{ .x = 0x0c, .y = 0x1a }, .{ .x = 0x14, .y = 0x1a }, .{ .x = 0x0c, .y = 0x1b }, .{ .x = 0x14, .y = 0x1b }, .{ .x = 0x1c, .y = 0x17 } }, .items = &.{ 0x01, 0x01, 0x08, 0x0a, 0x0a, 0x0b, 0x88 } },
    .{ .room = 65, .pots = &.{ .{ .x = 0x64, .y = 0x0a }, .{ .x = 0x34, .y = 0x0f }, .{ .x = 0x34, .y = 0x10 }, .{ .x = 0x94, .y = 0x16 } }, .items = &.{ 0x01, 0x0b, 0x0c, 0x0c } },
    .{ .room = 67, .pots = &.{ .{ .x = 0x70, .y = 0x1c, .reserved = 1 }, .{ .x = 0x4c, .y = 0x1c, .reserved = 1 }, .{ .x = 0x4c, .y = 0x14, .reserved = 1 }, .{ .x = 0x42, .y = 0x04 }, .{ .x = 0x4e, .y = 0x04 }, .{ .x = 0x42, .y = 0x09 }, .{ .x = 0x4e, .y = 0x09 }, .{ .x = 0x70, .y = 0x14, .reserved = 1 } }, .items = &.{ 0x08, 0x09, 0x0b, 0x0b, 0x0c } },
    .{ .room = 69, .pots = &.{ .{ .x = 0x0c, .y = 0x04 }, .{ .x = 0x6c, .y = 0x0b }, .{ .x = 0x30, .y = 0x0c }, .{ .x = 0xdc, .y = 0x10 }, .{ .x = 0xec, .y = 0x10 } }, .items = &.{ 0x09, 0x09, 0x0b, 0x0b, 0x0c } },
    .{ .room = 73, .pots = &.{ .{ .x = 0x9c, .y = 0x1b }, .{ .x = 0xac, .y = 0x18 }, .{ .x = 0xac, .y = 0x17 }, .{ .x = 0x90, .y = 0x14 }, .{ .x = 0x68, .y = 0x0f }, .{ .x = 0x68, .y = 0x10 }, .{ .x = 0x90, .y = 0x13 }, .{ .x = 0xac, .y = 0x14 }, .{ .x = 0x90, .y = 0x1b }, .{ .x = 0xac, .y = 0x1c }, .{ .x = 0xa0, .y = 0x1b } }, .items = &.{ 0x0b, 0x0b, 0x0c, 0x0c, 0x0c, 0x0c } },
    .{ .room = 78, .pots = &.{ .{ .x = 0x30, .y = 0x0a, .reserved = 2 }, .{ .x = 0x8c, .y = 0x0b, .reserved = 2 }, .{ .x = 0x1c, .y = 0x0c, .reserved = 2 }, .{ .x = 0x70, .y = 0x0c } }, .items = &.{ 0x88, 0x0b, 0x0c } },
    .{ .room = 83, .pots = &.{ .{ .x = 0x5c, .y = 0x0b }, .{ .x = 0x60, .y = 0x0b }, .{ .x = 0x64, .y = 0x0b }, .{ .x = 0x68, .y = 0x0b } }, .items = &.{ 0x08, 0x0b, 0x0b, 0x0c } },
    .{ .room = 84, .pots = &.{ .{ .x = 0xba, .y = 0x19 }, .{ .x = 0xba, .y = 0x1a }, .{ .x = 0xba, .y = 0x1b }, .{ .x = 0xba, .y = 0x1c } }, .items = &.{ 0x07, 0x0b, 0x0b, 0x0b } },
    .{ .room = 86, .pots = &.{ .{ .x = 0x64, .y = 0x06, .reserved = 1 }, .{ .x = 0x60, .y = 0x0a, .reserved = 1 }, .{ .x = 0x5c, .y = 0x0a, .reserved = 1 }, .{ .x = 0x30, .y = 0x14, .reserved = 1 }, .{ .x = 0x14, .y = 0x06 }, .{ .x = 0x28, .y = 0x06 }, .{ .x = 0x18, .y = 0x07 }, .{ .x = 0x24, .y = 0x07 }, .{ .x = 0x0c, .y = 0x08 }, .{ .x = 0x30, .y = 0x08 }, .{ .x = 0x18, .y = 0x09 }, .{ .x = 0x24, .y = 0x09 }, .{ .x = 0x14, .y = 0x0a }, .{ .x = 0x28, .y = 0x0a }, .{ .x = 0x0c, .y = 0x14, .reserved = 1 } }, .items = &.{ 0x07, 0x07, 0x0b, 0x0b, 0x08, 0x0c, 0x0c, 0x0c, 0x0c, 0x0c, 0x0c } },
    .{ .room = 87, .pots = &.{ .{ .x = 0x5c, .y = 0x07 }, .{ .x = 0x0c, .y = 0x14, .reserved = 2 }, .{ .x = 0x5c, .y = 0x17 }, .{ .x = 0x64, .y = 0x17 }, .{ .x = 0x54, .y = 0x19 }, .{ .x = 0x4c, .y = 0x1b }, .{ .x = 0x30, .y = 0x14, .reserved = 2 }, .{ .x = 0x1e, .y = 0x16, .reserved = 2 } }, .items = &.{ 0x07, 0x0a, 0x0b, 0x0c, 0x0c, 0x0c, 0x0d, 0x88 } },
    .{ .room = 88, .pots = &.{ .{ .x = 0x60, .y = 0x09 }, .{ .x = 0x5c, .y = 0x08 }, .{ .x = 0x6c, .y = 0x08 }, .{ .x = 0x6c, .y = 0x06 }, .{ .x = 0x68, .y = 0x05 }, .{ .x = 0x5c, .y = 0x06 }, .{ .x = 0x0c, .y = 0x0c }, .{ .x = 0x10, .y = 0x07 }, .{ .x = 0x60, .y = 0x05 }, .{ .x = 0x64, .y = 0x05 }, .{ .x = 0x0c, .y = 0x07 }, .{ .x = 0x5c, .y = 0x07 }, .{ .x = 0x6c, .y = 0x07 }, .{ .x = 0x10, .y = 0x08 }, .{ .x = 0x64, .y = 0x09 }, .{ .x = 0x68, .y = 0x09 } }, .items = &.{ 0x0a, 0x0a, 0x0b, 0x0b, 0x0c, 0x0c, 0x0c, 0x0c } },
    .{ .room = 91, .pots = &.{ .{ .x = 0xda, .y = 0x25 }, .{ .x = 0xde, .y = 0x25 }, .{ .x = 0xe2, .y = 0x25 } }, .items = &.{ 0x88 } },
    .{ .room = 92, .pots = &.{ .{ .x = 0xe4, .y = 0x19 }, .{ .x = 0x68, .y = 0x18 }, .{ .x = 0xe4, .y = 0x16 }, .{ .x = 0xd8, .y = 0x19 }, .{ .x = 0x54, .y = 0x18 }, .{ .x = 0xd8, .y = 0x16 }, .{ .x = 0x5e, .y = 0x16 }, .{ .x = 0x5e, .y = 0x1a } }, .items = &.{ 0x0a, 0x0d } },
    .{ .room = 93, .pots = &.{ .{ .x = 0x10, .y = 0x05 }, .{ .x = 0x2c, .y = 0x05 }, .{ .x = 0x10, .y = 0x0b }, .{ .x = 0x2c, .y = 0x0b }, .{ .x = 0x0c, .y = 0x14 }, .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x0c, .y = 0x1c }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x01, 0x07, 0x09, 0x09, 0x0a, 0x0a, 0x0a, 0x0c } },
    .{ .room = 94, .pots = &.{ .{ .x = 0x5c, .y = 0x04 }, .{ .x = 0x60, .y = 0x04 }, .{ .x = 0x4c, .y = 0x08 }, .{ .x = 0x70, .y = 0x08 } }, .items = &.{ 0x0b, 0x0b, 0x0c, 0x0c } },
    .{ .room = 99, .pots = &.{ .{ .x = 0x30, .y = 0x04 }, .{ .x = 0x0c, .y = 0x04 }, .{ .x = 0x0c, .y = 0x08 }, .{ .x = 0x30, .y = 0x0c }, .{ .x = 0x30, .y = 0x08 }, .{ .x = 0x0c, .y = 0x0c } }, .items = &.{ 0x08, 0x0b } },
    .{ .room = 100, .pots = &.{ .{ .x = 0x0c, .y = 0x16 }, .{ .x = 0x10, .y = 0x16 }, .{ .x = 0x14, .y = 0x16 }, .{ .x = 0x24, .y = 0x1c }, .{ .x = 0x28, .y = 0x1c }, .{ .x = 0x2c, .y = 0x1c }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x0a, 0x0a, 0x0a, 0x0a, 0x0c, 0x0c, 0x88 } },
    .{ .room = 102, .pots = &.{ .{ .x = 0x30, .y = 0x25 }, .{ .x = 0x34, .y = 0x25 }, .{ .x = 0x38, .y = 0x25 }, .{ .x = 0x54, .y = 0x05 }, .{ .x = 0x68, .y = 0x05 }, .{ .x = 0x30, .y = 0x26 }, .{ .x = 0x34, .y = 0x26 }, .{ .x = 0x38, .y = 0x26 }, .{ .x = 0x54, .y = 0x06 }, .{ .x = 0x68, .y = 0x06 } }, .items = &.{ 0x07, 0x07, 0x09, 0x09, 0x09, 0x0a, 0x0a, 0x0a, 0x0b, 0x0b } },
    .{ .room = 103, .pots = &.{ .{ .x = 0x16, .y = 0x1a }, .{ .x = 0x12, .y = 0x16 }, .{ .x = 0x5c, .y = 0x09 }, .{ .x = 0x54, .y = 0x1c }, .{ .x = 0x0c, .y = 0x07 }, .{ .x = 0x30, .y = 0x07 }, .{ .x = 0x60, .y = 0x13 }, .{ .x = 0x4a, .y = 0x14 }, .{ .x = 0x12, .y = 0x17 }, .{ .x = 0x12, .y = 0x1a }, .{ .x = 0x68, .y = 0x1c } }, .items = &.{ 0x09, 0x0b, 0x0b, 0x0b, 0x0c, 0x0c, 0x0c } },
    .{ .room = 104, .pots = &.{ .{ .x = 0x54, .y = 0x0e }, .{ .x = 0x54, .y = 0x0d }, .{ .x = 0x58, .y = 0x0c }, .{ .x = 0x58, .y = 0x06 }, .{ .x = 0x58, .y = 0x05 }, .{ .x = 0x58, .y = 0x04 }, .{ .x = 0x40, .y = 0x11 }, .{ .x = 0x40, .y = 0x0f }, .{ .x = 0x40, .y = 0x07 }, .{ .x = 0x58, .y = 0x07 }, .{ .x = 0x40, .y = 0x10 }, .{ .x = 0x40, .y = 0x18 }, .{ .x = 0x40, .y = 0x19 } }, .items = &.{ 0x0b, 0x0b, 0x0b, 0x0c, 0x0c } },
    .{ .room = 115, .pots = &.{ .{ .x = 0x9a, .y = 0x15 }, .{ .x = 0x9e, .y = 0x15 }, .{ .x = 0x14, .y = 0x17 }, .{ .x = 0x24, .y = 0x17 }, .{ .x = 0x90, .y = 0x18 }, .{ .x = 0xa8, .y = 0x18 }, .{ .x = 0x14, .y = 0x1a }, .{ .x = 0x24, .y = 0x1a }, .{ .x = 0x9a, .y = 0x1b }, .{ .x = 0x9e, .y = 0x1b } }, .items = &.{ 0x01, 0x01, 0x0b, 0x0b, 0x07, 0x07, 0x09, 0x09, 0x0c, 0x88 } },
    .{ .room = 116, .pots = &.{ .{ .x = 0x1e, .y = 0x05 }, .{ .x = 0x3e, .y = 0x05 }, .{ .x = 0x5e, .y = 0x05 }, .{ .x = 0x0e, .y = 0x0b }, .{ .x = 0x2e, .y = 0x0b }, .{ .x = 0x4e, .y = 0x0b }, .{ .x = 0x6e, .y = 0x0b } }, .items = &.{ 0x09, 0x09, 0x0b, 0x0b, 0x0c, 0x0c, 0x88 } },
    .{ .room = 117, .pots = &.{ .{ .x = 0x94, .y = 0x16 }, .{ .x = 0xa0, .y = 0x16 }, .{ .x = 0xac, .y = 0x16 } }, .items = &.{ 0x09, 0x0b, 0x0c } },
    .{ .room = 123, .pots = &.{ .{ .x = 0x30, .y = 0x0a }, .{ .x = 0x58, .y = 0x0a }, .{ .x = 0x4c, .y = 0x07 }, .{ .x = 0x3c, .y = 0x04 }, .{ .x = 0x40, .y = 0x04 } }, .items = &.{ 0x0b, 0x08 } },
    .{ .room = 124, .pots = &.{ .{ .x = 0x24, .y = 0x15 }, .{ .x = 0x18, .y = 0x0b }, .{ .x = 0x1c, .y = 0x04 }, .{ .x = 0x20, .y = 0x04 } }, .items = &.{ 0x0b, 0x0b } },
    .{ .room = 125, .pots = &.{ .{ .x = 0x2c, .y = 0x0c }, .{ .x = 0x2c, .y = 0x06 }, .{ .x = 0x70, .y = 0x06 }, .{ .x = 0x6c, .y = 0x14 }, .{ .x = 0x72, .y = 0x14 }, .{ .x = 0x4c, .y = 0x1c } }, .items = &.{ 0x09, 0x0a, 0x0a, 0x0b } },
    .{ .room = 126, .pots = &.{ .{ .x = 0x56, .y = 0x0f }, .{ .x = 0x52, .y = 0x1a }, .{ .x = 0x64, .y = 0x1a }, .{ .x = 0x68, .y = 0x1a } }, .items = &.{ 0x0b, 0x0c, 0x88 } },
    .{ .room = 130, .pots = &.{ .{ .x = 0x32, .y = 0x05 }, .{ .x = 0x32, .y = 0x0a }, .{ .x = 0x4c, .y = 0x32 } }, .items = &.{ 0x0b } },
    .{ .room = 131, .pots = &.{ .{ .x = 0x4c, .y = 0x04 }, .{ .x = 0x50, .y = 0x04 }, .{ .x = 0x4c, .y = 0x1c }, .{ .x = 0x50, .y = 0x1c } }, .items = &.{ 0x01, 0x07, 0x09, 0x09 } },
    .{ .room = 132, .pots = &.{ .{ .x = 0x40, .y = 0x11 }, .{ .x = 0x3c, .y = 0x11 }, .{ .x = 0x50, .y = 0x0e }, .{ .x = 0x2c, .y = 0x0e }, .{ .x = 0x64, .y = 0x06 }, .{ .x = 0x18, .y = 0x06 }, .{ .x = 0x18, .y = 0x07 }, .{ .x = 0x64, .y = 0x07 } }, .items = &.{ 0x09, 0x09 } },
    .{ .room = 135, .pots = &.{ .{ .x = 0x0c, .y = 0x0b }, .{ .x = 0x4c, .y = 0x14 }, .{ .x = 0x70, .y = 0x14 }, .{ .x = 0x10, .y = 0x0c }, .{ .x = 0x28, .y = 0x0c }, .{ .x = 0x20, .y = 0x0c }, .{ .x = 0x18, .y = 0x0c }, .{ .x = 0x10, .y = 0x0b } }, .items = &.{ 0x0c, 0x0d } },
    .{ .room = 139, .pots = &.{ .{ .x = 0x4c, .y = 0x14 }, .{ .x = 0x4c, .y = 0x0c, .reserved = 1 }, .{ .x = 0x20, .y = 0x17, .reserved = 1 }, .{ .x = 0x1c, .y = 0x17, .reserved = 1 }, .{ .x = 0x70, .y = 0x0c, .reserved = 1 }, .{ .x = 0x20, .y = 0x09, .reserved = 1 }, .{ .x = 0x4c, .y = 0x1c } }, .items = &.{ 0x08, 0x0b, 0x0c } },
    .{ .room = 140, .pots = &.{ .{ .x = 0x4c, .y = 0x0c, .reserved = 2 }, .{ .x = 0x70, .y = 0x0c, .reserved = 2 }, .{ .x = 0x4c, .y = 0x14 }, .{ .x = 0x5c, .y = 0x14 }, .{ .x = 0x64, .y = 0x15 }, .{ .x = 0x68, .y = 0x1a }, .{ .x = 0x58, .y = 0x1b } }, .items = &.{ 0x09, 0x0a, 0x0a, 0x0a, 0x0a, 0x0c, 0x88 } },
    .{ .room = 145, .pots = &.{ .{ .x = 0x54, .y = 0x04 }, .{ .x = 0x68, .y = 0x04 } }, .items = &.{ 0x0b, 0x0c } },
    .{ .room = 150, .pots = &.{ .{ .x = 0x0e, .y = 0x12 }, .{ .x = 0x20, .y = 0x05 }, .{ .x = 0x20, .y = 0x11 }, .{ .x = 0x20, .y = 0x18 }, .{ .x = 0x4c, .y = 0x15 }, .{ .x = 0x70, .y = 0x15 }, .{ .x = 0x0e, .y = 0x18 } }, .items = &.{ 0x0b, 0x0c, 0x0c, 0x0d } },
    .{ .room = 155, .pots = &.{ .{ .x = 0x30, .y = 0x04 }, .{ .x = 0x30, .y = 0x0c } }, .items = &.{ 0x08, 0x0c } },
    .{ .room = 157, .pots = &.{ .{ .x = 0x20, .y = 0x07 }, .{ .x = 0x28, .y = 0x09 }, .{ .x = 0x4c, .y = 0x04 }, .{ .x = 0x54, .y = 0x04 } }, .items = &.{ 0x0a, 0x0c } },
    .{ .room = 159, .pots = &.{ .{ .x = 0x8a, .y = 0x14 }, .{ .x = 0x8a, .y = 0x13 }, .{ .x = 0xb2, .y = 0x13 }, .{ .x = 0x28, .y = 0x15 }, .{ .x = 0x8a, .y = 0x15 }, .{ .x = 0x14, .y = 0x1b }, .{ .x = 0x8a, .y = 0x1b }, .{ .x = 0xb2, .y = 0x1c }, .{ .x = 0xb2, .y = 0x15 }, .{ .x = 0xb2, .y = 0x14 }, .{ .x = 0x28, .y = 0x1b }, .{ .x = 0xb2, .y = 0x1b }, .{ .x = 0xb2, .y = 0x1a }, .{ .x = 0x8a, .y = 0x1c }, .{ .x = 0x8a, .y = 0x1a }, .{ .x = 0x14, .y = 0x15 } }, .items = &.{ 0x08, 0x0b, 0x0b, 0x0b, 0x0b, 0x0b, 0x88 } },
    .{ .room = 161, .pots = &.{ .{ .x = 0x60, .y = 0x1b }, .{ .x = 0x5c, .y = 0x15 }, .{ .x = 0x96, .y = 0x06 }, .{ .x = 0x64, .y = 0x0b }, .{ .x = 0x68, .y = 0x0c }, .{ .x = 0x6c, .y = 0x0d }, .{ .x = 0x70, .y = 0x0e }, .{ .x = 0x60, .y = 0x17 }, .{ .x = 0x4c, .y = 0x1c }, .{ .x = 0x70, .y = 0x1c } }, .items = &.{ 0x08, 0x0b, 0x0b, 0x0b, 0x0c, 0x0c } },
    .{ .room = 168, .pots = &.{ .{ .x = 0x8a, .y = 0x1c }, .{ .x = 0xb2, .y = 0x1c }, .{ .x = 0xb2, .y = 0x13 }, .{ .x = 0x8a, .y = 0x13 }, .{ .x = 0x1e, .y = 0x18 } }, .items = &.{ 0x01, 0x0b } },
    .{ .room = 169, .pots = &.{ .{ .x = 0x0c, .y = 0x13 }, .{ .x = 0x70, .y = 0x13 }, .{ .x = 0x90, .y = 0x2b }, .{ .x = 0xec, .y = 0x2b }, .{ .x = 0x90, .y = 0x2c }, .{ .x = 0xec, .y = 0x2c }, .{ .x = 0x10, .y = 0x14 }, .{ .x = 0x6c, .y = 0x14 } }, .items = &.{ 0x0b, 0x0b, 0x0b, 0x09, 0x09, 0x09 } },
    .{ .room = 170, .pots = &.{ .{ .x = 0xd4, .y = 0x0a, .reserved = 2 }, .{ .x = 0xe8, .y = 0x0a, .reserved = 2 }, .{ .x = 0xe8, .y = 0x05, .reserved = 2 }, .{ .x = 0xd4, .y = 0x05, .reserved = 2 }, .{ .x = 0x5e, .y = 0x08, .reserved = 2 }, .{ .x = 0x6c, .y = 0x37 }, .{ .x = 0x6c, .y = 0x38 }, .{ .x = 0x6c, .y = 0x39 } }, .items = &.{ 0x0b, 0x0b, 0x0b, 0x0b, 0x88 } },
    .{ .room = 176, .pots = &.{ .{ .x = 0x14, .y = 0x1b }, .{ .x = 0x18, .y = 0x18 }, .{ .x = 0x2c, .y = 0x19 }, .{ .x = 0x14, .y = 0x15 }, .{ .x = 0x1c, .y = 0x15 }, .{ .x = 0x20, .y = 0x15 }, .{ .x = 0x28, .y = 0x15 }, .{ .x = 0x10, .y = 0x17 }, .{ .x = 0x2c, .y = 0x17 }, .{ .x = 0x24, .y = 0x18 }, .{ .x = 0x10, .y = 0x19 }, .{ .x = 0x1c, .y = 0x1b }, .{ .x = 0x28, .y = 0x1b }, .{ .x = 0x20, .y = 0x1b } }, .items = &.{ 0x01, 0x01, 0x07, 0x07, 0x09, 0x09, 0x0a, 0x0a, 0x0b, 0x0b } },
    .{ .room = 179, .pots = &.{ .{ .x = 0x0c, .y = 0x14 }, .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x08, 0x0c, 0x88 } },
    .{ .room = 180, .pots = &.{ .{ .x = 0x2c, .y = 0x1c }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x0b, 0x0d } },
    .{ .room = 181, .pots = &.{ .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x70, .y = 0x0f }, .{ .x = 0x4c, .y = 0x10 }, .{ .x = 0x70, .y = 0x10 }, .{ .x = 0x70, .y = 0x11 }, .{ .x = 0x70, .y = 0x1c } }, .items = &.{ 0x07, 0x0a, 0x0b, 0x0b, 0x0d, 0x88 } },
    .{ .room = 184, .pots = &.{ .{ .x = 0x60, .y = 0x0d }, .{ .x = 0x58, .y = 0x10 }, .{ .x = 0x68, .y = 0x10 } }, .items = &.{ 0x0b, 0x0b, 0x88 } },
    .{ .room = 185, .pots = &.{ .{ .x = 0x5c, .y = 0x12 }, .{ .x = 0x60, .y = 0x12 }, .{ .x = 0x68, .y = 0x12 }, .{ .x = 0x6c, .y = 0x12 } }, .items = &.{ 0x01, 0x01, 0x07, 0x07 } },
    .{ .room = 186, .pots = &.{ .{ .x = 0x64, .y = 0x08 }, .{ .x = 0x58, .y = 0x08 }, .{ .x = 0x5e, .y = 0x04 }, .{ .x = 0x4c, .y = 0x06 }, .{ .x = 0x70, .y = 0x06 }, .{ .x = 0x4c, .y = 0x0a }, .{ .x = 0x70, .y = 0x0a }, .{ .x = 0x5e, .y = 0x0c } }, .items = &.{ 0x01, 0x01, 0x08, 0x0b, 0x0b, 0x0c } },
    .{ .room = 188, .pots = &.{ .{ .x = 0x8a, .y = 0x03, .reserved = 2 }, .{ .x = 0xb2, .y = 0x03, .reserved = 2 }, .{ .x = 0x56, .y = 0x04, .reserved = 1 }, .{ .x = 0x66, .y = 0x04, .reserved = 1 }, .{ .x = 0x8a, .y = 0x0c, .reserved = 2 }, .{ .x = 0xb2, .y = 0x0c, .reserved = 2 }, .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x1c, .y = 0x15 }, .{ .x = 0x20, .y = 0x15 }, .{ .x = 0x1c, .y = 0x1b }, .{ .x = 0x20, .y = 0x1b }, .{ .x = 0x0c, .y = 0x1c }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x07, 0x07, 0x07, 0x07, 0x08, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0b, 0x0b, 0x88 } },
    .{ .room = 191, .pots = &.{ .{ .x = 0x28, .y = 0x14 }, .{ .x = 0x2c, .y = 0x14 }, .{ .x = 0x30, .y = 0x14 }, .{ .x = 0x28, .y = 0x1c }, .{ .x = 0x2c, .y = 0x1c }, .{ .x = 0x30, .y = 0x1c } }, .items = &.{ 0x09, 0x0a, 0x0b, 0x0c, 0x0c, 0x0c } },
    .{ .room = 192, .pots = &.{ .{ .x = 0x30, .y = 0x0a }, .{ .x = 0x0c, .y = 0x0e }, .{ .x = 0x0c, .y = 0x1a }, .{ .x = 0x1c, .y = 0x1b } }, .items = &.{ 0x01, 0x07, 0x0a, 0x0b } },
    .{ .room = 194, .pots = &.{ .{ .x = 0xb4, .y = 0x07 }, .{ .x = 0x64, .y = 0x2e }, .{ .x = 0x44, .y = 0x30 }, .{ .x = 0x40, .y = 0x34 } }, .items = &.{ 0x01, 0x09, 0x0c, 0x88 } },
    .{ .room = 196, .pots = &.{ .{ .x = 0x54, .y = 0x09 }, .{ .x = 0x18, .y = 0x0e }, .{ .x = 0x38, .y = 0x11 }, .{ .x = 0x54, .y = 0x11 }, .{ .x = 0x0c, .y = 0x15 }, .{ .x = 0x4c, .y = 0x17 }, .{ .x = 0x30, .y = 0x19 }, .{ .x = 0x0c, .y = 0x1a } }, .items = &.{ 0x01, 0x09, 0x0c, 0x07, 0x0a, 0x0a, 0x0b, 0x0b } },
    .{ .room = 199, .pots = &.{ .{ .x = 0x0c, .y = 0x0a }, .{ .x = 0x0c, .y = 0x0b }, .{ .x = 0x0c, .y = 0x16 }, .{ .x = 0x0c, .y = 0x1c } }, .items = &.{ 0x09, 0x0c, 0x0b, 0x0d } },
    .{ .room = 201, .pots = &.{ .{ .x = 0x1e, .y = 0x16 }, .{ .x = 0x5e, .y = 0x16 }, .{ .x = 0x3c, .y = 0x16 } }, .items = &.{ 0x01, 0x01, 0x88 } },
    .{ .room = 203, .pots = &.{ .{ .x = 0x58, .y = 0x10 }, .{ .x = 0x58, .y = 0x1c } }, .items = &.{ 0x07, 0x0b } },
    .{ .room = 204, .pots = &.{ .{ .x = 0x24, .y = 0x04 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x24, .y = 0x1c }, .{ .x = 0x70, .y = 0x1c } }, .items = &.{ 0x07, 0x0b, 0x07, 0x0a } },
    .{ .room = 206, .pots = &.{ .{ .x = 0x4c, .y = 0x08 }, .{ .x = 0x50, .y = 0x08 }, .{ .x = 0x6c, .y = 0x0c }, .{ .x = 0x70, .y = 0x0c }, .{ .x = 0xcc, .y = 0x0b, .reserved = 3 } }, .items = &.{ 0x09, 0x0c, 0x0c, 0x0a, 0x80 } },
    .{ .room = 208, .pots = &.{ .{ .x = 0x9e, .y = 0x05 }, .{ .x = 0x8c, .y = 0x0b }, .{ .x = 0x2a, .y = 0x0d }, .{ .x = 0x30, .y = 0x10 }, .{ .x = 0xb0, .y = 0x14 }, .{ .x = 0x92, .y = 0x17 }, .{ .x = 0x0c, .y = 0x1c } }, .items = &.{ 0x01, 0x01, 0x07, 0x0b, 0x0b, 0x0c, 0x0c } },
    .{ .room = 209, .pots = &.{ .{ .x = 0x4c, .y = 0x0c }, .{ .x = 0x30, .y = 0x04 }, .{ .x = 0x4c, .y = 0x04 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0xa8, .y = 0x07 }, .{ .x = 0x70, .y = 0x0c } }, .items = &.{ 0x09, 0x01, 0x01, 0x01, 0x0d } },
    .{ .room = 214, .pots = &.{ .{ .x = 0x5c, .y = 0x16 }, .{ .x = 0x60, .y = 0x16 } }, .items = &.{ 0x0a, 0x0d } },
    .{ .room = 216, .pots = &.{ .{ .x = 0xca, .y = 0x08 }, .{ .x = 0xf2, .y = 0x08 }, .{ .x = 0xca, .y = 0x0a }, .{ .x = 0xf2, .y = 0x0a }, .{ .x = 0xca, .y = 0x0c }, .{ .x = 0xf2, .y = 0x0c }, .{ .x = 0x5c, .y = 0x18 }, .{ .x = 0x60, .y = 0x18 } }, .items = &.{ 0x09, 0x09, 0x09, 0x09, 0x09, 0x0b, 0x0b, 0x0b } },
    .{ .room = 218, .pots = &.{ .{ .x = 0x18, .y = 0x17 }, .{ .x = 0x24, .y = 0x17 }, .{ .x = 0x18, .y = 0x19 }, .{ .x = 0x24, .y = 0x19 } }, .items = &.{ 0x09, 0x09, 0x0b, 0x88 } },
    .{ .room = 219, .pots = &.{ .{ .x = 0x0c, .y = 0x04 }, .{ .x = 0x3e, .y = 0x13 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x58, .y = 0x10 } }, .items = &.{ 0x07, 0x0b } },
    .{ .room = 220, .pots = &.{ .{ .x = 0x38, .y = 0x04 }, .{ .x = 0x70, .y = 0x04 }, .{ .x = 0x44, .y = 0x10 }, .{ .x = 0x0c, .y = 0x1c } }, .items = &.{ 0x07, 0x09, 0x0a, 0x0b } },
    .{ .room = 235, .pots = &.{ .{ .x = 0xce, .y = 0x08 }, .{ .x = 0xd2, .y = 0x08 }, .{ .x = 0x58, .y = 0x0e }, .{ .x = 0x5c, .y = 0x0e }, .{ .x = 0x60, .y = 0x0e } }, .items = &.{ 0x07, 0x07, 0x0b, 0x0c, 0x0c } },
};

pub const TilePattern = struct {
    name: []const u8,
    speed: u8,
    /// The tiles, in the order they fly, as the pattern's grid has them.
    tiles: []const [2]u8,
};

pub const kTilePatterns = [_]TilePattern{
    .{ .name = "JK", .speed = 224, .tiles = &.{ .{ 1, 5 }, .{ 3, 4 }, .{ 5, 3 }, .{ 7, 3 }, .{ 3, 2 }, .{ 7, 5 }, .{ 6, 4 }, .{ 2, 6 }, .{ 5, 6 }, .{ 5, 5 }, .{ 8, 2 }, .{ 3, 5 }, .{ 8, 6 }, .{ 5, 2 }, .{ 3, 3 }, .{ 5, 4 } } },
    .{ .name = "LTTP", .speed = 224, .tiles = &.{ .{ 3, 4 }, .{ 2, 3 }, .{ 6, 2 }, .{ 6, 4 }, .{ 2, 2 }, .{ 5, 2 }, .{ 6, 3 }, .{ 2, 4 }, .{ 7, 2 }, .{ 3, 6 }, .{ 4, 8 }, .{ 8, 7 }, .{ 7, 6 }, .{ 7, 8 }, .{ 5, 6 }, .{ 7, 7 }, .{ 4, 6 }, .{ 4, 7 }, .{ 8, 6 } } },
    .{ .name = "NO", .speed = 224, .tiles = &.{ .{ 1, 5 }, .{ 4, 4 }, .{ 3, 4 }, .{ 6, 2 }, .{ 8, 4 }, .{ 1, 2 }, .{ 8, 5 }, .{ 7, 5 }, .{ 1, 3 }, .{ 6, 5 }, .{ 6, 4 }, .{ 1, 4 }, .{ 4, 5 }, .{ 4, 2 }, .{ 2, 3 }, .{ 7, 2 }, .{ 8, 2 }, .{ 8, 3 }, .{ 4, 3 }, .{ 6, 3 } } },
    .{ .name = "TILE", .speed = 224, .tiles = &.{ .{ 2, 2 }, .{ 5, 4 }, .{ 3, 2 }, .{ 2, 4 }, .{ 5, 2 }, .{ 2, 3 }, .{ 1, 2 }, .{ 5, 3 }, .{ 3, 6 }, .{ 6, 6 }, .{ 7, 8 }, .{ 8, 6 }, .{ 6, 7 }, .{ 3, 8 }, .{ 4, 8 }, .{ 3, 7 }, .{ 6, 8 }, .{ 7, 6 }, .{ 7, 7 }, .{ 8, 8 } } },
    .{ .name = "YMCA", .speed = 224, .tiles = &.{ .{ 1, 2 }, .{ 2, 3 }, .{ 5, 2 }, .{ 7, 2 }, .{ 6, 3 }, .{ 7, 4 }, .{ 2, 4 }, .{ 5, 4 }, .{ 6, 2 }, .{ 3, 2 }, .{ 5, 3 }, .{ 7, 3 }, .{ 7, 6 }, .{ 4, 8 }, .{ 2, 7 }, .{ 6, 7 }, .{ 4, 6 }, .{ 8, 8 }, .{ 8, 7 }, .{ 3, 8 }, .{ 3, 6 }, .{ 6, 8 } } },
    .{ .name = "arrghus", .speed = 224, .tiles = &.{ .{ 4, 1 }, .{ 6, 2 }, .{ 2, 3 }, .{ 4, 3 }, .{ 3, 4 }, .{ 4, 5 }, .{ 5, 6 }, .{ 3, 7 }, .{ 1, 4 }, .{ 2, 5 }, .{ 5, 1 }, .{ 6, 3 }, .{ 2, 2 }, .{ 7, 4 }, .{ 5, 4 }, .{ 4, 4 }, .{ 6, 5 }, .{ 3, 6 }, .{ 5, 7 }, .{ 3, 1 }, .{ 3, 5 }, .{ 5, 5 } } },
    .{ .name = "bomb", .speed = 224, .tiles = &.{ .{ 3, 3 }, .{ 5, 7 }, .{ 6, 4 }, .{ 2, 6 }, .{ 5, 3 }, .{ 3, 7 }, .{ 6, 6 }, .{ 2, 4 }, .{ 7, 2 }, .{ 2, 5 }, .{ 4, 7 }, .{ 5, 1 }, .{ 4, 2 }, .{ 6, 5 }, .{ 6, 1 }, .{ 4, 3 }, .{ 8, 2 } } },
    .{ .name = "boot", .speed = 224, .tiles = &.{ .{ 6, 7 }, .{ 8, 6 }, .{ 5, 5 }, .{ 5, 3 }, .{ 8, 2 }, .{ 3, 6 }, .{ 4, 8 }, .{ 7, 8 }, .{ 8, 4 }, .{ 6, 2 }, .{ 2, 7 }, .{ 3, 8 }, .{ 4, 5 }, .{ 5, 4 }, .{ 7, 2 }, .{ 8, 7 }, .{ 8, 8 }, .{ 8, 3 }, .{ 5, 8 }, .{ 2, 8 }, .{ 5, 2 }, .{ 8, 5 } } },
    .{ .name = "clown face happy", .speed = 224, .tiles = &.{ .{ 2, 2 }, .{ 7, 6 }, .{ 7, 2 }, .{ 2, 6 }, .{ 3, 3 }, .{ 6, 7 }, .{ 6, 3 }, .{ 3, 7 }, .{ 2, 3 }, .{ 5, 6 }, .{ 7, 3 }, .{ 4, 6 }, .{ 2, 5 }, .{ 6, 6 }, .{ 7, 5 }, .{ 3, 6 }, .{ 4, 5 }, .{ 5, 7 }, .{ 5, 5 }, .{ 4, 7 }, .{ 3, 2 }, .{ 6, 2 } } },
    .{ .name = "cowboy smile", .speed = 224, .tiles = &.{ .{ 1, 2 }, .{ 3, 3 }, .{ 4, 1 }, .{ 3, 5 }, .{ 5, 8 }, .{ 6, 7 }, .{ 5, 2 }, .{ 7, 2 }, .{ 1, 3 }, .{ 2, 7 }, .{ 5, 5 }, .{ 5, 3 }, .{ 3, 2 }, .{ 4, 3 }, .{ 7, 3 }, .{ 2, 3 }, .{ 4, 2 }, .{ 3, 8 }, .{ 4, 8 }, .{ 6, 3 } } },
    .{ .name = "creeper face", .speed = 224, .tiles = &.{ .{ 3, 7 }, .{ 4, 5 }, .{ 5, 4 }, .{ 5, 6 }, .{ 3, 3 }, .{ 2, 2 }, .{ 3, 2 }, .{ 7, 3 }, .{ 6, 7 }, .{ 4, 6 }, .{ 6, 3 }, .{ 7, 2 }, .{ 2, 3 }, .{ 4, 4 }, .{ 3, 6 }, .{ 6, 2 }, .{ 6, 6 }, .{ 5, 5 } } },
    .{ .name = "dollar sign", .speed = 224, .tiles = &.{ .{ 6, 2 }, .{ 5, 1 }, .{ 4, 1 }, .{ 3, 1 }, .{ 2, 2 }, .{ 2, 6 }, .{ 3, 7 }, .{ 4, 7 }, .{ 5, 7 }, .{ 6, 6 }, .{ 2, 3 }, .{ 6, 5 }, .{ 3, 4 }, .{ 5, 4 }, .{ 4, 4 }, .{ 4, 0 }, .{ 4, 2 }, .{ 4, 3 }, .{ 4, 5 }, .{ 4, 6 }, .{ 4, 8 } } },
    .{ .name = "generic happy face", .speed = 224, .tiles = &.{ .{ 2, 1 }, .{ 6, 3 }, .{ 6, 5 }, .{ 4, 6 }, .{ 2, 2 }, .{ 6, 6 }, .{ 2, 3 }, .{ 3, 5 }, .{ 3, 2 }, .{ 3, 3 }, .{ 6, 2 }, .{ 5, 5 }, .{ 1, 2 }, .{ 3, 6 }, .{ 7, 5 }, .{ 7, 1 }, .{ 4, 5 }, .{ 8, 2 }, .{ 5, 6 }, .{ 2, 5 }, .{ 7, 3 }, .{ 7, 2 } } },
    .{ .name = "heart soft", .speed = 224, .tiles = &.{ .{ 3, 1 }, .{ 5, 2 }, .{ 4, 7 }, .{ 2, 5 }, .{ 7, 1 }, .{ 7, 5 }, .{ 8, 4 }, .{ 1, 2 }, .{ 2, 1 }, .{ 1, 4 }, .{ 5, 7 }, .{ 6, 1 }, .{ 6, 6 }, .{ 4, 2 }, .{ 8, 3 }, .{ 1, 3 }, .{ 3, 6 }, .{ 8, 2 } } },
    .{ .name = "heart", .speed = 224, .tiles = &.{ .{ 8, 3 }, .{ 2, 3 }, .{ 5, 7 }, .{ 2, 4 }, .{ 8, 4 }, .{ 4, 6 }, .{ 6, 6 }, .{ 8, 2 }, .{ 2, 2 }, .{ 5, 2 }, .{ 7, 1 }, .{ 3, 1 }, .{ 3, 5 }, .{ 6, 1 }, .{ 7, 5 }, .{ 4, 1 } } },
    .{ .name = "javalogo", .speed = 224, .tiles = &.{ .{ 5, 8 }, .{ 4, 8 }, .{ 3, 8 }, .{ 2, 8 }, .{ 1, 7 }, .{ 5, 6 }, .{ 4, 6 }, .{ 3, 6 }, .{ 2, 6 }, .{ 1, 5 }, .{ 7, 7 }, .{ 8, 6 }, .{ 7, 5 }, .{ 3, 4 }, .{ 3, 3 }, .{ 2, 2 }, .{ 3, 1 }, .{ 5, 4 }, .{ 5, 3 }, .{ 6, 2 } } },
    .{ .name = "kitty", .speed = 224, .tiles = &.{ .{ 3, 1 }, .{ 6, 4 }, .{ 7, 6 }, .{ 8, 3 }, .{ 1, 4 }, .{ 3, 7 }, .{ 3, 4 }, .{ 2, 2 }, .{ 5, 2 }, .{ 6, 1 }, .{ 6, 5 }, .{ 6, 7 }, .{ 2, 6 }, .{ 7, 2 }, .{ 8, 5 }, .{ 1, 3 }, .{ 1, 5 }, .{ 4, 2 }, .{ 3, 5 }, .{ 4, 6 }, .{ 8, 4 }, .{ 5, 6 } } },
    .{ .name = "mario mushroom", .speed = 224, .tiles = &.{ .{ 3, 7 }, .{ 4, 7 }, .{ 5, 7 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 3, 1 }, .{ 4, 1 }, .{ 5, 1 }, .{ 2, 2 }, .{ 6, 6 }, .{ 6, 2 }, .{ 2, 6 }, .{ 1, 3 }, .{ 7, 5 }, .{ 7, 3 }, .{ 1, 5 }, .{ 1, 4 }, .{ 6, 5 }, .{ 7, 4 }, .{ 2, 5 } } },
    .{ .name = "metroid", .speed = 224, .tiles = &.{ .{ 2, 7 }, .{ 7, 7 }, .{ 1, 3 }, .{ 3, 1 }, .{ 8, 3 }, .{ 1, 6 }, .{ 4, 5 }, .{ 5, 3 }, .{ 1, 4 }, .{ 6, 1 }, .{ 6, 4 }, .{ 8, 6 }, .{ 3, 4 }, .{ 7, 5 }, .{ 4, 1 }, .{ 5, 5 }, .{ 2, 2 }, .{ 2, 5 }, .{ 7, 2 }, .{ 5, 1 }, .{ 4, 3 }, .{ 8, 4 } } },
    .{ .name = "moldorm vertical", .speed = 224, .tiles = &.{ .{ 5, 1 }, .{ 6, 0 }, .{ 7, 2 }, .{ 5, 4 }, .{ 4, 4 }, .{ 4, 1 }, .{ 3, 5 }, .{ 5, 6 }, .{ 3, 2 }, .{ 6, 6 }, .{ 7, 5 }, .{ 6, 1 }, .{ 4, 8 }, .{ 3, 3 }, .{ 5, 7 }, .{ 3, 8 }, .{ 2, 7 }, .{ 6, 4 }, .{ 4, 0 }, .{ 3, 6 }, .{ 7, 3 }, .{ 4, 6 } } },
    .{ .name = "moldorm", .speed = 224, .tiles = &.{ .{ 1, 3 }, .{ 2, 5 }, .{ 3, 6 }, .{ 5, 5 }, .{ 7, 5 }, .{ 7, 2 }, .{ 5, 3 }, .{ 3, 2 }, .{ 2, 4 }, .{ 1, 5 }, .{ 5, 4 }, .{ 6, 2 }, .{ 7, 4 }, .{ 8, 1 }, .{ 8, 4 }, .{ 4, 2 }, .{ 9, 2 }, .{ 2, 3 }, .{ 4, 6 }, .{ 9, 3 }, .{ 7, 3 }, .{ 6, 6 } } },
    .{ .name = "panda shocked emoji", .speed = 224, .tiles = &.{ .{ 7, 3 }, .{ 7, 4 }, .{ 3, 3 }, .{ 3, 4 }, .{ 5, 5 }, .{ 5, 6 }, .{ 5, 7 }, .{ 4, 6 }, .{ 4, 7 }, .{ 6, 7 }, .{ 6, 6 }, .{ 8, 6 }, .{ 8, 7 }, .{ 8, 8 }, .{ 2, 8 }, .{ 2, 7 }, .{ 2, 6 }, .{ 2, 1 }, .{ 3, 1 }, .{ 7, 1 }, .{ 8, 1 }, .{ 5, 8 } } },
    .{ .name = "panda thinking emoji", .speed = 224, .tiles = &.{ .{ 2, 1 }, .{ 3, 1 }, .{ 6, 2 }, .{ 7, 2 }, .{ 6, 3 }, .{ 3, 2 }, .{ 3, 3 }, .{ 3, 5 }, .{ 4, 5 }, .{ 5, 5 }, .{ 2, 6 }, .{ 2, 7 }, .{ 1, 7 }, .{ 2, 8 }, .{ 1, 8 }, .{ 3, 7 }, .{ 4, 7 }, .{ 3, 8 } } },
    .{ .name = "pokata and ender key", .speed = 224, .tiles = &.{ .{ 3, 1 }, .{ 5, 3 }, .{ 4, 4 }, .{ 4, 6 }, .{ 5, 7 }, .{ 6, 8 }, .{ 4, 8 }, .{ 6, 6 }, .{ 3, 3 }, .{ 5, 1 }, .{ 4, 5 }, .{ 3, 2 }, .{ 4, 7 }, .{ 4, 1 }, .{ 5, 8 }, .{ 5, 2 }, .{ 3, 4 }, .{ 5, 6 }, .{ 5, 4 } } },
    .{ .name = "pokata key", .speed = 224, .tiles = &.{ .{ 3, 1 }, .{ 4, 2 }, .{ 5, 3 }, .{ 4, 4 }, .{ 4, 6 }, .{ 5, 7 }, .{ 6, 8 }, .{ 4, 8 }, .{ 6, 6 }, .{ 3, 3 }, .{ 5, 1 }, .{ 4, 5 }, .{ 3, 2 }, .{ 4, 3 }, .{ 5, 4 }, .{ 5, 6 }, .{ 4, 7 }, .{ 5, 8 }, .{ 3, 4 }, .{ 5, 2 }, .{ 4, 1 } } },
    .{ .name = "rupee diagonal", .speed = 224, .tiles = &.{ .{ 1, 4 }, .{ 1, 5 }, .{ 1, 6 }, .{ 1, 7 }, .{ 2, 7 }, .{ 3, 7 }, .{ 4, 7 }, .{ 5, 6 }, .{ 6, 5 }, .{ 7, 4 }, .{ 7, 3 }, .{ 7, 2 }, .{ 7, 1 }, .{ 6, 1 }, .{ 5, 1 }, .{ 4, 1 }, .{ 3, 2 }, .{ 2, 3 }, .{ 3, 5 }, .{ 4, 4 }, .{ 5, 3 } } },
    .{ .name = "scream emoji", .speed = 224, .tiles = &.{ .{ 2, 2 }, .{ 7, 2 }, .{ 2, 3 }, .{ 7, 3 }, .{ 1, 7 }, .{ 8, 7 }, .{ 3, 2 }, .{ 6, 2 }, .{ 2, 6 }, .{ 7, 6 }, .{ 3, 3 }, .{ 6, 3 }, .{ 2, 7 }, .{ 7, 7 }, .{ 4, 5 }, .{ 5, 7 }, .{ 5, 5 }, .{ 4, 7 }, .{ 4, 6 }, .{ 5, 6 }, .{ 2, 5 }, .{ 7, 5 } } },
    .{ .name = "screw attack", .speed = 224, .tiles = &.{ .{ 2, 7 }, .{ 7, 4 }, .{ 6, 1 }, .{ 3, 7 }, .{ 2, 4 }, .{ 5, 6 }, .{ 4, 2 }, .{ 5, 4 }, .{ 3, 6 }, .{ 7, 1 }, .{ 3, 3 }, .{ 6, 4 }, .{ 4, 6 }, .{ 4, 3 }, .{ 6, 2 }, .{ 3, 4 }, .{ 6, 5 }, .{ 5, 2 }, .{ 4, 5 }, .{ 4, 4 }, .{ 5, 3 }, .{ 5, 5 } } },
    .{ .name = "space invader metroid", .speed = 224, .tiles = &.{ .{ 4, 1 }, .{ 2, 3 }, .{ 3, 5 }, .{ 5, 6 }, .{ 7, 6 }, .{ 7, 3 }, .{ 2, 8 }, .{ 3, 2 }, .{ 1, 7 }, .{ 1, 4 }, .{ 6, 2 }, .{ 8, 5 }, .{ 7, 8 }, .{ 4, 6 }, .{ 8, 7 }, .{ 5, 1 }, .{ 2, 6 }, .{ 8, 4 }, .{ 1, 5 }, .{ 6, 5 } } },
    .{ .name = "sword", .speed = 224, .tiles = &.{ .{ 1, 8 }, .{ 8, 1 }, .{ 8, 2 }, .{ 1, 4 }, .{ 7, 1 }, .{ 5, 8 }, .{ 7, 3 }, .{ 2, 4 }, .{ 6, 2 }, .{ 5, 7 }, .{ 6, 4 }, .{ 2, 5 }, .{ 5, 3 }, .{ 4, 7 }, .{ 5, 5 }, .{ 3, 6 }, .{ 4, 4 }, .{ 2, 7 }, .{ 4, 6 }, .{ 3, 5 } } },
    .{ .name = "thinking emoji", .speed = 224, .tiles = &.{ .{ 5, 6 }, .{ 6, 4 }, .{ 4, 3 }, .{ 3, 1 }, .{ 2, 6 }, .{ 5, 3 }, .{ 6, 6 }, .{ 6, 1 }, .{ 3, 0 }, .{ 4, 7 }, .{ 2, 4 }, .{ 3, 8 }, .{ 6, 0 }, .{ 3, 7 }, .{ 3, 3 } } },
    .{ .name = "tile shaped tiles randomish", .speed = 224, .tiles = &.{ .{ 4, 2 }, .{ 2, 2 }, .{ 7, 5 }, .{ 5, 4 }, .{ 3, 2 }, .{ 4, 5 }, .{ 4, 7 }, .{ 7, 7 }, .{ 2, 7 }, .{ 2, 4 }, .{ 7, 2 }, .{ 2, 5 }, .{ 5, 7 }, .{ 7, 4 }, .{ 5, 2 }, .{ 6, 2 }, .{ 3, 7 }, .{ 2, 3 }, .{ 7, 6 }, .{ 6, 7 }, .{ 7, 3 }, .{ 2, 6 } } },
    .{ .name = "tile shaped tiles", .speed = 224, .tiles = &.{ .{ 2, 7 }, .{ 2, 6 }, .{ 2, 5 }, .{ 2, 4 }, .{ 2, 3 }, .{ 2, 2 }, .{ 3, 2 }, .{ 4, 2 }, .{ 5, 2 }, .{ 6, 2 }, .{ 7, 2 }, .{ 7, 3 }, .{ 7, 4 }, .{ 7, 5 }, .{ 7, 6 }, .{ 7, 7 }, .{ 6, 7 }, .{ 5, 7 }, .{ 4, 7 }, .{ 3, 7 }, .{ 4, 5 }, .{ 5, 4 } } },
    .{ .name = "triangle", .speed = 224, .tiles = &.{ .{ 1, 5 }, .{ 7, 5 }, .{ 4, 2 }, .{ 3, 5 }, .{ 5, 5 }, .{ 4, 3 }, .{ 2, 4 }, .{ 6, 4 }, .{ 5, 3 }, .{ 2, 5 }, .{ 6, 5 }, .{ 3, 3 }, .{ 4, 5 }, .{ 5, 4 }, .{ 3, 4 }, .{ 4, 4 } } },
    .{ .name = "triple triforce", .speed = 224, .tiles = &.{ .{ 4, 2 }, .{ 3, 3 }, .{ 4, 3 }, .{ 5, 3 }, .{ 6, 5 }, .{ 5, 6 }, .{ 6, 6 }, .{ 7, 6 }, .{ 3, 6 }, .{ 2, 6 }, .{ 2, 5 }, .{ 1, 6 } } },
    .{ .name = "vanilla wrong order", .speed = 224, .tiles = &.{ .{ 7, 2 }, .{ 7, 4 }, .{ 7, 5 }, .{ 7, 7 }, .{ 6, 3 }, .{ 6, 5 }, .{ 5, 2 }, .{ 5, 3 }, .{ 5, 4 }, .{ 5, 5 }, .{ 5, 6 }, .{ 4, 2 }, .{ 4, 3 }, .{ 4, 4 }, .{ 4, 5 }, .{ 4, 6 }, .{ 3, 3 }, .{ 3, 5 }, .{ 2, 2 }, .{ 2, 4 }, .{ 2, 5 }, .{ 2, 7 } } },
    .{ .name = "z1 dungeon 4", .speed = 224, .tiles = &.{ .{ 4, 8 }, .{ 3, 6 }, .{ 4, 4 }, .{ 5, 2 }, .{ 3, 1 }, .{ 4, 3 }, .{ 6, 2 }, .{ 4, 1 }, .{ 3, 3 }, .{ 5, 4 }, .{ 3, 5 }, .{ 4, 7 }, .{ 6, 1 }, .{ 3, 8 }, .{ 5, 7 }, .{ 3, 2 }, .{ 4, 6 }, .{ 3, 4 }, .{ 5, 1 } } },
    .{ .name = "z1 dungeon1", .speed = 224, .tiles = &.{ .{ 4, 6 }, .{ 6, 4 }, .{ 2, 4 }, .{ 3, 7 }, .{ 4, 3 }, .{ 5, 7 }, .{ 3, 2 }, .{ 5, 4 }, .{ 3, 5 }, .{ 5, 5 }, .{ 4, 2 }, .{ 6, 3 }, .{ 4, 7 }, .{ 3, 4 }, .{ 7, 3 }, .{ 4, 5 }, .{ 4, 4 } } },
    .{ .name = "ze", .speed = 224, .tiles = &.{ .{ 5, 7 }, .{ 6, 7 }, .{ 7, 7 }, .{ 1, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 5, 5 }, .{ 6, 5 }, .{ 7, 5 }, .{ 1, 7 }, .{ 2, 7 }, .{ 3, 7 }, .{ 5, 3 }, .{ 6, 3 }, .{ 7, 3 }, .{ 3, 4 }, .{ 2, 5 }, .{ 1, 6 }, .{ 5, 4 }, .{ 5, 6 } } },
};
