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

// tiles first, layer by layer back to front, each piece recoloured with its own colours (the border
// always uses the defaults) and then its TEXT pieces (the one being typed is drawn further down,
// with its caret). while BACK or FRONT is being edited, the other layers are faint...
for (var _layer = 0; _layer < EDITOR_LAYER_COUNT; _layer++)
{
    var _faint = (global.editor_layer != EDITOR_LAYER_MAIN && _layer != global.editor_layer);
    level_draw_layer(_layer, _first_row, _last_row, -_sy, _beat, map_x, false, _faint ? EDITOR_LAYER_DIM_ALPHA : 1,
        is_array(text_edit) ? text_edit[0] : -1, is_array(text_edit) ? text_edit[1] : -1);
}

// the START tile (not recoloured). it's on MAIN, so it's faint like MAIN while editing another layer
if (is_array(global.editor_start))
{
    level_draw_start(map_x + global.editor_start[0] * _size, global.editor_start[1] * _size - _sy, layer_allows_interact() ? 1 : EDITOR_LAYER_DIM_ALPHA);
}

// BUILD mode hover preview: ghost of what the open tab paints, in the brush colours
var _hx = map_x + hover_cx * _size;
var _hy = hover_cy * _size - _sy;
if (tab == EDITOR_TAB_INTERACT && !layer_allows_interact())
{
    // nothing to preview - INTERACT pieces can't go on this layer
}
else if (mode == EDITOR_MODE_PLACE && hover_cx >= 0 && tab == EDITOR_TAB_INTERACT && placing_start)
{
    level_draw_start(_hx, _hy, 0.5);
}
else if (mode == EDITOR_MODE_PLACE && hover_cx >= 0 && tab == EDITOR_TAB_DECO && placing_text)
{
    var _brush = global.editor_colors[_beat];
    draw_set_alpha(0.5);
    draw_set_color(_brush[0]);
    level_draw_text_pixel(_hx + _size / 2, _hy + _size / 2, "Aa");
    draw_set_alpha(1);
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
        draw_interact(interact_pick, _hx, _hy, 0.5, _beat);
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

// selected walls: white outline over a light white wash
for (var _cy = _first_row; _cy <= _last_row; _cy++)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        if (!sel[_cx][_cy]) continue;
        var _x = map_x + _cx * _size;
        var _y = _cy * _size - _sy;
        draw_set_alpha(0.2);
        draw_set_color(EDITOR_UI_FG);
        draw_rectangle(_x, _y, _x + _size - 1, _y + _size - 1, false);
        draw_set_alpha(1);
        draw_rectangle(_x, _y, _x + _size - 1, _y + _size - 1, true);
    }
}

// selection box being dragged
if (box_dragging)
{
    var _x1 = map_x + min(box_start[0], box_end[0]) * _size;
    var _y1 = min(box_start[1], box_end[1]) * _size - _sy;
    var _x2 = map_x + (max(box_start[0], box_end[0]) + 1) * _size - 1;
    var _y2 = (max(box_start[1], box_end[1]) + 1) * _size - 1 - _sy;
    draw_set_color(EDITOR_UI_FG);
    draw_set_alpha(0.15);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
}

// the TEXT piece being typed: what's typed so far plus a caret, centred on its cell (outlined), in
// its colours (the brush's for a new one)
if (is_array(text_edit))
{
    var _ex = map_x + text_edit[0] * _size;
    var _ey = text_edit[1] * _size - _sy;
    var _ec = is_text_at(text_edit[0], text_edit[1]) ? level_cell_set_beat(text_edit[0], text_edit[1], _beat) : global.editor_colors[_beat];
    var _caret = ((current_time div 500) mod 2 == 0) ? "|" : " ";
    draw_set_color(EDITOR_UI_FG);
    draw_rectangle(_ex, _ey, _ex + _size - 1, _ey + _size - 1, true);
    draw_set_color(_ec[0]);
    level_draw_text_pixel(_ex + _size / 2, _ey + _size / 2, keyboard_string + _caret);
}

// hovered cell
if (hover_cx >= 0)
{
    draw_set_color(EDITOR_UI_FG);
    draw_rectangle(_hx, _hy, _hx + _size - 1, _hy + _size - 1, true);
}

