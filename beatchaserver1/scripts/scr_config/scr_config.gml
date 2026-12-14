#macro GRID_SIZE 16

// --- shared tileset geometry (TileSet1) - used by anything that reads tiles straight out of
// the tileset image by row/column, like scr_brick_cycle.gml, o_player and o_player_trail.
// if the source sprite ever gets renamed in the IDE (TileSet1's "spriteId"), only this needs
// updating, instead of hunting through every draw_sprite_part call.
#macro TILESET_SPRITE YAY       // the sprite TileSet1 is built from - keep in sync with its spriteId
#macro TILESET_COLUMNS  16 // out_columns on TileSet1 - tiles per row in the image
#macro TILESET_TILE_SIZE 16 // tileWidth/tileHeight on TileSet1

// --- "tiles" wall layer beat pulse (see scr_tiles_pulse.gml) ---
// the tiles room layer flashes a light white glow synced to the music. tweak these to change the feel:
#macro WALL_PULSE_ENABLED settings_flashes() // master on/off switch - the FLASHES setting (see scr_profile.gml)
#macro WALL_PULSE_EVERY_OTHER_BEAT false // false = pulse on every beat, true = only every 2nd beat
#macro WALL_PULSE_STRENGTH 2       // 0..1, how bright the flash is at the instant the beat lands
#macro WALL_PULSE_DECAY 6             // higher = the flash fades out faster after the beat lands

// --- brick tile beat-cycle (bricks1 -> bricks2 -> bricks3 -> bricks1, see scr_brick_cycle.gml) ---
// bricks1/2/3 are 3 palette-swapped copies of the same tile art sitting side by side in the
// TileSet1 image (YAY.yy), each 2 rows tall (top row + bottom row) x 15 columns wide. only the
// bricks1 copy is actually painted into the room's "tiles" layer; the other two just sit there
// as unused source art until this script swaps a cell's tile index to point at them.
// row/column numbers below are 1-based, same as the Tileset editor's ruler.
#macro BRICK_CYCLE_ENABLED true
#macro BRICK_COL_MIN 2                       // first column (1-based) that has brick art
#macro BRICK_COL_MAX 16                      // last column (1-based) that has brick art
#macro BRICK_ROW_SETS [[1, 2], [7, 8], [9, 10]] // [top row, bottom row] per set, in cycle order

// --- player trail / afterimage (see o_player_trail) ---
// leaves a copy of the tile art at row TRAIL_TILE_ROW, columns TRAIL_TILE_COL_START..
// TRAIL_TILE_COL_END in the cell the player just stepped out of, snapped to the grid like
// everything else. it scales down smoothly on its own (not by swapping frames) over its
// lifetime, AND separately flips between those tile frames on its own clock (TRAIL_FRAME_
// INTERVAL seconds apart) instead of on the song's beat -- so the flicker reads as independent
// of the 4/4 tempo. every beat, every trail piece alive also bounces back away from the
// direction it was left in, together, in sync with the music, using the same elastic ease the
// player itself moves with -- not just whichever one is newest.
#macro TRAIL_ENABLED true
#macro TRAIL_TILE_ROW 3         // 1-based row in the tileset holding the trail art
#macro TRAIL_TILE_COL_START 7   // first frame's column (1-based)
#macro TRAIL_TILE_COL_END   10   // last frame's column (1-based)
#macro TRAIL_FRAME_INTERVAL 0.45 // seconds between frame flips - independent of the beat/tempo
#macro TRAIL_DEPTH_OFFSET 1    // added to -y so the trail always draws behind the player
#macro TRAIL_PUSHBACK_DISTANCE (GRID_SIZE * 0.5) // full recoil distance - starts at 0 and ramps up to this smoothly over the trail's life
#macro TRAIL_LIFETIME_BEATS 3  // how many beats it survives before disappearing
#macro TRAIL_MIN_SCALE 0.4    // size (0..1 of the tile) right before it disappears

