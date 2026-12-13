// --- option row (parent of the o_opt_* objects on the SETTINGS and PROFILE pages) ---
// a menu button (o_menu picks and presses it like any other) that shows a name on the left and a
// value on the right, "< 80% >". left / right while it's selected changes the value, and so does
// clicking: on the value's left half goes down, anywhere else goes up. ENTER / SPACE goes up too.
// place the children straight into the room. the row's size is the instance's size in the room
// (the mask sprite is 16x16, so set its scale in the room editor - 10 x 0.8125 is 160 x 13 px).
// each child sets option_name, value_text() and on_adjust after event_inherited()
event_inherited();

target_room = noone;
is_default  = true; // the topmost row starts selected (see o_menu's default_button)

option_name = "";
value_text  = function() { return ""; };
on_adjust   = function(_dir) {};

on_press = function(_mx)
{
    if (is_undefined(_mx)) { on_adjust(1); return; }
    var _value_mid = (bbox_left + bbox_right) / 2 + (bbox_right - bbox_left) / 4;
    on_adjust((_mx > (bbox_left + bbox_right) / 2 && _mx < _value_mid) ? -1 : 1);
};
