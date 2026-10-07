// --- draw straight from the tileset, facing the same heading the arrow below points in ---
var _facing_col = PLAYER_COL_DOWN; // default facing until you make your first move

if (dir_x == 1)       _facing_col = PLAYER_COL_RIGHT;
else if (dir_x == -1) _facing_col = PLAYER_COL_LEFT;
else if (dir_y == 1)  _facing_col = PLAYER_COL_DOWN;
else if (dir_y == -1) _facing_col = PLAYER_COL_UP;

var _col  = _facing_col + anim_frame;
var _left = (_col - 1) * TILESET_TILE_SIZE;
var _top  = (PLAYER_TILE_ROW - 1) * TILESET_TILE_SIZE;

draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y);

// --- heading indicator: shows the direction you'll step in on the next beat ---
if (dir_x != 0 || dir_y != 0)
{
    // spr_arrow's art points up by default, so up = no rotation
    var arrow_angle = 0;
    if (dir_x == 1)       arrow_angle = 270; // right
    else if (dir_x == -1) arrow_angle = 90;  // left
    else if (dir_y == 1)  arrow_angle = 180; // down

    var ax = x + GRID_SIZE / 2 + dir_x * GRID_SIZE * 0.75;
    var ay = y + GRID_SIZE / 2 + dir_y * GRID_SIZE * 0.75;

    draw_sprite_ext(spr_arrow, 0, ax, ay, 1, 1, arrow_angle, c_white, 1);
}
