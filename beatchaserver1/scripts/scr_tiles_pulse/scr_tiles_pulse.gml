// hooked up to the "tiles" room layer via layer_script_begin/end in o_music's Create event.
// redirects that layer's drawing into a surface so the beat-flash blends only its own
// pixels, instead of washing out the player/spikes/floor drawn above or below it.

function scr_tiles_pulse_begin()
{
    if (!surface_exists(global.tiles_pulse_surface))
    {
        global.tiles_pulse_surface = surface_create(room_width, room_height);
    }

    surface_set_target(global.tiles_pulse_surface);
    draw_clear_alpha(c_black, 0);
}

function scr_tiles_pulse_end()
{
    surface_reset_target();

    draw_surface(global.tiles_pulse_surface, 0, 0);

    if (WALL_PULSE_ENABLED)
    {
        var _on_pulse_beat = !WALL_PULSE_EVERY_OTHER_BEAT || (global.beat_total mod 2 == 0);

        if (_on_pulse_beat)
        {
            // brightest right as the beat lands, decays across the rest of the beat
            var _pulse = exp(-WALL_PULSE_DECAY * global.beat_progress) * WALL_PULSE_STRENGTH;

            if (_pulse > 0.001)
            {
                gpu_set_blendmode(bm_add);
                draw_surface_ext(global.tiles_pulse_surface, 0, 0, 1, 1, 0, c_white, _pulse);
                gpu_set_blendmode(bm_normal);
            }
        }
    }
}
