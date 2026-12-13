// --- level drawing shared by the editor (o_editor) and the playtest (o_playtest) ---
// both read the map straight out of the editor's globals (global.editor_map etc, see o_editor's
// Create event), so the playtest looks exactly like what was painted.

function level_is_border(_cx, _cy)
{
    return (_cx == 0 || _cy == 0 || _cx == global.editor_cols - 1 || _cy == global.editor_rows - 1);
}

// which row-3 border tile goes in a border cell, depending on which corner / edge it's on
function level_border_tile(_cx, _cy)
{
    var _left   = (_cx == 0);
    var _right  = (_cx == global.editor_cols - 1);
    var _top    = (_cy == 0);
    var _bottom = (_cy == global.editor_rows - 1);

    var _col;
    if (_top)         _col = _left ? EDITOR_BORDER_COL_TOP_LEFT    : (_right ? EDITOR_BORDER_COL_TOP_RIGHT    : EDITOR_BORDER_COL_TOP);
    else if (_bottom) _col = _left ? EDITOR_BORDER_COL_BOTTOM_LEFT : (_right ? EDITOR_BORDER_COL_BOTTOM_RIGHT : EDITOR_BORDER_COL_BOTTOM);
    else              _col = _left ? EDITOR_BORDER_COL_LEFT : EDITOR_BORDER_COL_RIGHT;

    var _sheet_columns = sprite_get_width(EDITOR_TILESET) div EDITOR_TILE_SIZE;
    return (EDITOR_BORDER_TILE_ROW - 1) * _sheet_columns + (_col - 1);
}

// a piece's colours are one [outline, base 1, base 2, base 3] palette per beat of the measure:
// colors[beat][slot], beat 0..BEATS_PER_MEASURE - 1. in the playtest each piece swaps to the
// current beat's palette as the beat lands, so pieces can pulse through 4 different looks

// a fresh colour set with every beat on EDITOR_DEFAULT_COLORS
function level_default_colors()
{
    var _set = array_create(BEATS_PER_MEASURE);
    for (var _beat = 0; _beat < BEATS_PER_MEASURE; _beat++) _set[_beat] = EDITOR_DEFAULT_COLORS;
    return _set;
}

// deep copy of a colour set, so editing the copy leaves the original alone
function level_copy_colors(_set)
{
    var _copy = array_create(BEATS_PER_MEASURE);
    for (var _beat = 0; _beat < BEATS_PER_MEASURE; _beat++)
    {
        var _p = _set[_beat];
        _copy[_beat] = [_p[0], _p[1], _p[2], _p[3]];
    }
    return _copy;
}

// the colour set a piece is drawn with: its group's if it has one, otherwise its own.
// don't edit the default set this can return for a cell with no colours
function level_cell_colors(_cx, _cy)
{
    static _default = level_default_colors();
    var _group = global.editor_cell_group[_cx][_cy];
    if (_group >= 0) return global.editor_groups[_group].colors;
    var _own = global.editor_cell_colors[_cx][_cy];
    return is_array(_own) ? _own : _default;
}

// one beat's palette of the piece in the cell (_beat is 0-based)
function level_cell_set_beat(_cx, _cy, _beat)
{
    var _set = level_cell_colors(_cx, _cy);
    return _set[_beat];
}

// sh_tile_recolor must already be set (shader_set). sets which colours the next tiles drawn get.
// _colors is one beat's palette ([outline, base 1, base 2, base 3]), not a whole colour set.
// only draw sprites while the shader is set: plain shapes and text would get recoloured too
// (they sample a white texture, which counts as the outline colour)
function level_recolor_apply(_colors)
{
    static _uniforms = [
        shader_get_uniform(sh_tile_recolor, "u_outline"),
        shader_get_uniform(sh_tile_recolor, "u_base1"),
        shader_get_uniform(sh_tile_recolor, "u_base2"),
        shader_get_uniform(sh_tile_recolor, "u_base3"),
    ];
    for (var i = 0; i < EDITOR_COLOR_COUNT; i++)
    {
        var _c = _colors[i];
        shader_set_uniform_f(_uniforms[i], colour_get_red(_c) / 255, colour_get_green(_c) / 255, colour_get_blue(_c) / 255);
    }
}

