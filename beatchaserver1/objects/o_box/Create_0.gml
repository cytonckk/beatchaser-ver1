// a pushable sokoban-style box - see BOX_TILE_* in scr_config.gml for its art, and
// the push logic in o_player's Step event (searches for o_box ahead of each step).
// snap spawn position onto the movement grid, same as o_player
x = round(x / GRID_SIZE) * GRID_SIZE;
y = round(y / GRID_SIZE) * GRID_SIZE;

move_from_x = x;
move_from_y = y;
move_to_x   = x;
move_to_y   = y;
