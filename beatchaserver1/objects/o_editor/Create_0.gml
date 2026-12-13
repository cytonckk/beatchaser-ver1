// --- level editor ---
// shortcuts: Ctrl+Z / Ctrl+Y (or Ctrl+Shift+Z) undo / redo, Ctrl+S saves, 1-9 pick from the palette
// page, hold the middle mouse button and drag to pan around, middle click (no drag) picks up the
// piece under the mouse (and its colours) as the brush, Delete /
// Backspace deletes the selection, R rotates, Q / E switch tabs, Z switches mode, L / shift+L switch
// layer, P plays.
// laid out like Geometry Dash's editor: the map sits in the middle (black around it) and scrolls
// (mouse wheel / W S / the arrow keys up and down, shift + wheel / A D / left right sideways, or
// drag with the middle mouse button held - the camera can go a little past the map's edges). the W / H arrows top right resize it (BUILD mode). round
// BACK and PLAY buttons on its left, the edit panel (SELECT mode) on its right with the BEAT picker
// (ALL, then < 1..4 >) under it. along the bottom: the BUILD / EDIT mode buttons (Z switches), then
// the palette with its WALLS / INTERACT / DECO tabs on top (Q / E cycle, arrows page through it).
// in EDIT mode the colour picker takes the palette's place (click a swatch, then pick a hue from
// the strip and a colour from the grid - the tiles are recoloured by sh_tile_recolor).
// ESC (or BACK) goes back to the menu. PLAY (or P) plays the level in rm_playtest from the START
// tile (INTERACT tab), ESC there comes back. under PLAY: SAVE (as the level's name, shown top
// middle), LEVELS (the saved levels: click one to open it, RENAME / X (twice) on its row to rename /
// delete it, NEW LEVEL for an empty one; the last one is reopened when the game next starts),
// IMPORT and EXPORT (a level file anywhere, through a file dialog).
//
// a cell holds one piece - a wall, an interactable (conveyor belt, spike, door, key, crate or the START tile),
// a decoration or a TEXT piece (the last DECO item: click a cell and type, ENTER puts it down. it's
// drawn centred on its cell in its OL colour; double-click one in EDIT mode to change it) - or nothing.
// placing a piece replaces whatever was there - on the layer being edited. there are 3 stacked
// layers (EDITOR_LAYER_* in scr_config.gml), picked with < BACK / MAIN / FRONT > above the BEAT
// picker or L / shift+L: MAIN is the gameplay one, BACK and FRONT are decoration drawn behind /
// in front of it (walls there have no collision, and INTERACT pieces only go on MAIN). while
// editing BACK or FRONT the other layers are drawn faint.
// every piece has its own outline/base 1/base 2/base 3 colours - one set for each of the 4 beats
// of the measure, which the playtest swaps between on the beat. the BEAT picker (right panel)
// picks which beat's colours the picker edits (and the map shows); ALL edits every
// beat at once. two modes:
//   PLACE  (BUILD)  - left mouse paints whatever the open palette tab has picked, right mouse (or
//            ctrl + left, the macOS trackpad right-click) erases.
//            new pieces get the brush colours. R rotates the conveyor brush
//   SELECT (EDIT) - (as below, for walls and conveyors alike). R rotates the selected conveyors
//            left click / drag a box to select walls (shift adds to the selection), right click
//            clears it. WASD moves the selected walls one cell (only if every one of them lands on
//            an empty cell or a cell another selected wall is leaving). the picker then edits the selected walls' colours. the group list in
//            the edit panel works like "save to playlist": tick a group to move the selection
//            into it, untick to take it back out, NEW GROUP makes one. double-click a group's
//            name to rename it. grouped walls share one set of colours (clicking any member selects
//            the whole group). UNGROUP turns the selection back into individuals.
// see the EDITOR_* macros in scr_config.gml.

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way.
// rm_editor's view is 400x225 so there's room for the panels around a default-sized (256px wide) map
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

// tiles are stored as an index into the sheet: (row - 1) * sheet_columns + (column - 1), or -1 for empty.
// for walls that index is the auto-tiled piece, so the row says which wall style it is
sheet_columns = sprite_get_width(EDITOR_TILESET) div EDITOR_TILE_SIZE;

// the level being edited lives in globals (global.editor_map etc, see level_new in scr_level.gml) so
// it survives going to the playtest and back. the first time in the editor this session it reopens
// the last level saved / opened (see the LEVELS list), or starts a new one. (it checks its own flag
// rather than editor_cols, since drawing the menu background can leave the level globals set)
if (!variable_global_exists("editor_level_ready"))
{
    global.editor_level_ready = true;

    // SAVE used to write a single file - turn it into a level in the list
    if (file_exists(EDITOR_OLD_SAVE_FILE) && !file_exists(level_path("Level 1")))
    {
        if (!directory_exists(EDITOR_LEVELS_DIR)) directory_create(EDITOR_LEVELS_DIR);
        if (file_rename(EDITOR_OLD_SAVE_FILE, level_path("Level 1")) && level_get_last() == "") level_set_last("Level 1");
    }

    var _last = level_get_last();
    if (_last != "" && level_load_file(level_path(_last)) == "")
    {
        global.editor_level_name = _last;
    }
    else
    {
        level_new();
        global.editor_level_name = level_free_name();
    }
    global.editor_saved_json = level_to_json(); // what's on disk, to spot unsaved changes
}

// back from a playtest (which needs MAIN active): carry on with the layer that was being edited
if (variable_global_exists("editor_resume_layer") && global.editor_resume_layer >= 0)
{
    level_layer_use(global.editor_resume_layer);
    global.editor_resume_layer = -1;
}

interact_columns = sprite_get_width(EDITOR_INTERACT_TILESET) div EDITOR_TILE_SIZE;

// which palette tab is open - it's also what PLACE mode paints
tab = EDITOR_TAB_WALLS;

// each tab's palette is a list of items, laid out in the bottom bar's slots in order (see slot_x)

// INTERACT palette: all four conveyor directions, the spike, door, key and crate (EDITOR_PIECE_*),
// then the START tile (dir -1). each item's dir is the piece it places, in palette order, so an
// item's index is also its piece. interact_pick is the brush (a piece), placing_start is true when
// the START tile is picked instead
interact_pick = 0;
placing_start = false;
interact_palette = [];
for (var _dir = 0; _dir <= EDITOR_PIECE_CRATE; _dir++)
{
    array_push(interact_palette, { dir : _dir });
}
array_push(interact_palette, { dir : -1 });

// DECO palette: every tile in EDITOR_DECO_TILES, then TEXT (deco -1). deco_pick is the brush (an
// index into EDITOR_DECO_TILES), placing_text is true when TEXT is picked instead
deco_list    = EDITOR_DECO_TILES;
deco_pick    = 0;
placing_text = false;
deco_palette = [];
for (var i = 0; i < array_length(deco_list); i++)
{
    array_push(deco_palette, { deco : i });
}
array_push(deco_palette, { deco : -1 });