// _tile is an index into EDITOR_TILESET: (row - 1) * columns + (column - 1)
function level_draw_wall(_tile, _x, _y, _alpha = 1)
{
    var _sheet_columns = sprite_get_width(EDITOR_TILESET) div EDITOR_TILE_SIZE;
    var _left = (_tile mod _sheet_columns) * EDITOR_TILE_SIZE;
    var _top  = (_tile div _sheet_columns) * EDITOR_TILE_SIZE;
    draw_sprite_part_ext(EDITOR_TILESET, 0, _left, _top, EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y, 1, 1, c_white, _alpha);
}

// _deco is an index into EDITOR_DECO_TILES
function level_draw_deco(_deco, _x, _y, _alpha = 1)
{
    static _list = EDITOR_DECO_TILES;
    var _rc = _list[_deco];
    draw_sprite_part_ext(EDITOR_DECO_TILESET, 0, (_rc[1] - 1) * EDITOR_TILE_SIZE, (_rc[0] - 1) * EDITOR_TILE_SIZE,
        EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y, 1, 1, c_white, _alpha);
}

// true if interact piece _piece is a conveyor belt (0 right, 1 up, 2 left, 3 down)
function level_is_conveyor(_piece)
{
    return (_piece >= 0 && _piece < 4);
}

// true if spikes are raised on beat _beat (0-based) - beats 1 & 3, same as spike_is_up
function level_spike_up_on(_beat)
{
    return (_beat mod 2 == 0);
}

// draws interact piece _piece (a conveyor direction or an EDITOR_PIECE_* value, see scr_config.gml).
// _beat (0-based) picks whether a spike is drawn raised or lowered
function level_draw_interact(_piece, _x, _y, _alpha = 1, _beat = 0)
{
    static _cols = EDITOR_CONVEYOR_COLS;
    var _rc;
    if (level_is_conveyor(_piece)) _rc = [EDITOR_CONVEYOR_TILE_ROW, _cols[_piece]];
    else switch (_piece)
    {
        case EDITOR_PIECE_SPIKE: _rc = level_spike_up_on(_beat) ? EDITOR_SPIKE_UP_TILE : EDITOR_SPIKE_DOWN_TILE; break;
        case EDITOR_PIECE_DOOR:  _rc = EDITOR_DOOR_TILE;  break;
        case EDITOR_PIECE_KEY:   _rc = EDITOR_KEY_TILE;   break;
        default:                 _rc = EDITOR_CRATE_TILE; break;
    }
    draw_sprite_part_ext(EDITOR_INTERACT_TILESET, 0, (_rc[1] - 1) * EDITOR_TILE_SIZE, (_rc[0] - 1) * EDITOR_TILE_SIZE,
        EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y, 1, 1, c_white, _alpha);
}

// doors, keys and crates can disappear or move in the playtest, so there they're drawn from their
// game objects (see o_playtest's Draw event) instead of from the level
function level_is_movable(_piece)
{
    return (_piece == EDITOR_PIECE_DOOR || _piece == EDITOR_PIECE_KEY || _piece == EDITOR_PIECE_CRATE);
}

// the START tile marker. not recoloured - draw it with the shader off
function level_draw_start(_x, _y, _alpha = 1)
{
    draw_sprite_part_ext(EDITOR_START_TILESET, 0, (EDITOR_START_TILE_COL - 1) * EDITOR_TILE_SIZE, (EDITOR_START_TILE_ROW - 1) * EDITOR_TILE_SIZE,
        EDITOR_TILE_SIZE, EDITOR_TILE_SIZE, _x, _y, 1, 1, c_white, _alpha);
}

// draws the TEXT pieces in map rows _first_row.._last_row (laid out like level_draw_cells), each
// centred on its cell in its OL colour for beat _beat, in the pixel font (see the end of this file).
// the cell [_skip_cx, _skip_cy] is left out (the editor draws the one being typed itself). don't
// call it with sh_tile_recolor set
function level_draw_texts(_first_row, _last_row, _y_offset, _beat, _x_offset = 0, _skip_cx = -1, _skip_cy = -1)
{
    var _size = EDITOR_TILE_SIZE;
    for (var _cy = max(0, _first_row); _cy <= min(_last_row, global.editor_rows - 1); _cy++)
    {
        for (var _cx = 0; _cx < global.editor_cols; _cx++)
        {
            var _text = global.editor_text[_cx][_cy];
            if (!is_string(_text) || (_cx == _skip_cx && _cy == _skip_cy)) continue;
            var _colors = level_cell_set_beat(_cx, _cy, _beat);
            draw_set_color(_colors[0]);
            level_draw_text_pixel(_cx * _size + _x_offset + _size / 2, _cy * _size + _y_offset + _size / 2, _text);
        }
    }
    draw_set_color(c_white);
}

