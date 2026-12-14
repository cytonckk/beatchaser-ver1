// --- the background level, centred on the screen and darkened (see MENU_BG_* in scr_config.gml) ---
if (is_undefined(bg_level)) exit;

var _view_x = camera_get_view_x(view_camera[0]);
var _view_y = camera_get_view_y(view_camera[0]);
var _view_w = camera_get_view_width(view_camera[0]);
var _view_h = camera_get_view_height(view_camera[0]);

// Travel across the full map at native scale and ease into each turn.
var _overflow = bg_level.editor_cols * EDITOR_TILE_SIZE - _view_w;
var _pan = 0.5 - 0.5 * cos(current_time * pi / (1000 * MENU_BG_PAN_SECONDS));
var _x = _view_x - round(_overflow * _pan);
var _y = _view_y + floor((_view_h - bg_level.editor_rows * EDITOR_TILE_SIZE) / 2);
var _beat = floor(current_time / (1000 * BEAT_LENGTH)) mod BEATS_PER_MEASURE;
level_draw_separate(bg_level, _x, _y, _beat);

draw_set_alpha(MENU_BG_DARKEN);
draw_set_color(c_black);
draw_rectangle(_view_x, _view_y, _view_x + _view_w, _view_y + _view_h, false);
draw_set_alpha(1);
draw_set_color(c_white);
