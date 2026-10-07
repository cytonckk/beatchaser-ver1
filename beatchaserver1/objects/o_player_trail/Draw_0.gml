// draw straight from the tileset image - row/columns set by TRAIL_* macros in scr_config.gml,
// scaled around the tile's center so it shrinks in place instead of toward a corner
var _col  = TRAIL_TILE_COL_START + frame_index;
var _left = (_col - 1) * TILESET_TILE_SIZE;
var _top  = (TRAIL_TILE_ROW - 1) * TILESET_TILE_SIZE;
var _half = TILESET_TILE_SIZE / 2;

var _draw_x = x + _half - _half * scale_amt;
var _draw_y = y + _half - _half * scale_amt;

draw_sprite_part_ext(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, _draw_x, _draw_y, scale_amt, scale_amt, c_white, 1);