// --- player animated sprite (drawn straight from the tileset, see o_player) ---
// row PLAYER_TILE_ROW holds 4 facing directions, PLAYER_ANIM_FRAME_COUNT columns each. which
// direction shows follows the same dir_x/dir_y heading used for the arrow indicator. the walk
// cycle is driven directly by global.beat_progress (0..1 through the current beat) rather than
// a real-time clock, so it's always exactly in sync with the music: the instant a new beat
// starts, it snaps through frames 2, 3, 4 (fast), then holds on frame 1 for the rest of the
// beat until the next one lands. PLAYER_ANIM_SEQUENCE is the frame order (0-based, so frame
// "2" = index 1), and PLAYER_ANIM_SEQUENCE_FRACTIONS is how much of the beat each of those
// steps takes, in the same order -- both must be the same length and add up to 1.
#macro PLAYER_TILE_ROW 11
#macro PLAYER_ANIM_FRAME_COUNT 4 // columns per facing direction
#macro PLAYER_ANIM_SEQUENCE [1, 2, 3, 0]                     // play order: frame 2, 3, 4, then 1
#macro PLAYER_ANIM_SEQUENCE_FRACTIONS [0.15, 0.15, 0.15, 0.55] // frame 2/3/4 flash fast, frame 1 holds
#macro PLAYER_COL_RIGHT 1        // first column (1-based) of the "facing right" frames
#macro PLAYER_COL_DOWN  5        // first column (1-based) of the "facing down" frames
#macro PLAYER_COL_LEFT  9        // first column (1-based) of the "facing left" frames
#macro PLAYER_COL_UP    13       // first column (1-based) of the "facing up" frames

// --- "1 2 3 4" beat counter HUD (see o_music's Draw GUI event) ---
// pinned to the top-left of the screen. reads its sprites straight from the tileset: row
// BEAT_HUD_TILE_ROW, columns BEAT_HUD_COL_FIRST.. hold the numbers 1..BEATS_PER_MEASURE, and
// BEAT_HUD_COL_EMPTY is the blank placeholder shown for every beat that isn't the current one.
// the current beat's number pops to (1 + BEAT_HUD_PULSE)x size the instant the beat lands and
// shrinks back to normal by the time the next beat arrives. all rows/columns are 1-based.
#macro BEAT_HUD_TILE_ROW 5
#macro BEAT_HUD_COL_FIRST 8      // column of the "1" sprite; 2, 3, 4 follow to its right
#macro BEAT_HUD_COL_EMPTY 12     // blank sprite for beats that aren't current
#macro BEAT_HUD_MARGIN 4         // px from the top-left screen corner
#macro BEAT_HUD_SPACING 18       // px between slot centres
#macro BEAT_HUD_PULSE 0.35       // extra size at the peak (0.35 = 135% of normal)
#macro BEAT_HUD_PULSE_CURVE 1.3    // 1 = shrink evenly across the beat, higher = shrink faster then settle

// --- conveyor belts (see o_conveyor and o_conveyor_right/up/left/down) ---
// place one of the 4 direction objects in the room, snapped to the 16px grid. every beat, a
// player standing on a belt is carried one cell in that belt's direction first, and THEN takes
// its own step from wherever that landed it - so belt + heading = 2 cells in one beat (a wall
// blocking one of the two steps only skips that step). the belt art comes straight
// from the tileset: one column per direction, and the rows are the animation frames. the
// animation runs on a real-time clock of its own, not the beat. all rows/columns are 1-based.
#macro CONVEYOR_TILE_ROW 5            // first animation row; the frames run down from here
#macro CONVEYOR_FRAME_COUNT 2         // rows in the animation (5 and 6)
#macro CONVEYOR_FRAME_INTERVAL 0.2    // seconds between frame flips - independent of the beat/tempo
#macro CONVEYOR_COL_RIGHT 13
#macro CONVEYOR_COL_UP    14
#macro CONVEYOR_COL_LEFT  15
#macro CONVEYOR_COL_DOWN  16

// --- keys and doors (see o_key and o_door) ---
// walk onto a key to pick it up (o_player.keys goes up by 1). a door blocks you like a wall until
// you try to step into it while holding a key: that uses one key up, the door disappears and you
// walk through in the same step. art comes straight from the tileset, rows/columns are 1-based.
#macro KEY_TILE_ROW  4
#macro KEY_TILE_COL  12
#macro DOOR_TILE_ROW 4
#macro DOOR_TILE_COL 11

