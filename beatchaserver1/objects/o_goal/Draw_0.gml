// TEMP finish tile - drawn from its own placeholder sprite (spr_goal) rather than the tileset.
// flashes white on the beat with the same additive overdraw and WALL_PULSE_* settings as the walls
draw_self();

if (WALL_PULSE_ENABLED)
{
    var _on_pulse_beat = !WALL_PULSE_EVERY_OTHER_BEAT || (global.beat_total mod 2 == 0);
    var _pulse = exp(-WALL_PULSE_DECAY * global.beat_progress) * WALL_PULSE_STRENGTH;

    if (_on_pulse_beat && _pulse > 0.001)
    {
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(sprite_index, image_index, x, y, 1, 1, 0, c_white, min(_pulse, 1));
        gpu_set_blendmode(bm_normal);
    }
}
