if (keyboard_check_pressed(vk_escape)) { room_goto(rm_menu); exit; }

var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);

// --- scroll the map ---
var _scroll = (mouse_wheel_down() - mouse_wheel_up()) * EDITOR_SCROLL_SPEED;
if (keyboard_check(ord("S")) || keyboard_check(vk_down)) _scroll += EDITOR_SCROLL_SPEED / 4;
if (keyboard_check(ord("W")) || keyboard_check(vk_up))   _scroll -= EDITOR_SCROLL_SPEED / 4;
scroll_y = clamp(scroll_y + _scroll, 0, max(0, map_height - display_get_gui_height()));

// --- paint / erase on the map ---
hover_cx = -1;
hover_cy = -1;

if (_mx >= 0 && _mx < map_width && dragging_slider < 0)
{
    var _cx = floor(_mx / EDITOR_TILE_SIZE);
    var _cy = floor((_my + round(scroll_y)) / EDITOR_TILE_SIZE);

    if (_cy >= 0 && _cy < EDITOR_MAP_ROWS && !is_border_cell(_cx, _cy))
    {
        hover_cx = _cx;
        hover_cy = _cy;

        if (mouse_check_button(mb_left))  global.editor_map[_cx][_cy] = selected;
        if (mouse_check_button(mb_right)) global.editor_map[_cx][_cy] = -1;
    }
}

// --- pick a tile from the palette ---
if (mouse_check_button_pressed(mb_left))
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
if (mouse_check_button_pressed(mb_left))
{
    // pick which colour to edit
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _sx = palette_x + i * swatch_spacing;
        if (point_in_rectangle(_mx, _my, _sx, swatch_y, _sx + EDITOR_TILE_SIZE - 1, swatch_y + EDITOR_TILE_SIZE - 1))
        {
            selected_color = i;
        }
    }

    // grab a slider (hit area is a bit taller than the bar so it's easy to click)
    for (var i = 0; i < 3; i++)
    {
        var _by = slider_y + i * slider_spacing;
        if (point_in_rectangle(_mx, _my, slider_x - 2, _by - 4, slider_x + slider_width + 2, _by + slider_height + 4))
        {
            dragging_slider = i;
        }
    }

    if (point_in_rectangle(_mx, _my, palette_x, reset_y, palette_x + string_width("RESET"), reset_y + string_height("RESET")))
    {
        global.editor_colors = EDITOR_DEFAULT_COLORS;
    }
}

if (!mouse_check_button(mb_left)) dragging_slider = -1;

if (dragging_slider >= 0)
{
    var _value = round(clamp((_mx - slider_x) / slider_width, 0, 1) * 255);
    var _c     = global.editor_colors[selected_color];
    var _rgb   = [colour_get_red(_c), colour_get_green(_c), colour_get_blue(_c)];
    _rgb[dragging_slider] = _value;
    global.editor_colors[selected_color] = make_color_rgb(_rgb[0], _rgb[1], _rgb[2]);
}
