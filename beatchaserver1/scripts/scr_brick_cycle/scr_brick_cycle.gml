// scans the "tiles" layer once at room start for every cell using a bricks1 tile (see the
// BRICK_* macros in scr_config.gml), then on each beat re-points those cells at the matching
// tile in the next bricks set (bricks1 -> bricks2 -> bricks3 -> bricks1 -> ...).

function scr_brick_cycle_init()
{
    global.brick_phase = 0;
    global.brick_cells = [];

    if (!BRICK_CYCLE_ENABLED) return;

    var _tm = layer_tilemap_get_id(layer_get_id("tiles"));
    global.brick_tilemap = _tm;

    var _row_sets  = BRICK_ROW_SETS;
    var _set_count = array_length(_row_sets);
    var _w         = tilemap_get_width(_tm);
    var _h         = tilemap_get_height(_tm);

    for (var _yy = 0; _yy < _h; _yy++)
    {
        for (var _xx = 0; _xx < _w; _xx++)
        {
            var _tiledata = tilemap_get(_tm, _xx, _yy);
            var _index    = tile_get_index(_tiledata);
            var _row      = (_index div TILESET_COLUMNS) + 1; // 1-based
            var _col      = (_index mod TILESET_COLUMNS) + 1; // 1-based

            if (_col < BRICK_COL_MIN || _col > BRICK_COL_MAX) continue;

            // which row of the bricks1 pair this cell is using (0 = top, 1 = bottom)
            var _row_offset = -1;
            if (_row == _row_sets[0][0]) _row_offset = 0;
            else if (_row == _row_sets[0][1]) _row_offset = 1;

            if (_row_offset == -1) continue; // not a bricks1 tile - leave it alone

            var _variants = array_create(_set_count);
            for (var _v = 0; _v < _set_count; _v++)
            {
                var _variant_row   = _row_sets[_v][_row_offset];
                var _variant_index = (_variant_row - 1) * TILESET_COLUMNS + (_col - 1);
                _variants[_v]      = tile_set_index(_tiledata, _variant_index);
            }

            array_push(global.brick_cells, { x: _xx, y: _yy, variants: _variants });
        }
    }
}

function scr_brick_cycle_advance()
{
    if (!BRICK_CYCLE_ENABLED) return;
    if (array_length(global.brick_cells) == 0) return;

    global.brick_phase = (global.brick_phase + 1) mod array_length(BRICK_ROW_SETS);

    var _tm = global.brick_tilemap;
    for (var _i = 0; _i < array_length(global.brick_cells); _i++)
    {
        var _cell = global.brick_cells[_i];
        tilemap_set(_tm, _cell.variants[global.brick_phase], _cell.x, _cell.y);
    }
}
