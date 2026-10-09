var _up   = keyboard_check_pressed(ord("W")) || keyboard_check_pressed(vk_up);
var _down = keyboard_check_pressed(ord("S")) || keyboard_check_pressed(vk_down);
var _n    = array_length(options);

if (_up)   selected = (selected - 1 + _n) mod _n;
if (_down) selected = (selected + 1) mod _n;

if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space))
{
    switch (options[selected])
    {
        case "PLAY":   room_goto(rm_game);   break;
        case "EDITOR": room_goto(rm_editor); break;
        case "QUIT":   game_end();           break;
    }
}