// draws map rows _first_row.._last_row (border, walls, interact pieces, decorations) of the layer in
// the globals right now (see level_draw_layer to pick one), each recoloured with its own colours
// for beat _beat (0-based; the border always uses the defaults). cell (cx, cy) lands at
// (cx * size + _x_offset, cy * size + _y_offset). doors, keys and crates are left out if
// _skip_movables (the playtest draws those itself), the border if !_border, and everything is
// drawn at _alpha. sets and resets sh_tile_recolor itself
function level_draw_cells(_first_row, _last_row, _y_offset, _beat, _x_offset = 0, _skip_movables = false, _border = true, _alpha = 1)
{
    var _size     = EDITOR_TILE_SIZE;
    var _defaults = EDITOR_DEFAULT_COLORS;

    shader_set(sh_tile_recolor);
    for (var _cy = max(0, _first_row); _cy <= min(_last_row, global.editor_rows - 1); _cy++)
    {
        for (var _cx = 0; _cx < global.editor_cols; _cx++)
        {
            var _x = _cx * _size + _x_offset;
            var _y = _cy * _size + _y_offset;

            if (level_is_border(_cx, _cy))
            {
                if (!_border) continue;
                level_recolor_apply(_defaults);
                level_draw_wall(level_border_tile(_cx, _cy), _x, _y, _alpha);
            }
            else if (global.editor_deco[_cx][_cy] >= 0)
            {
                level_recolor_apply(level_cell_set_beat(_cx, _cy, _beat));
                level_draw_deco(global.editor_deco[_cx][_cy], _x, _y, _alpha);
            }
            else if (global.editor_interact[_cx][_cy] >= 0)
            {
                var _piece = global.editor_interact[_cx][_cy];
                if (_skip_movables && level_is_movable(_piece)) continue;
                level_recolor_apply(level_cell_set_beat(_cx, _cy, _beat));
                level_draw_interact(_piece, _x, _y, _alpha, _beat);
            }
            else if (global.editor_map[_cx][_cy] >= 0)
            {
                level_recolor_apply(level_cell_set_beat(_cx, _cy, _beat));
                level_draw_wall(global.editor_map[_cx][_cy], _x, _y, _alpha);
            }
        }
    }
    shader_reset();
}

// --- layers (BACK / MAIN / FRONT, see EDITOR_LAYER_* in scr_config.gml) ---
// global.editor_layers holds every layer as a struct of per-cell arrays (LEVEL_LAYER_FIELDS), and
// global.editor_layer says which one is active. the active layer's arrays are also in the plain
// globals (global.editor_map = global.editor_layers[active].map etc), which is what all the editing
// and drawing code reads and writes - so it works on whichever layer is active without knowing
// layers exist. outside the editor the active layer is always MAIN, so the playtest's walls and
// pieces are MAIN's. the START tile, groups and brush colours belong to the whole level

// the per-cell arrays one layer has (each is global.editor_<field> while it's the active layer)
#macro LEVEL_LAYER_FIELDS ["map", "interact", "deco", "text", "cell_colors", "cell_group"]

// a layer with every cell empty
function level_layer_empty(_cols, _rows)
{
    var _fields = LEVEL_LAYER_FIELDS;
    var _layer  = {};
    for (var i = 0; i < array_length(_fields); i++)
    {
        var _grid = array_create(_cols);
        for (var _cx = 0; _cx < _cols; _cx++) _grid[_cx] = array_create(_rows, -1);
        _layer[$ _fields[i]] = _grid;
    }
    return _layer;
}

// writes the active layer's arrays from the plain globals back into global.editor_layers. something
// that swaps those arrays for new ones (resizing the level) would otherwise leave the layer stale
function level_layer_store()
{
    var _fields = LEVEL_LAYER_FIELDS;
    var _layer  = global.editor_layers[global.editor_layer];
    for (var i = 0; i < array_length(_fields); i++) _layer[$ _fields[i]] = variable_global_get("editor_" + _fields[i]);
}

// makes layer _layer the active one
function level_layer_use(_layer)
{
    level_layer_store();
    global.editor_layer = _layer;
    var _fields = LEVEL_LAYER_FIELDS;
    var _data   = global.editor_layers[_layer];
    for (var i = 0; i < array_length(_fields); i++) variable_global_set("editor_" + _fields[i], _data[$ _fields[i]]);
}

