// Frames 0–3 show the single or paired locks. Frames 4–7 retract the shutter.
var _frame = 0;
if (unlocked)
{
    _frame = 4 + min(3, floor(lift * 4));
}
else if (array_length(plates) == 2)
{
    _frame = 1;
    for (var i = 0; i < 2; i++)
    {
        var _pad = plates[i];
        if (instance_exists(_pad) && box_at(_pad.x, _pad.y) != noone)
            _frame = 2 + i;
    }
}
draw_sprite(spr_gate, _frame, x, y);