// --- pushable boxes (see o_box) ---
// a sokoban-style crate: walking into one shoves it one cell further in the same direction,
// on the same beat as the step that pushed it. it stops dead (and so does the player pushing
// it) if that cell is a wall (o_hitbox), another box, or a door. art comes straight from the
// tileset, 1-based.
#macro BOX_TILE_ROW 13
#macro BOX_TILE_COL 2

// returns the o_box instance whose LOGICAL cell (move_to_x/move_to_y) is at (_cell_x, _cell_y),
// or noone. a box is the only tile object here whose x/y keep animating between beats (the
// elastic slide), so checking it with instance_position - which tests the live, mid-ease sprite
// position - can miss it depending on exactly how far that beat's slide has rendered. checking
// the logical cell instead makes push detection exact regardless of animation timing (this is
// what caused the player to walk through a box after one push on HTML5, where frame timing
// differs from other platforms)
function box_at(_cell_x, _cell_y)
{
    var _result = noone;
    with (o_box)
    {
        if (move_to_x == _cell_x && move_to_y == _cell_y)
        {
            _result = id;
            break;
        }
    }
    return _result;
}

// --- checkpoints (see o_checkpoint) ---
// walking onto a checkpoint makes it the player's respawn point. dying to a spike (see the SPIKES
// section below) sends the player back to the last checkpoint touched, or to where the room
// started them if none has been touched yet. art comes straight from the tileset, 1-based.
#macro CHECKPOINT_TILE_ROW 4
#macro CHECKPOINT_TILE_COL 13        // idle art, bobs up and down
#macro CHECKPOINT_ACTIVE_TILE_COL 14 // art once picked up - sits still

// --- spikes (see o_spike) ---
// a spike is deadly while it's up, which is beats 1 & 3 of every measure (the same beats o_spike
// swaps to spr_spike_up on). landing on a cell with a raised spike - or standing on one as it
// rises - sends the player back to their checkpoint.
function spike_is_up()
{
    return (global.beat_in_measure mod 2 == 1);
}

// true if there's a raised spike on the grid cell whose top-left corner is (_cell_x, _cell_y)
function spike_up_at(_cell_x, _cell_y)
{
    if (!spike_is_up()) return false;
    return (instance_position(_cell_x + GRID_SIZE / 2, _cell_y + GRID_SIZE / 2, o_spike) != noone);
}

// --- death transition (see o_transition) ---
// dying to a spike wipes spr_transition across the screen from left to right, on top of everything
// (including the beat HUD). it moves in whole GRID_SIZE steps, and runs on a real-time clock of its
// own, not the beat.
#macro TRANSITION_DURATION 1.2   // seconds for the sprite to travel fully off the left to fully off the right
#macro TRANSITION_DEPTH -10000   // GUI draw depth - lower than anything else so it's always on top

// --- level finish (see o_goal, o_level_complete) ---
// TEMP: o_goal uses its own placeholder sprite (spr_goal, a checkered flag) instead of tileset art.
// stepping onto it ends the level: the player stops, and o_level_complete pops a banner over
// everything. ENTER / SPACE / ESC then leaves the level the same way ESC does mid-level (level_exit).
#macro LEVEL_COMPLETE_POP_TIME 0.25 // seconds for the banner to grow in
#macro LEVEL_COMPLETE_DEPTH (TRANSITION_DEPTH + 1) // just under the death wipe

// leaves the current level: back to the editor from a playtest, otherwise back to the level select
// world (standing on the level's node again, see o_world_player).
// o_music isn't persistent but its sound keeps playing across rooms, so stop it here
function level_exit()
{
    audio_stop_sound(snd_music);
    if (room == rm_playtest) { room_goto(rm_editor); return; }
    global.world_returning = true;
    room_goto(rm_world);
}