// draws layer _layer's rows _first_row.._last_row, walls / pieces / decorations then TEXT, at _alpha
// (see level_draw_cells for the rest). only MAIN draws the border. the TEXT piece in cell
// [_skip_cx, _skip_cy] of the active layer is left out (the editor draws the one being typed itself)
function level_draw_layer(_layer, _first_row, _last_row, _y_offset, _beat, _x_offset = 0, _skip_movables = false, _alpha = 1, _skip_cx = -1, _skip_cy = -1)
{
    var _active = global.editor_layer;
    if (_layer != _active) { _skip_cx = -1; _skip_cy = -1; }
    level_layer_use(_layer);
    level_draw_cells(_first_row, _last_row, _y_offset, _beat, _x_offset, _skip_movables, _layer == EDITOR_LAYER_MAIN, _alpha);
    draw_set_alpha(_alpha);
    level_draw_texts(_first_row, _last_row, _y_offset, _beat, _x_offset, _skip_cx, _skip_cy);
    draw_set_alpha(1);
    level_layer_use(_active);
}

// draws the whole level, every layer back to front
function level_draw_all_layers(_y_offset, _beat, _x_offset = 0)
{
    for (var _layer = 0; _layer < EDITOR_LAYER_COUNT; _layer++)
    {
        level_draw_layer(_layer, 0, global.editor_rows - 1, _y_offset, _beat, _x_offset);
    }
}

// --- saving / loading levels (SAVE, EXPORT and IMPORT in the editor) ---
// a level file is JSON: the size, MAIN's per-cell arrays (at the top, where they've always been),
// the BACK and FRONT layers (each a struct of the same arrays), the groups, the START tile and the
// brush colours - everything in the editor's globals. EDITOR_SAVE_VERSION is bumped if that ever
// changes shape

// the current level (the editor's globals) as a JSON string
function level_to_json()
{
    level_layer_store();
    var _main = global.editor_layers[EDITOR_LAYER_MAIN];
    return json_stringify({
        version      : EDITOR_SAVE_VERSION,
        cols         : global.editor_cols,
        rows         : global.editor_rows,
        map          : _main.map,
        interact     : _main.interact,
        deco         : _main.deco,
        text         : _main.text,
        cell_colors  : _main.cell_colors,
        cell_group   : _main.cell_group,
        back         : level_layer_for_json(global.editor_layers[EDITOR_LAYER_BACK]),
        front        : level_layer_for_json(global.editor_layers[EDITOR_LAYER_FRONT]),
        groups       : global.editor_groups,
        start        : global.editor_start,
        brush_colors : global.editor_colors,
    });
}

// layer _layer as a fresh struct written out in the same field order every time, so the same level
// always gives the same JSON (undo and the unsaved-changes * compare it as text)
function level_layer_for_json(_layer)
{
    return { map : _layer.map, interact : _layer.interact, deco : _layer.deco, text : _layer.text,
             cell_colors : _layer.cell_colors, cell_group : _layer.cell_group };
}

// true if _layer (from a level file) is a struct with every LEVEL_LAYER_FIELDS array, _cols x _rows
function level_layer_valid(_layer, _cols, _rows)
{
    if (!is_struct(_layer)) return false;
    var _fields = LEVEL_LAYER_FIELDS;
    for (var i = 0; i < array_length(_fields); i++)
    {
        if (!variable_struct_exists(_layer, _fields[i])) return false;
        var _grid = _layer[$ _fields[i]];
        if (!is_array(_grid) || array_length(_grid) != _cols) return false;
        for (var _cx = 0; _cx < _cols; _cx++)
        {
            if (!is_array(_grid[_cx]) || array_length(_grid[_cx]) != _rows) return false;
        }
    }
    return true;
}

