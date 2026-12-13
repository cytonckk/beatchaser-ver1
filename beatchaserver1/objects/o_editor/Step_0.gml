var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _pressed = mouse_check_button_pressed(mb_left);

var _ctrl = keyboard_check(vk_control);

// --- undo history: did the last input change the level? checked once the mouse is let go, so a
// whole drag is one step (see history_check) ---
if (history_pending && !mouse_check_button(mb_any)) history_check();
if (_pressed || mouse_check_button_released(mb_any) || keyboard_check_pressed(vk_anykey)) history_pending = true;

// --- renaming a group: while typing, nothing else reacts (so W/S don't scroll, ESC doesn't leave) ---
if (rename_group >= 0)
{
    hover_cx = -1;
    hover_cy = -1;
    if (string_length(keyboard_string) > EDITOR_GROUP_NAME_MAX) keyboard_string = string_copy(keyboard_string, 1, EDITOR_GROUP_NAME_MAX);
    if (keyboard_check_pressed(vk_enter) || _pressed) rename_commit(); // clicking anywhere also confirms
    if (keyboard_check_pressed(vk_escape)) rename_group = -1;          // cancel, keep the old name
    exit;
}

// --- typing a TEXT piece: while typing, nothing else reacts. ENTER / a click puts it down, ESC cancels ---
if (is_array(text_edit))
{
    hover_cx = -1;
    hover_cy = -1;
    if (string_length(keyboard_string) > EDITOR_TEXT_MAX) keyboard_string = string_copy(keyboard_string, 1, EDITOR_TEXT_MAX);
    if (keyboard_check_pressed(vk_escape)) text_edit = -1;
    else if (keyboard_check_pressed(vk_enter) || _pressed) text_commit();
    exit;
}

// --- the LEVELS popup: while it's open, nothing else reacts ---
if (lv_open)
{
    hover_cx = -1;
    hover_cy = -1;

    // renaming a level: typing goes through keyboard_string, ENTER / a click confirms, ESC cancels
    if (lv_rename != "")
    {
        if (string_length(keyboard_string) > EDITOR_LEVEL_NAME_MAX) keyboard_string = string_copy(keyboard_string, 1, EDITOR_LEVEL_NAME_MAX);
        if (keyboard_check_pressed(vk_escape)) lv_rename = "";
        else if (keyboard_check_pressed(vk_enter) || _pressed) levels_rename_commit();
        exit;
    }

    if (keyboard_check_pressed(vk_escape) || (_pressed && rect_hit(_mx, _my, btn_close))) { lv_open = false; exit; }

    var _count = array_length(lv_names);
    if (point_in_rectangle(_mx, _my, list_box.x, lv_list_y, list_box.x + list_box.w, lv_list_y + lv_rows * lv_row_h))
    {
        lv_scroll = clamp(lv_scroll + mouse_wheel_down() - mouse_wheel_up(), 0, max(0, _count - lv_rows));
    }

    if (_pressed)
    {
        if (rect_hit(_mx, _my, btn_new_level)) { levels_pick("<new>"); exit; }

        var _row = floor((_my - lv_list_y) / lv_row_h);
        if (_mx >= list_box.x && _mx < list_box.x + list_box.w && _row >= 0 && _row < min(lv_rows, _count - lv_scroll))
        {
            var _name = lv_names[lv_scroll + _row];
            var _ry   = lv_list_y + _row * lv_row_h;
            if (rect_hit(_mx, _my, levels_delete_rect(_name, _ry)))
            {
                levels_delete(_name);
            }
            else if (rect_hit(_mx, _my, levels_rename_rect(_name, _ry)))
            {
                lv_rename       = _name;
                keyboard_string = _name;
                lv_confirm      = "";
            }
            else
            {
                levels_pick(_name); // anywhere else on the row opens it
            }
        }
    }
    exit;
}

// --- BACK (button or ESC): to the menu ---
if (keyboard_check_pressed(vk_escape) || (_pressed && circle_hit(_mx, _my, btn_back))) { room_goto(rm_menu); exit; }

// --- PLAY (button or P): playtest from the START tile ---
if (keyboard_check_pressed(ord("P")) || (_pressed && circle_hit(_mx, _my, btn_play)))
{
    if (start_playtest()) exit;
}

