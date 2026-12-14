// --- player profile: settings, skin, achievements and cleared levels ---
// everything is kept in global.save and written to SAVE_FILE (an ini in the game's save folder)
// whenever it changes. call save_get() to read it - the first call loads the file and applies the
// settings, so it doesn't matter which object asks first.

#macro SAVE_FILE "save.ini"

// Windows IDE Run and Debug launch Runner.exe. Packaged games use their own executable.
function profile_persistent()
{
    static _enabled = string_lower(filename_name(parameter_string(0))) != "runner.exe";
    return _enabled;
}

// how many levels the world has (rm_world's o_level_node instances should be numbered 1..this).
// used for the profile's "LEVELS x/y" and the CLEAR EVERYTHING achievement
#macro LEVEL_COUNT 2

// --- achievement popup (see o_toast) ---
#macro TOAST_TIME  2.5   // seconds each popup stays up
#macro TOAST_SLIDE 0.25  // seconds to slide in / out
#macro TOAST_DEPTH (TRANSITION_DEPTH - 2) // over everything, the death wipe included

// --- level select world (see o_world_player, o_level_node, rm_world) ---
#macro WORLD_STEP_TIME 0.14 // seconds to walk one cell in the world

// ============================================================================================
// SKINS
// each skin is laid out like the player's row in the game tileset: 16 cells of 16x16 in one row -
// facing right (4 walk frames), facing down (4), facing left (4), facing up (4).
//   sprite    - the sprite to cut the frames from
//   row       - which 16px row of that sprite holds them (1-based)
//   tint      - colour multiplied over the frames (c_white = as drawn)
//   trail_col - first column (1-based) of the 4 trail frames the player leaves behind, in the same
//               row of the same sprite. -1 = the default trail (TRAIL_* in scr_config.gml)
// character_sprites has one skin per row (row 2 the classic blob, 3 the duck, 4 the square), each
// with its own trail in columns 17-20. to add another: draw it on the next row of character_sprites
// (or any sprite laid out the same way) and add a line below. new skins go at the END of the list -
// the save file remembers the pick by its position. the two tinted ones are placeholders - swap
// their sprite / row / tint for your own art.
// ============================================================================================
function player_skins()
{
    static _skins = [
        { name : "CLASSIC", sprite : TILESET_SPRITE,    row : PLAYER_TILE_ROW, tint : c_white,                       trail_col : -1 },
        { name : "CRIMSON", sprite : TILESET_SPRITE,    row : PLAYER_TILE_ROW, tint : make_color_rgb(255, 110, 120), trail_col : -1 },
        { name : "MINT",    sprite : TILESET_SPRITE,    row : PLAYER_TILE_ROW, tint : make_color_rgb(110, 255, 190), trail_col : -1 },
        { name : "DUCK",    sprite : character_sprites, row : 3,               tint : c_white,                       trail_col : 17 },
        { name : "SQUARE",  sprite : character_sprites, row : 4,               tint : c_white,                       trail_col : 17 },
    ];
    return _skins;
}

// the skin the player picked (falls back to the first if the saved one no longer exists)
function player_skin_current()
{
    var _skins = player_skins();
    var _i = save_get().skin;
    if (_i < 0 || _i >= array_length(_skins)) _i = 0;
    return _skins[_i];
}

// _count 16x16 frames from one row of a sheet (row and first column 1-based) copied into their own
// sprite (subimage 0.._count-1), each with a 1px transparent border around it. drawing straight out of
// the big sheet with draw_sprite_part bleeds in the art next to the frame whenever it sits between
// whole pixels (mid-step, the camera gliding, a trail shrinking) - like the thin line along the top
// of the player's squashed frames, from the row above in the sheet. with the border, the only thing
// next to a frame is transparency. made once per sheet / row / column, the first time it's drawn
function padded_frames(_sprite, _row, _col, _count)
{
    static _cache = {};
    var _key = string(_sprite) + ":" + string(_row) + ":" + string(_col) + ":" + string(_count);
    var _spr = _cache[$ _key];
    if (!is_undefined(_spr) && sprite_exists(_spr)) return _spr;

    var _size = TILESET_TILE_SIZE;
    var _cell = _size + 2;
    var _surf = surface_create(_cell, _cell);
    _spr = -1;
    for (var i = 0; i < _count; i++)
    {
        surface_set_target(_surf);
        draw_clear_alpha(c_black, 0);
        draw_sprite_part_ext(_sprite, 0, (_col - 1 + i) * _size, (_row - 1) * _size, _size, _size, 1, 1, 1, 1, c_white, 1);
        surface_reset_target();

        if (i == 0) _spr = sprite_create_from_surface(_surf, 0, 0, _cell, _cell, false, false, 1, 1);
        else sprite_add_from_surface(_spr, _surf, 0, 0, _cell, _cell, false, false);
    }
    surface_free(_surf);

    _cache[$ _key] = _spr;
    return _spr;
}