// replaces the current level with the one in _json. returns "" on success, otherwise what was
// wrong with it - in which case the current level is left untouched
function level_from_json(_json)
{
    var _data;
    try { _data = json_parse(_json); }
    catch (_e) { return "not a level file"; }

    if (!is_struct(_data) || !variable_struct_exists(_data, "version")) return "not a level file";
    if (_data.version > EDITOR_SAVE_VERSION) return "made by a newer version of the game";

    // a missing field throws, which counts as a damaged file too
    var _cols, _rows, _text;
    try
    {
        _cols = _data.cols;
        _rows = _data.rows;
        if (!is_real(_cols) || !is_real(_rows) || _cols < EDITOR_MAP_MIN_SIZE || _rows < EDITOR_MAP_MIN_SIZE
            || _cols > EDITOR_MAP_MAX_COLUMNS || _rows > EDITOR_MAP_MAX_ROWS) return "bad level size";

        // every layer has to be cols x rows
        var _layers = [_data.map, _data.interact, _data.deco, _data.cell_colors, _data.cell_group];
        for (var i = 0; i < array_length(_layers); i++)
        {
            var _layer = _layers[i];
            if (!is_array(_layer) || array_length(_layer) != _cols) return "damaged level file";
            for (var _cx = 0; _cx < _cols; _cx++)
            {
                if (!is_array(_layer[_cx]) || array_length(_layer[_cx]) != _rows) return "damaged level file";
            }
        }
        if (!is_array(_data.groups) || !is_array(_data.brush_colors)) return "damaged level file";

        // TEXT pieces came later - older files don't have the layer, so it starts empty
        if (variable_struct_exists(_data, "text"))
        {
            _text = _data.text;
            if (!is_array(_text) || array_length(_text) != _cols) return "damaged level file";
            for (var _cx = 0; _cx < _cols; _cx++)
            {
                if (!is_array(_text[_cx]) || array_length(_text[_cx]) != _rows) return "damaged level file";
            }
        }
        else
        {
            _text = array_create(_cols);
            for (var _cx = 0; _cx < _cols; _cx++) _text[_cx] = array_create(_rows, -1);
        }
        var _start = _data.start;
        if (!(is_array(_start) && array_length(_start) == 2) && _start != -1) return "damaged level file";

        // BACK / FRONT came in version 2 - older files don't have them, so they start empty
        var _all_layers = array_create(EDITOR_LAYER_COUNT);
        _all_layers[EDITOR_LAYER_MAIN] = { map : _data.map, interact : _data.interact, deco : _data.deco, text : _text,
                                           cell_colors : _data.cell_colors, cell_group : _data.cell_group };
        var _extra = [[EDITOR_LAYER_BACK, "back"], [EDITOR_LAYER_FRONT, "front"]];
        for (var i = 0; i < array_length(_extra); i++)
        {
            var _index = _extra[i][0];
            var _key   = _extra[i][1];
            if (!variable_struct_exists(_data, _key)) { _all_layers[_index] = level_layer_empty(_cols, _rows); continue; }
            if (!level_layer_valid(_data[$ _key], _cols, _rows)) return "damaged level file";
            _all_layers[_index] = _data[$ _key];
        }
    }
    catch (_e) { return "damaged level file"; }

    global.editor_cols   = _cols;
    global.editor_rows   = _rows;
    global.editor_groups = _data.groups;
    global.editor_start  = _data.start;
    global.editor_colors = _data.brush_colors;
    level_layers_set(_all_layers);
    return "";
}

// makes _layers (one struct per layer, see level_layer_empty) the level's layers, MAIN active
function level_layers_set(_layers)
{
    global.editor_layers = _layers;
    global.editor_layer  = EDITOR_LAYER_MAIN;
    var _fields = LEVEL_LAYER_FIELDS;
    var _main   = _layers[EDITOR_LAYER_MAIN];
    for (var i = 0; i < array_length(_fields); i++) variable_global_set("editor_" + _fields[i], _main[$ _fields[i]]);
}

// writes the current level to _path. returns true if it worked
function level_save_file(_path)
{
    var _file = file_text_open_write(_path);
    if (_file < 0) return false;
    file_text_write_string(_file, level_to_json());
    file_text_close(_file);
    return true;
}

// loads the level in _path (see level_from_json). returns "" on success, otherwise what went wrong
function level_load_file(_path)
{
    if (!file_exists(_path)) return "file not found";
    var _file = file_text_open_read(_path);
    if (_file < 0) return "couldn't open the file";
    var _json = "";
    while (!file_text_eof(_file)) _json += file_text_readln(_file);
    file_text_close(_file);
    return level_from_json(_json);
}

// --- levels kept apart from the editor's (like the menu background, see o_menu) ---
// the drawing functions above read the editor's globals, so a separate level is swapped into them
// just while it's loaded or drawn, then the editor's own level is put straight back

// the globals that make up a level
#macro LEVEL_GLOBAL_NAMES ["editor_cols", "editor_rows", "editor_map", "editor_interact", "editor_deco", "editor_text", "editor_cell_colors", "editor_cell_group", "editor_layers", "editor_layer", "editor_groups", "editor_start", "editor_colors"]

// the level in the globals right now, as a struct (only the globals that exist yet)
function level_globals_get()
{
    var _names = LEVEL_GLOBAL_NAMES;
    var _level = {};
    for (var i = 0; i < array_length(_names); i++)
    {
        if (variable_global_exists(_names[i])) _level[$ _names[i]] = variable_global_get(_names[i]);
    }
    return _level;
}

