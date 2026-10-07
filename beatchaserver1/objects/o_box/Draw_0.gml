// the placeholder sprite only exists so the room editor shows where this is. in game we draw
// the real art straight from the tileset, same as everything else - see BOX_TILE_* in scr_config.gml
var _left = (BOX_TILE_COL - 1) * TILESET_TILE_SIZE;
var _top  = (BOX_TILE_ROW - 1) * TILESET_TILE_SIZE;


draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y);
