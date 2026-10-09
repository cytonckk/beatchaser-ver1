var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();

draw_set_halign(fa_center);
draw_set_valign(fa_middle);
draw_set_color(c_white);

draw_text(_gui_w / 2, _gui_h * 0.3, "BEATCHASER");

for (var i = 0; i < array_length(options); i++)
{
    var _label = (i == selected) ? "> " + options[i] + " <" : options[i];
    draw_set_color((i == selected) ? c_yellow : c_gray);
    draw_text(_gui_w / 2, _gui_h * 0.6 + i * 16, _label);
}

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