// puts a struct from level_globals_get / level_load_separate back into the globals
function level_globals_set(_level)
{
    var _names = variable_struct_get_names(_level);
    for (var i = 0; i < array_length(_names); i++) variable_global_set(_names[i], _level[$ _names[i]]);
}

// loads the level in _path without replacing the editor's. returns it as a struct for
// level_draw_separate, or undefined if it couldn't be loaded
function level_load_separate(_path)
{
    var _editor = level_globals_get();
    var _error  = level_load_file(_path);
    var _level  = (_error == "") ? level_globals_get() : undefined;
    level_globals_set(_editor);
    return _level;
}

// draws a level from level_load_separate with its top-left corner at (_x, _y), on beat _beat (0-based)
function level_draw_separate(_level, _x, _y, _beat = 0)
{
    var _editor = level_globals_get();
    level_globals_set(_level);
    level_draw_all_layers(_y, _beat, _x);
    level_globals_set(_editor);
}

// replaces the current level with an empty, default-sized one (brush colours back to the defaults)
function level_new()
{
    var _cols = EDITOR_MAP_COLUMNS;
    var _rows = EDITOR_MAP_ROWS;
    global.editor_cols = _cols;
    global.editor_rows = _rows;

    // every layer (BACK / MAIN / FRONT) has one array per column for each of these, all empty (-1).
    // the active layer's are also the plain globals, global.editor_map etc (see level_layer_use):
    //   map         - wall tile index (see o_editor)
    //   interact    - conveyor direction (0 right, 1 up, 2 left, 3 down) or EDITOR_PIECE_* (MAIN only)
    //   deco        - index into EDITOR_DECO_TILES
    //   text        - a TEXT piece's string
    //   cell_colors - each piece's own colour set
    //   cell_group  - index into editor_groups if the piece is in a group. a grouped piece
    //                 uses its group's colours instead of its own
    var _layers = array_create(EDITOR_LAYER_COUNT);
    for (var i = 0; i < EDITOR_LAYER_COUNT; i++) _layers[i] = level_layer_empty(_cols, _rows);
    level_layers_set(_layers);

    global.editor_groups = [];                     // one { name, colors } struct per group
    global.editor_start  = -1;                     // [cx, cy] of the START tile, or -1
    global.editor_colors = level_default_colors(); // the brush: what new pieces start with
}

// --- the saved levels list (LEVELS in the editor) ---
// each level is saved as EDITOR_LEVELS_DIR + its name + ".json" in the save folder. the name of
// the last one opened or saved is kept in EDITOR_SETTINGS_FILE so the editor reopens it next time

function level_path(_name)
{
    return EDITOR_LEVELS_DIR + _name + ".json";
}

// the saved levels' names, A to Z
function level_list()
{
    var _names = [];
    var _file  = file_find_first(EDITOR_LEVELS_DIR + "*.json", fa_none);
    while (_file != "")
    {
        array_push(_names, filename_change_ext(_file, ""));
        _file = file_find_next();
    }
    file_find_close();
    array_sort(_names, true);
    return _names;
}

// _text with the characters file names can't have taken out, trimmed and cut to EDITOR_LEVEL_NAME_MAX
function level_clean_name(_text)
{
    var _bad = "/\\:*?\"<>|.";
    for (var i = 1; i <= string_length(_bad); i++) _text = string_replace_all(_text, string_char_at(_bad, i), "");
    return string_copy(string_trim(_text), 1, EDITOR_LEVEL_NAME_MAX);
}

// "Level N" with the lowest N that isn't saved yet
function level_free_name()
{
    var _n = 1;
    while (file_exists(level_path("Level " + string(_n)))) _n++;
    return "Level " + string(_n);
}

// saves the current level as _name. returns true if it worked
function level_save_named(_name)
{
    if (!directory_exists(EDITOR_LEVELS_DIR)) directory_create(EDITOR_LEVELS_DIR);
    if (!level_save_file(level_path(_name))) return false;
    level_set_last(_name);
    return true;
}

// renames saved level _old to _new. returns "" on success, otherwise what went wrong
function level_rename_saved(_old, _new)
{
    if (_new == "") return "the name can't be empty";
    if (_new == _old) return "";
    if (file_exists(level_path(_new))) return "there's already a level called " + _new;
    if (!file_rename(level_path(_old), level_path(_new))) return "couldn't rename it";
    if (level_get_last() == _old) level_set_last(_new);
    return "";
}

