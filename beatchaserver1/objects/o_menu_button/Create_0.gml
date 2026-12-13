// --- menu button (parent of every o_btn_* object) ---
// place the children straight into a menu room - o_menu (which must be in the same room) handles
// picking and pressing them. each child sets target_room in its Create event, after
// event_inherited(). keyboard navigation goes by where the buttons actually sit in the room, so
// they can be moved around freely in the room editor.
target_room = undefined; // room this button goes to when pressed
label       = "";        // text drawn on top of the sprite (for blank buttons like BACK)
is_default  = false;     // selected when the room opens, unless coming back from a button's room
has_arrow   = false;     // o_menu points its arrow at this button while it's selected (big buttons)
on_press    = undefined; // method(_mx) run instead of changing room when pressed (o_option rows)
on_adjust   = undefined; // method(_dir) run for left / right while selected, instead of moving (o_option rows)

// --- hover expansion (see MENU_EXPAND_* in scr_config.gml) ---
// a child with a wide_sprite grows into it while selected. any button to the right of it in the
// same row gets pushed along, so home_x is where it was placed and x is where it is right now.
// widths here are in the sprite's own pixels - the scale set in the room editor is applied on top
// (base_xscale), and image_xscale gets reused to stretch the collision mask over the expanded part.
wide_sprite = -1;            // set by the child, -1 = doesn't expand
home_x      = x;
base_xscale = image_xscale;
base_w      = sprite_get_width(sprite_index);
draw_w      = base_w;        // current width, eased between base_w and the wide sprite's width
expand_from = base_w;
expand_to   = base_w;
expand_t    = 1;             // 0..1 progress from expand_from to expand_to
