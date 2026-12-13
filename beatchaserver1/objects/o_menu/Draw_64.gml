// the buttons and option rows draw themselves (o_menu_button, o_option); this is the text around them
var _gui_w = display_get_gui_width();

draw_set_color(c_white);

// selection arrows: the current one at frame 0, plus any still playing out
if (arrow_btn != noone && instance_exists(arrow_btn)) draw_menu_arrow(arrow_btn, 0);
for (var i = 0; i < array_length(arrow_fading); i++) draw_menu_arrow(arrow_fading[i].btn, arrow_fading[i].frame);

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

switch (room)
{
    // --- PROFILE: the player in the picked skin, walking round in a circle, with stats either side.
    // the SKIN row under it is an o_opt_skin placed in rm_account ---
    case rm_account:
    {
        draw_text(_gui_w / 2, MENU_MARGIN + 6, page_title);

        var _scale  = 3;
        var _facing = [PLAYER_COL_DOWN, PLAYER_COL_LEFT, PLAYER_COL_UP, PLAYER_COL_RIGHT];
        var _t      = current_time / 1000;
        var _col    = _facing[floor(_t / 1.2) mod 4];
        var _frame  = player_walk_frame(frac(_t / BEAT_LENGTH));
        var _size   = TILESET_TILE_SIZE * _scale;
        player_skin_draw(_col, _frame, floor(_gui_w / 2 - _size / 2), 22, _scale);

        var _stat_y = 22 + _size / 2;
        draw_set_color(c_gray);
        draw_text_transformed(_gui_w / 2 - 70, _stat_y - 6, "LEVELS", 0.5, 0.5, 0);
        draw_text_transformed(_gui_w / 2 + 70, _stat_y - 6, "TROPHIES", 0.5, 0.5, 0);
        draw_set_color(c_white);
        draw_text_transformed(_gui_w / 2 - 70, _stat_y + 4, string(levels_cleared_count()) + "/" + string(LEVEL_COUNT), 0.75, 0.75, 0);
        draw_text_transformed(_gui_w / 2 + 70, _stat_y + 4, string(achievements_unlocked_count()) + "/" + string(array_length(achievements_list())), 0.75, 0.75, 0);
        break;
    }

    // --- SETTINGS: just the title, the rows are o_opt_* instances placed in rm_settings ---
    case rm_settings:
        draw_text(_gui_w / 2, MENU_MARGIN + 6, page_title);
        draw_set_color(c_gray);
        draw_text_transformed(_gui_w / 2, 102, "LEFT / RIGHT to change", 0.4, 0.4, 0);
        break;

    // --- ACHIEVEMENTS: two columns of 5, a filled box for each one unlocked ---
    case rm_achievements:
    {
        var _list = achievements_list();
        draw_text(_gui_w / 2, MENU_MARGIN + 6, page_title + "  " + string(achievements_unlocked_count()) + "/" + string(array_length(_list)));

        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        var _col_w = 120;
        var _left  = floor((_gui_w - _col_w * 2) / 2);
        for (var i = 0; i < array_length(_list); i++)
        {
            var _a  = _list[i];
            var _on = achievement_is_unlocked(_a.id);
            var _x  = _left + (i div 5) * _col_w;
            var _y  = 20 + (i mod 5) * 17;

            // checkbox
            draw_set_color(_on ? c_yellow : c_dkgray);
            draw_rectangle(_x, _y + 1, _x + 6, _y + 7, !_on);

            draw_set_color(_on ? c_white : c_gray);
            draw_text_transformed(_x + 10, _y, _a.name, 0.5, 0.5, 0);
            draw_set_color(_on ? c_ltgray : c_dkgray);
            draw_text_transformed(_x + 10, _y + 8, _a.desc, 0.4, 0.4, 0);
        }
        break;
    }

    // --- filler page (rm_online): the button that opened it, the title, a description and COMING SOON ---
    default:
        if (page_header != -1)
        {
            var _y = MENU_MARGIN * 2;
            draw_sprite(page_header, 0, floor((_gui_w - sprite_get_width(page_header)) / 2), _y);
            _y += sprite_get_height(page_header) + 10;

            draw_text(_gui_w / 2, _y, page_title);
            _y += 16;

            draw_set_color(c_gray);
            for (var i = 0; i < array_length(page_lines); i++)
            {
                draw_text_transformed(_gui_w / 2, _y, page_lines[i], 0.75, 0.75, 0);
                _y += 10;
            }

            draw_set_color(c_yellow);
            draw_text(_gui_w / 2, _y + 6, "COMING SOON");
        }
        break;
}

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
