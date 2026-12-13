// --- a level in the level select world (rm_world) ---
// place one in rm_world for each level, snapped to the 16px grid, and set these three in the
// instance's Creation Code (double-click it in the room editor -> Creation Code):
//   level_number = 1;          // 1..LEVEL_COUNT (scr_profile.gml) - what "cleared" is saved under
//   level_name   = "LEVEL 1";  // shown in the world when you stand on it
//   level_room   = rm_game;    // the room it starts
// o_world_player starts it when you stand on it and press ENTER / SPACE.
level_number = 1;
level_name   = "LEVEL";
level_room   = noone;

function enter()
{
    if (!room_exists(level_room)) { show_debug_message("o_level_node: level_room isn't set for " + level_name); return; }
    global.current_level    = level_number;
    global.world_return_pos = [x, y];
    achievement_unlock("first_step");
    audio_stop_sound(snd_music); // the level's o_music starts it again from the top
    room_goto(level_room);
}
