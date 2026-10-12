// --- playtest (rm_playtest), started by PLAY in the level editor ---
// builds the level painted in o_editor (its globals - see o_editor's Create event) out of the
// normal game objects: an o_hitbox on every wall and border cell, a belt (o_conveyor_right/up/
// left/down) on every conveyor, an o_spike / o_door / o_key / o_box on every spike / door / key /
// crate, and the player on the START tile. those behave exactly like in rm_game (o_player does the
// pushing, unlocking and dying). o_music plays snd_music and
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
            var _piece = global.editor_interact[_cx][_cy];
            var _object;
            if (level_is_conveyor(_piece)) _object = _belts[_piece];
            else switch (_piece)
            {
                case EDITOR_PIECE_SPIKE: _object = o_spike; break;
                case EDITOR_PIECE_DOOR:  _object = o_door;  break;
                case EDITOR_PIECE_KEY:   _object = o_key;   break;
                default:                 _object = o_box;   break;
            }
            // drawn by us in the editor's art and colours (see the Draw event), so the object's own
            // draw is switched off. editor_cx / editor_cy say which cell's colours it uses
            var _inst = instance_create_layer(_x, _y, "Instances", _object, { editor_cx : _cx, editor_cy : _cy });
            _inst.visible = false;
        }
    }
}

// player on the START tile, then the camera on the player (o_playercam reads o_player.y on create)
var _start = global.editor_start;
instance_create_layer(_start[0] * _size, _start[1] * _size, "Instances", o_player);
instance_create_layer(o_player.x, o_player.y, "Instances", o_playercam);
