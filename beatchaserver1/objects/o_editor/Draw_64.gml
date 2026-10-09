var _size  = EDITOR_TILE_SIZE;
var _gui_h = display_get_gui_height();
var _sy    = round(scroll_y);

// --- map (only the rows on screen) ---
var _first_row = max(0, _sy div _size);
var _last_row  = min(EDITOR_MAP_ROWS - 1, (_sy + _gui_h) div _size);

// tiles first, recoloured...
recolor_begin();
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        var _tile = is_border_cell(_cx, _cy) ? border_tile_at(_cx, _cy) : global.editor_map[_cx][_cy];
        if (_tile >= 0) draw_sheet_tile(_tile, _cx * _size, _cy * _size - _sy);
    }
}

// hover preview: ghost of the selected tile
if (hover_cx >= 0)
{
    var _left = (selected mod sheet_columns) * _size;
    var _top  = (selected div sheet_columns) * _size;
    draw_sprite_part_ext(EDITOR_TILESET, 0, _left, _top, _size, _size, hover_cx * _size, hover_cy * _size - _sy, 1, 1, c_white, 0.5);
}
shader_reset();

// ...then the grid and outlines on top, unrecoloured
draw_set_alpha(0.15);
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        // faint grid on empty cells so it's clear where tiles snap to
        if (is_border_cell(_cx, _cy) || global.editor_map[_cx][_cy] >= 0) continue;
        var _x = _cx * _size;
        var _y = _cy * _size - _sy;
        draw_rectangle_color(_x, _y, _x + _size - 1, _y + _size - 1, c_white, c_white, c_white, c_white, true);
    }
}
draw_set_alpha(1);

if (hover_cx >= 0)
{
    var _hx = hover_cx * _size;
    var _hy = hover_cy * _size - _sy;
    draw_rectangle_color(_hx, _hy, _hx + _size - 1, _hy + _size - 1, c_yellow, c_yellow, c_yellow, c_yellow, true);
}

// --- side panel ---
draw_set_color(c_black);
draw_rectangle(map_width, 0, display_get_gui_width(), _gui_h, false);
draw_set_color(c_dkgray);
draw_line(map_width, 0, map_width, _gui_h);

draw_set_color(c_white);
draw_text(palette_x, 2, "WALLS");

recolor_begin();
for (var i = 0; i < array_length(palette); i++)
{
    var _p = palette[i];
    draw_sheet_tile(_p.tile, palette_x + _p.px * _size, palette_y + _p.py * _size);
}
shader_reset();

for (var i = 0; i < array_length(palette); i++)
{
    var _p = palette[i];
    if (_p.tile != selected) continue;
    var _px = palette_x + _p.px * _size;
    var _py = palette_y + _p.py * _size;
    draw_rectangle_color(_px, _py, _px + _size - 1, _py + _size - 1, c_yellow, c_yellow, c_yellow, c_yellow, true);
}

// --- colour picker ---
var _names = EDITOR_COLOR_NAMES;
for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
{
    var _sx = palette_x + i * swatch_spacing;
    var _c  = global.editor_colors[i];
    draw_rectangle_color(_sx, swatch_y, _sx + _size - 1, swatch_y + _size - 1, _c, _c, _c, _c, false);

    var _frame = (i == selected_color) ? c_yellow : c_dkgray;
    draw_rectangle_color(_sx - 1, swatch_y - 1, _sx + _size, swatch_y + _size, _frame, _frame, _frame, _frame, true);

    draw_set_color((i == selected_color) ? c_yellow : c_gray);
    draw_text(_sx, swatch_y + _size + 2, _names[i]);
}

var _sel   = global.editor_colors[selected_color];
var _rgb   = [colour_get_red(_sel), colour_get_green(_sel), colour_get_blue(_sel)];
var _label = ["R", "G", "B"];
var _tint  = [c_red, c_lime, c_blue];

for (var i = 0; i < 3; i++)
{
    var _by = slider_y + i * slider_spacing;
    var _fill = slider_x + slider_width * _rgb[i] / 255;

    draw_set_color(c_gray);
    draw_text(palette_x, _by - 4, _label[i]);

    draw_set_color(c_dkgray);
    draw_rectangle(slider_x, _by, slider_x + slider_width, _by + slider_height, false);
    draw_set_color(_tint[i]);
    draw_rectangle(slider_x, _by, _fill, _by + slider_height, false);
    draw_set_color(c_white);
    draw_rectangle(_fill - 1, _by - 2, _fill + 1, _by + slider_height + 2, false);
}

draw_set_color(c_gray);
draw_text(palette_x + 64, reset_y, color_to_hex(_sel));
draw_set_color(c_white);
draw_text(palette_x, reset_y, "RESET");
