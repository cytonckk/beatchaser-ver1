save_get(); // loads the save file and applies the volume settings, the first time

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// make the GUI layer (beat counter HUD) the same size as the game view, so HUD pixels line up
// with game pixels and get scaled to the window the same way
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

loop_length = SONG_LOOP_LENGTH; // see MEASURES_PER_LOOP in scr_config.gml
loop_start = current_time;

audio_play_sound(snd_music, 1, false);

// --- beat clock (global, read by any object) ---
global.beat_length     = BEAT_LENGTH;  // seconds per beat
global.beat_total      = 0;            // beat index since loop start
global.beat_in_measure = 1;            // 1..4, the on-screen "1 2 3 4" counter
global.beat_progress   = 0;            // 0..1 fraction of the way through the current beat
global.beat_new        = false;        // true for exactly one step when a new beat lands

beat_total_prev = -1;

// --- route the "tiles" wall layer through a surface so it can flash white on the beat ---
// (see scr_tiles_pulse.gml for the effect, WALL_PULSE_* macros in scr_config.gml to tweak it)
global.tiles_pulse_surface = -1;

var _tiles_layer = layer_get_id("tiles");
layer_script_begin(_tiles_layer, scr_tiles_pulse_begin);
layer_script_end(_tiles_layer, scr_tiles_pulse_end);

// --- brick tile beat-cycle (bricks1 -> bricks2 -> bricks3 -> bricks1) ---
// (see scr_brick_cycle.gml, BRICK_* macros in scr_config.gml to tweak it)
scr_brick_cycle_init();
