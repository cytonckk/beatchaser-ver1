// o_player sets these right after creating us, to the opposite of its own heading
// (i.e. away from the direction it just moved) -- default to no recoil until it does
push_dir_x = 0;
push_dir_y = 0;

start_x = x;
start_y = y;

life      = 0; // beats survived so far
scale_amt = 1;

// frame flicker: its own independent clock, unrelated to the song's beat
frame_timer = 0;
frame_index = 0;

depth = -y + TRAIL_DEPTH_OFFSET; // always draw behind the player, see scr_config.gml