// --- pickup bobbing (o_key and o_checkpoint) ---
// keys and checkpoints float up and down on a real-time clock of their own, not the beat.
// the offset is rounded to whole pixels so the pixel art doesn't shimmer.
#macro PICKUP_BOB_HEIGHT 2   // px each way from the resting position
#macro PICKUP_BOB_PERIOD 1.2 // seconds per full up-and-down cycle

// returns the y offset to draw a bobbing pickup at. pass something unique to the instance
// (its x/y works) so neighbouring pickups aren't all moving in lockstep
function pickup_bob_offset(_phase_seed)
{
    var _t = (current_time / 1000) / PICKUP_BOB_PERIOD;
    return round(sin((_t + _phase_seed * 0.13) * 2 * pi) * PICKUP_BOB_HEIGHT);
}

// --- vertical camera follow (see o_playercam) ---
// rm_game is exactly as wide as the view (256px), so there only the y scroll matters - but an
// editor level can be resized wider, so the camera follows x too (the view stops at the room's edges).
// each frame the camera glides this fraction of the remaining distance to the player,
// so it never snaps grid-to-grid and never gets stuck if the player is blocked by a wall.
#macro CAMERA_FOLLOW_SPEED 0.2 // 0..1, higher = camera catches up to the player faster

#macro SONG_BPM 100
#macro BEATS_PER_MEASURE 4
// how many measures long the audio file is before it loops back to the start.
// to change the loop length in the future: loop length (seconds) = (60 / SONG_BPM) * BEATS_PER_MEASURE * MEASURES_PER_LOOP,
// so just set MEASURES_PER_LOOP to whatever makes that math come out to your new audio length.
// (100 BPM -> 0.6s/beat -> 2.4s/measure -> 32 measures = 76.8s)
#macro MEASURES_PER_LOOP 32
#macro BEAT_LENGTH (60 / SONG_BPM)
#macro SONG_LOOP_LENGTH (BEAT_LENGTH * BEATS_PER_MEASURE * MEASURES_PER_LOOP)

// t: 0..1 -> overshoots past 1 then settles exactly at 1, so a beat-synced
// lerp using this reads as a snap onto the grid instead of a plain glide
function ease_out_elastic(t)
{
    if (t <= 0) return 0;
    if (t >= 1) return 1;

    var c4    = (2 * pi) / 3;
    var decay = 20; // higher = overshoot dies out faster / more subtle bounce

    return power(2, -decay * t) * sin((t * 10 - 0.75) * c4) + 1;
}

// --- to swap to a no-bounce version that never overshoots the target cell ---
// comment out the ease_out_elastic function above and uncomment this one:
//
// function ease_out_elastic(t)
// {
//     if (t <= 0) return 0;
//     if (t >= 1) return 1;
//
//     var k = 8; // higher = snappier launch / harder stop
//     var raw     = 1 - (1 + k * t) * exp(-k * t);
//     var raw_end = 1 - (1 + k) * exp(-k);
//     return raw / raw_end;
// }

