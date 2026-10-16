// --- level editor ---
// left side: the map, scrolls vertically. right side: the palette (WALLS / INTERACT / DECO tabs, Q / E
// to cycle), the mode buttons,
// then the colour picker (click a swatch, drag its R/G/B sliders - the tiles are recoloured by
// sh_tile_recolor). mouse wheel / W S (or the arrow keys) scrolls, Z switches mode, ESC goes back to the menu.
// PLAY (or P) plays the level in rm_playtest from the START tile (INTERACT tab), ESC there comes back.
//
// a cell holds one piece - a wall, an interactable (conveyor belt or the START tile) or a decoration - or nothing.
// placing a piece replaces whatever was there.
// every piece has its own outline/base 1/base 2/base 3 colours - one set for each of the 4 beats
// of the measure, which the playtest swaps between on the beat. the BEAT buttons next to the
// colour swatches pick which beat's colours the picker edits (and the map shows); ALL edits every
// beat at once. two modes:
//   PLACE  - left mouse paints whatever the open palette tab has picked, right mouse (or
//            ctrl + left, the macOS trackpad right-click) erases.
//            new pieces get the picker's colours. R rotates the conveyor brush
//   SELECT - (as below, for walls and conveyors alike). R rotates the selected conveyors
//            left click / drag a box to select walls (shift adds to the selection), right click
//            clears it. WASD moves the selected walls one cell (only if every one of them lands on
//            an empty cell or a cell another selected wall is leaving). the picker then edits the selected walls' colours. the group list at the
//            bottom of the panel works like "save to playlist": tick a group to move the selection
//            into it, untick to take it back out, "+ New group" makes one. double-click a group's
//            name to rename it. grouped walls share one set of colours (clicking any member selects
//            the whole group). UNGROUP turns the selection back into individuals.
// see the EDITOR_* macros in scr_config.gml.

// disable bilinear filtering so pixel art stays crisp when the viewport is scaled
gpu_set_texfilter(false);

// same as o_music: GUI layer matches the game view so it scales to the window the same way.
// rm_editor's view is 400x225 so there's room for the palette next to the 256px wide map
display_set_gui_size(camera_get_view_width(view_camera[0]), camera_get_view_height(view_camera[0]));

// tiles are stored as an index into the sheet: (row - 1) * sheet_columns + (column - 1), or -1 for empty.
// for walls that index is the auto-tiled piece, so the row says which wall style it is
sheet_columns = sprite_get_width(EDITOR_TILESET) div EDITOR_TILE_SIZE;

// the map lives in a global so it survives leaving the editor and coming back (for this session only)
if (!variable_global_exists("editor_map"))
{
    global.editor_map = array_create(EDITOR_MAP_COLUMNS);
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        global.editor_map[_cx] = array_create(EDITOR_MAP_ROWS, -1);
    }
}

// interactables layer: conveyor direction (0 right, 1 up, 2 left, 3 down) per cell, or -1
if (!variable_global_exists("editor_interact"))
{
    global.editor_interact = array_create(EDITOR_MAP_COLUMNS);
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        global.editor_interact[_cx] = array_create(EDITOR_MAP_ROWS, -1);
    }
}

// decorations layer: index into EDITOR_DECO_TILES per cell, or -1
if (!variable_global_exists("editor_deco"))
{
    global.editor_deco = array_create(EDITOR_MAP_COLUMNS);
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        global.editor_deco[_cx] = array_create(EDITOR_MAP_ROWS, -1);
    }
}

// the START tile: [cx, cy] of the one cell the player spawns on in the playtest, or -1 if not placed
if (!variable_global_exists("editor_start"))
{
    global.editor_start = -1;
}

interact_columns = sprite_get_width(EDITOR_INTERACT_TILESET) div EDITOR_TILE_SIZE;

// which palette tab is open - it's also what PLACE mode paints
tab = EDITOR_TAB_WALLS;

// INTERACT palette: all four conveyor directions side by side, then the START tile (dir -1).
// conveyor_dir is the brush direction, placing_start is true when the START tile is picked instead
conveyor_dir  = 0;
placing_start = false;
interact_palette = [];
for (var _dir = 0; _dir < 4; _dir++)
{
    array_push(interact_palette, { dir : _dir, px : _dir, py : 0 });
}
array_push(interact_palette, { dir : -1, px : 4, py : 0 });

// DECO palette: every tile in EDITOR_DECO_TILES, wrapped every EDITOR_DECO_PALETTE_COLUMNS.
// deco_pick is the brush (an index into EDITOR_DECO_TILES)
deco_list    = EDITOR_DECO_TILES;
deco_pick    = 0;
deco_palette = [];
for (var i = 0; i < array_length(deco_list); i++)
{
    array_push(deco_palette, { deco : i, px : i mod EDITOR_DECO_PALETTE_COLUMNS, py : i div EDITOR_DECO_PALETTE_COLUMNS });
}

