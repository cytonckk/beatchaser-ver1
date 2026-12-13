event_inherited();

option_name = "MASTER VOLUME";
value_text  = function() { return string(round(save_get().master_volume * 100)) + "%"; };
on_adjust   = function(_dir)
{
    var _s = save_get();
    _s.master_volume = clamp(round(_s.master_volume * 10 + _dir) / 10, 0, 1);
    settings_apply();
    save_write();
};
