var _size  = EDITOR_TILE_SIZE;
var _gui_h = display_get_gui_height();
var _sy    = round(scroll_y);
var _defaults = EDITOR_DEFAULT_COLORS;

// --- map (only the rows on screen) ---
var _first_row = max(0, _sy div _size);
var _last_row  = min(EDITOR_MAP_ROWS - 1, (_sy + _gui_h) div _size);

// tiles first, each recoloured with its own colours (the border always uses the defaults)...
shader_set(sh_tile_recolor);
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        var _tile;
        if (is_border_cell(_cx, _cy))
        {
            _tile = border_tile_at(_cx, _cy);
            recolor_apply(_defaults);
        }
        else
        {
            _tile = global.editor_map[_cx][_cy];
            if (_tile < 0) continue;
            recolor_apply(cell_colors_at(_cx, _cy));
        }
        draw_sheet_tile(_tile, _cx * _size, _cy * _size - _sy);
    }
}

// PLACE mode hover preview: ghost of the selected style in the brush colours
if (mode == EDITOR_MODE_PLACE && hover_cx >= 0)
{
    recolor_apply(global.editor_colors);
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

// selected walls
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        if (!sel[_cx][_cy]) continue;
        var _x = _cx * _size;
        var _y = _cy * _size - _sy;
        draw_rectangle_color(_x, _y, _x + _size - 1, _y + _size - 1, c_aqua, c_aqua, c_aqua, c_aqua, true);
    }
}

// selection box being dragged
if (box_dragging)
{
    var _x1 = min(box_start[0], box_end[0]) * _size;
    var _y1 = min(box_start[1], box_end[1]) * _size - _sy;
    var _x2 = (max(box_start[0], box_end[0]) + 1) * _size - 1;
    var _y2 = (max(box_start[1], box_end[1]) + 1) * _size - 1 - _sy;
    draw_set_alpha(0.25);
    draw_rectangle_color(_x1, _y1, _x2, _y2, c_aqua, c_aqua, c_aqua, c_aqua, false);
    draw_set_alpha(1);
    draw_rectangle_color(_x1, _y1, _x2, _y2, c_aqua, c_aqua, c_aqua, c_aqua, true);
}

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

shader_set(sh_tile_recolor);
recolor_apply(global.editor_colors);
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

// mode buttons, and the group buttons in SELECT mode
draw_set_color((mode == EDITOR_MODE_PLACE) ? c_yellow : c_gray);
draw_text(palette_x, mode_y, "PLACE");
draw_set_color((mode == EDITOR_MODE_SELECT) ? c_yellow : c_gray);
draw_text(palette_x + button_spacing, mode_y, "SELECT");

if (mode == EDITOR_MODE_SELECT)
{
    draw_set_color((sel_count > 0) ? c_white : c_dkgray);
    draw_text(palette_x, group_y, "GROUP");
    draw_text(palette_x + button_spacing, group_y, "UNGROUP");
}

// --- colour picker ---
// shows the brush in PLACE mode, the primary selected wall in SELECT mode (greyed out if nothing is selected)
var _colors  = picker_colors();
var _enabled = (!is_undefined(_colors));
if (!_enabled) _colors = _defaults;

var _names = EDITOR_COLOR_NAMES;
draw_set_alpha(_enabled ? 1 : 0.3);
for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
{
    var _sx = palette_x + i * swatch_spacing;
    var _c  = _colors[i];
    draw_rectangle_color(_sx, swatch_y, _sx + _size - 1, swatch_y + _size - 1, _c, _c, _c, _c, false);

    var _frame = (i == selected_color) ? c_yellow : c_dkgray;
    draw_rectangle_color(_sx - 1, swatch_y - 1, _sx + _size, swatch_y + _size, _frame, _frame, _frame, _frame, true);

    draw_set_color((i == selected_color) ? c_yellow : c_gray);
    draw_text(_sx, swatch_y + _size + 2, _names[i]);
}

var _sel   = _colors[selected_color];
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
draw_set_alpha(1);

// --- group list popup (on top of everything) ---
if (popup_open)
{
    // dim everything behind it
    draw_set_alpha(0.6);
    draw_set_color(c_black);
    draw_rectangle(0, 0, display_get_gui_width(), _gui_h, false);
    draw_set_alpha(1);

    var _x2 = popup_x + popup_w;
    var _y2 = popup_y + popup_h;
    draw_set_color(make_color_rgb(24, 22, 36));
    draw_rectangle(popup_x, popup_y, _x2, _y2, false);
    draw_set_color(c_gray);
    draw_rectangle(popup_x, popup_y, _x2, _y2, true);

    draw_set_color(c_white);
    draw_text(popup_x + 6, popup_y + 2, "Save to group");

    var _count = array_length(global.editor_groups);
    var _shown = min(popup_rows, _count - popup_scroll);

    for (var i = 0; i < _shown; i++)
    {
        var _group = popup_scroll + i;
        var _ry    = popup_y + popup_header_h + i * popup_row_h;

        if (point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), popup_x, _ry, _x2, _ry + popup_row_h - 1))
        {
            draw_set_color(make_color_rgb(44, 40, 64));
            draw_rectangle(popup_x + 1, _ry, _x2 - 1, _ry + popup_row_h - 1, false);
        }

        // checkbox: filled = all of the selection is in this group, dash = some of it
        var _bx = popup_x + 6;
        var _by = _ry + (popup_row_h - 9) div 2;
        var _state = group_membership(_group);
        draw_set_color(c_white);
        draw_rectangle(_bx, _by, _bx + 8, _by + 8, true);
        if (_state == 2) draw_rectangle(_bx + 2, _by + 2, _bx + 6, _by + 6, false);
        if (_state == 1) draw_rectangle(_bx + 2, _by + 4, _bx + 6, _by + 4, false);

        // the group's colours as little chips, then its name (or the text box while renaming)
        var _colors = global.editor_groups[_group].colors;
        for (var c = 0; c < EDITOR_COLOR_COUNT; c++)
        {
            var _cx = popup_x + 20 + c * 6;
            draw_rectangle_color(_cx, _by, _cx + 4, _by + 8, _colors[c], _colors[c], _colors[c], _colors[c], false);
        }

        var _tx = popup_x + 48;
        if (_group == rename_group)
        {
            var _caret = ((current_time div 500) mod 2 == 0) ? "|" : "";
            draw_set_color(c_black);
            draw_rectangle(_tx - 2, _ry + 1, _x2 - 4, _ry + popup_row_h - 2, false);
            draw_set_color(c_yellow);
            draw_rectangle(_tx - 2, _ry + 1, _x2 - 4, _ry + popup_row_h - 2, true);
            draw_text(_tx, _ry + 1, keyboard_string + _caret);
        }
        else
        {
            draw_set_color(c_white);
            draw_text(_tx, _ry + 1, global.editor_groups[_group].name);
        }
    }

    // scroll hint if there are groups above / below
    draw_set_color(c_gray);
    if (popup_scroll > 0)               draw_text(_x2 - 14, popup_y + 2, "^");
    if (popup_scroll + _shown < _count) draw_text(_x2 - 14, popup_y + popup_header_h + (popup_rows - 1) * popup_row_h, "v");

    draw_set_color(c_aqua);
    draw_text(popup_x + 6, popup_y + popup_header_h + _shown * popup_row_h + 1, "+ New group");
}

draw_set_color(c_white);
