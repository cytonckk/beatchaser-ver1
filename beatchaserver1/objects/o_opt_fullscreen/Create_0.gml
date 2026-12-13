event_inherited();

option_name = "FULLSCREEN";
value_text  = function() { return save_get().fullscreen ? "ON" : "OFF"; };
on_adjust   = function(_dir)
{
    var _s = save_get();
    _s.fullscreen = !_s.fullscreen;
    settings_apply();
    save_write();
};
