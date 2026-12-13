event_inherited();

// the white flash on the beat (walls, the goal, the beat counter - WALL_PULSE_ENABLED)
option_name = "BEAT FLASHES";
value_text  = function() { return save_get().flashes ? "ON" : "OFF"; };
on_adjust   = function(_dir)
{
    var _s = save_get();
    _s.flashes = !_s.flashes;
    save_write();
};