// --- level editor (see o_editor, rm_editor) ---
// paints a level out of 16x16 tiles from EDITOR_TILESET. the outermost ring of cells is the map
// border: it's always filled from row EDITOR_BORDER_TILE_ROW (corners, edges and sides each get their
// own tile, picked by the EDITOR_BORDER_COL_* columns below) and can't be painted over.
// each row in EDITOR_WALL_TILE_ROWS is one wall style the player can paint with (picked from the
// palette on the right). walls auto-tile: which of the row's 16 columns a wall cell uses depends on
// which of its 4 neighbours are also walls. each neighbour adds a bit - right 1, up 2, left 4,
// down 8 - and the column is that sum + 1, so:
//   1 none          5 L            9 D            13 L+D
//   2 R             6 L+R         10 D+R          14 L+R+D
//   3 U             7 U+L         11 U+D          15 U+L+D
//   4 U+R           8 U+L+R       12 U+R+D        16 all four
// walls of either style connect to each other; the border doesn't count as a neighbour.
// all rows/columns are 1-based.
#macro EDITOR_TILESET default_tiles
#macro EDITOR_TILE_SIZE 16
#macro EDITOR_MAP_COLUMNS 16          // default map width in cells, border included (same as rm_game)
#macro EDITOR_MAP_ROWS 30             // default map height in cells, border included (same as rm_game)
#macro EDITOR_MAP_MIN_SIZE 5          // smallest the W / H arrows go (border included)
#macro EDITOR_MAP_MAX_COLUMNS 64
#macro EDITOR_MAP_MAX_ROWS 200
#macro EDITOR_BORDER_TILE_ROW 3
#macro EDITOR_BORDER_COL_TOP_LEFT     1
#macro EDITOR_BORDER_COL_TOP          2 // repeated between the top corners
#macro EDITOR_BORDER_COL_TOP_RIGHT    3
#macro EDITOR_BORDER_COL_BOTTOM_LEFT  4
#macro EDITOR_BORDER_COL_BOTTOM       5 // repeated between the bottom corners
#macro EDITOR_BORDER_COL_BOTTOM_RIGHT 6
#macro EDITOR_BORDER_COL_RIGHT        7 // repeated down the right side
#macro EDITOR_BORDER_COL_LEFT         8 // repeated down the left side
#macro EDITOR_WALL_TILE_ROWS [4, 5]
#macro EDITOR_SCROLL_SPEED 16         // px per mouse wheel notch / per frame holding W/S
#macro EDITOR_PAN_MARGIN 48           // the camera can go past the map's edges, but keeps at least this many px of it on screen
#macro EDITOR_PAN_CLICK_SLOP 3        // px the middle mouse can move and still count as a click (eyedrop) rather than a drag (pan)
#macro EDITOR_MODE_PLACE  0           // editor modes (see o_editor), Z switches between them
#macro EDITOR_MODE_SELECT 1
#macro EDITOR_MODE_COUNT  2
#macro EDITOR_MODE_NAMES  ["BUILD", "EDIT"] // by mode, as the bottom-left buttons show them
#macro EDITOR_DOUBLE_CLICK_MS 400     // max ms between clicks on a group name to start renaming it
#macro EDITOR_GROUP_NAME_MAX  16      // max characters in a group name
#macro EDITOR_UI_TEXT_SCALE  0.5     // size of the editor panel's text (1 = the default font's size)
#macro EDITOR_UI_FG   c_white                     // editor UI colours: black and white for now
#macro EDITOR_UI_BG   c_black
#macro EDITOR_UI_DIM  make_color_rgb(90, 90, 90)  // disabled buttons, empty slots, hints
#macro EDITOR_UI_MID  make_color_rgb(160, 160, 160) // secondary labels
#macro EDITOR_TAB_WALLS    0          // palette tabs (see o_editor), Q / E cycle through them
#macro EDITOR_TAB_INTERACT 1
#macro EDITOR_TAB_DECO     2
#macro EDITOR_TAB_COUNT    3
#macro EDITOR_TAB_NAMES    ["WALLS", "INTERACT", "DECO"]
#macro EDITOR_PALETTE_ROWS 3          // rows of palette slots in the bottom bar (more items go on extra pages)

// --- level editor layers (see o_editor and the layer functions in scr_level.gml) ---
// a level is 3 stacked layers, drawn back to front, each holding one piece per cell. MAIN is the
// gameplay layer: its walls are solid and it's the only one that takes INTERACT pieces and the START
// tile. BACK and FRONT are just looks - walls (no collision), decorations and TEXT - drawn behind
// MAIN, and in front of everything (the player included) in the playtest
#macro EDITOR_LAYER_BACK  0
#macro EDITOR_LAYER_MAIN  1
#macro EDITOR_LAYER_FRONT 2
#macro EDITOR_LAYER_COUNT 3
#macro EDITOR_LAYER_NAMES ["BACK", "MAIN", "FRONT"]
#macro EDITOR_LAYER_DIM_ALPHA 0.3     // while editing BACK or FRONT, the other layers are drawn this faint