// --- UNDO / REDO (buttons, Ctrl+Z, Ctrl+Y or Ctrl+Shift+Z) ---
var _undo_key = _ctrl && keyboard_check_pressed(ord("Z"));
if ((_undo_key && !keyboard_check(vk_shift)) || (_pressed && rect_hit(_mx, _my, btn_undo))) { undo(); exit; }
if ((_undo_key && keyboard_check(vk_shift)) || (_ctrl && keyboard_check_pressed(ord("Y"))) || (_pressed && rect_hit(_mx, _my, btn_redo))) { redo(); exit; }

// --- SAVE (button or Ctrl+S) / LEVELS / IMPORT / EXPORT ---
if ((_ctrl && keyboard_check_pressed(ord("S"))) || (_pressed && rect_hit(_mx, _my, btn_save))) save_level();
if (_pressed && rect_hit(_mx, _my, btn_levels)) { levels_open(); exit; }
if (_pressed && rect_hit(_mx, _my, btn_import)) { import_level(); exit; } // the level may have changed size under the mouse
if (_pressed && rect_hit(_mx, _my, btn_export)) export_level();

// --- switch mode (Z, or the BUILD / EDIT buttons) ---
var _new_mode = mode;
if (!_ctrl && keyboard_check_pressed(ord("Z"))) _new_mode = (mode + 1) mod EDITOR_MODE_COUNT;
for (var i = 0; i < array_length(mode_buttons); i++)
{
    if (_pressed && rect_hit(_mx, _my, mode_buttons[i])) _new_mode = mode_buttons[i].mode;
}

if (_new_mode != mode)
{
    mode = _new_mode;
    box_dragging = false;
    stroke = 0;
}

// --- palette tabs (click one, or Q / E for the previous / next), BUILD mode only ---
var _old_tab = tab;
if (mode == EDITOR_MODE_PLACE)
{
    for (var i = 0; i < EDITOR_TAB_COUNT; i++)
    {
        if (_pressed && point_in_rectangle(_mx, _my, slots_x + i * tab_w, tab_y, slots_x + (i + 1) * tab_w - 3, bar_top - 1)) tab = i;
    }
}
if (keyboard_check_pressed(ord("Q"))) tab = (tab + EDITOR_TAB_COUNT - 1) mod EDITOR_TAB_COUNT;
if (keyboard_check_pressed(ord("E"))) tab = (tab + 1) mod EDITOR_TAB_COUNT;
if (tab != _old_tab) palette_page = 0;

// --- 1-9 pick that slot of the palette page (BUILD mode) ---
if (mode == EDITOR_MODE_PLACE && !_ctrl)
{
    for (var _n = 1; _n <= 9; _n++)
    {
        var _i = palette_page * slots_per_page + _n - 1;
        if (keyboard_check_pressed(ord(string(_n))) && _i < array_length(palette_items())) palette_pick(_i);
    }
}

// --- Delete / Backspace: delete the selection (EDIT mode) ---
if (mode == EDITOR_MODE_SELECT && sel_count > 0 && (keyboard_check_pressed(vk_delete) || keyboard_check_pressed(vk_backspace))) delete_selection();

// --- R rotates: the conveyor brush in BUILD mode (switching back from START to the last interact
// piece if START was picked), the selected conveyors in EDIT mode. other pieces don't turn ---
if (keyboard_check_pressed(ord("R")))
{
    if (mode == EDITOR_MODE_PLACE)
    {
        if (placing_start)                         placing_start = false;
        else if (level_is_conveyor(interact_pick)) interact_pick = rotate_dir(interact_pick);
    }
    else                           rotate_selection();
}

// --- BEAT picker: ALL, or step through beats 1..4 with the arrows ---
if (_pressed)
{
    if (rect_hit(_mx, _my, btn_beat_all))  edit_beat = -1;
    if (rect_hit(_mx, _my, btn_beat_prev)) edit_beat = (edit_beat <= 0) ? BEATS_PER_MEASURE - 1 : edit_beat - 1;
    if (rect_hit(_mx, _my, btn_beat_next)) edit_beat = (edit_beat + 1) mod BEATS_PER_MEASURE;
}

// --- layer picker: < BACK / MAIN / FRONT >, or L / shift+L ---
var _layer_step = 0;
if (_pressed && rect_hit(_mx, _my, btn_layer_prev)) _layer_step = -1;
if (_pressed && rect_hit(_mx, _my, btn_layer_next)) _layer_step = 1;
if (!_ctrl && keyboard_check_pressed(ord("L")))     _layer_step = keyboard_check(vk_shift) ? -1 : 1;
if (_layer_step != 0) set_layer((global.editor_layer + _layer_step + EDITOR_LAYER_COUNT) mod EDITOR_LAYER_COUNT);

