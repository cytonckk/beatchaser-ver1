// --- get pushed right by every expanded button to the left of this one in the same row, then
// shift back left by half of the whole row's growth so the row stays centred where it was placed ---
// done in End Step so every button's draw_w for this frame is already updated
var _push   = 0;
var _growth = 0;
with (o_menu_button)
{
    if (abs(y - other.y) < sprite_height)
    {
        var _grown = (round(draw_w) - base_w) * base_xscale;
        _growth += _grown;
        if (id != other.id && home_x < other.home_x) _push += _grown;
    }
}
x = home_x + _push - round(_growth / 2);