// draws one frame of the current skin. _facing_col is one of the PLAYER_COL_* columns, _frame 0..3
function player_skin_draw(_facing_col, _frame, _x, _y, _scale = 1, _alpha = 1)
{
    var _skin = player_skin_current();
    var _frames = padded_frames(_skin.sprite, _skin.row, 1, PLAYER_ANIM_FRAME_COUNT * 4);
    draw_sprite_ext(_frames, _facing_col + _frame - 1, _x, _y, _scale, _scale, 0, _skin.tint, _alpha);
}

// draws trail frame _frame (0..3) of the current skin, _scale times its size from (_x, _y)
function player_skin_trail_draw(_frame, _x, _y, _scale = 1)
{
    var _skin   = player_skin_current();
    var _size   = TILESET_TILE_SIZE;
    var _own    = (_skin.trail_col >= 1);
    var _sprite = _own ? _skin.sprite    : TILESET_SPRITE;
    var _col    = _own ? _skin.trail_col : TRAIL_TILE_COL_START;
    var _row    = _own ? _skin.row       : TRAIL_TILE_ROW;
    var _count  = TRAIL_TILE_COL_END - TRAIL_TILE_COL_START + 1;
    draw_sprite_ext(padded_frames(_sprite, _row, _col, _count), _frame, _x, _y, _scale, _scale, 0, c_white, 1);
}

// next / previous skin, wrapping around
function player_skin_cycle(_dir)
{
    var _count = array_length(player_skins());
    var _save  = save_get();
    _save.skin = ((_save.skin + _dir) mod _count + _count) mod _count;
    save_write();
    achievement_unlock("new_look");
}

// the walk frame (0..3) for a point _t (0..1) through a step - same timing as o_player's beat walk
function player_walk_frame(_t)
{
    var _seq   = PLAYER_ANIM_SEQUENCE;
    var _fracs = PLAYER_ANIM_SEQUENCE_FRACTIONS;
    var _accum = 0;
    for (var i = 0; i < array_length(_seq); i++)
    {
        _accum += _fracs[i];
        if (_t < _accum) return _seq[i];
    }
    return _seq[array_length(_seq) - 1];
}

// ============================================================================================
// ACHIEVEMENTS
// id is what achievement_unlock() is called with (and what's written to the save file), so don't
// rename one after release. order here is the order the ACHIEVEMENTS page lists them in - it fits
// 10 (two columns of 5)
// ============================================================================================
function achievements_list()
{
    static _list = [
        { id : "explorer",      name : "EXPLORER",       desc : "Visit the level world" },
        { id : "first_step",    name : "FIRST STEP",     desc : "Start a level" },
        { id : "clear_1",       name : "LEVEL 1 CLEAR",  desc : "Finish level 1" },
        { id : "clear_2",       name : "LEVEL 2 CLEAR",  desc : "Finish level 2" },
        { id : "clear_all",     name : "COMPLETIONIST",  desc : "Finish every level" },
        { id : "unlocked",      name : "UNLOCKED",       desc : "Open a door with a key" },
        { id : "heavy_lifting", name : "HEAVY LIFTING",  desc : "Push a crate" },
        { id : "ouch",          name : "OUCH",           desc : "Get caught by a spike" },
        { id : "architect",     name : "ARCHITECT",      desc : "Open the level editor" },
        { id : "new_look",      name : "NEW LOOK",       desc : "Change your skin" },
    ];
    return _list;
}

function achievement_is_unlocked(_id)
{
    return variable_struct_exists(save_get().achievements, _id);
}

function achievements_unlocked_count()
{
    var _list  = achievements_list();
    var _count = 0;
    for (var i = 0; i < array_length(_list); i++) if (achievement_is_unlocked(_list[i].id)) _count++;
    return _count;
}

