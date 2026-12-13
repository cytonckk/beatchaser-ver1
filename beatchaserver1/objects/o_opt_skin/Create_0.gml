event_inherited();

// picks the player's skin (see player_skins() in scr_profile.gml to add more)
option_name = "SKIN";
value_text  = function() { return player_skin_current().name; };
on_adjust   = function(_dir) { player_skin_cycle(_dir); };
