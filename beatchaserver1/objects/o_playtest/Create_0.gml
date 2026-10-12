// --- playtest (rm_playtest), started by PLAY in the level editor ---
// builds the level painted in o_editor (its globals - see o_editor's Create event) out of the
// normal game objects: an o_hitbox on every wall and border cell, a belt (o_conveyor_right/up/
// left/down) on every conveyor, and the player on the START tile. o_music plays snd_music and
// drives the beat clock like in rm_game. this object draws the tiles itself, recoloured the same
// way the editor shows them (see scr_level.gml). ESC goes back to the editor.

gpu_set_texfilter(false);

var _size = EDITOR_TILE_SIZE;

// the music / beat clock first, so it's there before anything reads global.beat_*
instance_create_layer(0, 0, "Instances", o_music);

var _belts = [o_conveyor_right, o_conveyor_up, o_conveyor_left, o_conveyor_down]; // by editor direction
for (var _cx = 0; _cx < global.editor_cols; _cx++)
{
    for (var _cy = 0; _cy < global.editor_rows; _cy++)
    {
        var _x = _cx * _size;
        var _y = _cy * _size;

        if (level_is_border(_cx, _cy) || global.editor_map[_cx][_cy] >= 0)
        {
            instance_create_layer(_x, _y, "Instances", o_hitbox);
        }
        else if (global.editor_interact[_cx][_cy] >= 0)
        {
            // drawn by us in the editor's art and colours, so the belt's own draw is switched off
            var _belt = instance_create_layer(_x, _y, "Instances", _belts[global.editor_interact[_cx][_cy]]);
            _belt.visible = false;
        }
    }
}

// player on the START tile, then the camera on the player (o_playercam reads o_player.y on create)
var _start = global.editor_start;
instance_create_layer(_start[0] * _size, _start[1] * _size, "Instances", o_player);
instance_create_layer(o_player.x, o_player.y, "Instances", o_playercam);
