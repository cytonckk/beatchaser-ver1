// --- TEMPORARY main menu (rm_menu, first room in the room order) ---
// placeholder until real menu art exists: plain draw_text on the GUI layer, no sprites.
// up/down (or W/S) to pick, enter/space to confirm.

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

options  = ["PLAY","EDITOR", "QUIT"];
selected = 0;
