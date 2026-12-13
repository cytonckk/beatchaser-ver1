// a dark bar, brighter with an outline while selected; name on the left, "< value >" on the right
var _is_sel  = false;
var _is_down = false;
if (instance_exists(o_menu))
{
    _is_sel  = (o_menu.selected == id);
    _is_down = (o_menu.pressed == id && o_menu.hovered == id);
}
var _dy   = _is_down ? 1 : 0;
var _tint = _is_sel ? c_white : MENU_IDLE_TINT;

var _l = bbox_left;
var _t = bbox_top + _dy;
var _r = bbox_right;
var _b = bbox_bottom + _dy;

draw_set_alpha(_is_sel ? 0.75 : 0.45);
draw_set_color(c_black);
draw_rectangle(_l, _t, _r, _b, false);
draw_set_alpha(1);
if (_is_sel)
{
    draw_set_color(c_white);
    draw_rectangle(_l, _t, _r, _b, true);
}

var _cy = (_t + _b + 1) / 2;
draw_set_valign(fa_middle);
draw_set_color(_tint);

draw_set_halign(fa_left);
draw_text_transformed(_l + 4, _cy, option_name, 0.5, 0.5, 0);

var _value = value_text();
draw_set_halign(fa_right);
draw_text_transformed(_r - 4, _cy, _is_sel ? "<  " + _value + "  >" : _value, 0.5, 0.5, 0);

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
