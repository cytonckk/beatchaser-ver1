// parent of the 4 direction belts (o_conveyor_right/up/left/down) - don't place this one directly.
// each child sets these in its own Create event, right after calling event_inherited() here.
push_x  = 0;              // which way the belt sends whoever stands on it, -1/0/1
push_y  = 0;
belt_col = CONVEYOR_COL_RIGHT; // which column of the tileset holds this belt's art
