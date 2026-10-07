// drawn straight from the tileset like the key and door - see CHECKPOINT_* in scr_config.gml.
// once picked up we swap to the "active" art and stop bobbing
var _col = active ? CHECKPOINT_ACTIVE_TILE_COL : CHECKPOINT_TILE_COL;
var _bob = active ? 0 : pickup_bob_offset(x + y);

var _left = (_col - 1) * TILESET_TILE_SIZE;
var _top  = (CHECKPOINT_TILE_ROW - 1) * TILESET_TILE_SIZE;

draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y + _bob);