// palette: one entry per wall style, shown as its standalone piece (column 1). since walls
// auto-tile, picking a style is all the player needs to do - the column gets worked out per cell
palette = [];
var _wall_rows = EDITOR_WALL_TILE_ROWS;

for (var i = 0; i < array_length(_wall_rows); i++)
{
    array_push(palette, { tile : (_wall_rows[i] - 1) * sheet_columns });
}

// the open tab's item list
palette_items = function()
{
    switch (tab)
    {
        case EDITOR_TAB_WALLS:    return palette;
        case EDITOR_TAB_INTERACT: return interact_palette;
        default:                  return deco_palette;
    }
};

// true if item _i of the open tab is the brush
palette_is_picked = function(_i)
{
    switch (tab)
    {
        case EDITOR_TAB_WALLS:    return palette[_i].tile == selected;
        case EDITOR_TAB_INTERACT: return (interact_palette[_i].dir < 0) ? placing_start : (!placing_start && interact_palette[_i].dir == interact_pick);
        default:                  return (deco_palette[_i].deco < 0) ? placing_text : (!placing_text && deco_palette[_i].deco == deco_pick);
    }
};

// makes item _i of the open tab the brush
palette_pick = function(_i)
{
    switch (tab)
    {
        case EDITOR_TAB_WALLS: selected = palette[_i].tile; break;
        case EDITOR_TAB_INTERACT:
            var _dir = interact_palette[_i].dir;
            placing_start = (_dir < 0);
            if (!placing_start) interact_pick = _dir;
            break;
        default:
            placing_text = (deco_palette[_i].deco < 0);
            if (!placing_text) deco_pick = deco_palette[_i].deco;
            break;
    }
};

// colours are colour sets: one [outline, base 1, base 2, base 3] per beat (see scr_level.gml).
// global.editor_colors is the brush, global.editor_cell_colors each piece's own, and grouped pieces
// use their group's (global.editor_groups) instead

// PLACE or SELECT (see the top of this file)
mode = EDITOR_MODE_PLACE;

// selection (SELECT mode): sel[cx][cy] is true for selected walls. sel_primary is the wall whose
// colours the picker shows when several are selected
sel = array_create(global.editor_cols);
for (var _cx = 0; _cx < global.editor_cols; _cx++) sel[_cx] = array_create(global.editor_rows, false);
sel_count   = 0;
sel_primary = [-1, -1];
box_dragging = false; // true while dragging out a selection box
box_start    = [0, 0]; // cell the box drag started on
box_end      = [0, 0];

// PLACE mode brush stroke: 0 none, 1 painting, 2 erasing. a stroke only starts on a button press and
// ends on a release, instead of polling "is the button held" every step - on a macOS trackpad a
// two-finger / ctrl right-click can leave GameMaker thinking the left button is still down, which
// used to keep painting walls until the next click
stroke = 0;

selected = palette[0].tile;
scroll_x = variable_global_exists("editor_scroll_x") ? global.editor_scroll_x : 0; // kept across playtests
scroll_y = variable_global_exists("editor_scroll_y") ? global.editor_scroll_y : 0;

// a short message shown at the bottom of the map (e.g. PLAY with no START tile)
message      = "";
message_time = 0;

// --- screen layout (GUI px), Geometry Dash style ---
var _gui_w = display_get_gui_width();
var _gui_h = display_get_gui_height();

// bottom bar: mode buttons | palette / colour picker | ROTATE + COLOR. the palette tabs sit on top of it
bar_top       = _gui_h - (EDITOR_PALETTE_ROWS * 20 + 5);
tab_y         = bar_top - 12;

// the panels either side of the screen are as wide as the space a default-sized map leaves. the
// map goes behind them, everything outside its border is black (see update_map_layout)
ui_side       = (_gui_w - EDITOR_MAP_COLUMNS * EDITOR_TILE_SIZE) div 2;
map_view_h    = tab_y; // how much of the map shows at once

// left: round BACK and PLAY buttons ([centre x, centre y, radius])
btn_back      = [ui_side div 2, 16, 11];
btn_play      = [ui_side div 2, 46, 13];

// under them: UNDO | REDO, SAVE, LEVELS, IMPORT | EXPORT
var _half     = (ui_side - 14) div 2;
btn_undo      = { x : 4,             y : 72,  w : _half,        h : 16 };
btn_redo      = { x : ui_side - 8 - _half, y : 72, w : _half,   h : 16 };
btn_save      = { x : 4,             y : 91,  w : ui_side - 12, h : 16 };
btn_levels    = { x : 4,             y : 110, w : ui_side - 12, h : 16 };
btn_import    = { x : 4,             y : 129, w : _half,        h : 16 };
btn_export    = { x : ui_side - 8 - _half, y : 129, w : _half,  h : 16 };

// the LEVELS popup: a box in the middle of the screen listing the saved levels, NEW LEVEL and CLOSE under it
list_box      = { x : (_gui_w - 200) div 2, y : 14, w : 200, h : 172 };
lv_row_h      = 12;
lv_list_y     = list_box.y + 18;
lv_rows       = 10;
btn_new_level = { x : list_box.x + 8,                  y : list_box.y + list_box.h - 22, w : 88, h : 16 };
btn_close     = { x : list_box.x + list_box.w - 96,    y : list_box.y + list_box.h - 22, w : 88, h : 16 };
lv_open       = false; // the popup is showing
lv_names      = [];    // the saved levels, refreshed whenever it opens
lv_scroll     = 0;
lv_confirm    = "";    // row (level name, or "<new>") waiting for a second click: delete it / discard unsaved changes
lv_confirm_kind = "";  // "delete" or "discard"
lv_confirm_time = 0;
lv_rename     = "";    // level being renamed, or ""
dirty         = false; // unsaved changes (the * after the level's name), see history_check

// middle mouse: drag to pan the camera, or click without dragging to eyedrop (see the Step event)
pan_active    = false;
pan_moved     = false; // dragged far enough to count as panning rather than a click
pan_start     = [0, 0]; // mouse position when the button went down
pan_scroll    = [0, 0]; // scroll_x / scroll_y then

// bottom-left: BUILD / EDIT ({ x, y, w, h })
mode_buttons  = [];
var _mode_order = [EDITOR_MODE_PLACE, EDITOR_MODE_SELECT];
for (var i = 0; i < array_length(_mode_order); i++)
{
    array_push(mode_buttons, { mode : _mode_order[i], x : 4, y : bar_top + 5 + i * 30, w : ui_side - 12, h : 28 });
}

