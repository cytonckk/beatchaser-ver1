// snap spawn position onto the movement grid
x = round(x / GRID_SIZE) * GRID_SIZE;
y = round(y / GRID_SIZE) * GRID_SIZE;

move_from_x = x;
move_from_y = y;
move_to_x   = x;
move_to_y   = y;

// where we respawn after dying to a spike - the room start until a checkpoint is touched
spawn_x = x;
spawn_y = y;

// current heading -- 0,0 means stationary until the first direction is pressed
dir_x = 0;
dir_y = 0;

// animated sprite, drawn straight from the tileset - see PLAYER_* macros in scr_config.gml
anim_frame = 0;

// keys picked up so far - each one opens a single door (see o_key / o_door)
keys = 0;

// true once we step onto an o_goal: we stop moving and wait for a key to leave the level
finished = false;