// --- top middle: the level's name, * while it has unsaved changes, and the layer if it isn't MAIN ---
var _layer_names = EDITOR_LAYER_NAMES;
var _title   = global.editor_level_name + (dirty ? " *" : "");
if (global.editor_layer != EDITOR_LAYER_MAIN) _title += "  -  " + _layer_names[global.editor_layer] + " LAYER";
var _title_w = string_width(_title) * EDITOR_UI_TEXT_SCALE;
draw_set_color(EDITOR_UI_BG);
draw_rectangle(_gui_w / 2 - _title_w / 2 - 4, 1, _gui_w / 2 + _title_w / 2 + 3, 11, false);
ui_text_center(_gui_w / 2, 6, _title);

// --- left: BACK and PLAY ---
// the side panels sit over the map, so dim the map under them a little
draw_set_alpha(0.6);
draw_set_color(EDITOR_UI_BG);
if (map_x < ui_side)                 draw_rectangle(0, 0, ui_side - 5, map_view_h, false);
if (map_x + map_width > panel_x - 4) draw_rectangle(panel_x - 4, 0, _gui_w, map_view_h, false);
draw_set_alpha(1);

draw_round_button(btn_back);
draw_set_color(ui_icon_color());
draw_triangle(btn_back[0] - 6, btn_back[1], btn_back[0], btn_back[1] - 5, btn_back[0], btn_back[1] + 5, false);
draw_rectangle(btn_back[0], btn_back[1] - 2, btn_back[0] + 5, btn_back[1] + 2, false);

var _can_play = is_array(global.editor_start);
draw_round_button(btn_play, _can_play);
draw_set_color(ui_icon_color(_can_play));
draw_triangle(btn_play[0] - 4, btn_play[1] - 6, btn_play[0] - 4, btn_play[1] + 6, btn_play[0] + 6, btn_play[1], false);
ui_text_center(btn_play[0], btn_play[1] + btn_play[2] + 6, "PLAY", 1, ui_icon_color(_can_play));

draw_ui_button(btn_undo,   "UNDO", false, 1, array_length(global.editor_undo) > 0);
draw_ui_button(btn_redo,   "REDO", false, 1, array_length(global.editor_redo) > 0);
draw_ui_button(btn_save,   "SAVE");
draw_ui_button(btn_levels, "LEVELS");
draw_ui_button(btn_import, "IMPORT");
draw_ui_button(btn_export, "EXPORT");

// --- right: the edit panel (EDIT mode) ---
if (mode == EDITOR_MODE_SELECT)
{
    var _has_sel = (sel_count > 0);
    draw_ui_button(btn_deselect,  "DESELECT",  false, 1, _has_sel);
    draw_ui_button(btn_ungroup,   "UNGROUP",   false, 1, _has_sel);
    draw_ui_button(btn_new_group, "NEW GROUP", false, 1, _has_sel);

    ui_text_center(panel_x + panel_w / 2, groups_y + 4, "GROUPS", 1, EDITOR_UI_MID, panel_w);

    var _count = array_length(global.editor_groups);
    var _shown = min(list_rows, _count - list_scroll);

    draw_set_color(EDITOR_UI_DIM);
    draw_rectangle(panel_x - 2, list_y - 2, _gui_w - 2, list_y + list_rows * list_row_h + 1, true);

    for (var i = 0; i < _shown; i++)
    {
        var _group = list_scroll + i;
        var _ry    = list_y + i * list_row_h;

        if (rename_group < 0 && point_in_rectangle(_mx, _my, panel_x - 2, _ry, _gui_w - 2, _ry + list_row_h - 1))
        {
            draw_set_color(make_color_rgb(40, 40, 40));
            draw_rectangle(panel_x - 1, _ry, _gui_w - 3, _ry + list_row_h - 1, false);
        }

        // checkbox: filled = all of the selection is in this group, dash = some of it
        var _bx = panel_x;
        var _by = _ry + 2;
        var _state = group_membership(_group);
        draw_set_color(_has_sel ? EDITOR_UI_FG : EDITOR_UI_DIM);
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
        var _name_w = _gui_w - 4 - _tx; // names that don't fit are cut short with ".."
        if (_group == rename_group)
        {
            var _caret = ((current_time div 500) mod 2 == 0) ? "|" : "";
            draw_set_color(EDITOR_UI_BG);
            draw_rectangle(_tx - 2, _ry, _gui_w - 2, _ry + list_row_h - 1, false);
            draw_set_color(EDITOR_UI_FG);
            draw_rectangle(_tx - 2, _ry, _gui_w - 2, _ry + list_row_h - 1, true);
            var _typed = keyboard_string + _caret;
            while (string_length(_typed) > 1 && string_width(_typed) * EDITOR_UI_TEXT_SCALE > _name_w) _typed = string_delete(_typed, 1, 1); // show the end while typing
            ui_text(_tx, _ry + 1, _typed);
        }
        else
        {
            var _name = global.editor_groups[_group].name;
            if (string_width(_name) * EDITOR_UI_TEXT_SCALE > _name_w)
            {
                while (string_length(_name) > 1 && string_width(_name + "..") * EDITOR_UI_TEXT_SCALE > _name_w) _name = string_copy(_name, 1, string_length(_name) - 1);
                _name += "..";
            }
            draw_set_color(EDITOR_UI_FG);
            ui_text(_tx, _ry + 1, _name);
        }
    }

    // scroll hints if there are groups above / below
    draw_set_color(EDITOR_UI_MID);
    if (list_scroll > 0)               ui_text(panel_right - 4, list_y, "^");
    if (list_scroll + _shown < _count) ui_text(panel_right - 4, list_y + (list_rows - 1) * list_row_h, "v");
}

