// --- menu controller (rm_menu and the filler page rooms) ---
// the buttons are o_btn_* instances placed in the room (see o_menu_button). this object picks and
// presses them, and on the filler rooms (features that don't exist yet) draws the button that
// opened the page, a description and a COMING SOON note.
// mouse: hover to pick, click to press. keyboard: arrows / WASD to pick, enter / space to press,
// escape / backspace to go back to rm_menu (or quit, from rm_menu itself).

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

// remembered across rooms so coming back to a menu re-selects the button that led away from it:
// menu_prev_room is the menu room a button was last pressed in, menu_last_target where it went.
// (other rooms like rm_editor come back with a plain room_goto, so only the button side records it)
if (!variable_global_exists("menu_prev_room"))   global.menu_prev_room   = undefined;
if (!variable_global_exists("menu_last_target")) global.menu_last_target = undefined;

// the background level (MENU_BG_* in scr_config.gml), drawn in the Draw event. depth 50 puts it
// over the room's background colour (depth 100) but under the buttons (depth 0)
bg_level = level_load_separate(MENU_BG_FILE); // undefined if it's missing, then there's just black
depth    = 50;

page_title  = "";
page_header = -1; // sprite drawn above the title on filler pages, -1 = none
page_lines  = [];

switch (room)
{
    case rm_online:       page_title = "ONLINE";       page_header = spr_btn_online;       page_lines = ["Play levels made by", "other players."]; break;
    case rm_account:      page_title = "ACCOUNT";      page_header = spr_btn_account;      page_lines = ["Sign in and manage", "your profile."];   break;
    case rm_settings:     page_title = "SETTINGS";     page_header = spr_btn_settings;     page_lines = ["Audio, video and", "control options."]; break;
    case rm_achievements: page_title = "ACHIEVEMENTS"; page_header = spr_btn_achievements; page_lines = ["Track your unlocks", "and progress."];   break;
}

selected = noone; // picked in the first Step, once every button's Create has run. goes back to
                  // noone when the mouse leaves every button, until a key is pressed
started  = false; // false until that first pick has happened
pressed  = noone; // button the mouse went down on (it only fires if released on the same one)
hovered  = noone; // button under the mouse this step

// --- selection arrow (spr_menu_arrow, MENU_ARROW_* in scr_config.gml) ---
// sits beside the selected big button pointing at it. when the selection leaves a button, the
// arrow there plays its last frames out (smaller arrow, line, nothing) where it was - on its own,
// so moving straight to another big button shows the new arrow while the old one fades
arrow_btn    = noone; // button the arrow is beside, noone = hidden
arrow_fading = [];    // arrows playing out, each { btn, frame } (frame is a fraction while it plays)

// draws the arrow beside a button at a frame of spr_menu_arrow
function draw_menu_arrow(_btn, _frame)
{
    var _ax = _btn.bbox_right + 1 + MENU_ARROW_GAP;
    var _ay = (_btn.bbox_top + _btn.bbox_bottom + 1) / 2 - sprite_get_height(spr_menu_arrow) * MENU_ARROW_SCALE / 2;
    draw_sprite_ext(spr_menu_arrow, floor(_frame), floor(_ax), floor(_ay), MENU_ARROW_SCALE, MENU_ARROW_SCALE, 0, c_white, 1);
}

// remembers the mouse so hovering only steals the selection when the mouse actually moves -
// otherwise a cursor resting on a button would fight the keyboard
mouse_prev_x = mouse_x;
mouse_prev_y = mouse_y;

// the button to start on: the one leading to the menu room we just came from (BACK from a filler
// page), else the one pressed last time we left this room (back from the editor / game), else the
// is_default one, else any
function default_button()
{
    var _came_back = (global.menu_prev_room == room);
    var _result    = noone;
    var _fallback  = instance_find(o_menu_button, 0);
    with (o_menu_button)
    {
        if (target_room == global.menu_prev_room || (_came_back && target_room == global.menu_last_target)) { _result = id; break; }
        if (is_default) _fallback = id;
    }
    return (_result != noone) ? _result : _fallback;
}

// the closest button from _from in direction (_dx, _dy), or noone. buttons off to the side of
// that direction count, but are treated as further away the more off to the side they are
function button_in_direction(_from, _dx, _dy)
{
    var _fx = (_from.bbox_left + _from.bbox_right) / 2;
    var _fy = (_from.bbox_top + _from.bbox_bottom) / 2;
    var _best = noone;
    var _best_score = infinity;
    with (o_menu_button)
    {
        if (id == _from) continue;
        var _ox     = (bbox_left + bbox_right) / 2 - _fx;
        var _oy     = (bbox_top + bbox_bottom) / 2 - _fy;
        var _along  = _ox * _dx + _oy * _dy;
        if (_along <= 0) continue;
        var _across = abs(_ox * _dy - _oy * _dx);
        var _score  = _along + _across * 2;
        if (_score < _best_score) { _best_score = _score; _best = id; }
    }
    return _best;
}

function go_room(_room)
{
    global.menu_prev_room   = room;
    global.menu_last_target = _room;
    room_goto(_room);
}
