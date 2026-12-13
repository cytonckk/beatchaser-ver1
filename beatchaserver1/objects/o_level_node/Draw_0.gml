// a pad (the checkpoint art - lit once the level's cleared) with the level's name floating over
// it in the UI sheet's letters (see scr_ui_font.gml), centred on the pad and flashing on the beat
// like the walls. yellow once the level's cleared
var _size    = TILESET_TILE_SIZE;
var _cleared = level_is_cleared(level_number);
var _pad_col = _cleared ? CHECKPOINT_ACTIVE_TILE_COL : CHECKPOINT_TILE_COL;
draw_sprite_part(TILESET_SPRITE, 0, (_pad_col - 1) * _size, (CHECKPOINT_TILE_ROW - 1) * _size, _size, _size, x, y);

// in the cell above the pad, bobbing like the pickups
var _label = string_upper(level_name);
var _lx    = x + _size / 2 - ui_font_width(_label) / 2;
var _ly    = y - _size + (_size - UI_FONT_SIZE) / 2 + pickup_bob_offset(x + y) - 2;
ui_font_draw(_label, _lx, _ly, _cleared ? c_yellow : c_white);

if (WALL_PULSE_ENABLED && variable_global_exists("beat_progress"))
{
    var _pulse = exp(-WALL_PULSE_DECAY * global.beat_progress) * WALL_PULSE_STRENGTH;
    if (_pulse > 0.001)
    {
        gpu_set_blendmode(bm_add);
        ui_font_draw(_label, _lx, _ly, c_white, min(_pulse, 1));
        gpu_set_blendmode(bm_normal);
    }
}

if (_cleared)
{
    draw_set_halign(fa_center);
    draw_set_color(c_yellow);
    draw_text_transformed(x + _size / 2, y + _size + 1, "CLEAR", 0.4, 0.4, 0);
    draw_set_color(c_white);
    draw_set_halign(fa_left);
}