// --- level size (BUILD mode): the W / H arrows, hold shift for 5 at a time ---
if (_pressed && mode != EDITOR_MODE_SELECT)
{
    var _step = keyboard_check(vk_shift) ? 5 : 1;
    if (rect_hit(_mx, _my, btn_cols_less)) resize_level(global.editor_cols - _step, global.editor_rows);
    if (rect_hit(_mx, _my, btn_cols_more)) resize_level(global.editor_cols + _step, global.editor_rows);
    if (rect_hit(_mx, _my, btn_rows_less)) resize_level(global.editor_cols, global.editor_rows - _step);
    if (rect_hit(_mx, _my, btn_rows_more)) resize_level(global.editor_cols, global.editor_rows + _step);
}

// --- scroll the map (or the group list, if the mouse is over it) ---
var _wheel = mouse_wheel_down() - mouse_wheel_up();
var _over_list = (mode == EDITOR_MODE_SELECT && _mx >= panel_x && _my >= list_y && _my < list_y + list_rows * list_row_h);
var _group_count = array_length(global.editor_groups);

if (_over_list)
{
    list_scroll = clamp(list_scroll + _wheel, 0, max(0, _group_count - list_rows));
    _wheel = 0;
}

// shift + wheel scrolls sideways
var _scroll   = keyboard_check(vk_shift) ? 0 : _wheel * EDITOR_SCROLL_SPEED;
var _scroll_x = keyboard_check(vk_shift) ? _wheel * EDITOR_SCROLL_SPEED : 0;
// WASD scroll too, except in EDIT mode with something selected - there WASD moves the selection.
// not while Ctrl is held (Ctrl+S)
var _wasd_moves = (mode == EDITOR_MODE_SELECT && sel_count > 0) || _ctrl;
if (keyboard_check(vk_down)  || (!_wasd_moves && keyboard_check(ord("S")))) _scroll   += EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(vk_up)    || (!_wasd_moves && keyboard_check(ord("W")))) _scroll   -= EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(vk_right) || (!_wasd_moves && keyboard_check(ord("D")))) _scroll_x += EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(vk_left)  || (!_wasd_moves && keyboard_check(ord("A")))) _scroll_x -= EDITOR_SCROLL_SPEED / 4;

if (_wasd_moves)
{
    var _dx = keyboard_check_pressed(ord("D")) - keyboard_check_pressed(ord("A"));
    var _dy = keyboard_check_pressed(ord("S")) - keyboard_check_pressed(ord("W"));
    if (_ctrl) { _dx = 0; _dy = 0; }
    if (_dx != 0) move_selection(_dx, 0);
    if (_dy != 0) move_selection(0, _dy);
}
scroll_x += _scroll_x;
scroll_y += _scroll;
// --- middle mouse: drag to pan, or a click without dragging eyedrops (below, once the hovered cell
// is known). the map moves with the mouse 1:1 ---
var _middle_click = false;
if (mouse_check_button_pressed(mb_middle))
{
    pan_active = true;
    pan_moved  = false;
    pan_start  = [_mx, _my];
    pan_scroll = [scroll_x, scroll_y];
}
if (pan_active)
{
    if (mouse_check_button(mb_middle))
    {
        if (!pan_moved && point_distance(_mx, _my, pan_start[0], pan_start[1]) > EDITOR_PAN_CLICK_SLOP)
        {
            pan_moved = true;
            window_set_cursor(cr_size_all);
        }
        if (pan_moved)
        {
            scroll_x = pan_scroll[0] - (_mx - pan_start[0]);
            scroll_y = pan_scroll[1] - (_my - pan_start[1]);
        }
    }
    else
    {
        _middle_click = !pan_moved;
        if (pan_moved) window_set_cursor(cr_default);
        pan_active = false;
    }
}

update_map_layout(); // clamps both

// --- map ---
hover_cx = -1;
hover_cy = -1;

