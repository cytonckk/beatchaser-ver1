if (keyboard_check_pressed(vk_escape)) { room_goto(rm_menu); exit; }

var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _pressed = mouse_check_button_pressed(mb_left);

// --- switch mode (TAB or the PLACE / SELECT buttons) ---
var _new_mode = mode;
if (keyboard_check_pressed(vk_tab)) _new_mode = (mode == EDITOR_MODE_PLACE) ? EDITOR_MODE_SELECT : EDITOR_MODE_PLACE;
if (_pressed && button_hit(_mx, _my, palette_x, mode_y, "PLACE"))                   _new_mode = EDITOR_MODE_PLACE;
if (_pressed && button_hit(_mx, _my, palette_x + button_spacing, mode_y, "SELECT")) _new_mode = EDITOR_MODE_SELECT;

if (_new_mode != mode)
{
    mode = _new_mode;
    box_dragging = false;
}

// --- scroll the map ---
var _scroll = (mouse_wheel_down() - mouse_wheel_up()) * EDITOR_SCROLL_SPEED;
if (keyboard_check(ord("S")) || keyboard_check(vk_down)) _scroll += EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(ord("W")) || keyboard_check(vk_up))   _scroll -= EDITOR_SCROLL_SPEED / 4;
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
    // paint / erase
    if (hover_cx >= 0)
    {
        if (mouse_check_button(mb_left))  set_wall(_cx, _cy, selected);
        if (mouse_check_button(mb_right)) set_wall(_cx, _cy, -1);
    }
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
        var _group  = _single && is_wall_at(box_end[0], box_end[1]) ? global.editor_cell_group[box_end[0]][box_end[1]] : -1;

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

    if (_pressed && button_hit(_mx, _my, palette_x, group_y, "GROUP"))                    group_selection();
    if (_pressed && button_hit(_mx, _my, palette_x + button_spacing, group_y, "UNGROUP")) ungroup_selection();
}

// --- pick a wall style from the palette ---
if (_pressed)
{
    var _px = floor((_mx - palette_x) / EDITOR_TILE_SIZE);
    var _py = floor((_my - palette_y) / EDITOR_TILE_SIZE);

    for (var i = 0; i < array_length(palette); i++)
    {
        if (palette[i].px == _px && palette[i].py == _py)
        {
            selected = palette[i].tile;
            break;
        }
    }
}

// --- colour picker ---
var _colors = picker_colors(); // undefined in SELECT mode with nothing selected

if (_pressed)
{
    // pick which colour slot to edit
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _sx = palette_x + i * swatch_spacing;
        if (point_in_rectangle(_mx, _my, _sx, swatch_y, _sx + EDITOR_TILE_SIZE - 1, swatch_y + EDITOR_TILE_SIZE - 1))
        {
            selected_color = i;
        }
    }

    if (!is_undefined(_colors))
    {
        // grab a slider (hit area is a bit taller than the bar so it's easy to click)
        for (var i = 0; i < 3; i++)
        {
            var _by = slider_y + i * slider_spacing;
            if (point_in_rectangle(_mx, _my, slider_x - 2, _by - 4, slider_x + slider_width + 2, _by + slider_height + 4))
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
    var _c     = _colors[selected_color];
    var _rgb   = [colour_get_red(_c), colour_get_green(_c), colour_get_blue(_c)];
    _rgb[dragging_slider] = _value;
    picker_set(selected_color, make_color_rgb(_rgb[0], _rgb[1], _rgb[2]));
}
