var _size  = EDITOR_TILE_SIZE;
var _gui_h = display_get_gui_height();
var _sy    = round(scroll_y);
var _defaults = EDITOR_DEFAULT_COLORS;
var _beat     = view_beat(); // which beat's colours everything shows

// --- map (only the rows on screen) ---
var _first_row = max(0, _sy div _size);
var _last_row  = min(EDITOR_MAP_ROWS - 1, (_sy + _gui_h) div _size);

// tiles first, each recoloured with its own colours (the border always uses the defaults)...
level_draw_cells(_first_row, _last_row, -_sy, _beat);

// the START tile (not recoloured)
if (is_array(global.editor_start))
{
    level_draw_start(global.editor_start[0] * _size, global.editor_start[1] * _size - _sy);
}

// PLACE mode hover preview: ghost of what the open tab paints, in the brush colours
if (mode == EDITOR_MODE_PLACE && hover_cx >= 0 && tab == EDITOR_TAB_INTERACT && placing_start)
{
    level_draw_start(hover_cx * _size, hover_cy * _size - _sy, 0.5);
}
else if (mode == EDITOR_MODE_PLACE && hover_cx >= 0)
{
    shader_set(sh_tile_recolor);
    recolor_apply(global.editor_colors[_beat]);
    if (tab == EDITOR_TAB_WALLS)
    {
        var _left = (selected mod sheet_columns) * _size;
        var _top  = (selected div sheet_columns) * _size;
        draw_sprite_part_ext(EDITOR_TILESET, 0, _left, _top, _size, _size, hover_cx * _size, hover_cy * _size - _sy, 1, 1, c_white, 0.5);
    }
    else if (tab == EDITOR_TAB_INTERACT)
    {
        draw_conveyor(conveyor_dir, hover_cx * _size, hover_cy * _size - _sy, 0.5);
    }
    else
    {
        draw_deco(deco_pick, hover_cx * _size, hover_cy * _size - _sy, 0.5);
    }
    shader_reset();
}

// ...then the grid and outlines on top, unrecoloured
draw_set_alpha(0.15);
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        // faint grid on empty cells so it's clear where tiles snap to
        if (is_border_cell(_cx, _cy) || is_filled_at(_cx, _cy) || is_start_at(_cx, _cy)) continue;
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

// palette tabs
var _tab_names = EDITOR_TAB_NAMES;
for (var i = 0; i < EDITOR_TAB_COUNT; i++)
{
    draw_set_color((tab == i) ? c_yellow : c_gray);
    ui_text(palette_x + i * tab_spacing, 3, _tab_names[i]);
}

// the open tab's palette, in the brush colours, with the picked one outlined
var _pick_px = -1;
var _pick_py = 0;
shader_set(sh_tile_recolor);
recolor_apply(global.editor_colors[_beat]);
if (tab == EDITOR_TAB_WALLS)
{
    for (var i = 0; i < array_length(palette); i++)
    {
        var _p = palette[i];
        draw_sheet_tile(_p.tile, palette_x + _p.px * _size, palette_y + _p.py * _size);
        if (_p.tile == selected) _pick_px = _p.px;
    }
}
else if (tab == EDITOR_TAB_INTERACT)
{
    for (var i = 0; i < array_length(interact_palette); i++)
    {
        var _p = interact_palette[i];
        if (_p.dir < 0) continue; // START, drawn below without the shader
        draw_conveyor(_p.dir, palette_x + _p.px * _size, palette_y + _p.py * _size);
        if (_p.dir == conveyor_dir && !placing_start) _pick_px = _p.px;
    }
}
else
{
    for (var i = 0; i < array_length(deco_palette); i++)
    {
        var _p = deco_palette[i];
        draw_deco(_p.deco, palette_x + _p.px * _size, palette_y + _p.py * _size);
        if (_p.deco == deco_pick) { _pick_px = _p.px; _pick_py = _p.py; }
    }
}
shader_reset();

if (tab == EDITOR_TAB_INTERACT)
{
    for (var i = 0; i < array_length(interact_palette); i++)
    {
        var _p = interact_palette[i];
        if (_p.dir >= 0) continue;
        level_draw_start(palette_x + _p.px * _size, palette_y + _p.py * _size);
        if (placing_start) _pick_px = _p.px;
    }
}

if (_pick_px >= 0)
{
    var _px = palette_x + _pick_px * _size;
    var _py = palette_y + _pick_py * _size;
    draw_rectangle_color(_px, _py, _px + _size - 1, _py + _size - 1, c_yellow, c_yellow, c_yellow, c_yellow, true);
}

// mode buttons
draw_set_color((mode == EDITOR_MODE_PLACE) ? c_yellow : c_gray);
ui_text(palette_x, mode_y, "PLACE");
draw_set_color((mode == EDITOR_MODE_SELECT) ? c_yellow : c_gray);
ui_text(palette_x + button_spacing, mode_y, "SELECT");
draw_set_color(is_array(global.editor_start) ? c_lime : c_dkgray);
ui_text(play_x, mode_y, "PLAY");

// --- colour picker ---
// shows the brush in PLACE mode, the primary selected wall in SELECT mode (greyed out if nothing is
// selected), for the beat being edited
var _set     = picker_colors();
var _enabled = (!is_undefined(_set));
var _colors  = _enabled ? _set[_beat] : _defaults;

// BEAT buttons: ALL, then 1..4. the beat being edited is yellow (all of them while on ALL)
draw_set_color(c_gray);
ui_text(beats_x, swatch_y + swatch_size + 2, "BEAT");
for (var i = 0; i <= BEATS_PER_MEASURE; i++)
{
    var _on = (edit_beat == i - 1) || (edit_beat < 0 && i > 0);
    draw_set_color(_on ? c_yellow : c_gray);
    ui_text(beat_button_x(i), swatch_y, (i == 0) ? "ALL" : string(i));
}

