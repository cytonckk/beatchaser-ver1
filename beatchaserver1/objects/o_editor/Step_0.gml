var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _pressed = mouse_check_button_pressed(mb_left);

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

if (keyboard_check_pressed(vk_escape)) { room_goto(rm_menu); exit; }

// --- PLAY (button or P): playtest from the START tile ---
if (keyboard_check_pressed(ord("P")) || (_pressed && button_hit(_mx, _my, play_x, mode_y, "PLAY")))
{
    if (start_playtest()) exit;
}

// --- switch mode (Z or the PLACE / SELECT buttons) ---
var _new_mode = mode;
if (keyboard_check_pressed(ord("Z"))) _new_mode = (mode == EDITOR_MODE_PLACE) ? EDITOR_MODE_SELECT : EDITOR_MODE_PLACE;
if (_pressed && button_hit(_mx, _my, palette_x, mode_y, "PLACE"))                   _new_mode = EDITOR_MODE_PLACE;
if (_pressed && button_hit(_mx, _my, palette_x + button_spacing, mode_y, "SELECT")) _new_mode = EDITOR_MODE_SELECT;

if (_new_mode != mode)
{
    mode = _new_mode;
    box_dragging = false;
    stroke = 0;
}

// --- palette tabs (click one, or Q / E for the previous / next) ---
var _tab_names = EDITOR_TAB_NAMES;
for (var i = 0; i < EDITOR_TAB_COUNT; i++)
{
    if (_pressed && button_hit(_mx, _my, palette_x + i * tab_spacing, 3, _tab_names[i])) tab = i;
}
if (keyboard_check_pressed(ord("Q"))) tab = (tab + EDITOR_TAB_COUNT - 1) mod EDITOR_TAB_COUNT;
if (keyboard_check_pressed(ord("E"))) tab = (tab + 1) mod EDITOR_TAB_COUNT;

// --- R rotates: the conveyor brush in PLACE mode (switching back to conveyors if START was
// picked), the selected conveyors in SELECT mode ---
if (keyboard_check_pressed(ord("R")))
{
    if (mode == EDITOR_MODE_PLACE)
    {
        if (placing_start) placing_start = false;
        else               conveyor_dir  = rotate_dir(conveyor_dir);
    }
    else                           rotate_selection();
}

// --- scroll the map (or the group list, if the mouse is over it) ---
var _wheel = mouse_wheel_down() - mouse_wheel_up();
var _over_list = (mode == EDITOR_MODE_SELECT && _mx >= map_width && _my >= list_y);
var _group_count = array_length(global.editor_groups);

if (_over_list)
{
    list_scroll = clamp(list_scroll + _wheel, 0, max(0, _group_count - list_rows));
    _wheel = 0;
}

var _scroll = _wheel * EDITOR_SCROLL_SPEED;
// W/S scroll too, except in SELECT mode with something selected - there WASD moves the selection
var _wasd_moves = (mode == EDITOR_MODE_SELECT && sel_count > 0);
if (keyboard_check(vk_down) || (!_wasd_moves && keyboard_check(ord("S")))) _scroll += EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(vk_up)   || (!_wasd_moves && keyboard_check(ord("W")))) _scroll -= EDITOR_SCROLL_SPEED / 4;

if (_wasd_moves)
{
    var _dx = keyboard_check_pressed(ord("D")) - keyboard_check_pressed(ord("A"));
    var _dy = keyboard_check_pressed(ord("S")) - keyboard_check_pressed(ord("W"));
    if (_dx != 0) move_selection(_dx, 0);
    if (_dy != 0) move_selection(0, _dy);
}
scroll_y = clamp(scroll_y + _scroll, 0, max(0, map_height - display_get_gui_height()));

// --- map ---
hover_cx = -1;
hover_cy = -1;

var _cx = clamp(floor(_mx / EDITOR_TILE_SIZE), 0, EDITOR_MAP_COLUMNS - 1);
var _cy = clamp(floor((_my + round(scroll_y)) / EDITOR_TILE_SIZE), 0, EDITOR_MAP_ROWS - 1);
var _over_map = (_mx >= 0 && _mx < map_width && dragging_slider < 0);

if (_over_map && !is_border_cell(_cx, _cy))
{
    hover_cx = _cx;
    hover_cy = _cy;
}