var _cx = clamp(floor((_mx - map_x) / EDITOR_TILE_SIZE), 0, global.editor_cols - 1);
var _cy = clamp(floor((_my + round(scroll_y)) / EDITOR_TILE_SIZE), 0, global.editor_rows - 1);
// the map runs behind the side panels, but not under the buttons on them
var _over_ui  = (_mx >= panel_x - 4) || (_mx < ui_side - 4 && _my < btn_export.y + btn_export.h + 2);
var _over_map = (_mx >= map_x && _mx < map_x + map_width && _my >= max(0, -round(scroll_y)) && _my < min(map_view_h, map_height - round(scroll_y))
                 && !_over_ui && dragging_picker < 0);

if (_over_map && !is_border_cell(_cx, _cy))
{
    hover_cx = _cx;
    hover_cy = _cy;
}

if (mode == EDITOR_MODE_PLACE)
{
    // paint / erase - see stroke in the Create event. ctrl + left click erases too
    if (mouse_check_button_pressed(mb_right))     stroke = 2;
    else if (_pressed)                            stroke = _ctrl ? 2 : 1;

    if (hover_cx >= 0)
    {
        if (stroke == 1)
        {
            switch (tab)
            {
                case EDITOR_TAB_WALLS:    set_wall(_cx, _cy, selected);         break;
                case EDITOR_TAB_INTERACT:
                    if (!layer_allows_interact()) { if (_pressed) show_message_text("INTERACT pieces and START only go on the MAIN layer"); }
                    else if (placing_start) set_start(_cx, _cy);
                    else                    set_interact(_cx, _cy, interact_pick);
                    break;
                case EDITOR_TAB_DECO:
                    // TEXT: a click (not a drag) starts typing there - over an existing one, edits it
                    if (placing_text) { if (_pressed) text_begin(_cx, _cy); }
                    else              set_deco(_cx, _cy, deco_pick);
                    break;
            }
        }
        if (stroke == 2) erase_cell(_cx, _cy);
        if (_middle_click) eyedrop(_cx, _cy);
    }

    // end the stroke after painting, so a tap whose press and release land in the same step still paints
    if (mouse_check_button_released(mb_left) || mouse_check_button_released(mb_right)
        || !(mouse_check_button(mb_left) || mouse_check_button(mb_right))) stroke = 0;
}
else
{
    // double-click a TEXT piece: edit its text
    if (_pressed && _over_map && is_text_at(_cx, _cy))
    {
        if (text_last_click[0] == _cx && text_last_click[1] == _cy && current_time - text_last_time < EDITOR_DOUBLE_CLICK_MS)
        {
            text_begin(_cx, _cy);
            text_last_click = [-1, -1];
            exit;
        }
        text_last_click = [_cx, _cy];
        text_last_time  = current_time;
    }

    // start a selection box
    if (_pressed && _over_map)
    {
        box_dragging = true;
        box_start = [_cx, _cy];
    }

    // the box follows the mouse even past the map edge (clamped to it)
    if (box_dragging) box_end = [_cx, _cy];

    // let go: select what's in the box
    if (box_dragging && !mouse_check_button(mb_left))
    {
        box_dragging = false;
        if (!keyboard_check(vk_shift)) select_clear();

        var _single = (box_start[0] == box_end[0] && box_start[1] == box_end[1]);
        var _group  = _single && is_filled_at(box_end[0], box_end[1]) ? global.editor_cell_group[box_end[0]][box_end[1]] : -1;

        if (_group >= 0)
        {
            // clicking a grouped wall selects its whole group
            select_cell(box_end[0], box_end[1]); // first, so it's the primary
            select_group(_group);
        }
        else
        {
            var _x1 = min(box_start[0], box_end[0]), _x2 = max(box_start[0], box_end[0]);
            var _y1 = min(box_start[1], box_end[1]), _y2 = max(box_start[1], box_end[1]);
            for (var _x = _x1; _x <= _x2; _x++)
            {
                for (var _y = _y1; _y <= _y2; _y++) select_cell(_x, _y);
            }
        }
    }

    if (_over_map && mouse_check_button_pressed(mb_right)) select_clear();

    // edit panel buttons
    if (_pressed && rect_hit(_mx, _my, btn_deselect)) select_clear();
    if (_pressed && rect_hit(_mx, _my, btn_ungroup))  ungroup_selection();
    if (_pressed && rect_hit(_mx, _my, btn_new_group))
    {
        new_group_from_selection();
        list_scroll = max(0, array_length(global.editor_groups) - list_rows); // show the new one
    }

    // group list (like "save to playlist")
    if (_pressed && _over_list)
    {
        var _row   = floor((_my - list_y) / list_row_h);
        var _shown = min(list_rows, _group_count - list_scroll);

        if (_row >= 0 && _row < _shown)
        {
            var _group = list_scroll + _row;

            if (_mx < panel_x + 8)
            {
                // checkbox: tick moves the whole selection in, untick takes it out
                if (sel_count > 0)
                {
                    if (group_membership(_group) == 2) remove_selection_from_group(_group);
                    else                               add_selection_to_group(_group);
                }
            }
            else if (last_click_group == _group && current_time - last_click_time < EDITOR_DOUBLE_CLICK_MS)
            {
                // double-click on the name: rename
                rename_group     = _group;
                keyboard_string  = global.editor_groups[_group].name;
                last_click_group = -1;
            }
            else
            {
                last_click_group = _group;
                last_click_time  = current_time;
            }
        }
    }
}

