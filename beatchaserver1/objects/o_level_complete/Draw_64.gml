timer += delta_time / 1000000;

var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();

// darken the level behind the banner
draw_set_alpha(0.6);
draw_set_color(c_black);
draw_rectangle(0, 0, _gui_w, _gui_h, false);
draw_set_alpha(1);

// title grows in from nothing with the same elastic snap the player moves with
var _scale = ease_out_elastic(clamp(timer / LEVEL_COMPLETE_POP_TIME, 0, 1));

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

draw_set_color(c_white);
draw_text_transformed(_gui_w / 2, _gui_h / 2 - 8, "LEVEL COMPLETE", _scale, _scale, 0);

draw_set_color(c_gray);
var _back = (room == rm_playtest) ? "ENTER - back to editor" : "ENTER - back to world";
draw_text_transformed(_gui_w / 2, _gui_h / 2 + 10, _back, EDITOR_UI_TEXT_SCALE, EDITOR_UI_TEXT_SCALE, 0);

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);