// --- level editor interactables (INTERACT tab, see o_editor) ---
// global.editor_interact holds one piece per cell: a conveyor belt (0 right, 1 up, 2 left, 3 down -
// R rotates clockwise, right -> down -> left -> up), or a spike, door, key or crate (the
// EDITOR_PIECE_* values). like walls they use the 4 editor colours, so they can be recoloured,
// selected, grouped and moved the same way. in the playtest each one becomes the game object that
// does the same thing in rm_game (o_conveyor_*, o_spike, o_door, o_key, o_box). the art all comes
// from EDITOR_INTERACT_TILESET, 1-based rows/columns:
//   conveyors - row EDITOR_CONVEYOR_TILE_ROW, one column per direction
//   the rest  - [row, column] below. spikes have a raised and a lowered tile, and show whichever
//               they'd be on the beat being shown (up on beats 1 & 3, see spike_is_up)
#macro EDITOR_INTERACT_TILESET interact_tiles
#macro EDITOR_CONVEYOR_TILE_ROW 5
#macro EDITOR_CONVEYOR_COLS [1, 2, 3, 4] // columns for right, up, left, down
#macro EDITOR_PIECE_SPIKE 4
#macro EDITOR_PIECE_DOOR  5
#macro EDITOR_PIECE_KEY   6
#macro EDITOR_PIECE_CRATE 7
#macro EDITOR_SPIKE_UP_TILE   [3, 5]
#macro EDITOR_SPIKE_DOWN_TILE [4, 5]
#macro EDITOR_DOOR_TILE       [3, 2]
#macro EDITOR_KEY_TILE        [3, 3]
#macro EDITOR_CRATE_TILE      [3, 1]

// --- level editor decorations (DECO tab, see o_editor) ---
// each [row, column] pair is one decoration tile from EDITOR_DECO_TILESET, in palette order. they're recoloured like walls, but only the
// 4 editor colours change - their other colours (the plant's green etc.) stay as drawn. rows 8-11 of
// the sheet (the shrinking shapes) aren't listed - add them here if they're meant to be placeable.
// 1-based rows/columns.
#macro EDITOR_DECO_TILESET deco_tiles
#macro EDITOR_TEXT_SCALE 1   // size of TEXT pieces (the last DECO item): px per pixel-font pixel - keep it a whole number
#macro EDITOR_TEXT_MAX   40  // most characters in one TEXT piece
#macro EDITOR_DECO_TILES [[2, 1], [2, 2], [2, 3], [2, 4], [3, 1], [3, 2], [3, 3], [3, 4], [4, 1], [4, 2], [4, 3], [4, 4], [5, 1], [5, 2], [5, 3], [5, 4], [6, 1]]

// --- level editor colours (see o_editor, sh_tile_recolor) ---
// default_tiles is drawn in exactly these 4 colours. the editor swaps each one for a colour the
// player picks. the 4 source colours are the SRC_* constants in sh_tile_recolor.fsh, and
// EDITOR_DEFAULT_COLORS should list the same ones (in the same order) so the tiles start out unchanged.
// RESET in the editor goes back to EDITOR_DEFAULT_COLORS.
#macro EDITOR_COLOR_COUNT 4
#macro EDITOR_COLOR_NAMES ["OL", "B1", "B2", "B3"] // outline, base 1, base 2, base 3
#macro EDITOR_DEFAULT_COLORS [make_color_rgb(255, 255, 255), make_color_rgb(155, 173, 183), make_color_rgb(34, 32, 52), make_color_rgb(0, 0, 0)]

// --- level editor START tile and playtest (INTERACT tab / PLAY button, see o_editor, o_playtest) ---
// the START tile marks where the player spawns when the level is played from the editor. there's
// only ever one: placing it somewhere else moves it. it's drawn with the player's facing-down
// frame from the game tileset (not recoloured). PLAY (or P) needs one placed. 1-based rows/columns.
#macro EDITOR_START_TILESET  TILESET_SPRITE
#macro EDITOR_START_TILE_ROW PLAYER_TILE_ROW
#macro EDITOR_START_TILE_COL PLAYER_COL_DOWN
#macro EDITOR_MESSAGE_MS     2000     // how long a panel message (like "place a START tile") stays up

