if (!started) { selected = default_button(); started = true; }

// --- selection arrow ---
var _arrow_target = (selected != noone && selected.has_arrow) ? selected : noone;
if (_arrow_target != arrow_btn)
{
    // the arrow leaves its button: it plays out there, starting from the smaller arrow
    if (arrow_btn != noone) array_push(arrow_fading, { btn : arrow_btn, frame : 1 });
    arrow_btn = _arrow_target;
}

var _frame_step = (delta_time / 1000000) / MENU_ARROW_FRAME_TIME;
for (var i = array_length(arrow_fading) - 1; i >= 0; i--)
{
    var _a = arrow_fading[i];
    _a.frame += _frame_step;
    // finished, or the arrow came back to this button (the new one takes over)
    if (_a.frame >= sprite_get_number(spr_menu_arrow) || _a.btn == arrow_btn || !instance_exists(_a.btn))
    {
        array_delete(arrow_fading, i, 1);
    }
}

hovered = instance_position(mouse_x, mouse_y, o_menu_button);

// --- mouse ---
// moving the mouse hands selection over to it: whatever is under it, or nothing when it's over
// empty space, so a button doesn't stay lit / expanded after the mouse has left it
if (mouse_x != mouse_prev_x || mouse_y != mouse_prev_y) selected = hovered;
mouse_prev_x = mouse_x;
mouse_prev_y = mouse_y;

if (mouse_check_button_pressed(mb_left)) pressed = hovered;
if (mouse_check_button_released(mb_left))
{
    var _was_pressed = pressed;
    pressed = noone;
    if (_was_pressed != noone && _was_pressed == hovered) { press_button(_was_pressed, mouse_x); exit; }
}

// --- keyboard ---
var _dx = 0;
var _dy = 0;
if (keyboard_check_pressed(ord("W")) || keyboard_check_pressed(vk_up))    _dy = -1;
if (keyboard_check_pressed(ord("S")) || keyboard_check_pressed(vk_down))  _dy =  1;
if (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left))  _dx = -1;
if (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) _dx =  1;

var _confirm = keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space);

// with nothing selected (mouse moved off every button) the first key just brings the selection back
if (selected == noone && (_dx != 0 || _dy != 0 || _confirm))
{
    selected = default_button();
    _dx = 0; _dy = 0; _confirm = false;
}

// left / right on an option row changes its value instead of moving off it
if (_dx != 0 && selected != noone && !is_undefined(selected.on_adjust))
{
    selected.on_adjust(_dx);
    _dx = 0;
}

if ((_dx != 0 || _dy != 0) && selected != noone)
{
    var _next = button_in_direction(selected, _dx, _dy);
    if (_next != noone) selected = _next;
}

if (_confirm && selected != noone)
{
    press_button(selected, undefined);
    exit;
}

if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace))
{
    if (room != rm_menu) go_room(rm_menu);
    else if (os_browser == browser_not_a_browser) game_end();
}
