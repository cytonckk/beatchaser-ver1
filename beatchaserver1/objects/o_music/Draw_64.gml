if (room == rm_level2 && instance_exists(o_player) && !o_player.finished)
{
    var _hint = "R  RESET";
    var _left = display_get_gui_width() - ui_font_width(_hint) - 5;
    draw_set_color(c_black);
    draw_rectangle(_left - 3, 1, display_get_gui_width(), 14, false);
    draw_set_color(c_white);
    ui_font_draw(_hint, _left, 4, $D6C2BA);
}

// --- beat indicator HUD (top-left of the screen, drawn on the GUI layer so it always sits on top) ---
// one slot per beat in the measure. the slot for the current beat shows its number sprite and
// pulses bigger, shrinking back to normal size over the course of the beat; the rest show the empty sprite.
// the BEAT COUNTER setting turns it off
if (!save_get().beat_hud) exit;

var _size = TILESET_TILE_SIZE;
var _top  = (BEAT_HUD_TILE_ROW - 1) * _size;

for (var i = 1; i <= BEATS_PER_MEASURE; i++)
{
    var _is_current = (i == global.beat_in_measure);
    var _col   = _is_current ? (BEAT_HUD_COL_FIRST + i - 1) : BEAT_HUD_COL_EMPTY;
    var _left  = (_col - 1) * _size;
    var _scale = _is_current ? 1 + BEAT_HUD_PULSE * power(1 - global.beat_progress, BEAT_HUD_PULSE_CURVE) : 1;

    // slot centre, then offset so the sprite scales outward from its middle
    var _cx = BEAT_HUD_MARGIN + _size / 2 + BEAT_HUD_SPACING * (i - 1);
    var _cy = BEAT_HUD_MARGIN + _size / 2;

    var _dx = _cx - _size * _scale / 2;
    var _dy = _cy - _size * _scale / 2;

    draw_sprite_part_ext(TILESET_SPRITE, 0, _left, _top, _size, _size, _dx, _dy, _scale, _scale, c_white, 1);

    // white flash on the beat - same additive overdraw and WALL_PULSE_* settings as the wall tiles
    // (see scr_tiles_pulse_end), so the number and the walls flash together
    if (_is_current && WALL_PULSE_ENABLED)
    {
        var _on_pulse_beat = !WALL_PULSE_EVERY_OTHER_BEAT || (global.beat_total mod 2 == 0);
        var _pulse = exp(-WALL_PULSE_DECAY * global.beat_progress) * WALL_PULSE_STRENGTH;

        if (_on_pulse_beat && _pulse > 0.001)
        {
            gpu_set_blendmode(bm_add);
            draw_sprite_part_ext(TILESET_SPRITE, 0, _left, _top, _size, _size, _dx, _dy, _scale, _scale, c_white, _pulse);
            gpu_set_blendmode(bm_normal);
        }
    }
}
