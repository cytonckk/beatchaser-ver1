// the selected button is full brightness, the rest are dimmed. a button held down with the mouse
// sinks 1px
var _is_sel  = false;
var _is_down = false;
if (instance_exists(o_menu))
{
    _is_sel  = (o_menu.selected == id);
    _is_down = (o_menu.pressed == id && o_menu.hovered == id);
}
var _dy   = _is_down ? 1 : 0;
var _tint = _is_sel ? c_white : MENU_IDLE_TINT;

var _w = round(draw_w);
if (wide_sprite != -1 && _w > base_w)
{
    // part-expanded: the wide sprite's left side up to the current width, then its right-hand
    // border on the end so the edge stays clean while the name slides into view
    var _full = sprite_get_width(wide_sprite);
    var _h    = sprite_get_height(wide_sprite);
    var _cap_x = x + (_w - MENU_EXPAND_CAP) * base_xscale;
    draw_sprite_part_ext(wide_sprite, 0, 0, 0, _w - MENU_EXPAND_CAP, _h, x, y + _dy, base_xscale, image_yscale, _tint, image_alpha);
    draw_sprite_part_ext(wide_sprite, 0, _full - MENU_EXPAND_CAP, 0, MENU_EXPAND_CAP, _h, _cap_x, y + _dy, base_xscale, image_yscale, _tint, image_alpha);
}
else
{
    // drawn at base_xscale: image_xscale is the stretched collision mask on expanding buttons
    draw_sprite_ext(sprite_index, image_index, x, y + _dy, base_xscale, image_yscale, image_angle, _tint, image_alpha);
}

if (label != "")
{
    var _cx = (bbox_left + bbox_right + 1) / 2;
    var _cy = (bbox_top + bbox_bottom + 1) / 2 + _dy;
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_black);
    draw_text(_cx + 1, _cy + 1, label);
    draw_set_color(_tint);
    draw_text(_cx, _cy, label);
    draw_set_color(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
