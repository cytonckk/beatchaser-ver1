// --- death wipe: spr_transition slides left to right across the whole screen ---
// drawn on the GUI layer at a very low depth (see where o_player creates it) so it covers the
// game, the beat HUD and everything else. the sprite is 3 screens wide with a solid middle and a
// halftone edge on each side, so it starts fully off the left edge (its right edge at x = 0) and
// ends fully off the right edge (its left edge at x = screen width).
var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();
var _spr_w = sprite_get_width(spr_transition);
var _spr_h = sprite_get_height(spr_transition);

var _t = clamp(timer / TRANSITION_DURATION, 0, 1);
var _x = lerp(-_spr_w, _gui_w, _t);

// snap to the grid so it moves in whole cells like everything else in the game
_x = floor(_x / GRID_SIZE) * GRID_SIZE;

draw_sprite_ext(spr_transition, 0, _x, 0, 1, _gui_h / _spr_h, 0, c_white, 1);