function level_get_last()
{
    ini_open(EDITOR_SETTINGS_FILE);
    var _name = ini_read_string("editor", "last_level", "");
    ini_close();
    return _name;
}

function level_set_last(_name)
{
    ini_open(EDITOR_SETTINGS_FILE);
    ini_write_string("editor", "last_level", _name);
    ini_close();
}

// --- the TEXT pieces' pixel font ---
// a 5x7 pixel font (8 rows, the last for descenders), drawn 1 font pixel = 1 game pixel so text
// sits on the same pixel grid as the tiles and sprites. it's built in code rather than as a font
// asset: level_pixel_font_glyphs has one glyph per printable ASCII character (space to ~, in order),
// each 8 rows of 5 left to right, top to bottom, "#" = pixel. level_pixel_font turns them into a
// real GameMaker font the first time it's asked for, so draw_text / string_width all work with it

#macro PIXEL_FONT_W 5 // glyph size in px
#macro PIXEL_FONT_H 8
#macro PIXEL_FONT_SPACING 1 // px between letters

// the font (made on first use - it draws onto a surface, so call it from a Draw event)
function level_pixel_font()
{
    static _font = -1;
    if (_font != -1 && font_exists(_font)) return _font;

    var _glyphs = level_pixel_font_glyphs();
    var _w      = PIXEL_FONT_W;
    var _h      = PIXEL_FONT_H;
    var _map    = "";
    var _sprite = -1;
    var _surf   = surface_create(_w, _h);
    var _buf    = buffer_create(_w * _h * 4, buffer_fixed, 1);

    for (var i = 0; i < array_length(_glyphs); i++)
    {
        _map += chr(32 + i);

        // white where the glyph has a pixel, clear elsewhere - written straight into the surface, so
        // it's exactly these pixels (no drawing offsets / filtering to worry about)
        var _rows = _glyphs[i];
        buffer_seek(_buf, buffer_seek_start, 0);
        for (var p = 1; p <= _w * _h; p++)
        {
            var _on = (string_char_at(_rows, p) == "#") ? 255 : 0;
            buffer_write(_buf, buffer_u8, _on);
            buffer_write(_buf, buffer_u8, _on);
            buffer_write(_buf, buffer_u8, _on);
            buffer_write(_buf, buffer_u8, _on);
        }
        buffer_set_surface(_buf, _surf, 0);

        if (_sprite < 0) _sprite = sprite_create_from_surface(_surf, 0, 0, _w, _h, false, false, 0, 0);
        else             sprite_add_from_surface(_sprite, _surf, 0, 0, _w, _h, false, false);
    }

    buffer_delete(_buf);
    surface_free(_surf);
    _font = font_add_sprite_ext(_sprite, _map, false, PIXEL_FONT_SPACING);
    return _font;
}

// draws _text in the pixel font, centred on (_x, _y) and snapped to whole pixels so every letter
// lands on the pixel grid. EDITOR_TEXT_SCALE (a whole number) makes each font pixel that many px.
// uses the current colour / alpha, and puts the font / alignment back after
function level_draw_text_pixel(_x, _y, _text)
{
    var _s = EDITOR_TEXT_SCALE;
    draw_set_font(level_pixel_font());
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_text_transformed(round(_x - string_width(_text) * _s / 2), round(_y - string_height(_text) * _s / 2), _text, _s, _s, 0);
    draw_set_font(-1);
}