// bottom-centre: the palette, in pages of slot_columns x EDITOR_PALETTE_ROWS slots, with page arrows either side
area_left     = ui_side + 12;           // palette / colour picker area, between the page arrows
area_right    = _gui_w - 16;          // runs to the right edge, past the panel above it
slot_pitch    = 20;
slot_size     = 18;
slot_columns  = (area_right - area_left + 2) div slot_pitch;
slots_x       = area_left + (area_right - area_left - (slot_columns * slot_pitch - 2)) div 2;
slots_y       = bar_top + 5; // a gap under the tabs so the picked slot's outline doesn't touch them
slots_per_page = slot_columns * EDITOR_PALETTE_ROWS;
tab_w         = (slot_columns * slot_pitch + 1) div EDITOR_TAB_COUNT; // the tabs span the slots
palette_page  = 0;
page_prev     = { x : ui_side,    y : slots_y + 16, w : 10, h : 24 };
page_next     = { x : area_right + 2, y : slots_y + 16, w : 10, h : 24 };

// the right panel, above the bottom bar
panel_x       = _gui_w - ui_side + 8;
panel_w       = _gui_w - 4 - panel_x;
panel_right   = panel_x + panel_w;

// colour picker, in the palette's place
swatch_x        = area_left + 6;
swatch_y        = slots_y + 4;
swatch_size     = 14;
swatch_spacing  = 22;
selected_color  = 0;  // which colour slot (outline / base 1-3) the grid is editing
btn_reset       = { x : swatch_x, y : swatch_y + 34, w : 40, h : 14 };

// the colour window, right of the swatches: a grid of colour cells for one hue (saturation goes up
// left to right, brightness down top to bottom - the left column is white..greys..black), and a
// strip of hues beside it that picks which hue the grid shows. both are in steps, not every colour
grid_cols       = 16;  // saturation steps
grid_rows       = 8;   // brightness steps
grid_cell_w     = 8;
grid_cell_h     = 6;
hue_steps       = 12;  // 30 degrees apart: red, orange, yellow, ... magenta, rose
hue_w           = 10;
hue_cell_h      = (grid_rows * grid_cell_h) div hue_steps; // the strip is as tall as the grid
hue_x           = area_right - hue_w;
grid_x          = hue_x - 4 - grid_cols * grid_cell_w;
grid_y          = swatch_y;
picker_hue      = 0;   // which hue step the grid shows (kept when a grey is picked, which has no hue)
dragging_picker = -1;  // 0 = the grid, 1 = the hue strip, while the mouse is held on one

// the colour of grid cell (_col, _row) for hue step _hue (picker_hue if left out)
grid_cell_color = function(_col, _row, _hue = picker_hue)
{
    return make_colour_hsv(hue_step_value(_hue), round(255 * _col / (grid_cols - 1)), round(255 * (1 - _row / (grid_rows - 1))));
};

// hue step _i as a GameMaker hue (0-255)
hue_step_value = function(_i)
{
    return round(255 * _i / hue_steps);
};

// the grid cell nearest colour _c, as [col, row]
grid_nearest = function(_c)
{
    return [round(colour_get_saturation(_c) / 255 * (grid_cols - 1)), round((1 - colour_get_value(_c) / 255) * (grid_rows - 1))];
};

// points the hue strip at colour _c's hue - unless it's a grey or black, which has none. a colour
// from the grid goes to the hue it was picked from (a dark cell's hue doesn't survive the trip
// through RGB exactly, so reading it back could land on the next hue over)
sync_picker_hue = function(_c)
{
    if (colour_get_saturation(_c) == 0 || colour_get_value(_c) == 0) return;

    var _cell = grid_nearest(_c);
    for (var i = 0; i < hue_steps; i++)
    {
        if (grid_cell_color(_cell[0], _cell[1], i) == _c) { picker_hue = i; return; }
    }
    picker_hue = round(colour_get_hue(_c) / 255 * hue_steps) mod hue_steps;
};

// right of the map: the BEAT picker (ALL, then < 1..4 >), at the bottom of the panel in every mode
edit_beat       = -1; // which beat's colours the picker edits (0-based), or -1 for ALL of them
beat_y          = tab_y - 18;
btn_beat_all    = { x : panel_x,      y : beat_y, w : 18, h : 14 };
btn_beat_prev   = { x : panel_x + 22, y : beat_y, w : 9,  h : 14 };
btn_beat_next   = { x : panel_right - 9, y : beat_y, w : 9, h : 14 };

// just above it, in every mode: the layer picker, < BACK / MAIN / FRONT > (L / shift+L step through
// them too). painting, selecting and moving all happen on the active layer - see EDITOR_LAYER_* in
// scr_config.gml and the layer functions in scr_level.gml
layer_pick_y         = beat_y - 21;
btn_layer_prev  = { x : panel_x,         y : layer_pick_y, w : 9, h : 12 };
btn_layer_next  = { x : panel_right - 9, y : layer_pick_y, w : 9, h : 12 };

// makes layer _layer the one being edited. the selection is per layer, so it's dropped
set_layer = function(_layer)
{
    if (_layer == global.editor_layer) return;
    level_layer_use(_layer);
    select_clear();
    box_dragging = false;
    stroke       = 0;
};

// only MAIN takes INTERACT pieces and the START tile (they're gameplay)
layer_allows_interact = function()
{
    return global.editor_layer == EDITOR_LAYER_MAIN;
};

// level size (BUILD mode), at the top of the right panel: W < n > and H < n >
size_y          = 4;
btn_cols_less   = { x : panel_x + 12,     y : size_y + 10, w : 9, h : 12 };
btn_cols_more   = { x : panel_right - 9,  y : size_y + 10, w : 9, h : 12 };
btn_rows_less   = { x : panel_x + 12,     y : size_y + 26, w : 9, h : 12 };
btn_rows_more   = { x : panel_right - 9,  y : size_y + 26, w : 9, h : 12 };

// edit panel (SELECT mode), above the layer picker: DESELECT / UNGROUP / NEW GROUP, then the group list
btn_deselect    = { x : panel_x, y : 4,  w : panel_w, h : 14 };
btn_ungroup     = { x : panel_x, y : 20, w : panel_w, h : 14 };
btn_new_group   = { x : panel_x, y : 36, w : panel_w, h : 14 };
groups_y        = 54;            // "GROUPS" header
list_y          = groups_y + 10; // first group row
list_row_h      = 10;
list_rows       = (layer_pick_y - 4 - list_y) div list_row_h; // group rows visible at once
list_scroll     = 0;   // index of the first group row shown

hover_cx = -1;
hover_cy = -1;

// drawing helpers shared with the playtest - see scr_level.gml
recolor_apply   = level_recolor_apply; // sh_tile_recolor must already be set
cell_colors_at  = level_cell_colors;   // a piece's group colours if it has a group, otherwise its own
is_border_cell  = level_is_border;
border_tile_at  = level_border_tile;
draw_sheet_tile = level_draw_wall;
draw_deco       = level_draw_deco;
draw_interact   = level_draw_interact;