// arrow buttons (level size, BEAT, palette pages): a triangle pointing left (_dir -1) or right (1) inside _b
var _draw_arrow = function(_b, _dir)
{
    var _cy  = _b.y + _b.h / 2;
    var _x1  = _b.x + 1;
    var _x2  = _b.x + _b.w - 2;
    var _tip = (_dir < 0) ? _x1 : _x2;
    var _bak = (_dir < 0) ? _x2 : _x1;
    var _r   = min(_b.h / 2 - 1, _b.w);
    draw_set_color(EDITOR_UI_FG);
    draw_triangle(_tip, _cy, _bak, _cy - _r, _bak, _cy + _r, false);
};

// --- right: level size (BUILD mode) ---
if (mode != EDITOR_MODE_SELECT)
{
    ui_text_center(panel_x + panel_w / 2, size_y + 3, "LEVEL SIZE", 1, EDITOR_UI_MID, panel_w);
    var _size_rows = [[btn_cols_less, btn_cols_more, "W", global.editor_cols], [btn_rows_less, btn_rows_more, "H", global.editor_rows]];
    for (var i = 0; i < 2; i++)
    {
        var _less = _size_rows[i][0];
        var _more = _size_rows[i][1];
        var _my2  = _less.y + _less.h / 2;
        ui_text_center(panel_x + 4, _my2, _size_rows[i][2], 1, EDITOR_UI_MID);
        _draw_arrow(_less, -1);
        _draw_arrow(_more, 1);
        ui_text_center((_less.x + _less.w + _more.x) / 2, _my2, string(_size_rows[i][3]), 1.25, EDITOR_UI_FG, _more.x - _less.x - _less.w - 2);
    }
}

// --- right: BEAT picker, like GD's layer arrows - ALL, then < beat > ---
ui_text_center(panel_x + panel_w / 2, beat_y - 6, "BEAT", 1, EDITOR_UI_MID, panel_w);
draw_ui_button(btn_beat_all, "ALL", edit_beat < 0);
_draw_arrow(btn_beat_prev, -1);
_draw_arrow(btn_beat_next, 1);
ui_text_center((btn_beat_prev.x + btn_beat_prev.w + btn_beat_next.x) / 2, beat_y + 7, (edit_beat < 0) ? "-" : string(edit_beat + 1), 1.5);

// --- right: layer picker, above the BEAT picker - < BACK / MAIN / FRONT > ---
_draw_arrow(btn_layer_prev, -1);
_draw_arrow(btn_layer_next, 1);
ui_text_center((btn_layer_prev.x + btn_layer_prev.w + btn_layer_next.x) / 2, layer_pick_y + btn_layer_prev.h / 2, _layer_names[global.editor_layer],
    1.25, EDITOR_UI_FG, btn_layer_next.x - btn_layer_prev.x - btn_layer_prev.w - 2);

// --- bottom bar ---
draw_set_color(EDITOR_UI_BG);
draw_rectangle(0, bar_top, _gui_w, _gui_h, false);
draw_set_color(EDITOR_UI_FG);
draw_line(0, bar_top, _gui_w, bar_top);
draw_set_color(EDITOR_UI_DIM);
draw_line(ui_side - 4, bar_top + 5, ui_side - 4, _gui_h - 3);

