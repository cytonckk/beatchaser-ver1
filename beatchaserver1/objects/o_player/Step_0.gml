// --- leaving the level: ESC any time, or ENTER / SPACE once it's finished (see level_exit) ---
if (keyboard_check_pressed(vk_escape)
    || (finished && (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space))))
{
    level_exit();
    exit;
}

// A docked crate stays put. Retry loose crates from the last checkpoint.
if (room == rm_level2 && !finished && keyboard_check_pressed(ord("R")))
{
    with (o_box)
    {
        if (!on_plate(move_to_x, move_to_y))
        {
            x = xstart; move_from_x = x; move_to_x = x;
            y = ystart; move_from_y = y; move_to_y = y;
        }
    }
    x = spawn_x; move_from_x = x; move_to_x = x;
    y = spawn_y; move_from_y = y; move_to_y = y;
    dir_x = 0;
    dir_y = 0;
    exit;
}

// --- heading: pressing a direction updates it immediately (the premove), and it
// keeps being used every beat after that -- no need to hold or re-press the key ---
if (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left))  { dir_x = -1; dir_y =  0; }
if (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) { dir_x =  1; dir_y =  0; }
if (keyboard_check_pressed(ord("W")) || keyboard_check_pressed(vk_up))    { dir_x =  0; dir_y = -1; }
if (keyboard_check_pressed(ord("S")) || keyboard_check_pressed(vk_down))  { dir_x =  0; dir_y =  1; }

