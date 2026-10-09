// --- level editor ---
// left side: the map, scrolls vertically. right side: the wall tile palette, then the colour
// picker (click a swatch, drag its R/G/B sliders - the tiles are recoloured by sh_tile_recolor).
// left mouse paints the selected tile, right mouse erases, mouse wheel / W S scrolls, ESC goes
// back to the menu. see the EDITOR_* macros in scr_config.gml.

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way.
// rm_editor's view is 400x225 so there's room for the palette next to the 256px wide map
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

// tiles are stored as an index into the sheet: (row - 1) * sheet_columns + (column - 1), or -1 for empty.
// for walls that index is the auto-tiled piece, so the row says which wall style it is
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

// palette: one entry per wall style, shown as its standalone piece (column 1). since walls
// auto-tile, picking a style is all the player needs to do - the column gets worked out per cell
palette = [];
var _wall_rows = EDITOR_WALL_TILE_ROWS;

for (var i = 0; i < array_length(_wall_rows); i++)
{
    array_push(palette, {
        tile : (_wall_rows[i] - 1) * sheet_columns,
        px   : i,
        py   : 0,
    });
}

// player's colours (outline, base 1, base 2, base 3), also kept for the session like the map
if (!variable_global_exists("editor_colors"))
{
    global.editor_colors = EDITOR_DEFAULT_COLORS;
}

selected = palette[0].tile;
scroll_y = 0;

// screen layout (GUI px)
map_width     = EDITOR_MAP_COLUMNS * EDITOR_TILE_SIZE;
map_height    = EDITOR_MAP_ROWS * EDITOR_TILE_SIZE;
palette_x     = map_width + 8;
palette_y     = 20;

// colour picker, under the palette
swatch_y        = 92;
swatch_spacing  = 32;
selected_color  = 0;  // which of global.editor_colors the sliders are editing
slider_x        = palette_x + 14;
slider_y        = 134; // R, then G and B below it
slider_spacing  = 18;
slider_width    = 96;
slider_height   = 8;
dragging_slider = -1;  // 0/1/2 = R/G/B while the mouse is held on one
reset_y         = 204;

hover_cx = -1;
hover_cy = -1;

u_outline = shader_get_uniform(sh_tile_recolor, "u_outline");
u_base1   = shader_get_uniform(sh_tile_recolor, "u_base1");
u_base2   = shader_get_uniform(sh_tile_recolor, "u_base2");
u_base3   = shader_get_uniform(sh_tile_recolor, "u_base3");

// sets sh_tile_recolor with the player's colours - everything drawn from the tileset until
// shader_reset() comes out recoloured. only draw sprites while it's set: plain shapes and text
// would get recoloured too (they sample a white texture, which counts as the outline colour)
recolor_begin = function()
{
    shader_set(sh_tile_recolor);
    var _uniforms = [u_outline, u_base1, u_base2, u_base3];
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _c = global.editor_colors[i];
        shader_set_uniform_f(_uniforms[i], colour_get_red(_c) / 255, colour_get_green(_c) / 255, colour_get_blue(_c) / 255);
    }
};

color_to_hex = function(_c)
{
    var _digits = "0123456789ABCDEF";
    var _out = "#";
    var _parts = [colour_get_red(_c), colour_get_green(_c), colour_get_blue(_c)];
    for (var i = 0; i < 3; i++)
    {
        _out += string_char_at(_digits, (_parts[i] div 16) + 1) + string_char_at(_digits, (_parts[i] mod 16) + 1);
    }
    return _out;
};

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

is_wall_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= EDITOR_MAP_COLUMNS || _cy >= EDITOR_MAP_ROWS) return false;
    if (is_border_cell(_cx, _cy)) return false;
    return (global.editor_map[_cx][_cy] >= 0);
};

// re-picks the auto-tiled piece for one wall cell from its neighbours (see the table in scr_config.gml).
// keeps the cell's wall style (its row), only changes the column. does nothing to empty cells
autotile_cell = function(_cx, _cy)
{
    if (!is_wall_at(_cx, _cy)) return;

    var _mask = is_wall_at(_cx + 1, _cy)
              | (is_wall_at(_cx, _cy - 1) << 1)
              | (is_wall_at(_cx - 1, _cy) << 2)
              | (is_wall_at(_cx, _cy + 1) << 3);

    var _row = global.editor_map[_cx][_cy] div sheet_columns;
    global.editor_map[_cx][_cy] = _row * sheet_columns + _mask;
};

// places (_tile >= 0, any piece of the wall style to use) or erases (-1) a wall, then re-tiles it
// and its 4 neighbours, since each of them may have just gained or lost a connection
set_wall = function(_cx, _cy, _tile)
{
    var _old = global.editor_map[_cx][_cy];
    var _new = (_tile < 0) ? -1 : (_tile div sheet_columns) * sheet_columns;

    // already this style (or already empty)? nothing changes, so skip the re-tiling while click-dragging
    if (_new < 0 ? (_old < 0) : (_old >= 0 && _old div sheet_columns == _new div sheet_columns)) return;

    global.editor_map[_cx][_cy] = _new;
    autotile_cell(_cx, _cy);
    autotile_cell(_cx - 1, _cy);
    autotile_cell(_cx + 1, _cy);
    autotile_cell(_cx, _cy - 1);
    autotile_cell(_cx, _cy + 1);
};

draw_sheet_tile = function(_tile, _x, _y)
{
    var _left = (_tile mod sheet_columns) * EDITOR_TILE_SIZE;
    var _top  = (_tile div sheet_columns) * EDITOR_TILE_SIZE;
    draw_sprite_part(EDITOR_TILESET, 0, _left, _top, EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y);
};
