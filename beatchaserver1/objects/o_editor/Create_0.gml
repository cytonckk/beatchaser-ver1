// --- level editor ---
// left side: the map, scrolls vertically. right side: the wall tile palette.
// left mouse paints the selected tile, right mouse erases, mouse wheel / W S scrolls, ESC goes
// back to the menu. see the EDITOR_* macros in scr_config.gml.

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way.
// rm_editor's view is 400x225 so there's room for the palette next to the 256px wide map
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

// tiles are stored as an index into the sheet: (row - 1) * sheet_columns + (column - 1), or -1 for empty
sheet_columns = sprite_get_width(EDITOR_TILESET) div EDITOR_TILE_SIZE;

// the map lives in a global so it survives leaving the editor and coming back (for this session only)
if (!variable_global_exists("editor_map"))
{
    global.editor_map = array_create(EDITOR_MAP_COLUMNS);
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        global.editor_map[_cx] = array_create(EDITOR_MAP_ROWS, -1);
    }
}

// palette: every wall tile, wrapped every EDITOR_PALETTE_COLUMNS columns. each wrapped chunk keeps
// the wall rows stacked together like they are in the sheet, so matching pieces stay next to each other
palette = [];
var _wall_rows = EDITOR_WALL_TILE_ROWS;
var _row_count = array_length(_wall_rows);

for (var _col = 1; _col <= EDITOR_WALL_TILE_COL_COUNT; _col++)
{
    var _chunk = (_col - 1) div EDITOR_PALETTE_COLUMNS;
    for (var i = 0; i < _row_count; i++)
    {
        array_push(palette, {
            tile : (_wall_rows[i] - 1) * sheet_columns + (_col - 1),
            px   : (_col - 1) mod EDITOR_PALETTE_COLUMNS,
            py   : _chunk * _row_count + i,
        });
    }
}

selected = palette[0].tile;
scroll_y = 0;

// screen layout (GUI px)
map_width     = EDITOR_MAP_COLUMNS * EDITOR_TILE_SIZE;
map_height    = EDITOR_MAP_ROWS * EDITOR_TILE_SIZE;
palette_x     = map_width + 8;
palette_y     = 20;

hover_cx = -1;
hover_cy = -1;

is_border_cell = function(_cx, _cy)
{
    return (_cx == 0 || _cy == 0 || _cx == EDITOR_MAP_COLUMNS - 1 || _cy == EDITOR_MAP_ROWS - 1);
};

// which row-3 border tile goes in a border cell, depending on which corner / edge it's on
border_tile_at = function(_cx, _cy)
{
    var _left   = (_cx == 0);
    var _right  = (_cx == EDITOR_MAP_COLUMNS - 1);
    var _top    = (_cy == 0);
    var _bottom = (_cy == EDITOR_MAP_ROWS - 1);

    var _col;
    if (_top)         _col = _left ? EDITOR_BORDER_COL_TOP_LEFT    : (_right ? EDITOR_BORDER_COL_TOP_RIGHT    : EDITOR_BORDER_COL_TOP);
    else if (_bottom) _col = _left ? EDITOR_BORDER_COL_BOTTOM_LEFT : (_right ? EDITOR_BORDER_COL_BOTTOM_RIGHT : EDITOR_BORDER_COL_BOTTOM);
    else              _col = _left ? EDITOR_BORDER_COL_LEFT : EDITOR_BORDER_COL_RIGHT;

    return (EDITOR_BORDER_TILE_ROW - 1) * sheet_columns + (_col - 1);
};

draw_sheet_tile = function(_tile, _x, _y)
{
    var _left = (_tile mod sheet_columns) * EDITOR_TILE_SIZE;
    var _top  = (_tile div sheet_columns) * EDITOR_TILE_SIZE;
    draw_sprite_part(EDITOR_TILESET, 0, _left, _top, EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y);
};
