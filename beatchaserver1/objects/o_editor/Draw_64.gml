var _size  = EDITOR_TILE_SIZE;
var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();
var _sy    = round(scroll_y);
var _mx    = device_mouse_x_to_gui(0);
var _my    = device_mouse_y_to_gui(0);
var _defaults = EDITOR_DEFAULT_COLORS;
var _beat     = view_beat(); // which beat's colours everything shows

// --- backdrop: black everywhere outside the map's border (editor only, the game has no such space) ---
draw_set_color(c_black);
draw_rectangle(0, 0, _gui_w, _gui_h, false);

// --- map (only the rows on screen) ---
var _first_row = max(0, _sy div _size);
var _last_row  = min(global.editor_rows - 1, (_sy + map_view_h) div _size);

// tiles first, each recoloured with its own colours (the border always uses the defaults)...
level_draw_cells(_first_row, _last_row, -_sy, _beat, map_x);

// the START tile (not recoloured)
if (is_array(global.editor_start))
{
    level_draw_start(map_x + global.editor_start[0] * _size, global.editor_start[1] * _size - _sy);
}

// BUILD mode hover preview: ghost of what the open tab paints, in the brush colours
var _hx = map_x + hover_cx * _size;
var _hy = hover_cy * _size - _sy;
if (mode == EDITOR_MODE_PLACE && hover_cx >= 0 && tab == EDITOR_TAB_INTERACT && placing_start)
{
    level_draw_start(_hx, _hy, 0.5);
}
else if (mode == EDITOR_MODE_PLACE && hover_cx >= 0)
{
    shader_set(sh_tile_recolor);
    recolor_apply(global.editor_colors[_beat]);
    if (tab == EDITOR_TAB_WALLS)
    {
        var _left = (selected mod sheet_columns) * _size;
        var _top  = (selected div sheet_columns) * _size;
        draw_sprite_part_ext(EDITOR_TILESET, 0, _left, _top, _size, _size, _hx, _hy, 1, 1, c_white, 0.5);
    }
    else if (tab == EDITOR_TAB_INTERACT)
    {
        draw_conveyor(conveyor_dir, _hx, _hy, 0.5);
    }
    else
    {
        draw_deco(deco_pick, _hx, _hy, 0.5);
    }
    shader_reset();
}

// ...then the grid and outlines on top, unrecoloured
draw_set_alpha(0.15);
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        // faint grid on empty cells so it's clear where tiles snap to
        if (is_border_cell(_cx, _cy) || is_filled_at(_cx, _cy) || is_start_at(_cx, _cy)) continue;
        var _x = map_x + _cx * _size;
        var _y = _cy * _size - _sy;
        draw_rectangle_color(_x, _y, _x + _size - 1, _y + _size - 1, c_white, c_white, c_white, c_white, true);
    }
}
draw_set_alpha(1);

// selected walls
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        if (!sel[_cx][_cy]) continue;
        var _x = map_x + _cx * _size;
        var _y = _cy * _size - _sy;
        draw_rectangle_color(_x, _y, _x + _size - 1, _y + _size - 1, c_aqua, c_aqua, c_aqua, c_aqua, true);
    }
}

// selection box being dragged
if (box_dragging)
{
    var _x1 = map_x + min(box_start[0], box_end[0]) * _size;
    var _y1 = min(box_start[1], box_end[1]) * _size - _sy;
    var _x2 = map_x + (max(box_start[0], box_end[0]) + 1) * _size - 1;
    var _y2 = (max(box_start[1], box_end[1]) + 1) * _size - 1 - _sy;
    draw_set_alpha(0.25);
    draw_rectangle_color(_x1, _y1, _x2, _y2, c_aqua, c_aqua, c_aqua, c_aqua, false);
    draw_set_alpha(1);
    draw_rectangle_color(_x1, _y1, _x2, _y2, c_aqua, c_aqua, c_aqua, c_aqua, true);
}