copy_colors = level_copy_colors;

// where the map is on screen (map_x, and -scroll_y down the screen), clamping the camera. call
// after the level is resized or the camera moves
update_map_layout = function()
{
    var _gui_w = display_get_gui_width();
    map_width  = global.editor_cols * EDITOR_TILE_SIZE;
    map_height = global.editor_rows * EDITOR_TILE_SIZE;

    // scroll 0, 0: the map's top centred (or its left edge against the left panel if it's too wide).
    // the camera's free to go past the map's edges (middle-drag, wheel, WASD), as long as at least
    // EDITOR_PAN_MARGIN px of it stays on screen between the side panels / above the tabs
    var _base_x = (map_width <= _gui_w - 2 * ui_side) ? (_gui_w - map_width) div 2 : ui_side;
    var _m      = EDITOR_PAN_MARGIN;
    scroll_x   = clamp(scroll_x, _base_x - (panel_x - 4) + _m, _base_x + map_width - ui_side - _m);
    scroll_y   = clamp(scroll_y, _m - map_view_h, map_height - _m);
    map_x      = _base_x - round(scroll_x);
};
update_map_layout();

// makes the level _cols x _rows cells (border included), keeping the top-left corner where it is.
// pieces that end up outside the new size or on its border are dropped, as is the START tile
resize_level = function(_cols, _rows)
{
    _cols = clamp(_cols, EDITOR_MAP_MIN_SIZE, EDITOR_MAP_MAX_COLUMNS);
    _rows = clamp(_rows, EDITOR_MAP_MIN_SIZE, EDITOR_MAP_MAX_ROWS);
    if (_cols == global.editor_cols && _rows == global.editor_rows) return;

    var _old_cols = global.editor_cols;
    var _old_rows = global.editor_rows;
    var _fields   = LEVEL_LAYER_FIELDS;
    var _active   = global.editor_layer;

    // every layer, each made active in turn so its arrays are the plain globals
    for (var _layer = 0; _layer < EDITOR_LAYER_COUNT; _layer++)
    {
        level_layer_use(_layer);
        for (var i = 0; i < array_length(_fields); i++)
        {
            var _old = variable_global_get("editor_" + _fields[i]);
            var _new = array_create(_cols);
            for (var _cx = 0; _cx < _cols; _cx++)
            {
                _new[_cx] = array_create(_rows, -1);
                if (_cx == 0 || _cx >= _cols - 1 || _cx >= _old_cols - 1) continue;
                for (var _cy = 1; _cy < min(_rows - 1, _old_rows - 1); _cy++) _new[_cx][_cy] = _old[_cx][_cy];
            }
            variable_global_set("editor_" + _fields[i], _new);
        }
    }
    level_layer_use(_active); // also stores the last layer's new arrays

    global.editor_cols = _cols;
    global.editor_rows = _rows;

    if (is_array(global.editor_start) && (level_is_border(global.editor_start[0], global.editor_start[1])
        || global.editor_start[0] >= _cols || global.editor_start[1] >= _rows))
    {
        global.editor_start = -1;
    }

    // the selection grid has to match the new size, so start it over
    sel = array_create(_cols);
    for (var _cx = 0; _cx < _cols; _cx++) sel[_cx] = array_create(_rows, false);
    sel_count    = 0;
    sel_primary  = [-1, -1];
    box_dragging = false;

    // walls along the old edge may have lost neighbours, on every layer
    for (var _layer = 0; _layer < EDITOR_LAYER_COUNT; _layer++)
    {
        level_layer_use(_layer);
        for (var _cx = 0; _cx < _cols; _cx++)
        {
            for (var _cy = 0; _cy < _rows; _cy++) autotile_cell(_cx, _cy);
        }
    }
    level_layer_use(_active);
    update_map_layout();
};

// the beat the map and picker show: the one being edited, or beat 1 while editing ALL
view_beat = function()
{
    return max(edit_beat, 0);
};

// what the colour picker shows and edits: the brush in PLACE mode, the primary selected wall in
// SELECT mode (undefined if nothing is selected). this is the whole colour set, index it by beat
picker_colors = function()
{
    if (mode == EDITOR_MODE_PLACE) return global.editor_colors;
    if (sel_count <= 0) return undefined;
    return cell_colors_at(sel_primary[0], sel_primary[1]);
};

// sets one colour slot to _color on everything the picker is editing, for the beat being edited
// (every beat if ALL). in SELECT mode that's every selected wall - grouped walls change their
// group, so the rest of the group follows
picker_set = function(_slot, _color)
{
    if (mode == EDITOR_MODE_PLACE) { set_beat_color(global.editor_colors, _slot, _color); return; }

    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (!sel[_cx][_cy]) continue;
            var _group = global.editor_cell_group[_cx][_cy];
            if (_group >= 0)
            {
                set_beat_color(global.editor_groups[_group].colors, _slot, _color);
            }
            else
            {
                if (!is_array(global.editor_cell_colors[_cx][_cy])) global.editor_cell_colors[_cx][_cy] = level_default_colors();
                set_beat_color(global.editor_cell_colors[_cx][_cy], _slot, _color);
            }
        }
    }
};

// true while the bottom bar shows the colour picker instead of the palette (EDIT mode)
colors_open = function()
{
    return mode == EDITOR_MODE_SELECT;
};

// sets slot _slot of colour set _set to _color on the edited beat, or on every beat for ALL
set_beat_color = function(_set, _slot, _color)
{
    for (var _beat = 0; _beat < BEATS_PER_MEASURE; _beat++)
    {
        if (edit_beat < 0 || edit_beat == _beat)
        {
            var _palette = _set[_beat];
            _palette[@ _slot] = _color; // @ writes into the set itself, not a copy
        }
    }
};

// --- selection (SELECT mode) ---
select_clear = function()
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++) sel[_cx][_cy] = false;
    }
    sel_count   = 0;
    sel_primary = [-1, -1];
};

select_cell = function(_cx, _cy)
{
    if (!is_filled_at(_cx, _cy) || sel[_cx][_cy]) return;
    sel[_cx][_cy] = true;
    sel_count++;
    if (sel_primary[0] < 0) sel_primary = [_cx, _cy];
};

select_cell_remove = function(_cx, _cy)
{
    if (!sel[_cx][_cy]) return;
    sel[_cx][_cy] = false;
    sel_count--;

    // primary got removed - hand it to any other selected wall
    if (sel_primary[0] == _cx && sel_primary[1] == _cy)
    {
        sel_primary = [-1, -1];
        for (var _x = 0; _x < global.editor_cols && sel_primary[0] < 0; _x++)
        {
            for (var _y = 0; _y < global.editor_rows; _y++)
            {
                if (sel[_x][_y]) { sel_primary = [_x, _y]; break; }
            }
        }
    }
};