// palette tabs, sitting on top of the bar (BUILD mode only). the open one is white and joins the bar
if (mode == EDITOR_MODE_PLACE && !colors_open())
{
    var _tab_names = EDITOR_TAB_NAMES;
    for (var i = 0; i < EDITOR_TAB_COUNT; i++)
    {
        var _tx1 = slots_x + i * tab_w;
        var _tx2 = _tx1 + tab_w - 3;
        var _on  = (tab == i);
        draw_set_color(_on ? EDITOR_UI_FG : EDITOR_UI_BG);
        draw_roundrect_ext(_tx1, tab_y, _tx2, bar_top + 3, 4, 4, false);
        draw_set_color(_on ? EDITOR_UI_FG : EDITOR_UI_DIM);
        draw_roundrect_ext(_tx1, tab_y, _tx2, bar_top + 3, 4, 4, true);
        // cut the tabs off at the bar's top edge
        draw_set_color(EDITOR_UI_BG);
        draw_rectangle(_tx1, bar_top + 1, _tx2, bar_top + 3, false);
        ui_text_center((_tx1 + _tx2) / 2, (tab_y + bar_top) / 2, _tab_names[i], 1, _on ? EDITOR_UI_BG : EDITOR_UI_MID, tab_w - 8);
    }
}

// mode buttons: the active one solid white
var _mode_names = EDITOR_MODE_NAMES;
for (var i = 0; i < array_length(mode_buttons); i++)
{
    var _b = mode_buttons[i];
    draw_ui_button(_b, _mode_names[_b.mode], mode == _b.mode, 1.5);
}

