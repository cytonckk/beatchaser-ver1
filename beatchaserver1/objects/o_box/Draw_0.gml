// the placeholder sprite only exists so the room editor shows where this is. in game we draw
// the real art straight from the tileset, same as everything else - see BOX_TILE_* in scr_config.gml
var _left = (BOX_TILE_COL - 1) * TILESET_TILE_SIZE;
var _top  = (BOX_TILE_ROW - 1) * TILESET_TILE_SIZE;


draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y);

if (on_plate(move_to_x, move_to_y))
{
    draw_set_color($A0F450);
    draw_rectangle(x, y, x + 16, y + 1, false);
    draw_rectangle(x, y + 15, x + 16, y + 16, false);
    draw_rectangle(x, y, x + 1, y + 16, false);
    draw_rectangle(x + 15, y, x + 16, y + 16, false);
    draw_set_color(c_white);
}
