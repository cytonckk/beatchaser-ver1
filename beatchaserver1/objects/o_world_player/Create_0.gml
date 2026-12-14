// --- the player in the level select world (rm_world) ---
// walks cell to cell (hold a direction to keep going), blocked by o_hitbox like in the levels.
// standing on an o_level_node shows its name, and ENTER / SPACE starts it. ESC goes back to the menu.
// drawn in the skin picked on the PROFILE page. the room's view follows this object.
gpu_set_texfilter(false);
achievement_unlock("explorer");

x = round(x / GRID_SIZE) * GRID_SIZE;
y = round(y / GRID_SIZE) * GRID_SIZE;

// coming back from a level (level_exit): stand on the node that started it
if (variable_global_exists("world_returning") && global.world_returning)
{
    global.world_returning = false;
    if (variable_global_exists("world_return_pos")) { x = global.world_return_pos[0]; y = global.world_return_pos[1]; }
}

move_from_x = x;
move_from_y = y;
move_to_x   = x;
move_to_y   = y;
move_t      = 1;     // 0..1 through the current step, 1 = standing still
dir_x       = 0;     // facing - down to start with
dir_y       = 1;
node_here   = noone; // the o_level_node we're standing on

function map_direction(_key, _arrow)
{
    return keyboard_check(_key) || keyboard_check_pressed(_key)
        || keyboard_check(_arrow) || keyboard_check_pressed(_arrow);
}
