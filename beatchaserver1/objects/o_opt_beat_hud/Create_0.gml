event_inherited();

// the "1 2 3 4" beat counter in the top-left of levels (o_music's Draw GUI)
option_name = "BEAT COUNTER";
value_text  = function() { return save_get().beat_hud ? "ON" : "OFF"; };
on_adjust   = function(_dir)
{
    var _s = save_get();
    _s.beat_hud = !_s.beat_hud;
    save_write();
};
