// --- bottom bar: the level we're standing on, or the controls ---
var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();
var _bar_h = 18;

draw_set_alpha(0.7);
draw_set_color(c_black);
draw_rectangle(0, _gui_h - _bar_h, _gui_w, _gui_h, false);
draw_set_alpha(1);

draw_set_valign(fa_middle);
var _cy = _gui_h - _bar_h / 2;

if (node_here != noone)
{
    // the level's name in the UI sheet's letters (see scr_ui_font.gml)
    ui_font_draw(node_here.level_name, 6, _cy - UI_FONT_SIZE / 2);
    draw_set_halign(fa_left);
    if (level_is_cleared(node_here.level_number))
    {
        draw_set_color(c_yellow);
        draw_text_transformed(6 + ui_font_width(node_here.level_name) + 8, _cy, "CLEARED", 0.5, 0.5, 0);
    }
    draw_set_halign(fa_right);
    draw_set_color(c_white);
    draw_text_transformed(_gui_w - 6, _cy, "ENTER - PLAY", 0.5, 0.5, 0);
}
else
{
    draw_set_halign(fa_left);
    draw_set_color(c_gray);
    draw_text_transformed(6, _cy, "ARROWS / WASD - MOVE", 0.5, 0.5, 0);
    draw_set_halign(fa_right);
    draw_text_transformed(_gui_w - 6, _cy, "ESC - MENU", 0.5, 0.5, 0);
}

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