var _names = EDITOR_COLOR_NAMES;
draw_set_alpha(_enabled ? 1 : 0.3);
for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
{
    var _sx = palette_x + i * swatch_spacing;
    var _c  = _colors[i];
    draw_rectangle_color(_sx, swatch_y, _sx + swatch_size - 1, swatch_y + swatch_size - 1, _c, _c, _c, _c, false);

    var _frame = (i == selected_color) ? c_yellow : c_dkgray;
    draw_rectangle_color(_sx - 1, swatch_y - 1, _sx + swatch_size, swatch_y + swatch_size, _frame, _frame, _frame, _frame, true);

    draw_set_color((i == selected_color) ? c_yellow : c_gray);
    ui_text(_sx, swatch_y + swatch_size + 2, _names[i]);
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
    ui_text(palette_x, _by - 2, _label[i]);

    draw_set_color(c_dkgray);
    draw_rectangle(slider_x, _by, slider_x + slider_width, _by + slider_height, false);
    draw_set_color(_tint[i]);
    draw_rectangle(slider_x, _by, _fill, _by + slider_height, false);
    draw_set_color(c_white);
    draw_rectangle(_fill - 1, _by - 1, _fill, _by + slider_height + 1, false);
}

draw_set_color(c_gray);
ui_text(palette_x + 40, reset_y, color_to_hex(_sel));
draw_set_color(c_white);
ui_text(palette_x, reset_y, "RESET");
draw_set_alpha(1);

// --- group list (SELECT mode), like "save to playlist" ---
if (mode == EDITOR_MODE_SELECT)
{
    draw_set_color(c_dkgray);
    draw_line(map_width, groups_y - 4, display_get_gui_width(), groups_y - 4);

    draw_set_color(c_white);
    ui_text(palette_x, groups_y, "GROUPS");
    draw_set_color((sel_count > 0) ? c_white : c_dkgray);
    ui_text(panel_right - string_width("UNGROUP") * EDITOR_UI_TEXT_SCALE, groups_y, "UNGROUP");

    var _mx    = device_mouse_x_to_gui(0);
    var _my    = device_mouse_y_to_gui(0);
    var _count = array_length(global.editor_groups);
    var _shown = min(list_rows, _count - list_scroll);

    for (var i = 0; i < _shown; i++)
    {
        var _group = list_scroll + i;
        var _ry    = list_y + i * list_row_h;

        if (rename_group < 0 && point_in_rectangle(_mx, _my, map_width + 1, _ry, display_get_gui_width(), _ry + list_row_h - 1))
        {
            draw_set_color(make_color_rgb(44, 40, 64));
            draw_rectangle(map_width + 1, _ry, display_get_gui_width(), _ry + list_row_h - 1, false);
        }

        // checkbox: filled = all of the selection is in this group, dash = some of it
        var _bx = palette_x;
        var _by = _ry + 2;
        var _state = group_membership(_group);
        draw_set_color((sel_count > 0) ? c_white : c_dkgray);
        draw_rectangle(_bx, _by, _bx + 5, _by + 5, true);
        if (_state == 2) draw_rectangle(_bx + 2, _by + 2, _bx + 3, _by + 3, false);
        if (_state == 1) draw_line(_bx + 1, _by + 3, _bx + 5, _by + 3);

        // the group's colours as little chips, then its name (or the text box while renaming)
        var _gc = global.editor_groups[_group].colors[_beat];
        for (var c = 0; c < EDITOR_COLOR_COUNT; c++)
        {
            var _chip_x = palette_x + 10 + c * 4;
            draw_rectangle_color(_chip_x, _by, _chip_x + 2, _by + 5, _gc[c], _gc[c], _gc[c], _gc[c], false);
        }

        var _tx = palette_x + 28;
        if (_group == rename_group)
        {
            var _caret = ((current_time div 500) mod 2 == 0) ? "|" : "";
            draw_set_color(c_black);
            draw_rectangle(_tx - 2, _ry, panel_right, _ry + list_row_h - 1, false);
            draw_set_color(c_yellow);
            draw_rectangle(_tx - 2, _ry, panel_right, _ry + list_row_h - 1, true);
            ui_text(_tx, _ry + 1, keyboard_string + _caret);
        }
        else
        {
            draw_set_color(c_white);
            ui_text(_tx, _ry + 1, global.editor_groups[_group].name);
        }
    }

    // scroll hints if there are groups above / below
    draw_set_color(c_gray);
    if (list_scroll > 0)               ui_text(panel_right - 4, list_y, "^");
    if (list_scroll + _shown < _count) ui_text(panel_right - 4, list_y + (list_rows - 1) * list_row_h, "v");

    draw_set_color((sel_count > 0) ? c_aqua : c_dkgray);
    ui_text(palette_x, list_y + _shown * list_row_h + 1, "+ New group");
}

// message at the bottom of the map (e.g. PLAY with no START tile)
if (message != "" && current_time - message_time < EDITOR_MESSAGE_MS)
{
    var _msg_w = string_width(message) * EDITOR_UI_TEXT_SCALE;
    var _msg_y = _gui_h - 12;
    draw_set_color(c_black);
    draw_rectangle(4, _msg_y - 2, 8 + _msg_w, _msg_y + 8, false);
    draw_set_color(c_red);
    ui_text(6, _msg_y, message);
}

draw_set_color(c_white);