select_group = function(_group)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (global.editor_cell_group[_cx][_cy] == _group) select_cell(_cx, _cy);
        }
    }
};

// shifts every selected wall by (_dx, _dy) cells, keeping its style, colours and group. does
// nothing unless the whole selection can move: each wall has to land inside the map, off the
// border, on a cell that's empty (no START tile either) or being vacated by another selected wall
move_selection = function(_dx, _dy)
{
    if (sel_count <= 0) return false;

    var _moving = [];
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (!sel[_cx][_cy]) continue;

            var _tx = _cx + _dx;
            var _ty = _cy + _dy;
            if (_tx < 0 || _ty < 0 || _tx >= global.editor_cols || _ty >= global.editor_rows) return false;
            if (is_border_cell(_tx, _ty)) return false;
            if (is_filled_at(_tx, _ty) && !sel[_tx][_ty]) return false;
            if (is_start_at(_tx, _ty)) return false;

            array_push(_moving, {
                x      : _cx,
                y      : _cy,
                tile   : global.editor_map[_cx][_cy],
                dir    : global.editor_interact[_cx][_cy],
                deco   : global.editor_deco[_cx][_cy],
                text   : global.editor_text[_cx][_cy],
                colors : global.editor_cell_colors[_cx][_cy],
                group  : global.editor_cell_group[_cx][_cy],
            });
        }
    }

    // lift everything first, then put it down, so walls moving into each other's old cells don't clash
    for (var i = 0; i < array_length(_moving); i++)
    {
        var _m = _moving[i];
        global.editor_map[_m.x][_m.y]         = -1;
        global.editor_interact[_m.x][_m.y]    = -1;
        global.editor_deco[_m.x][_m.y]        = -1;
        global.editor_text[_m.x][_m.y]        = -1;
        global.editor_cell_colors[_m.x][_m.y] = -1;
        global.editor_cell_group[_m.x][_m.y]  = -1;
        sel[_m.x][_m.y] = false;
    }
    for (var i = 0; i < array_length(_moving); i++)
    {
        var _m  = _moving[i];
        var _tx = _m.x + _dx;
        var _ty = _m.y + _dy;
        global.editor_map[_tx][_ty]         = _m.tile;
        global.editor_interact[_tx][_ty]    = _m.dir;
        global.editor_deco[_tx][_ty]        = _m.deco;
        global.editor_text[_tx][_ty]        = _m.text;
        global.editor_cell_colors[_tx][_ty] = _m.colors;
        global.editor_cell_group[_tx][_ty]  = _m.group;
        sel[_tx][_ty] = true;
    }
    sel_primary = [sel_primary[0] + _dx, sel_primary[1] + _dy];

    // connections changed both where the walls left and where they landed - just re-tile everything
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++) autotile_cell(_cx, _cy);
    }
    return true;
};

// how much of the selection is in _group: 0 = none of it, 1 = some, 2 = all (the checkbox state)
group_membership = function(_group)
{
    var _in = 0;
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (sel[_cx][_cy] && global.editor_cell_group[_cx][_cy] == _group) _in++;
        }
    }
    if (_in == 0) return 0;
    return (_in == sel_count) ? 2 : 1;
};

// moves every selected wall into _group (out of whatever group it was in). they take on its colours
add_selection_to_group = function(_group)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (sel[_cx][_cy]) global.editor_cell_group[_cx][_cy] = _group;
        }
    }
};

// makes a new group named "Group N", starting with the primary selected wall's colours, and moves
// the selection into it
new_group_from_selection = function()
{
    if (sel_count <= 0) return;

    var _group = array_length(global.editor_groups);
    array_push(global.editor_groups, {
        name   : "Group " + string(_group + 1),
        colors : copy_colors(cell_colors_at(sel_primary[0], sel_primary[1])),
    });
    add_selection_to_group(_group);
};

// takes the selected walls that are in _group back out of it, as individuals keeping its colours
remove_selection_from_group = function(_group)
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (!sel[_cx][_cy] || global.editor_cell_group[_cx][_cy] != _group) continue;
            global.editor_cell_colors[_cx][_cy] = copy_colors(global.editor_groups[_group].colors);
            global.editor_cell_group[_cx][_cy]  = -1;
        }
    }
};

// takes every selected wall out of its group. each keeps the group's colours as its own
ungroup_selection = function()
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (!sel[_cx][_cy] || global.editor_cell_group[_cx][_cy] < 0) continue;
            global.editor_cell_colors[_cx][_cy] = copy_colors(cell_colors_at(_cx, _cy));
            global.editor_cell_group[_cx][_cy]  = -1;
        }
    }
};

// renaming: double-click a group's name. typing goes through keyboard_string
rename_group     = -1; // group being renamed, or -1
last_click_group = -1; // for spotting double-clicks on a name
last_click_time  = 0;

rename_commit = function()
{
    if (rename_group < 0) return;
    var _name = string_trim(keyboard_string);
    if (_name != "") global.editor_groups[rename_group].name = _name;
    rename_group = -1;
};

// all panel text is drawn at EDITOR_UI_TEXT_SCALE (the GUI layer is scaled straight to the window,
// so the shrunk font still comes out crisp)
ui_text = function(_x, _y, _text)
{
    draw_text_transformed(_x, _y, _text, EDITOR_UI_TEXT_SCALE, EDITOR_UI_TEXT_SCALE, 0);
};