// one string per glyph, space to ~ in ASCII order (see the top of this section)
function level_pixel_font_glyphs()
{
    return [
        "........................................", // space
        "..#....#....#....#....#.........#.......", // !
        ".#.#..#.#...............................", // quote
        ".#.#..#.#.#####.#.#.#####.#.#..#.#......", // #
        "..#...#####.#...###...#.#####...#.......", // $
        "##...##..#...#...#...#...#..##...##.....", // %
        ".##..#..#.#.#...#...#.#.##..#..##.#.....", // &
        "..#....#...#............................", // '
        "...#...#...#....#....#.....#.....#......", // (
        ".#.....#.....#....#....#...#...#........", // )
        ".......#..#.#.#.###.#.#.#..#............", // *
        ".......#....#..#####..#....#............", // +
        "..........................##....#...#...", // ,
        "...............#####....................", // -
        "..........................##...##.......", // .
        ".........#...#...#...#...#..............", // /
        ".###.#...##..###.#.###..##...#.###......", // 0
        "..#...##....#....#....#....#...###......", // 1
        ".###.#...#....#...#...#...#...#####.....", // 2
        "#####...#...#.....#.....##...#.###......", // 3
        "...#...##..#.#.#..#.#####...#....#......", // 4
        "######....####.....#....##...#.###......", // 5
        "..##..#...#....####.#...##...#.###......", // 6
        "#####....#...#...#...#....#....#........", // 7
        ".###.#...##...#.###.#...##...#.###......", // 8
        ".###.#...##...#.####....#...#..##.......", // 9
        "......##...##........##...##............", // :
        "......##...##........##....#...#........", // ;
        "...#...#...#...#.....#.....#.....#......", // <
        "..........#####.....#####...............", // =
        ".#.....#.....#.....#...#...#...#........", // >
        ".###.#...#....#...#...#.........#.......", // ?
        ".###.#...#....#.##.##.#.##.#.#.###......", // @
        ".###.#...##...#######...##...##...#.....", // A
        "####.#...##...#####.#...##...#####......", // B
        ".###.#...##....#....#....#...#.###......", // C
        "###..#..#.#...##...##...##..#.###.......", // D
        "######....#....####.#....#....#####.....", // E
        "######....#....####.#....#....#.........", // F
        ".###.#...##....#.####...##...#.####.....", // G
        "#...##...##...#######...##...##...#.....", // H
        ".###...#....#....#....#....#...###......", // I
        "..###...#....#....#....#.#..#..##.......", // J
        "#...##..#.#.#..##...#.#..#..#.#...#.....", // K
        "#....#....#....#....#....#....#####.....", // L
        "#...###.###.#.##.#.##...##...##...#.....", // M
        "#...##...###..##.#.##..###...##...#.....", // N
        ".###.#...##...##...##...##...#.###......", // O
        "####.#...##...#####.#....#....#.........", // P
        ".###.#...##...##...##.#.##..#..##.#.....", // Q
        "####.#...##...#####.#.#..#..#.#...#.....", // R
        ".#####....#.....###.....#....#####......", // S
        "#####..#....#....#....#....#....#.......", // T
        "#...##...##...##...##...##...#.###......", // U
        "#...##...##...##...##...#.#.#...#.......", // V
        "#...##...##...##.#.##.#.##.#.#.#.#......", // W
        "#...##...#.#.#...#...#.#.#...##...#.....", // X
        "#...##...##...#.#.#...#....#....#.......", // Y
        "#####....#...#...#...#...#....#####.....", // Z
        ".###..#....#....#....#....#....###......", // [
        ".....#.....#.....#.....#.....#..........", // backslash
        ".###....#....#....#....#....#..###......", // ]
        "..#...#.#.#...#.........................", // ^
        "..............................#####.....", // _
        ".#.....#.....#..........................", // `
        "...........###.....#.#####...#.####.....", // a
        "#....#....#.##.##..##...##...#####......", // b
        "...........###.#....#....#...#.###......", // c
        "....#....#.##.##..###...##...#.####.....", // d
        "...........###.#...#######.....###......", // e
        "..##..#..#.#...###...#....#....#........", // f
        "...........#####...##...#.####....#.###.", // g
        "#....#....#.##.##..##...##...##...#.....", // h
        "..#........##....#....#....#...###......", // i
        "...#........##....#....#....#.#..#..##..", // j
        "#....#....#..#.#.#..##...#.#..#..#......", // k
        ".##....#....#....#....#....#...###......", // l
        "..........##.#.#.#.##.#.##...##...#.....", // m
        "..........#.##.##..##...##...##...#.....", // n
        "...........###.#...##...##...#.###......", // o
        "..........####.#...##...#####.#....#....", // p
        "...........##.##..###...#.####....#....#", // q
        "..........#.##.##..##....#....#.........", // r
        "...........###.#.....###.....#####......", // s
        ".#....#...###...#....#....#..#..##......", // t
        "..........#...##...##...##..##.##.#.....", // u
        "..........#...##...##...#.#.#...#.......", // v
        "..........#...##...##.#.##.#.#.#.#......", // w
        "..........#...#.#.#...#...#.#.#...#.....", // x
        "..........#...##...##...#.####....#.###.", // y
        "..........#####...#...#...#...#####.....", // z
        "...#...#....#...#.....#....#.....#......", // {
        "..#....#....#....#....#....#....#.......", // |
        ".#.....#....#.....#...#....#...#........", // }
        "...........#...#.#.#...#................", // ~
    ];
}
