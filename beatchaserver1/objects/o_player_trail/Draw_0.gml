// the current skin's trail art (its own frames, or the default TRAIL_* ones in scr_config.gml - see
// player_skins() in scr_profile.gml), scaled around the tile's center so it shrinks in place
// instead of toward a corner
var _half   = TILESET_TILE_SIZE / 2;
var _draw_x = x + _half - _half * scale_amt;
var _draw_y = y + _half - _half * scale_amt;

player_skin_trail_draw(frame_index, _draw_x, _draw_y, scale_amt);