// --- palette (BUILD mode, unless COLOR has the picker open): page arrows, then pick a slot ---
if (mode == EDITOR_MODE_PLACE && !colors_open())
{
    var _pages = palette_pages();
    if (_pressed && rect_hit(_mx, _my, page_prev)) palette_page = (palette_page + _pages - 1) mod _pages;
    if (_pressed && rect_hit(_mx, _my, page_next)) palette_page = (palette_page + 1) mod _pages;

    if (_pressed)
    {
        var _items = palette_items();
        for (var _slot = 0; _slot < slots_per_page; _slot++)
        {
            var _i = palette_page * slots_per_page + _slot;
            if (_i >= array_length(_items)) break;
            var _sx = slot_x(_slot);
            var _sy = slot_y(_slot);
            if (point_in_rectangle(_mx, _my, _sx, _sy, _sx + slot_size - 1, _sy + slot_size - 1)) { palette_pick(_i); break; }
        }
    }
}

// --- colour picker (in the palette's place) ---
var _colors = picker_colors(); // undefined in EDIT mode with nothing selected

if (_pressed && colors_open())
{
    // pick which colour slot to edit
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _sx = swatch_x + i * swatch_spacing;
        if (point_in_rectangle(_mx, _my, _sx, swatch_y, _sx + swatch_size - 1, swatch_y + swatch_size - 1))
        {
            selected_color = i;
        }
    }

    if (!is_undefined(_colors))
    {
        // grab the colour grid or the hue strip
        if (point_in_rectangle(_mx, _my, grid_x, grid_y, grid_x + grid_cols * grid_cell_w - 1, grid_y + grid_rows * grid_cell_h - 1)) dragging_picker = 0;
        if (point_in_rectangle(_mx, _my, hue_x, grid_y, hue_x + hue_w - 1, grid_y + hue_steps * hue_cell_h - 1))                      dragging_picker = 1;

        if (rect_hit(_mx, _my, btn_reset))
        {
            var _defaults = EDITOR_DEFAULT_COLORS;
            for (var i = 0; i < EDITOR_COLOR_COUNT; i++) picker_set(i, _defaults[i]);
        }
    }
}

if (!mouse_check_button(mb_left) || is_undefined(_colors) || !colors_open()) dragging_picker = -1;

if (dragging_picker == 0)
{
    // the cell under the mouse (dragging off the edge sticks to the nearest one)
    var _col = clamp(floor((_mx - grid_x) / grid_cell_w), 0, grid_cols - 1);
    var _row = clamp(floor((_my - grid_y) / grid_cell_h), 0, grid_rows - 1);
    picker_set(selected_color, grid_cell_color(_col, _row));
}
else if (dragging_picker == 1)
{
    // a new hue: the colour moves to the same cell of the new hue's grid (greys have no hue, so stay)
    picker_hue = clamp(floor((_my - grid_y) / hue_cell_h), 0, hue_steps - 1);
    var _c = _colors[view_beat()][selected_color];
    if (colour_get_saturation(_c) > 0 && colour_get_value(_c) > 0)
    {
        var _cell = grid_nearest(_c);
        picker_set(selected_color, grid_cell_color(_cell[0], _cell[1]));
    }
}
else if (!is_undefined(_colors) && colors_open())
{
    // otherwise keep the hue strip on the edited colour's hue (another slot / wall / beat, an
    // undo..), unless it's already in the grid being shown
    var _c    = _colors[view_beat()][selected_color];
    var _cell = grid_nearest(_c);
    if (grid_cell_color(_cell[0], _cell[1]) != _c) sync_picker_hue(_c);
}
