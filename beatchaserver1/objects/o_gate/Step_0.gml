unlocked = array_length(plates) > 0;
for (var i = 0; i < array_length(plates); i++)
{
    var _pad = plates[i];
    if (!instance_exists(_pad) || box_at(_pad.x, _pad.y) == noone)
    {
        unlocked = false;
        break;
    }
}
lift = clamp(lift + (unlocked ? 1 : -1) * delta_time / 180000, 0, 1);