// hovered cell (red in DELETE mode)
if (hover_cx >= 0)
{
    var _hc = (mode == EDITOR_MODE_DELETE) ? c_red : c_yellow;
    draw_rectangle_color(_hx, _hy, _hx + _size - 1, _hy + _size - 1, _hc, _hc, _hc, _hc, true);
}

// message at the bottom of the map (e.g. PLAY with no START tile)
if (message != "" && current_time - message_time < EDITOR_MESSAGE_MS)
{
    var _msg_w = string_width(message) * EDITOR_UI_TEXT_SCALE;
    var _msg_y = map_view_h - 12;
    draw_set_color(c_black);
    var _msg_x = max(map_x, ui_side);
    draw_rectangle(_msg_x + 4, _msg_y - 2, _msg_x + 8 + _msg_w, _msg_y + 8, false);
    draw_set_color(c_red);
    ui_text(_msg_x + 6, _msg_y, message);
}

// --- left: BACK and PLAY ---
// the side panels sit over the map, so dim the map under them a little
draw_set_alpha(0.6);
draw_set_color(c_black);
if (map_x < ui_side)                           draw_rectangle(0, 0, ui_side - 5, map_view_h, false);
if (map_x + map_width > panel_x - 4)           draw_rectangle(panel_x - 4, 0, _gui_w, map_view_h, false);
draw_set_alpha(1);

draw_round_button(btn_back);
draw_set_color(c_white);
draw_triangle(btn_back[0] - 6, btn_back[1], btn_back[0], btn_back[1] - 5, btn_back[0], btn_back[1] + 5, false);
draw_rectangle(btn_back[0], btn_back[1] - 2, btn_back[0] + 5, btn_back[1] + 2, false);

var _can_play = is_array(global.editor_start);
draw_round_button(btn_play, _can_play);
draw_set_color(_can_play ? c_white : c_gray);
draw_triangle(btn_play[0] - 4, btn_play[1] - 6, btn_play[0] - 4, btn_play[1] + 6, btn_play[0] + 6, btn_play[1], false);
ui_text_center(btn_play[0], btn_play[1] + btn_play[2] + 6, "PLAY", 1, _can_play ? c_white : c_gray);