if (!colors_open())
{
    // --- the open tab's palette, one page at a time, in the brush colours, the picked one outlined ---
    var _items = palette_items();
    var _first = palette_page * slots_per_page;

    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _sx = slot_x(_slot);
        var _sy2 = slot_y(_slot);
        var _has = (_first + _slot < array_length(_items));
        draw_set_color(_has ? EDITOR_UI_MID : make_color_rgb(40, 40, 40));
        draw_roundrect_ext(_sx, _sy2, _sx + slot_size - 1, _sy2 + slot_size - 1, 3, 3, true);
    }

    shader_set(sh_tile_recolor);
    recolor_apply(global.editor_colors[_beat]);
    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _i = _first + _slot;
        if (_i >= array_length(_items)) break;
        var _tx = slot_x(_slot) + 1;
        var _ty = slot_y(_slot) + 1;
        if (tab == EDITOR_TAB_WALLS)            draw_sheet_tile(palette[_i].tile, _tx, _ty);
        else if (tab == EDITOR_TAB_DECO)        { if (deco_palette[_i].deco >= 0) draw_deco(deco_palette[_i].deco, _tx, _ty); }
        else if (interact_palette[_i].dir >= 0) draw_interact(interact_palette[_i].dir, _tx, _ty, layer_allows_interact() ? 1 : EDITOR_LAYER_DIM_ALPHA, _beat); // faint off MAIN
    }
    shader_reset();

    for (var _slot = 0; _slot < slots_per_page; _slot++)
    {
        var _i = _first + _slot;
        if (_i >= array_length(_items)) break;
        var _sx = slot_x(_slot);
        var _sy2 = slot_y(_slot);

        // START (not recoloured)
        if (tab == EDITOR_TAB_INTERACT && interact_palette[_i].dir < 0) level_draw_start(_sx + 1, _sy2 + 1, layer_allows_interact() ? 1 : EDITOR_LAYER_DIM_ALPHA);
        // TEXT (plain text, so drawn with the shader off)
        if (tab == EDITOR_TAB_DECO && deco_palette[_i].deco < 0) { draw_set_color(EDITOR_UI_FG); level_draw_text_pixel(_sx + slot_size / 2, _sy2 + slot_size / 2, "Aa"); }

        if (palette_is_picked(_i))
        {
            draw_set_color(EDITOR_UI_FG);
            draw_rectangle(_sx - 1, _sy2 - 1, _sx + slot_size, _sy2 + slot_size, true);
            draw_rectangle(_sx, _sy2, _sx + slot_size - 1, _sy2 + slot_size - 1, true);
        }
    }

    // page arrows and page dots, when there's more than one page
    var _pages = palette_pages();
    if (_pages > 1)
    {
        _draw_arrow(page_prev, -1);
        _draw_arrow(page_next, 1);

        for (var p = 0; p < _pages; p++)
        {
            draw_set_color((p == palette_page) ? EDITOR_UI_FG : EDITOR_UI_DIM);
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
        var _on = (i == selected_color);
        draw_set_color(_on ? EDITOR_UI_FG : EDITOR_UI_DIM);
        draw_rectangle(_sx - 2, swatch_y - 2, _sx + swatch_size + 1, swatch_y + swatch_size + 1, false);
        draw_rectangle_color(_sx, swatch_y, _sx + swatch_size - 1, swatch_y + swatch_size - 1, _c, _c, _c, _c, false);
        ui_text_center(_sx + swatch_size / 2, swatch_y + swatch_size + 8, _names[i], 1, _on ? EDITOR_UI_FG : EDITOR_UI_MID, swatch_spacing - 2);
    }
    draw_set_alpha(1);

    var _sel = _colors[selected_color];
    if (_enabled)
    {
        // the colour window is the one place colour stays, since it's showing the colours to pick from
        var _grid_w = grid_cols * grid_cell_w;
        var _grid_h = grid_rows * grid_cell_h;
        var _hue_h  = hue_steps * hue_cell_h;
        draw_set_color(EDITOR_UI_DIM);
        draw_rectangle(grid_x - 1, grid_y - 1, grid_x + _grid_w, grid_y + _grid_h, false);
        draw_rectangle(hue_x - 1, grid_y - 1, hue_x + hue_w, grid_y + _hue_h, false);

        // the grid for the current hue, the cell holding the edited colour (if it's one of them) outlined
        var _pick = [-1, -1];
        for (var _col = 0; _col < grid_cols; _col++)
        {
            for (var _row = 0; _row < grid_rows; _row++)
            {
                var _gc = grid_cell_color(_col, _row);
                var _gx = grid_x + _col * grid_cell_w;
                var _gy = grid_y + _row * grid_cell_h;
                draw_rectangle_color(_gx, _gy, _gx + grid_cell_w - 1, _gy + grid_cell_h - 1, _gc, _gc, _gc, _gc, false);
                if (_gc == _sel) _pick = [_col, _row];
            }
        }
        if (_pick[0] >= 0)
        {
            var _px = grid_x + _pick[0] * grid_cell_w;
            var _py = grid_y + _pick[1] * grid_cell_h;
            draw_set_color(EDITOR_UI_BG);
            draw_rectangle(_px - 1, _py - 1, _px + grid_cell_w, _py + grid_cell_h, true);
            draw_set_color(EDITOR_UI_FG);
            draw_rectangle(_px - 2, _py - 2, _px + grid_cell_w + 1, _py + grid_cell_h + 1, true);
        }

        // the hue strip, full colour, the grid's hue outlined
        for (var i = 0; i < hue_steps; i++)
        {
            var _hc = make_colour_hsv(hue_step_value(i), 255, 255);
            var _hy = grid_y + i * hue_cell_h;
            draw_rectangle_color(hue_x, _hy, hue_x + hue_w - 1, _hy + hue_cell_h - 1, _hc, _hc, _hc, _hc, false);
        }
        var _hue_y = grid_y + picker_hue * hue_cell_h;
        draw_set_color(EDITOR_UI_FG);
        draw_rectangle(hue_x - 2, _hue_y - 1, hue_x + hue_w + 1, _hue_y + hue_cell_h, true);
    }
    else
    {
        ui_text_center(grid_x + grid_cols * grid_cell_w / 2, grid_y + grid_rows * grid_cell_h / 2, "select something to recolour it", 1, EDITOR_UI_MID, grid_cols * grid_cell_w);
    }

    draw_ui_button(btn_reset, "RESET", false, 1, _enabled);
    ui_text_center(btn_reset.x + btn_reset.w + 22, btn_reset.y + btn_reset.h / 2, color_to_hex(_sel), 1, _enabled ? EDITOR_UI_MID : EDITOR_UI_DIM, 40);
}

