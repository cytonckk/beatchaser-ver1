if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace))
{
    audio_stop_sound(snd_music);
    room_goto(rm_menu);
    exit;
}

// --- finish the step we're on ---
if (move_t < 1)
{
    move_t = min(move_t + (delta_time / 1000000) / WORLD_STEP_TIME, 1);
    x = lerp(move_from_x, move_to_x, ease_out_sine(move_t));
    y = lerp(move_from_y, move_to_y, ease_out_sine(move_t));
}

// --- start the next one while a direction is held (straight away, so walking doesn't stutter) ---
if (move_t >= 1)
{
    x = move_to_x;
    y = move_to_y;

    var _hx = (keyboard_check(ord("D")) || keyboard_check(vk_right)) - (keyboard_check(ord("A")) || keyboard_check(vk_left));
    var _hy = (keyboard_check(ord("S")) || keyboard_check(vk_down))  - (keyboard_check(ord("W")) || keyboard_check(vk_up));
    if (_hx != 0) _hy = 0; // no diagonals

    if (_hx != 0 || _hy != 0)
    {
        dir_x = _hx;
        dir_y = _hy;
        var _tx = x + _hx * GRID_SIZE;
        var _ty = y + _hy * GRID_SIZE;
        var _inside = (_tx >= 0 && _ty >= 0 && _tx + GRID_SIZE <= room_width && _ty + GRID_SIZE <= room_height);
        if (_inside && instance_position(_tx + GRID_SIZE / 2, _ty + GRID_SIZE / 2, o_hitbox) == noone)
        {
            move_from_x = x;
            move_from_y = y;
            move_to_x   = _tx;
            move_to_y   = _ty;
            move_t      = 0;
        }
    }
}

// --- standing on a level: ENTER / SPACE plays it ---
node_here = (move_t >= 1) ? instance_position(x + GRID_SIZE / 2, y + GRID_SIZE / 2, o_level_node) : noone;
if (node_here != noone && (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)))
{
    node_here.enter();
    exit;
}

depth = -y;
