if (global.beat_new)
{
    life += 1;

    if (life >= TRAIL_LIFETIME_BEATS)
    {
        instance_destroy();
        exit;
    }
}

// continuous shrink over the trail's whole lifetime (a scale, not a sprite swap)
var _life_progress = (life + global.beat_progress) / TRAIL_LIFETIME_BEATS;
scale_amt = lerp(1, TRAIL_MIN_SCALE, _life_progress);

// separately, flip through the tile-art frames on a real-time clock of its own,
// so it's independent of the song's 4/4 beat instead of stepping in lockstep with it
frame_timer += delta_time / 1000000;

var _frame_count = TRAIL_TILE_COL_END - TRAIL_TILE_COL_START + 1;

if (frame_timer >= TRAIL_FRAME_INTERVAL)
{
    frame_timer -= TRAIL_FRAME_INTERVAL;
    frame_index = (frame_index + 1) mod _frame_count;
}

// every trail piece reads the same global.beat_progress, so all of them bounce back
// together each beat instead of only whichever one was spawned most recently. the recoil
// distance itself starts at 0 and smoothly ramps up to the full TRAIL_PUSHBACK_DISTANCE
// over the trail's life, instead of recoiling at full strength the instant it's spawned
var _pushback_amt = lerp(0, TRAIL_PUSHBACK_DISTANCE, _life_progress);
var _bounce       = ease_out_elastic(global.beat_progress);

x = start_x + push_dir_x * _pushback_amt * _bounce;
y = start_y + push_dir_y * _pushback_amt * _bounce;

depth = -y + TRAIL_DEPTH_OFFSET;
