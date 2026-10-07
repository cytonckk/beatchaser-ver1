// the placeholder sprite only exists so the room editor shows the art. in game we draw the real
// thing straight from the tileset, same as everything else - see KEY_TILE_* in scr_config.gml
var _left = (KEY_TILE_COL - 1) * TILESET_TILE_SIZE;
var _top  = (KEY_TILE_ROW - 1) * TILESET_TILE_SIZE;

draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y + pickup_bob_offset(x + y));