// --- right: the edit panel (EDIT mode) ---
if (mode == EDITOR_MODE_SELECT)
{
    var _has_sel = (sel_count > 0);
    draw_ui_button(btn_deselect,  make_color_rgb(70, 160, 90),  "DESELECT",  1, _has_sel);
    draw_ui_button(btn_ungroup,   make_color_rgb(150, 80, 190), "UNGROUP",   1, _has_sel);
    draw_ui_button(btn_new_group, make_color_rgb(30, 150, 180), "NEW GROUP", 1, _has_sel);

    ui_text_center(panel_x + panel_w / 2, groups_y + 4, "GROUPS");

    var _count = array_length(global.editor_groups);
    var _shown = min(list_rows, _count - list_scroll);

    draw_set_alpha(0.5);
    draw_set_color(c_black);
    draw_roundrect_ext(panel_x - 2, list_y - 2, _gui_w - 2, list_y + list_rows * list_row_h + 1, 4, 4, false);
    draw_set_alpha(1);

    for (var i = 0; i < _shown; i++)
    {
        var _group = list_scroll + i;
        var _ry    = list_y + i * list_row_h;

        if (rename_group < 0 && point_in_rectangle(_mx, _my, panel_x - 2, _ry, _gui_w - 2, _ry + list_row_h - 1))
        {
            draw_set_color(make_color_rgb(44, 40, 64));
            draw_rectangle(panel_x - 2, _ry, _gui_w - 2, _ry + list_row_h - 1, false);
        }

        // checkbox: filled = all of the selection is in this group, dash = some of it
        var _bx = panel_x;
        var _by = _ry + 2;
        var _state = group_membership(_group);
        draw_set_color(_has_sel ? c_white : c_dkgray);
        draw_rectangle(_bx, _by, _bx + 5, _by + 5, true);
        if (_state == 2) draw_rectangle(_bx + 2, _by + 2, _bx + 3, _by + 3, false);
        if (_state == 1) draw_line(_bx + 1, _by + 3, _bx + 5, _by + 3);

        // the group's colours as little chips, then its name (or the text box while renaming)
        var _gc = global.editor_groups[_group].colors[_beat];
        for (var c = 0; c < EDITOR_COLOR_COUNT; c++)
        {
            var _chip_x = panel_x + 8 + c * 3;
            draw_rectangle_color(_chip_x, _by, _chip_x + 1, _by + 5, _gc[c], _gc[c], _gc[c], _gc[c], false);
        }

        var _tx = panel_x + 22;
        if (_group == rename_group)
        {
            var _caret = ((current_time div 500) mod 2 == 0) ? "|" : "";
            draw_set_color(c_black);
            draw_rectangle(_tx - 2, _ry, _gui_w - 2, _ry + list_row_h - 1, false);
            draw_set_color(c_yellow);
            draw_rectangle(_tx - 2, _ry, _gui_w - 2, _ry + list_row_h - 1, true);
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
}

// --- right: level size (BUILD / DELETE mode) ---
if (mode != EDITOR_MODE_SELECT)
{
    ui_text_center(panel_x + panel_w / 2, size_y + 3, "LEVEL SIZE");
    var _rows_info = [[btn_cols_less, btn_cols_more, "W", global.editor_cols], [btn_rows_less, btn_rows_more, "H", global.editor_rows]];
    for (var i = 0; i < 2; i++)
    {
        var _less = _rows_info[i][0];
        var _more = _rows_info[i][1];
        var _my2  = _less.y + _less.h / 2;
        ui_text_center(panel_x + 4, _my2, _rows_info[i][2], 1, c_gray);
        draw_set_color(c_aqua);
        draw_triangle(_less.x + 1, _my2, _less.x + 8, _less.y + 1, _less.x + 8, _less.y + _less.h - 1, false);
        draw_triangle(_more.x + 8, _my2, _more.x + 1, _more.y + 1, _more.x + 1, _more.y + _more.h - 1, false);
        ui_text_center((_less.x + _less.w + _more.x) / 2, _my2, string(_rows_info[i][3]), 1.25);
    }
}

// --- right: BEAT picker, like GD's layer arrows - cyan ALL, then pink < beat > ---
ui_text_center(panel_x + panel_w / 2, beat_y - 6, "BEAT");
draw_ui_button(btn_beat_all, (edit_beat < 0) ? make_color_rgb(40, 210, 230) : make_color_rgb(40, 120, 150), "ALL");
var _pink = make_color_rgb(240, 90, 220);
draw_set_color(merge_color(_pink, c_black, 0.5));
draw_triangle(btn_beat_prev.x, beat_y + 7, btn_beat_prev.x + 8, beat_y, btn_beat_prev.x + 8, beat_y + 14, false);
draw_triangle(btn_beat_next.x + 8, beat_y + 7, btn_beat_next.x, beat_y, btn_beat_next.x, beat_y + 14, false);
draw_set_color(_pink);
draw_triangle(btn_beat_prev.x + 2, beat_y + 7, btn_beat_prev.x + 7, beat_y + 3, btn_beat_prev.x + 7, beat_y + 11, false);
draw_triangle(btn_beat_next.x + 6, beat_y + 7, btn_beat_next.x + 1, beat_y + 3, btn_beat_next.x + 1, beat_y + 11, false);
ui_text_center((btn_beat_prev.x + btn_beat_prev.w + btn_beat_next.x) / 2, beat_y + 7, (edit_beat < 0) ? "-" : string(edit_beat + 1), 1.5);

// --- bottom bar ---
var _bar_fill = make_color_rgb(22, 28, 48);
draw_set_color(_bar_fill);
draw_rectangle(0, bar_top, _gui_w, _gui_h, false);
draw_set_color(make_color_rgb(70, 90, 140));
draw_line(0, bar_top, _gui_w, bar_top);
draw_set_color(make_color_rgb(50, 60, 90));
draw_line(ui_side - 4, bar_top + 4, ui_side - 4, _gui_h - 4);
draw_line(panel_x - 4, bar_top + 4, panel_x - 4, _gui_h - 4);

// palette tabs, sitting on top of the bar (BUILD mode only)
if (mode == EDITOR_MODE_PLACE && !colors_open())
{
    var _tab_names = EDITOR_TAB_NAMES;
    for (var i = 0; i < EDITOR_TAB_COUNT; i++)
    {
        var _tx1 = slots_x + i * tab_w;
        var _tx2 = _tx1 + tab_w - 3;
        var _on  = (tab == i);
        draw_set_color(_on ? _bar_fill : make_color_rgb(40, 48, 74));
        draw_roundrect_ext(_tx1, tab_y, _tx2, bar_top + (_on ? 1 : -1), 4, 4, false);
        draw_set_color(_on ? make_color_rgb(70, 90, 140) : make_color_rgb(60, 70, 100));
        draw_roundrect_ext(_tx1, tab_y, _tx2, bar_top + 2, 4, 4, true);
        if (_on)
        {
            draw_set_color(_bar_fill);
            draw_line(_tx1 + 1, bar_top, _tx2 - 1, bar_top);
        }
        ui_text_center((_tx1 + _tx2) / 2, tab_y + 6, _tab_names[i], 1, _on ? c_white : c_gray);
    }
}

// mode buttons: the active one cyan, the others green (like BUILD / EDIT / DELETE in GD)
var _mode_names = EDITOR_MODE_NAMES;
for (var i = 0; i < array_length(mode_buttons); i++)
{
    var _b = mode_buttons[i];
    draw_ui_button(_b, (mode == _b.mode) ? make_color_rgb(40, 210, 230) : make_color_rgb(90, 200, 40), _mode_names[_b.mode], 1.5);
}

// ROTATE / COLOR
draw_ui_button(btn_rotate, make_color_rgb(90, 200, 40), "ROTATE", 1.25, mode != EDITOR_MODE_DELETE);
draw_ui_button(btn_color, colors_open() ? make_color_rgb(40, 210, 230) : make_color_rgb(90, 200, 40), "COLOR", 1.25, mode == EDITOR_MODE_PLACE);

if (mode == EDITOR_MODE_DELETE)
{
    ui_text_center((area_left + area_right) / 2, slots_y + 22, "Click or drag on the map to delete", 1.25, c_ltgray);
}
else if (!colors_open())
{
    // --- the open tab's palette, one page at a time, in the brush colours, the picked one outlined ---
    var _items = palette_items();
    var _first = palette_page * slots_per_page;

    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _sx = slot_x(_slot);
        var _sy2 = slot_y(_slot);
        var _has = (_first + _slot < array_length(_items));
        draw_set_color(_has ? make_color_rgb(150, 155, 170) : make_color_rgb(45, 52, 78));
        draw_roundrect_ext(_sx, _sy2, _sx + slot_size - 1, _sy2 + slot_size - 1, 3, 3, false);
        draw_set_color(make_color_rgb(30, 32, 44));
        draw_rectangle(_sx + 1, _sy2 + 1, _sx + slot_size - 2, _sy2 + slot_size - 2, false);
    }

    shader_set(sh_tile_recolor);
    recolor_apply(global.editor_colors[_beat]);
    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _i = _first + _slot;
        if (_i >= array_length(_items)) break;
        var _tx = slot_x(_slot) + 1;
        var _ty = slot_y(_slot) + 1;
        if (tab == EDITOR_TAB_WALLS)         draw_sheet_tile(palette[_i].tile, _tx, _ty);
        else if (tab == EDITOR_TAB_DECO)     draw_deco(deco_palette[_i].deco, _tx, _ty);
        else if (interact_palette[_i].dir >= 0) draw_conveyor(interact_palette[_i].dir, _tx, _ty);
    }
    shader_reset();

    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _i = _first + _slot;
        if (_i >= array_length(_items)) break;
        var _sx = slot_x(_slot);
        var _sy2 = slot_y(_slot);

        // START (not recoloured)
        if (tab == EDITOR_TAB_INTERACT && interact_palette[_i].dir < 0) level_draw_start(_sx + 1, _sy2 + 1);

        if (palette_is_picked(_i))
        {
            draw_rectangle_color(_sx - 1, _sy2 - 1, _sx + slot_size, _sy2 + slot_size, c_aqua, c_aqua, c_aqua, c_aqua, true);
            draw_rectangle_color(_sx, _sy2, _sx + slot_size - 1, _sy2 + slot_size - 1, c_aqua, c_aqua, c_aqua, c_aqua, true);
        }
    }

    // page arrows (cyan, like GD's) and page dots, when there's more than one page
    var _pages = palette_pages();
    if (_pages > 1)
    {
        var _cyan = make_color_rgb(40, 210, 230);
        var _ay   = page_prev.y + page_prev.h / 2;
        draw_set_color(_cyan);
        draw_triangle(page_prev.x + 1, _ay, page_prev.x + 9, _ay - 8, page_prev.x + 9, _ay + 8, false);
        draw_triangle(page_next.x + 9, _ay, page_next.x + 1, _ay - 8, page_next.x + 1, _ay + 8, false);

        for (var p = 0; p < _pages; p++)
        {
            draw_set_color((p == palette_page) ? c_white : c_dkgray);
            draw_circle((area_left + area_right) / 2 + (p - (_pages - 1) / 2) * 6, _gui_h - 1, 1, false);
        }
    }
}
else
{
    // --- colour picker: the brush in BUILD mode, the primary selected wall in EDIT mode (greyed out if
    // nothing is selected), for the beat the BEAT picker shows ---
    var _set     = picker_colors();
    var _enabled = (!is_undefined(_set));
    var _colors  = _enabled ? _set[_beat] : _defaults;

    var _names = EDITOR_COLOR_NAMES;
    draw_set_alpha(_enabled ? 1 : 0.3);
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _sx = swatch_x + i * swatch_spacing;
        var _c  = _colors[i];
        var _frame = (i == selected_color) ? c_aqua : make_color_rgb(150, 155, 170);
        draw_rectangle_color(_sx - 2, swatch_y - 2, _sx + swatch_size + 1, swatch_y + swatch_size + 1, _frame, _frame, _frame, _frame, false);
        draw_rectangle_color(_sx, swatch_y, _sx + swatch_size - 1, swatch_y + swatch_size - 1, _c, _c, _c, _c, false);
        ui_text_center(_sx + swatch_size / 2, swatch_y + swatch_size + 8, _names[i], 1, (i == selected_color) ? c_aqua : c_gray);
    }

    var _sel   = _colors[selected_color];
    var _rgb   = [colour_get_red(_sel), colour_get_green(_sel), colour_get_blue(_sel)];
    var _label = ["R", "G", "B"];
    var _tint  = [c_red, c_lime, c_blue];

    for (var i = 0; i < 3; i++)
    {
        var _by = slider_y + i * slider_spacing;
        var _fill = slider_x + slider_width * _rgb[i] / 255;

        ui_text_center(slider_x - 6, _by + slider_height / 2, _label[i], 1, c_gray);

        draw_set_color(c_dkgray);
        draw_rectangle(slider_x, _by, slider_x + slider_width, _by + slider_height, false);
        draw_set_color(_tint[i]);
        draw_rectangle(slider_x, _by, _fill, _by + slider_height, false);
        draw_set_color(c_white);
        draw_rectangle(_fill - 1, _by - 1, _fill, _by + slider_height + 1, false);
    }

    draw_ui_button(btn_reset, make_color_rgb(200, 90, 60), "RESET", 1, _enabled);
    draw_set_alpha(_enabled ? 1 : 0.3);
    ui_text_center(btn_reset.x + btn_reset.w + 22, btn_reset.y + btn_reset.h / 2, color_to_hex(_sel), 1, c_gray);
    draw_set_alpha(1);

    if (!_enabled) ui_text_center((swatch_x + slider_x) / 2 + 20, slots_y + 54, "select something to recolour it", 1, c_ltgray);
}

draw_set_alpha(1);
draw_set_color(c_white);
