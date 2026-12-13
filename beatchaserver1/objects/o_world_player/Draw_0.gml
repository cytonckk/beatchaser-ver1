var _facing_col = PLAYER_COL_DOWN;
if (dir_x == 1)       _facing_col = PLAYER_COL_RIGHT;
else if (dir_x == -1) _facing_col = PLAYER_COL_LEFT;
else if (dir_y == -1) _facing_col = PLAYER_COL_UP;

// walk frames play through each step, same timing as o_player's beat walk; standing still holds frame 1
var _frame = (move_t < 1) ? player_walk_frame(move_t) : PLAYER_ANIM_SEQUENCE[array_length(PLAYER_ANIM_SEQUENCE) - 1];
player_skin_draw(_facing_col, _frame, x, y);
