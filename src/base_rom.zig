//! Which ROM the game's assets were built from: the US one, which the port is
//! written for, or the Japanese. The first language in the assets is the
//! ROM's own, so that's where it shows.
const util = @import("util.zig");
const main_mod = @import("main.zig");
const japanese = @import("asset_japanese.zig");
const alttpr_font = @import("rando/alttpr_font.zig");

const MemBlk = util.MemBlk;

/// kDialogueMap's first language: its text's and its font's index, and its
/// flags (asset_dialogue.zig's buildLanguages).
pub fn language() [3]u8 {
    const conf = util.FindIndexInMemblk(main_mod.FindInAssetArray(96, 0), 1);
    return if (conf.ptr != null and conf.size >= 3) conf.ptr.?[0..3].* else @splat(0);
}

pub fn isJapanese() bool {
    return language()[2] & japanese.kFlag != 0;
}

/// The font the port's menus and its own text are written in, with the US
/// alphabet's letters in the US font's places: the US one, or the one made
/// of the Japanese game's letters to stand in for it.
pub fn menuFont() MemBlk {
    return main_mod.FindInAssetArray(95, if (isJapanese()) japanese.kMenuFont else 0);
}

/// The font for text the port draws itself, as against the game's tiles: the
/// US one, or with the Japanese ROM one with small letters and the US
/// letters' widths, which the port's menus are laid out for.
pub fn textFont() MemBlk {
    const font = menuFont();
    if (!isJapanese()) return font;
    const glyphs = util.FindIndexInMemblk(font, 0);
    const widths = util.FindIndexInMemblk(font, 1);
    if (glyphs.ptr == null or widths.ptr == null) return font;
    return alttpr_font.narrowFont(glyphs.ptr.?[0..glyphs.size], widths.ptr.?[0..widths.size]);
}

/// The item menu's words out of the Japanese ROM, or null with the US one,
/// whose words are hud_tables.zig's.
pub fn itemText() ?*align(1) const japanese.ItemText {
    if (!isJapanese()) return null;
    const blk = util.FindIndexInMemblk(menuFont(), 2);
    if (blk.ptr == null or blk.size != @sizeOf(japanese.ItemText)) return null;
    return @ptrCast(blk.ptr.?);
}