// palette: one entry per wall style, shown as its standalone piece (column 1). since walls
// auto-tile, picking a style is all the player needs to do - the column gets worked out per cell
palette = [];
var _wall_rows = EDITOR_WALL_TILE_ROWS;

for (var i = 0; i < array_length(_wall_rows); i++)
{
    array_push(palette, {
        tile : (_wall_rows[i] - 1) * sheet_columns,
        px   : i,
        py   : 0,
    });
}

// colours are colour sets: one [outline, base 1, base 2, base 3] per beat (see scr_level.gml).
// all of this is kept for the session like the map:
//   editor_colors      - the brush: what newly placed walls start with (edited in PLACE mode)
//   editor_cell_colors - each wall's own colours, or -1 for empty cells
//   editor_cell_group  - index into editor_groups if the wall is in a group, else -1. a grouped
//                        wall uses its group's colours instead of its own
//   editor_groups      - one { name, colors } struct per group
if (!variable_global_exists("editor_colors"))
{
    global.editor_colors = level_default_colors();
}
if (!variable_global_exists("editor_cell_colors"))
{
    global.editor_cell_colors = array_create(EDITOR_MAP_COLUMNS);
    global.editor_cell_group  = array_create(EDITOR_MAP_COLUMNS);
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        global.editor_cell_colors[_cx] = array_create(EDITOR_MAP_ROWS, -1);
        global.editor_cell_group[_cx]  = array_create(EDITOR_MAP_ROWS, -1);
    }
    global.editor_groups = [];
}

// PLACE or SELECT (see the top of this file)
mode = EDITOR_MODE_PLACE;

// selection (SELECT mode): sel[cx][cy] is true for selected walls. sel_primary is the wall whose
// colours the picker shows when several are selected
sel = array_create(EDITOR_MAP_COLUMNS);
for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++) sel[_cx] = array_create(EDITOR_MAP_ROWS, false);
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
scroll_y = variable_global_exists("editor_scroll_y") ? global.editor_scroll_y : 0; // kept across playtests

// a short message shown at the bottom of the map (e.g. PLAY with no START tile)
message      = "";
message_time = 0;

// screen layout (GUI px)
map_width     = EDITOR_MAP_COLUMNS * EDITOR_TILE_SIZE;
map_height    = EDITOR_MAP_ROWS * EDITOR_TILE_SIZE;
palette_x     = map_width + 8;
palette_y     = 12;
panel_right   = display_get_gui_width() - 6; // right edge of the panel's contents

// tab buttons, above the palette
tab_spacing     = 40;

// mode buttons, under the palette (text buttons, see button_hit)
mode_y          = palette_y + EDITOR_PALETTE_ROWS * EDITOR_TILE_SIZE + 4;
button_spacing  = 40;
play_x          = panel_right - string_width("PLAY") * EDITOR_UI_TEXT_SCALE; // PLAY, right-aligned on the same row

// colour picker, under those
swatch_y        = mode_y + 14;
swatch_size     = 10;
swatch_spacing  = 16;
selected_color  = 0;  // which colour slot (outline / base 1-3) the sliders are editing
edit_beat       = -1; // which beat's colours the picker edits (0-based), or -1 for ALL of them
beats_x         = palette_x + 70; // BEAT buttons (ALL 1 2 3 4), right of the swatches
beats_spacing   = 10;
slider_x        = palette_x + 8;
slider_y        = swatch_y + 24; // R, then G and B below it
slider_spacing  = 9;
slider_width    = 100;
slider_height   = 5;
dragging_slider = -1;  // 0/1/2 = R/G/B while the mouse is held on one
reset_y         = slider_y + 26;

// group list (SELECT mode), fills the rest of the panel: one row per group, then "+ New group"
groups_y        = reset_y + 12; // "GROUPS" header + UNGROUP button
list_y          = groups_y + 10; // first group row
list_row_h      = 10;
list_rows       = (display_get_gui_height() - list_y - list_row_h - 2) div list_row_h; // group rows visible at once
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
draw_conveyor   = level_draw_conveyor;

copy_colors = level_copy_colors;

// the beat the map and picker show: the one being edited, or beat 1 while editing ALL
view_beat = function()
{
    return max(edit_beat, 0);
};