// text centred on (_x, _y), at EDITOR_UI_TEXT_SCALE * _scale - shrunk further if it'd be wider
// than _max_w (0 = no limit), so labels never spill out of their buttons
ui_text_center = function(_x, _y, _text, _scale = 1, _color = c_white, _max_w = 0)
{
    var _s = EDITOR_UI_TEXT_SCALE * _scale;
    if (_max_w > 0) _s = min(_s, _max_w / max(1, string_width(_text)));
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(_color);
    draw_text_transformed(_x, _y, _text, _s, _s, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
};

// true if the mouse is over button _b ({ x, y, w, h })
rect_hit = function(_mx, _my, _b)
{
    return point_in_rectangle(_mx, _my, _b.x, _b.y, _b.x + _b.w - 1, _b.y + _b.h - 1);
};

// true if the mouse is over round button _c ([centre x, centre y, radius])
circle_hit = function(_mx, _my, _c)
{
    return point_distance(_mx, _my, _c[0], _c[1]) <= _c[2];
};

// black and white UI (see EDITOR_UI_* in scr_config.gml): a button is a white outline on black, or
// solid white with black text while _on (the active mode, tab etc). greyed out when !_enabled
draw_ui_button = function(_b, _text, _on = false, _scale = 1, _enabled = true)
{
    var _x2 = _b.x + _b.w - 1;
    var _y2 = _b.y + _b.h - 1;
    draw_set_color((_on && _enabled) ? EDITOR_UI_FG : EDITOR_UI_BG);
    draw_roundrect_ext(_b.x, _b.y, _x2, _y2, 4, 4, false);
    draw_set_color(_enabled ? EDITOR_UI_FG : EDITOR_UI_DIM);
    draw_roundrect_ext(_b.x, _b.y, _x2, _y2, 4, 4, true);
    var _text_color = !_enabled ? EDITOR_UI_DIM : (_on ? EDITOR_UI_BG : EDITOR_UI_FG);
    ui_text_center(_b.x + _b.w / 2, _b.y + _b.h / 2, _text, _scale, _text_color, _b.w - 6);
};

// a round button (BACK / PLAY): white ring on black, dimmed when !_enabled. the caller draws the
// icon on top, in ui_icon_color(_enabled)
draw_round_button = function(_c, _enabled = true)
{
    draw_set_color(EDITOR_UI_BG);
    draw_circle(_c[0], _c[1], _c[2], false);
    draw_set_color(ui_icon_color(_enabled));
    draw_circle(_c[0], _c[1], _c[2], true);
    draw_circle(_c[0], _c[1], _c[2] - 1, true);
};

ui_icon_color = function(_enabled = true)
{
    return _enabled ? EDITOR_UI_FG : EDITOR_UI_DIM;
};

// top-left corner of palette slot _slot (0-based, on the current page)
slot_x = function(_slot) { return slots_x + (_slot mod slot_columns) * slot_pitch; };
slot_y = function(_slot) { return slots_y + (_slot div slot_columns) * slot_pitch; };

// how many pages the open tab's palette fills
palette_pages = function()
{
    return max(1, ceil(array_length(palette_items()) / slots_per_page));
};

color_to_hex = function(_c)
{
    var _digits = "0123456789ABCDEF";
    var _out = "#";
    var _parts = [colour_get_red(_c), colour_get_green(_c), colour_get_blue(_c)];
    for (var i = 0; i < 3; i++)
    {
        _out += string_char_at(_digits, (_parts[i] div 16) + 1) + string_char_at(_digits, (_parts[i] mod 16) + 1);
    }
    return _out;
};

// the START tile is on MAIN, so on BACK / FRONT a cell never counts as holding it (painting there
// mustn't remove it)
is_start_at = function(_cx, _cy)
{
    return global.editor_layer == EDITOR_LAYER_MAIN && is_array(global.editor_start) && global.editor_start[0] == _cx && global.editor_start[1] == _cy;
};

// moves the START tile to the cell, replacing whatever is there
set_start = function(_cx, _cy)
{
    if (is_start_at(_cx, _cy)) return;
    erase_cell(_cx, _cy);
    global.editor_start = [_cx, _cy];
};

// PLAY: needs a START tile, otherwise says so and stays in the editor
start_playtest = function()
{
    if (!is_array(global.editor_start))
    {
        message      = "Place a START tile first (INTERACT tab)";
        message_time = current_time;
        return false;
    }
    global.editor_scroll_x = scroll_x;
    global.editor_scroll_y = scroll_y;
    // the playtest builds MAIN, so make it the active layer - and come back to this one afterwards
    global.editor_resume_layer = global.editor_layer;
    level_layer_use(EDITOR_LAYER_MAIN);
    // rm_playtest is as big as the level, so its camera stops at the level's edges
    room_set_width(rm_playtest, global.editor_cols * EDITOR_TILE_SIZE);
    room_set_height(rm_playtest, global.editor_rows * EDITOR_TILE_SIZE);
    room_goto(rm_playtest);
    return true;
};

// --- SAVE / LEVELS / IMPORT / EXPORT (see the end of scr_level.gml) ---
show_message_text = function(_text)
{
    message      = _text;
    message_time = current_time;
};

// true if the level has changed since it was last saved / opened
level_is_dirty = function()
{
    return level_to_json() != global.editor_saved_json;
};

// --- undo / redo ---
// the history is snapshots of the whole level as JSON, kept in globals so a playtest doesn't wipe
// it. history_base is the level as it was after the last change. history_check (run at the top of
// the Step event once the mouse is let go, after any input) spots a change by comparing against it,
// so a whole paint stroke / colour drag / box move is one step. it also keeps the * (dirty) up to date
history_pending = false; // there's been input since the last check

history_reset = function()
{
    global.editor_undo         = [];
    global.editor_redo         = [];
    global.editor_history_base = level_to_json();
    dirty = (global.editor_history_base != global.editor_saved_json);
};

history_check = function()
{
    history_pending = false;
    var _json = level_to_json();
    if (_json != global.editor_history_base)
    {
        array_push(global.editor_undo, global.editor_history_base);
        if (array_length(global.editor_undo) > EDITOR_UNDO_MAX) array_delete(global.editor_undo, 0, 1);
        global.editor_redo         = [];
        global.editor_history_base = _json;
    }
    dirty = (_json != global.editor_saved_json);
};

// puts the level back to snapshot _json (undo / redo). the selection is dropped, since the pieces
// it pointed at may be gone or the level a different size
history_restore = function(_json)
{
    var _layer = global.editor_layer;
    level_from_json(_json);
    level_layer_use(_layer); // loading always starts on MAIN - stay on the layer being edited
    global.editor_history_base = _json;
    sel = array_create(global.editor_cols);
    for (var _cx = 0; _cx < global.editor_cols; _cx++) sel[_cx] = array_create(global.editor_rows, false);
    sel_count    = 0;
    sel_primary  = [-1, -1];
    box_dragging = false;
    list_scroll  = clamp(list_scroll, 0, max(0, array_length(global.editor_groups) - list_rows));
    update_map_layout();
    dirty = (_json != global.editor_saved_json);
};

undo = function()
{
    history_check(); // anything not recorded yet becomes the step being undone
    if (array_length(global.editor_undo) == 0) return;
    array_push(global.editor_redo, global.editor_history_base);
    history_restore(array_pop(global.editor_undo));
};

redo = function()
{
    history_check(); // a change since the last undo clears the redo list
    if (array_length(global.editor_redo) == 0) return;
    array_push(global.editor_undo, global.editor_history_base);
    history_restore(array_pop(global.editor_redo));
};

// --- BUILD mode extras ---

// middle click: makes the piece in the cell the brush - its tab, the piece itself and its colours
eyedrop = function(_cx, _cy)
{
    var _i = -1;
    if (is_start_at(_cx, _cy))
    {
        tab = EDITOR_TAB_INTERACT;
        placing_start = true;
        _i = array_length(interact_palette) - 1;
    }
    else if (is_wall_at(_cx, _cy))
    {
        tab = EDITOR_TAB_WALLS;
        selected = (global.editor_map[_cx][_cy] div sheet_columns) * sheet_columns;
        for (var i = 0; i < array_length(palette); i++) if (palette[i].tile == selected) _i = i;
    }
    else if (is_interact_at(_cx, _cy))
    {
        tab = EDITOR_TAB_INTERACT;
        placing_start = false;
        interact_pick  = global.editor_interact[_cx][_cy];
        _i = interact_pick;
    }
    else if (is_deco_at(_cx, _cy))
    {
        tab = EDITOR_TAB_DECO;
        placing_text = false;
        deco_pick = global.editor_deco[_cx][_cy];
        _i = deco_pick;
    }
    else if (is_text_at(_cx, _cy))
    {
        tab = EDITOR_TAB_DECO;
        placing_text = true;
        _i = array_length(deco_palette) - 1;
    }
    else return;

    if (!is_start_at(_cx, _cy)) global.editor_colors = copy_colors(cell_colors_at(_cx, _cy));
    if (_i >= 0) palette_page = _i div slots_per_page;
};

// deletes every selected piece (Delete / Backspace in EDIT mode)
delete_selection = function()
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (sel[_cx][_cy]) erase_cell(_cx, _cy);
        }
    }
    select_clear();
};

