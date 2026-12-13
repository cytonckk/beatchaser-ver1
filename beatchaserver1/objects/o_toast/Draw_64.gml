if (!variable_global_exists("toast_queue") || array_length(global.toast_queue) == 0) { instance_destroy(); exit; }

timer += delta_time / 1000000;
if (timer >= TOAST_TIME)
{
    array_delete(global.toast_queue, 0, 1);
    timer = 0;
    exit;
}

// slide down from above the screen, hold, slide back up
var _in    = ease_out_sine(timer / TOAST_SLIDE);
var _out   = ease_out_sine((TOAST_TIME - timer) / TOAST_SLIDE);
var _show  = min(_in, _out);

var _w = 112;
var _h = 22;
var _x = display_get_gui_width() - _w - 2;
var _y = round(lerp(-_h - 1, 2, _show));

draw_set_alpha(0.85);
draw_set_color(c_black);
draw_rectangle(_x, _y, _x + _w, _y + _h, false);
draw_set_alpha(1);
draw_set_color(c_yellow);
draw_rectangle(_x, _y, _x + _w, _y + _h, true);

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_text_transformed(_x + 4, _y + 2, "ACHIEVEMENT UNLOCKED", 0.4, 0.4, 0);
draw_set_color(c_white);
draw_text_transformed(_x + 4, _y + 10, global.toast_queue[0], 0.6, 0.6, 0);

draw_set_color(c_white);
