// the placeholder sprite only exists so the room editor shows which way the belt faces.
// in game we draw the real art straight from the tileset instead, flipping between the two
// animation rows on a shared real-time clock (not the beat), so every belt in the room animates
// together no matter which one was placed first
var _frame = floor(current_time / 1000 / CONVEYOR_FRAME_INTERVAL) mod CONVEYOR_FRAME_COUNT;
var _left  = (belt_col - 1) * TILESET_TILE_SIZE;
var _top   = (CONVEYOR_TILE_ROW + _frame - 1) * TILESET_TILE_SIZE;

draw_sprite_part(TILESET_SPRITE, 0, _left, _top, TILESET_TILE_SIZE, TILESET_TILE_SIZE, x, y);