// the level was just swapped for another one (opened, imported or new): start the selection,
// group list and scrolling over
level_swapped = function()
{
    sel = array_create(global.editor_cols);
    for (var _cx = 0; _cx < global.editor_cols; _cx++) sel[_cx] = array_create(global.editor_rows, false);
    sel_count    = 0;
    sel_primary  = [-1, -1];
    box_dragging = false;
    rename_group = -1;
    list_scroll  = 0;
    scroll_x     = 0;
    scroll_y     = 0;
    update_map_layout();
    history_reset(); // undo doesn't reach back into the previous level
};

// SAVE: as the level's name in the saved levels list
save_level = function()
{
    var _json = level_to_json();
    if (!level_save_named(global.editor_level_name)) { show_message_text("Couldn't save the level"); return; }
    global.editor_saved_json = _json;
    dirty = false;
    show_message_text("Saved " + global.editor_level_name);
};

// EXPORT: a level file wherever the player picks
export_level = function()
{
    var _path = get_save_filename(EDITOR_FILE_FILTER, global.editor_level_name + ".json");
    if (_path == "") return; // cancelled
    show_message_text(level_save_file(_path) ? "Exported to " + filename_name(_path) : "Couldn't write " + filename_name(_path));
};

// IMPORT: replaces the level with a level file the player picks (left alone if it can't be read).
// it's named after the file, and isn't in the saved list until it's SAVEd
import_level = function()
{
    var _path = get_open_filename(EDITOR_FILE_FILTER, "");
    if (_path == "") return; // cancelled
    var _error = level_load_file(_path);
    if (_error != "") { show_message_text("Couldn't import: " + _error); return; }

    var _name = level_clean_name(filename_change_ext(filename_name(_path), ""));
    global.editor_level_name = (_name == "") ? level_free_name() : _name;
    global.editor_saved_json = ""; // not saved yet
    level_swapped();
    show_message_text("Imported " + filename_name(_path) + " - SAVE to add it to LEVELS");
};

// --- the LEVELS popup ---
levels_open = function()
{
    lv_open    = true;
    lv_names   = level_list();
    lv_scroll  = 0;
    lv_confirm = "";
    lv_rename  = "";
    box_dragging    = false;
    dragging_picker = -1;
};

// opens saved level _name (or a new empty level if _name is "<new>"). with unsaved changes it only
// asks the first time: a second click on the same row within EDITOR_LIST_CONFIRM_MS goes ahead
levels_pick = function(_name)
{
    var _confirmed = (lv_confirm == _name && lv_confirm_kind == "discard" && current_time - lv_confirm_time < EDITOR_LIST_CONFIRM_MS);
    if (!_confirmed && level_is_dirty())
    {
        lv_confirm      = _name;
        lv_confirm_kind = "discard";
        lv_confirm_time = current_time;
        show_message_text("Unsaved changes - click again to lose them");
        return;
    }
    lv_confirm = "";

    if (_name == "<new>")
    {
        level_new();
        global.editor_level_name = level_free_name();
        global.editor_saved_json = level_to_json();
        show_message_text("New level: " + global.editor_level_name);
    }
    else
    {
        var _error = level_load_file(level_path(_name));
        if (_error != "") { show_message_text("Couldn't open " + _name + ": " + _error); return; }
        global.editor_level_name = _name;
        global.editor_saved_json = level_to_json();
        level_set_last(_name);
        show_message_text("Opened " + _name);
    }
    level_swapped();
    lv_open = false;
};

// the row's delete button: the first click turns it into "SURE?", the second deletes the file.
// the level stays open in the editor if it's the current one, it's just not saved any more
levels_delete = function(_name)
{
    if (!(lv_confirm == _name && lv_confirm_kind == "delete" && current_time - lv_confirm_time < EDITOR_LIST_CONFIRM_MS))
    {
        lv_confirm      = _name;
        lv_confirm_kind = "delete";
        lv_confirm_time = current_time;
        return;
    }
    lv_confirm = "";
    file_delete(level_path(_name));
    if (_name == global.editor_level_name) { global.editor_saved_json = ""; dirty = true; }
    if (level_get_last() == _name) level_set_last("");
    lv_names  = level_list();
    lv_scroll = clamp(lv_scroll, 0, max(0, array_length(lv_names) - lv_rows));
    show_message_text("Deleted " + _name);
};

// finishes renaming lv_rename to what's been typed (keyboard_string)
levels_rename_commit = function()
{
    if (lv_rename == "") return;
    var _old   = lv_rename;
    var _new   = level_clean_name(keyboard_string);
    lv_rename  = "";
    var _error = level_rename_saved(_old, _new);
    if (_error != "") { show_message_text("Couldn't rename: " + _error); return; }
    if (global.editor_level_name == _old) global.editor_level_name = _new;
    lv_names = level_list();
};

// a list row's buttons, for the row at _y: X (delete - wider while it says "SURE?"), and RENAME left of it
levels_delete_rect = function(_name, _y)
{
    var _w = (lv_confirm == _name && lv_confirm_kind == "delete") ? 28 : 12;
    return { x : list_box.x + list_box.w - 6 - _w, y : _y + 1, w : _w, h : lv_row_h - 2 };
};

levels_rename_rect = function(_name, _y)
{
    var _del = levels_delete_rect(_name, _y);
    return { x : _del.x - 34, y : _y + 1, w : 30, h : lv_row_h - 2 };
};

is_interact_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= global.editor_cols || _cy >= global.editor_rows) return false;
    return (global.editor_interact[_cx][_cy] >= 0);
};

// anything (wall or interactable) in the cell
is_filled_at = function(_cx, _cy)
{
    return is_wall_at(_cx, _cy) || is_interact_at(_cx, _cy) || is_deco_at(_cx, _cy) || is_text_at(_cx, _cy);
};

