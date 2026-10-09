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

if (_mx >= 0 && _mx < map_width)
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