// --- main menu (see o_menu, o_menu_button, rm_menu) ---
// the buttons are o_btn_* objects placed straight into rm_menu (and BACK into the filler page
// rooms rm_online, rm_account, rm_settings and rm_achievements). their spr_btn_* sprites are
// cut out of the ui_sprites sheet - if the sheet changes, those need re-cutting.
#macro MENU_MARGIN 4                  // px from the screen edges, for the title / filler page text
#macro MENU_IDLE_TINT make_color_rgb(190, 190, 190) // unselected buttons are dimmed by this

// --- small menu button hover expansion (see o_menu_button) ---
// the account / settings / achievements icons grow into their named spr_btn_*_wide versions while
// selected, pushing any buttons to their right along with them. the wide sprite is revealed from
// the left, with its last MENU_EXPAND_CAP columns (the right-hand border) kept on the moving edge.
#macro MENU_EXPAND_TIME 0.3  // seconds to fully expand or collapse
#macro MENU_EXPAND_CAP  5    // px of right-hand border on the wide sprites (same as the small ones')

// t: 0..1 -> 0..1, quick at the start and slowing to a stop at the end
function ease_out_sine(t)
{
    return sin(clamp(t, 0, 1) * pi / 2);
}

// --- menu selection arrow (see o_menu) ---
// spr_menu_arrow points at the selected big button from its right side. its 3 frames are the full
// arrow, a smaller arrow and a line; when the selection leaves the button it plays frames 2, 3 and
// then nothing, MENU_ARROW_FRAME_TIME seconds each.
#macro MENU_ARROW_SCALE 0.5       // size of the arrow (1 = the sprite's own size)
#macro MENU_ARROW_GAP 2           // px between the button's edge and the arrow
#macro MENU_ARROW_FRAME_TIME 0.06 // seconds per frame of the fade-out

// --- menu background (see o_menu) ---
// a level drawn darkened behind the menu buttons. it's an ordinary level file (an included file, in
// the project's datafiles folder), so to change it: IMPORT it in the editor, edit it, then EXPORT it
// back over datafiles/menu_background.json. the view travels across the map at native tile size
#macro MENU_BG_FILE   "menu_background.json"
#macro MENU_BG_PAN_SECONDS 24
#macro MENU_BG_DARKEN 0.65 // how much black goes over it (0 = full brightness, 1 = hidden)

// --- level editor saving (SAVE / LEVELS / EXPORT / IMPORT, see o_editor and the end of scr_level.gml) ---
// SAVE writes the level to EDITOR_LEVELS_DIR/<its name>.json in the game's save folder, LEVELS lists
// everything saved there, and the editor reopens the last one when the game starts.
// EXPORT / IMPORT write / read a level file anywhere, picked in a file dialog
#macro EDITOR_LEVELS_DIR     "levels/"
#macro EDITOR_SETTINGS_FILE  "editor.ini"      // remembers the last level opened
#macro EDITOR_OLD_SAVE_FILE  "editor_level.json" // where SAVE used to write - moved into the list as a level on startup
#macro EDITOR_LEVEL_NAME_MAX 20
#macro EDITOR_UNDO_MAX       50                 // undo steps kept (each is a copy of the whole level)
#macro EDITOR_LIST_CONFIRM_MS 3000             // how long "SURE?" (delete) / "click again" (unsaved changes) waits
#macro EDITOR_SAVE_VERSION 2 // 2: BACK / FRONT layers (version 1 files open with them empty)
#macro EDITOR_FILE_FILTER  "Beatchaser level|*.json"

// Check logical cells, since the sprites are still easing between beats.
function on_plate(_px, _py)
{
    return instance_position(_px + GRID_SIZE / 2, _py + GRID_SIZE / 2, o_plate) != noone;
}

function box_can_enter(_px, _py)
{
    var _cx = _px + GRID_SIZE / 2;
    var _cy = _py + GRID_SIZE / 2;
    return box_at(_px, _py) == noone
        && instance_position(_cx, _cy, o_hitbox) == noone
        && instance_position(_cx, _cy, o_door) == noone
        && instance_position(_cx, _cy, o_gate) == noone;
}