// --- resolve the move exactly on the beat (not once the level's finished - we just stand there) ---
if (global.beat_new && !finished)
{
    // always re-anchor the glide to wherever we actually are right now,
    // otherwise a beat with no move replays the previous glide and snaps backwards
    move_from_x = move_to_x;
    move_from_y = move_to_y;

    // Resolve freight before the player so we can follow a departing crate.
    with (o_box)
    {
        move_from_x = move_to_x;
        move_from_y = move_to_y;
        if (room == rm_level2)
        {
            var _track = instance_position(move_to_x + GRID_SIZE / 2, move_to_y + GRID_SIZE / 2, o_conveyor);
            if (_track != noone)
            {
                var _bx = move_to_x + _track.push_x * GRID_SIZE;
                var _by = move_to_y + _track.push_y * GRID_SIZE;
                if ((_bx != other.move_to_x || _by != other.move_to_y) && box_can_enter(_bx, _by))
                {
                    move_to_x = _bx;
                    move_to_y = _by;
                }
            }
        }
    }

    // the steps we take this beat, in order. a conveyor belt under us always goes first, then
    // our own heading, so standing on a belt while heading somewhere covers 2 cells in one beat
    // (and heading nowhere still gets us carried 1). each step is checked on its own: a wall
    // in the way of one step just skips it, the other still happens
    var _steps = [];
    var _dead  = false;

    var _belt = instance_position(move_to_x + GRID_SIZE / 2, move_to_y + GRID_SIZE / 2, o_conveyor);
    if (_belt != noone) array_push(_steps, [_belt.push_x, _belt.push_y]);

    if (dir_x != 0 || dir_y != 0) array_push(_steps, [dir_x, dir_y]);

    for (var _i = 0; _i < array_length(_steps); _i++)
    {
        var move_x = _steps[_i][0];
        var move_y = _steps[_i][1];

        var target_x = move_to_x + move_x * GRID_SIZE;
        var target_y = move_to_y + move_y * GRID_SIZE;

        var _blocked = place_meeting(target_x, target_y, o_hitbox);
        var _gate = instance_position(target_x + GRID_SIZE / 2, target_y + GRID_SIZE / 2, o_gate);
        if (_gate != noone && !_gate.unlocked) _blocked = true;

        // a pushable box ahead: shove it one more cell the same way we're moving. if that
        // cell is a wall, another box, or a door, the box (and we) stop here instead. looked up
        // by logical cell (box_at), not instance_position - a box is still animating toward its
        // last push for part of the beat, so a mask/position check can miss it
        var _box = box_at(target_x, target_y);
        if (!_blocked && _box != noone)
        {
            var box_target_x = _box.move_to_x + move_x * GRID_SIZE;
            var box_target_y = _box.move_to_y + move_y * GRID_SIZE;

            // Magnetic plates lock the cargo, even if the player keeps walking.
            // A following rider cannot shove a crate twice on the same belt beat.
            var _in_transit = _box.move_from_x != target_x || _box.move_from_y != target_y;
            var _box_blocked = on_plate(target_x, target_y)
                || (room == rm_level2 && _in_transit)
                || !box_can_enter(box_target_x, box_target_y);

            if (_box_blocked)
            {
                _blocked = true;
            }
            else
            {
                _box.move_from_x = _box.move_to_x;
                _box.move_from_y = _box.move_to_y;
                _box.move_to_x   = box_target_x;
                _box.move_to_y   = box_target_y;
                achievement_unlock("heavy_lifting");
            }
        }

        // a door is a wall unless we're carrying a key: then the key is used up, the door opens
        // and we walk straight through it
        var _door = instance_position(target_x + GRID_SIZE / 2, target_y + GRID_SIZE / 2, o_door);
        if (!_blocked && _door != noone)
        {
            if (keys > 0)
            {
                keys--;
                instance_destroy(_door);
                achievement_unlock("unlocked");
            }
            else _blocked = true;
        }

        if (!_blocked)
        {
            // leave a shrinking afterimage in the cell we're stepping out of
            if (TRAIL_ENABLED)
            {
                var _trail = instance_create_layer(move_to_x, move_to_y, "layout", o_player_trail);
                _trail.push_dir_x = -move_x; // recoils away from the direction we just moved
                _trail.push_dir_y = -move_y;
            }

            move_to_x = target_x;
            move_to_y = target_y;

            // pick up any key on the cell we just landed on (also when passing through mid-beat)
            var _key = instance_position(move_to_x + GRID_SIZE / 2, move_to_y + GRID_SIZE / 2, o_key);
            if (_key != noone)
            {
                keys++;
                instance_destroy(_key);
            }

            // touching a checkpoint makes it our respawn point. checked by position rather than
            // a collision so it doesn't depend on the checkpoint having a sprite mask
            with (o_checkpoint)
            {
                if (x == other.move_to_x && y == other.move_to_y)
                {
                    other.spawn_x = x;
                    other.spawn_y = y;
                    active = true;
                }
				
            }

            // reached the finish: stop right here, the rest of this beat's steps included
            if (instance_position(move_to_x + GRID_SIZE / 2, move_to_y + GRID_SIZE / 2, o_goal) != noone)
            {
                finished = true;
                dir_x = 0;
                dir_y = 0;
                instance_create_depth(0, 0, LEVEL_COMPLETE_DEPTH, o_level_complete);
                if (room != rm_playtest) level_complete_current(); // marks it cleared (see scr_profile.gml)
                break;
            }

            // landed on a raised spike (also when passing through mid-beat): stop moving
            if (spike_up_at(move_to_x, move_to_y))
            {
                _dead = true;
                break;
            }
        }
        // blocked by a wall or locked door: hold here, retrying next beat
    }

    // standing still (or blocked) on a spike as it rises is just as deadly
    if (!_dead && !finished && spike_up_at(move_to_x, move_to_y)) _dead = true;

    // back to the last checkpoint, instantly and facing nowhere until the next key press
    if (_dead)
    {
        achievement_unlock("ouch");

        move_from_x = spawn_x;
        move_from_y = spawn_y;
        move_to_x   = spawn_x;
        move_to_y   = spawn_y;
        dir_x = 0;
        dir_y = 0;

        // play the death wipe over everything. dying again mid-wipe just restarts it
        if (instance_exists(o_transition)) o_transition.timer = 0;
        else instance_create_depth(0, 0, TRANSITION_DEPTH, o_transition);
    }
}

// --- elastic ease so the step snaps onto the grid on the beat instead of just gliding ---
var ease_t = ease_out_elastic(global.beat_progress);
x = lerp(move_from_x, move_to_x, ease_t);
y = lerp(move_from_y, move_to_y, ease_t);

depth = -y;

// --- walk animation: driven straight off global.beat_progress, so it's always in sync with
// the music instead of running on its own clock. plays PLAYER_ANIM_SEQUENCE in order, each
// step lasting its matching fraction of the beat (see scr_config.gml) ---
var _accum      = 0;
var _step_count = array_length(PLAYER_ANIM_SEQUENCE);
anim_frame = PLAYER_ANIM_SEQUENCE[_step_count - 1];

for (var _i = 0; _i < _step_count; _i++)
{
    _accum += PLAYER_ANIM_SEQUENCE_FRACTIONS[_i];
    if (global.beat_progress < _accum)
    {
        anim_frame = PLAYER_ANIM_SEQUENCE[_i];
        break;
    }
}
