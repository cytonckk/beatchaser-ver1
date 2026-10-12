// the level, behind the player (whose depth is -y). drawn through the "tiles" layer's pulse
// surface so the walls flash on the beat like rm_game's (see scr_tiles_pulse.gml). every piece
// uses its colours for the current beat of the measure
scr_tiles_pulse_begin();
level_draw_cells(0, global.editor_rows - 1, 0, global.beat_in_measure - 1);
scr_tiles_pulse_end();
