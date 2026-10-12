// --- get pushed right by every expanded button to the left of this one in the same row ---
// done in End Step so every button's draw_w for this frame is already updated
var _push = 0;
with (o_menu_button)
{
    if (id != other.id && home_x < other.home_x && abs(y - other.y) < sprite_height)
    {
        _push += (round(draw_w) - base_w) * base_xscale;
    }
}
x = home_x + _push;
