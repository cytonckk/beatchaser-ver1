// --- hover expansion: ease draw_w toward the wide width while selected, back down when not ---
// retargeting mid-way starts the new ease from wherever it got to, so it never jumps
if (wide_sprite != -1)
{
    var _target = (instance_exists(o_menu) && o_menu.selected == id) ? sprite_get_width(wide_sprite) : base_w;
    if (_target != expand_to)
    {
        expand_from = draw_w;
        expand_to   = _target;
        expand_t    = 0;
    }
    expand_t = min(expand_t + (delta_time / 1000000) / MENU_EXPAND_TIME, 1);
    draw_w   = lerp(expand_from, expand_to, ease_out_sine(expand_t));

    // stretch the collision mask to match, so the mouse counts as over the name part too
    image_xscale = base_xscale * round(draw_w) / base_w;
}
