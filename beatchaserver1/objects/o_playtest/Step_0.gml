// back to the editor. o_music isn't persistent but its sound keeps playing across rooms, so stop it
if (keyboard_check_pressed(vk_escape))
{
    audio_stop_sound(snd_music);
    room_goto(rm_editor);
}
