event_inherited();

option_name = "MUSIC VOLUME";
value_text  = function() { return string(round(save_get().music_volume * 100)) + "%"; };
on_adjust   = function(_dir)
{
    var _s = save_get();
    _s.music_volume = clamp(round(_s.music_volume * 10 + _dir) / 10, 0, 1);
    settings_apply();
    save_write();
};
