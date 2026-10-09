var _size  = EDITOR_TILE_SIZE;
var _gui_h = display_get_gui_height();
var _sy    = round(scroll_y);

// --- map (only the rows on screen) ---
var _first_row = max(0, _sy div _size);
var _last_row  = min(EDITOR_MAP_ROWS - 1, (_sy + _gui_h) div _size);

for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        var _x = _cx * _size;
        var _y = _cy * _size - _sy;
        var _tile = is_border_cell(_cx, _cy) ? border_tile_at(_cx, _cy) : global.editor_map[_cx][_cy];

        if (_tile >= 0)
        {
            draw_sheet_tile(_tile, _x, _y);
        }
        else
        {
            // faint grid on empty cells so it's clear where tiles snap to
            draw_set_alpha(0.15);
            draw_rectangle_color(_x, _y, _x + _size - 1, _y + _size - 1, c_white, c_white, c_white, c_white, true);
            draw_set_alpha(1);
        }
    }
}

// hover preview: ghost of the selected tile + outline
if (hover_cx >= 0)
{
    var _hx = hover_cx * _size;
    var _hy = hover_cy * _size - _sy;
    var _left = (selected mod sheet_columns) * _size;
    var _top  = (selected div sheet_columns) * _size;
    draw_sprite_part_ext(EDITOR_TILESET, 0, _left, _top, _size, _size, _hx, _hy, 1, 1, c_white, 0.5);
    draw_rectangle_color(_hx, _hy, _hx + _size - 1, _hy + _size - 1, c_yellow, c_yellow, c_yellow, c_yellow, true);
}

// --- side panel ---
draw_set_color(c_black);
draw_rectangle(map_width, 0, display_get_gui_width(), _gui_h, false);
draw_set_color(c_dkgray);
draw_line(map_width, 0, map_width, _gui_h);

draw_set_color(c_white);
draw_text(palette_x, 2, "WALLS");

for (var i = 0; i < array_length(palette); i++)
{
    var _p  = palette[i];
    var _px = palette_x + _p.px * _size;
    var _py = palette_y + _p.py * _size;
    draw_sheet_tile(_p.tile, _px, _py);

    if (_p.tile == selected)
    {
        draw_rectangle_color(_px, _py, _px + _size - 1, _py + _size - 1, c_yellow, c_yellow, c_yellow, c_yellow, true);
    }
}