// --- the LEVELS popup, over everything ---
if (lv_open)
{
    draw_set_alpha(0.7);
    draw_set_color(EDITOR_UI_BG);
    draw_rectangle(0, 0, _gui_w, _gui_h, false);
    draw_set_alpha(1);

    var _bx2 = list_box.x + list_box.w - 1;
    var _by2 = list_box.y + list_box.h - 1;
    draw_set_color(EDITOR_UI_BG);
    draw_roundrect_ext(list_box.x, list_box.y, _bx2, _by2, 6, 6, false);
    draw_set_color(EDITOR_UI_FG);
    draw_roundrect_ext(list_box.x, list_box.y, _bx2, _by2, 6, 6, true);
    ui_text_center(list_box.x + list_box.w / 2, list_box.y + 9, "SAVED LEVELS");

    var _count = array_length(lv_names);
    var _shown = min(lv_rows, _count - lv_scroll);
    if (_count == 0) ui_text_center(list_box.x + list_box.w / 2, lv_list_y + 20, "nothing saved yet - SAVE adds this level", 1, EDITOR_UI_MID, list_box.w - 16);

    for (var i = 0; i < _shown; i++)
    {
        var _name    = lv_names[lv_scroll + i];
        var _ry      = lv_list_y + i * lv_row_h;
        var _del     = levels_delete_rect(_name, _ry);
        var _ren     = levels_rename_rect(_name, _ry);
        var _current = (_name == global.editor_level_name);
        var _hover   = (lv_rename == "" && point_in_rectangle(_mx, _my, list_box.x + 4, _ry, _bx2 - 4, _ry + lv_row_h - 1));

        // the open level is solid white, the hovered one dark grey
        if (_current || _hover)
        {
            draw_set_color(_current ? EDITOR_UI_FG : make_color_rgb(40, 40, 40));
            draw_rectangle(list_box.x + 4, _ry, _bx2 - 4, _ry + lv_row_h - 1, false);
        }

        var _tx     = list_box.x + 8;
        var _name_w = _ren.x - 4 - _tx;
        if (_name == lv_rename)
        {
            var _caret = ((current_time div 500) mod 2 == 0) ? "|" : "";
            draw_set_color(EDITOR_UI_BG);
            draw_rectangle(_tx - 2, _ry, _bx2 - 4, _ry + lv_row_h - 1, false);
            draw_set_color(EDITOR_UI_FG);
            draw_rectangle(_tx - 2, _ry, _bx2 - 4, _ry + lv_row_h - 1, true);
            ui_text(_tx, _ry + 2, keyboard_string + _caret);
            continue;
        }

        var _label = _name;
        if (string_width(_label) * EDITOR_UI_TEXT_SCALE > _name_w)
        {
            while (string_length(_label) > 1 && string_width(_label + "..") * EDITOR_UI_TEXT_SCALE > _name_w) _label = string_copy(_label, 1, string_length(_label) - 1);
            _label += "..";
        }
        if (lv_confirm == _name && lv_confirm_kind == "discard") _label = "click again to open";
        draw_set_color(_current ? EDITOR_UI_BG : EDITOR_UI_FG);
        ui_text(_tx, _ry + 2, _label);

        var _sure = (lv_confirm == _name && lv_confirm_kind == "delete");
        draw_ui_button(_ren, "RENAME");
        draw_ui_button(_del, _sure ? "SURE?" : "X", _sure);
    }

    // scroll hints if there are levels above / below
    draw_set_color(EDITOR_UI_MID);
    if (lv_scroll > 0)               ui_text(_bx2 - 8, lv_list_y - 8, "^");
    if (lv_scroll + _shown < _count) ui_text(_bx2 - 8, lv_list_y + lv_rows * lv_row_h, "v");

    var _new_sure = (lv_confirm == "<new>" && lv_confirm_kind == "discard");
    draw_ui_button(btn_new_level, _new_sure ? "CLICK AGAIN" : "NEW LEVEL", _new_sure);
    draw_ui_button(btn_close, "CLOSE");
}

// message at the bottom of the map (e.g. PLAY with no START tile), or under the LEVELS popup
if (message != "" && current_time - message_time < EDITOR_MESSAGE_MS)
{
    var _msg_w = string_width(message) * EDITOR_UI_TEXT_SCALE;
    var _msg_y = lv_open ? list_box.y + list_box.h + 6 : map_view_h - 14;
    var _msg_x = lv_open ? list_box.x - 4 : max(map_x, ui_side);
    draw_set_color(EDITOR_UI_BG);
    draw_rectangle(_msg_x + 4, _msg_y - 2, _msg_x + 8 + _msg_w, _msg_y + 8, false);
    draw_set_color(EDITOR_UI_FG);
    draw_rectangle(_msg_x + 4, _msg_y - 2, _msg_x + 8 + _msg_w, _msg_y + 8, true);
    ui_text(_msg_x + 6, _msg_y, message);
}


draw_set_alpha(1);
draw_set_color(c_white);
