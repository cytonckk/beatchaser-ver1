// the level, behind the player (whose depth is -y). drawn through the "tiles" layer's pulse
// surface so the walls flash on the beat like rm_game's (see scr_tiles_pulse.gml). every piece
// uses its colours for the current beat of the measure
scr_tiles_pulse_begin();
var _beat = global.beat_in_measure - 1;
level_draw_cells(0, global.editor_rows - 1, 0, _beat, 0, true);
level_draw_texts(0, global.editor_rows - 1, 0, _beat); // pixel font, on the same grid as the tiles

// doors, keys and crates come and go / move, so they're drawn where their objects are now: an
// opened door or picked-up key is gone, a crate is wherever it's been pushed (mid-slide included)
shader_set(sh_tile_recolor);
with (o_door)
{
    level_recolor_apply(level_cell_set_beat(editor_cx, editor_cy, _beat));
    level_draw_interact(EDITOR_PIECE_DOOR, x, y);
}
with (o_key)
{
    level_recolor_apply(level_cell_set_beat(editor_cx, editor_cy, _beat));
    level_draw_interact(EDITOR_PIECE_KEY, x, y + pickup_bob_offset(x + y));
}
with (o_box)
{
    level_recolor_apply(level_cell_set_beat(editor_cx, editor_cy, _beat));
    level_draw_interact(EDITOR_PIECE_CRATE, x, y);
}
shader_reset();
scr_tiles_pulse_end();