// clockwise: right -> down -> left -> up
rotate_dir = function(_dir)
{
    return (_dir + 3) mod 4;
};

is_deco_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= global.editor_cols || _cy >= global.editor_rows) return false;
    return (global.editor_deco[_cx][_cy] >= 0);
};

is_text_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= global.editor_cols || _cy >= global.editor_rows) return false;
    return is_string(global.editor_text[_cx][_cy]);
};

// --- TEXT pieces: typed straight onto the map ---
// clicking a cell with TEXT picked (or double-clicking a TEXT piece in EDIT mode) starts typing
// there: text_edit is [cx, cy] while typing, -1 otherwise, and what's typed is keyboard_string.
// ENTER or a click puts it down, ESC cancels. nothing changes until then, so undo sees one step
text_edit       = -1;
text_last_click = [-1, -1]; // for spotting double-clicks on a TEXT piece in EDIT mode
text_last_time  = 0;

text_begin = function(_cx, _cy)
{
    text_edit       = [_cx, _cy];
    keyboard_string = is_text_at(_cx, _cy) ? global.editor_text[_cx][_cy] : "";
    box_dragging    = false;
};

// puts down what's been typed. empty text removes the piece (or places nothing)
text_commit = function()
{
    if (!is_array(text_edit)) return;
    var _cx   = text_edit[0];
    var _cy   = text_edit[1];
    var _text = string_trim(keyboard_string);
    text_edit = -1;

    if (_text == "")
    {
        if (is_text_at(_cx, _cy)) erase_cell(_cx, _cy);
        return;
    }
    if (!is_text_at(_cx, _cy)) prepare_cell(_cx, _cy, false); // replaces whatever was there, brush colours
    global.editor_text[_cx][_cy] = _text;
};

// clears whatever is in the cell, START tile included (re-tiling neighbours if it was a wall)
erase_cell = function(_cx, _cy)
{
    if (is_start_at(_cx, _cy)) global.editor_start = -1;
    if (is_wall_at(_cx, _cy)) { set_wall(_cx, _cy, -1); return; }
    if (!is_filled_at(_cx, _cy)) return;

    global.editor_interact[_cx][_cy]    = -1;
    global.editor_deco[_cx][_cy]        = -1;
    global.editor_text[_cx][_cy]        = -1;
    global.editor_cell_group[_cx][_cy]  = -1;
    global.editor_cell_colors[_cx][_cy] = -1;
    select_cell_remove(_cx, _cy);
};

// makes the cell ready for a new conveyor / decoration: if _same_kind is already there it's being
// swapped in place (turned, or a different decoration) and keeps its colours, group and selection.
// otherwise whatever's there is cleared and the new piece starts as an individual in the brush colours
prepare_cell = function(_cx, _cy, _same_kind)
{
    if (_same_kind) return;
    erase_cell(_cx, _cy);
    global.editor_cell_group[_cx][_cy]  = -1;
    global.editor_cell_colors[_cx][_cy] = copy_colors(global.editor_colors);
};

// places interact piece _piece (a conveyor direction, a spike, door, key or crate), replacing
// whatever is in the cell. swapping one interact piece for another keeps its colours
set_interact = function(_cx, _cy, _piece)
{
    if (global.editor_interact[_cx][_cy] == _piece) return;
    prepare_cell(_cx, _cy, is_interact_at(_cx, _cy));
    global.editor_interact[_cx][_cy] = _piece;
};

// places decoration _deco (index into EDITOR_DECO_TILES), replacing whatever is in the cell
set_deco = function(_cx, _cy, _deco)
{
    if (global.editor_deco[_cx][_cy] == _deco) return;
    prepare_cell(_cx, _cy, is_deco_at(_cx, _cy));
    global.editor_deco[_cx][_cy] = _deco;
};

// R in SELECT mode: turns every selected conveyor clockwise (walls are left alone)
rotate_selection = function()
{
    for (var _cx = 0; _cx < global.editor_cols; _cx++)
    {
        for (var _cy = 0; _cy < global.editor_rows; _cy++)
        {
            if (sel[_cx][_cy] && level_is_conveyor(global.editor_interact[_cx][_cy])) global.editor_interact[_cx][_cy] = rotate_dir(global.editor_interact[_cx][_cy]);
        }
    }
};

is_wall_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= global.editor_cols || _cy >= global.editor_rows) return false;
    if (is_border_cell(_cx, _cy)) return false;
    return (global.editor_map[_cx][_cy] >= 0);
};

// re-picks the auto-tiled piece for one wall cell from its neighbours (see the table in scr_config.gml).
// keeps the cell's wall style (its row), only changes the column. does nothing to empty cells
autotile_cell = function(_cx, _cy)
{
    if (!is_wall_at(_cx, _cy)) return;

    var _mask = is_wall_at(_cx + 1, _cy)
              | (is_wall_at(_cx, _cy - 1) << 1)
              | (is_wall_at(_cx - 1, _cy) << 2)
              | (is_wall_at(_cx, _cy + 1) << 3);

    var _row = global.editor_map[_cx][_cy] div sheet_columns;
    global.editor_map[_cx][_cy] = _row * sheet_columns + _mask;
};

// places (_tile >= 0, any piece of the wall style to use) or erases (-1) a wall, then re-tiles it
// and its 4 neighbours, since each of them may have just gained or lost a connection
set_wall = function(_cx, _cy, _tile)
{
    var _old = global.editor_map[_cx][_cy];
    var _new = (_tile < 0) ? -1 : (_tile div sheet_columns) * sheet_columns;

    // already this style (or already empty)? nothing changes, so skip the re-tiling while click-dragging
    if (_new < 0 ? (_old < 0) : (_old >= 0 && _old div sheet_columns == _new div sheet_columns)) return;

    global.editor_map[_cx][_cy] = _new;
    if (_new >= 0)
    {
        // a wall replaces a conveyor / decoration / text / the START tile
        global.editor_interact[_cx][_cy] = -1;
        global.editor_deco[_cx][_cy]     = -1;
        global.editor_text[_cx][_cy]     = -1;
        if (is_start_at(_cx, _cy)) global.editor_start = -1;
    }

    // a new wall (or a restyled one) is its own individual with the brush colours
    global.editor_cell_group[_cx][_cy]  = -1;
    global.editor_cell_colors[_cx][_cy] = (_new < 0) ? -1 : copy_colors(global.editor_colors);
    if (_new < 0) select_cell_remove(_cx, _cy);

    autotile_cell(_cx, _cy);
    autotile_cell(_cx - 1, _cy);
    autotile_cell(_cx + 1, _cy);
    autotile_cell(_cx, _cy - 1);
    autotile_cell(_cx, _cy + 1);
};

// undo history: kept across playtests, started fresh the first time in the editor this session
if (!variable_global_exists("editor_undo")) history_reset();
else dirty = (global.editor_history_base != global.editor_saved_json);
