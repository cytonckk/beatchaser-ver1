// the level's FRONT layer: Draw End runs after every Draw event, so it covers the player and
// everything else in the room. pulses on the beat like the other layers (see the Draw event)
scr_tiles_pulse_begin();
level_draw_layer(EDITOR_LAYER_FRONT, 0, global.editor_rows - 1, 0, global.beat_in_measure - 1);
scr_tiles_pulse_end();