// unlocks it (once), saves, and pops up a banner. unknown ids are ignored
function achievement_unlock(_id)
{
    if (achievement_is_unlocked(_id)) return;

    var _list = achievements_list();
    var _entry = undefined;
    for (var i = 0; i < array_length(_list); i++) if (_list[i].id == _id) { _entry = _list[i]; break; }
    if (is_undefined(_entry)) return;

    var _s = save_get();
    _s.achievements[$ _id] = true;
    save_write();

    if (!variable_global_exists("toast_queue")) global.toast_queue = [];
    array_push(global.toast_queue, _entry.name);
    if (!instance_exists(o_toast)) instance_create_depth(0, 0, TOAST_DEPTH, o_toast);
}

// ============================================================================================
// LEVELS
// global.current_level is the number of the level being played - set by o_level_node when it
// starts one, undefined when a level room was started some other way
// ============================================================================================
function level_is_cleared(_n)
{
    return variable_struct_exists(save_get().levels, string(_n));
}

function levels_cleared_count()
{
    var _count = 0;
    for (var i = 1; i <= LEVEL_COUNT; i++) if (level_is_cleared(i)) _count++;
    return _count;
}

// called by o_player when it reaches the goal
function level_complete_current()
{
    if (!variable_global_exists("current_level") || is_undefined(global.current_level)) return;

    var _n = global.current_level;
    if (!level_is_cleared(_n))
    {
        var _s = save_get();
        _s.levels[$ string(_n)] = true;
        save_write();
    }
    achievement_unlock("clear_" + string(_n));
    if (levels_cleared_count() >= LEVEL_COUNT) achievement_unlock("clear_all");
}

// ============================================================================================
// SETTINGS + SAVE FILE
// ============================================================================================
function save_get()
{
    if (!variable_global_exists("save")) save_load();
    return global.save;
}

function save_load()
{
    global.save = {
        master_volume : 1,
        music_volume  : 0.8,
        fullscreen    : false,
        beat_hud      : true,  // the "1 2 3 4" counter in levels
        flashes       : true,  // the white beat flash on walls / the goal / the beat counter
        skin          : 0,
        achievements  : {},
        levels        : {},
    };
    if (!variable_global_exists("current_level")) global.current_level = undefined;

    if (!profile_persistent())
    {
        settings_apply();
        return;
    }

    ini_open(SAVE_FILE);
    var _s = global.save;
    _s.master_volume = ini_read_real("settings", "master_volume", _s.master_volume);
    _s.music_volume  = ini_read_real("settings", "music_volume",  _s.music_volume);
    _s.fullscreen    = ini_read_real("settings", "fullscreen",    _s.fullscreen) != 0;
    _s.beat_hud      = ini_read_real("settings", "beat_hud",      _s.beat_hud) != 0;
    _s.flashes       = ini_read_real("settings", "flashes",       _s.flashes) != 0;
    _s.skin          = ini_read_real("profile",  "skin",          _s.skin);

    var _list = achievements_list();
    for (var i = 0; i < array_length(_list); i++)
    {
        if (ini_read_real("achievements", _list[i].id, 0) != 0) _s.achievements[$ _list[i].id] = true;
    }
    for (var i = 1; i <= LEVEL_COUNT; i++)
    {
        if (ini_read_real("levels", string(i), 0) != 0) _s.levels[$ string(i)] = true;
    }
    ini_close();

    settings_apply();
}

function save_write()
{
    if (!profile_persistent()) return;
    var _s = save_get();
    ini_open(SAVE_FILE);
    ini_write_real("settings", "master_volume", _s.master_volume);
    ini_write_real("settings", "music_volume",  _s.music_volume);
    ini_write_real("settings", "fullscreen",    _s.fullscreen);
    ini_write_real("settings", "beat_hud",      _s.beat_hud);
    ini_write_real("settings", "flashes",       _s.flashes);
    ini_write_real("profile",  "skin",          _s.skin);

    var _ids = variable_struct_get_names(_s.achievements);
    for (var i = 0; i < array_length(_ids); i++) ini_write_real("achievements", _ids[i], 1);
    var _levels = variable_struct_get_names(_s.levels);
    for (var i = 0; i < array_length(_levels); i++) ini_write_real("levels", _levels[i], 1);
    ini_close();
}

// pushes the settings out to the audio / window. called on load and whenever one changes
function settings_apply()
{
    var _s = save_get();
    audio_master_gain(_s.master_volume);
    audio_sound_gain(snd_music, _s.music_volume, 0); // on the asset: sets it for every play of it
    if (window_get_fullscreen() != _s.fullscreen) window_set_fullscreen(_s.fullscreen);
}

// for WALL_PULSE_ENABLED (scr_config.gml) - the FLASHES setting
function settings_flashes()
{
    return save_get().flashes;
}