if (mode == EDITOR_MODE_PLACE)
{
    // paint / erase - see stroke in the Create event. ctrl + left click erases too
    if (mouse_check_button_pressed(mb_right))     stroke = 2;
    else if (_pressed)                            stroke = keyboard_check(vk_control) ? 2 : 1;

    if (hover_cx >= 0)
    {
        if (stroke == 1)
        {
            switch (tab)
            {
                case EDITOR_TAB_WALLS:    set_wall(_cx, _cy, selected);         break;
                case EDITOR_TAB_INTERACT:
                    if (placing_start) set_start(_cx, _cy);
                    else               set_conveyor(_cx, _cy, conveyor_dir);
                    break;
                case EDITOR_TAB_DECO:     set_deco(_cx, _cy, deco_pick);        break;
            }
        }
        if (stroke == 2) erase_cell(_cx, _cy);
    }

    // end the stroke after painting, so a tap whose press and release land in the same step still paints
    if (mouse_check_button_released(mb_left) || mouse_check_button_released(mb_right)
        || !(mouse_check_button(mb_left) || mouse_check_button(mb_right))) stroke = 0;
}
else
{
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

    if (_pressed && button_hit(_mx, _my, panel_right - string_width("UNGROUP") * EDITOR_UI_TEXT_SCALE, groups_y, "UNGROUP")) ungroup_selection();

    // group list (like "save to playlist")
    if (_pressed && _over_list)
    {
        var _row   = floor((_my - list_y) / list_row_h);
        var _shown = min(list_rows, _group_count - list_scroll);

        if (_row >= 0 && _row < _shown)
        {
            var _group = list_scroll + _row;

            if (_mx < palette_x + 10)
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
        else if (_row == _shown)
        {
            new_group_from_selection();
            list_scroll = max(0, array_length(global.editor_groups) - list_rows); // show the new one
        }
    }
}

// --- pick from the open tab's palette (a wall style, a conveyor direction / START or a decoration) ---
// picking something always drops back into PLACE mode, ready to paint it
if (_pressed && _my >= palette_y)
{
    var _px = floor((_mx - palette_x) / EDITOR_TILE_SIZE);
    var _py = floor((_my - palette_y) / EDITOR_TILE_SIZE);

    if (tab == EDITOR_TAB_WALLS)
    {
        for (var i = 0; i < array_length(palette); i++)
        {
            if (palette[i].px == _px && palette[i].py == _py) { selected = palette[i].tile; mode = EDITOR_MODE_PLACE; break; }
        }
    }
    else if (tab == EDITOR_TAB_INTERACT)
    {
        for (var i = 0; i < array_length(interact_palette); i++)
        {
            if (interact_palette[i].px == _px && interact_palette[i].py == _py)
            {
                var _dir = interact_palette[i].dir;
                placing_start = (_dir < 0);
                if (!placing_start) conveyor_dir = _dir;
                mode = EDITOR_MODE_PLACE;
                break;
            }
        }
    }
    else
    {
        for (var i = 0; i < array_length(deco_palette); i++)
        {
            if (deco_palette[i].px == _px && deco_palette[i].py == _py) { deco_pick = deco_palette[i].deco; mode = EDITOR_MODE_PLACE; break; }
        }
    }
}

// --- colour picker ---
var _colors = picker_colors(); // undefined in SELECT mode with nothing selected

if (_pressed)
{
    // pick which beat's colours to edit (ALL, 1, 2, 3, 4)
    for (var i = 0; i <= BEATS_PER_MEASURE; i++)
    {
        if (button_hit(_mx, _my, beat_button_x(i), swatch_y, (i == 0) ? "ALL" : string(i))) edit_beat = i - 1;
    }

    // pick which colour slot to edit
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _sx = palette_x + i * swatch_spacing;
        if (point_in_rectangle(_mx, _my, _sx, swatch_y, _sx + swatch_size - 1, swatch_y + swatch_size - 1))
        {
            selected_color = i;
        }
    }

    if (!is_undefined(_colors))
    {
        // grab a slider (hit area is a little bigger than the bar so it's easy to click)
        for (var i = 0; i < 3; i++)
        {
            var _by = slider_y + i * slider_spacing;
            if (point_in_rectangle(_mx, _my, slider_x - 2, _by - 2, slider_x + slider_width + 2, _by + slider_height + 1))
            {
                dragging_slider = i;
            }
        }

        if (button_hit(_mx, _my, palette_x, reset_y, "RESET"))
        {
            var _defaults = EDITOR_DEFAULT_COLORS;
            for (var i = 0; i < EDITOR_COLOR_COUNT; i++) picker_set(i, _defaults[i]);
        }
    }
}

if (!mouse_check_button(mb_left) || is_undefined(_colors)) dragging_slider = -1;

if (dragging_slider >= 0)
{
    var _value = round(clamp((_mx - slider_x) / slider_width, 0, 1) * 255);
    var _c     = _colors[view_beat()][selected_color];
    var _rgb   = [colour_get_red(_c), colour_get_green(_c), colour_get_blue(_c)];
    _rgb[dragging_slider] = _value;
    picker_set(selected_color, make_color_rgb(_rgb[0], _rgb[1], _rgb[2]));
}