// x of BEAT button _i: 0 is ALL, 1..BEATS_PER_MEASURE are the beats
beat_button_x = function(_i)
{
    return (_i == 0) ? beats_x : beats_x + 8 + _i * beats_spacing;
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

    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++) sel[_cx][_cy] = false;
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
        for (var _x = 0; _x < EDITOR_MAP_COLUMNS && sel_primary[0] < 0; _x++)
        {
            for (var _y = 0; _y < EDITOR_MAP_ROWS; _y++)
            {
                if (sel[_x][_y]) { sel_primary = [_x, _y]; break; }
            }
        }
    }
};

select_group = function(_group)
{
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
        {
            if (!sel[_cx][_cy]) continue;

            var _tx = _cx + _dx;
            var _ty = _cy + _dy;
            if (_tx < 0 || _ty < 0 || _tx >= EDITOR_MAP_COLUMNS || _ty >= EDITOR_MAP_ROWS) return false;
            if (is_border_cell(_tx, _ty)) return false;
            if (is_filled_at(_tx, _ty) && !sel[_tx][_ty]) return false;
            if (is_start_at(_tx, _ty)) return false;

            array_push(_moving, {
                x      : _cx,
                y      : _cy,
                tile   : global.editor_map[_cx][_cy],
                dir    : global.editor_interact[_cx][_cy],
                deco   : global.editor_deco[_cx][_cy],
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
        global.editor_cell_colors[_tx][_ty] = _m.colors;
        global.editor_cell_group[_tx][_ty]  = _m.group;
        sel[_tx][_ty] = true;
    }
    sel_primary = [sel_primary[0] + _dx, sel_primary[1] + _dy];

    // connections changed both where the walls left and where they landed - just re-tile everything
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++) autotile_cell(_cx, _cy);
    }
    return true;
};

// how much of the selection is in _group: 0 = none of it, 1 = some, 2 = all (the checkbox state)
group_membership = function(_group)
{
    var _in = 0;
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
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

// true if the mouse is over a text button drawn with ui_text at (_x, _y)
button_hit = function(_mx, _my, _x, _y, _text)
{
    return point_in_rectangle(_mx, _my, _x, _y,
        _x + string_width(_text) * EDITOR_UI_TEXT_SCALE, _y + string_height(_text) * EDITOR_UI_TEXT_SCALE);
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

is_start_at = function(_cx, _cy)
{
    return is_array(global.editor_start) && global.editor_start[0] == _cx && global.editor_start[1] == _cy;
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
    global.editor_scroll_y = scroll_y;
    room_goto(rm_playtest);
    return true;
};

is_conveyor_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= EDITOR_MAP_COLUMNS || _cy >= EDITOR_MAP_ROWS) return false;
    return (global.editor_interact[_cx][_cy] >= 0);
};

// anything (wall or interactable) in the cell
is_filled_at = function(_cx, _cy)
{
    return is_wall_at(_cx, _cy) || is_conveyor_at(_cx, _cy) || is_deco_at(_cx, _cy);
};

// clockwise: right -> down -> left -> up
rotate_dir = function(_dir)
{
    return (_dir + 3) mod 4;
};

is_deco_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= EDITOR_MAP_COLUMNS || _cy >= EDITOR_MAP_ROWS) return false;
    return (global.editor_deco[_cx][_cy] >= 0);
};

// clears whatever is in the cell, START tile included (re-tiling neighbours if it was a wall)
erase_cell = function(_cx, _cy)
{
    if (is_start_at(_cx, _cy)) global.editor_start = -1;
    if (is_wall_at(_cx, _cy)) { set_wall(_cx, _cy, -1); return; }
    if (!is_filled_at(_cx, _cy)) return;

    global.editor_interact[_cx][_cy]    = -1;
    global.editor_deco[_cx][_cy]        = -1;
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

// places a conveyor facing _dir, replacing whatever is in the cell
set_conveyor = function(_cx, _cy, _dir)
{
    if (global.editor_interact[_cx][_cy] == _dir) return;
    prepare_cell(_cx, _cy, is_conveyor_at(_cx, _cy));
    global.editor_interact[_cx][_cy] = _dir;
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
    for (var _cx = 0; _cx < EDITOR_MAP_COLUMNS; _cx++)
    {
        for (var _cy = 0; _cy < EDITOR_MAP_ROWS; _cy++)
        {
            if (sel[_cx][_cy] && is_conveyor_at(_cx, _cy)) global.editor_interact[_cx][_cy] = rotate_dir(global.editor_interact[_cx][_cy]);
        }
    }
};

is_wall_at = function(_cx, _cy)
{
    if (_cx < 0 || _cy < 0 || _cx >= EDITOR_MAP_COLUMNS || _cy >= EDITOR_MAP_ROWS) return false;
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
        // a wall replaces a conveyor / decoration / the START tile
        global.editor_interact[_cx][_cy] = -1;
        global.editor_deco[_cx][_cy]     = -1;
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
