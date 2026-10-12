// the buttons draw themselves (o_menu_button); this is just the text around them
var _gui_w = display_get_gui_width();

draw_set_color(c_white);

// selection arrows: the current one at frame 0, plus any still playing out
if (arrow_btn != noone && instance_exists(arrow_btn)) draw_menu_arrow(arrow_btn, 0);
for (var i = 0; i < array_length(arrow_fading); i++) draw_menu_arrow(arrow_fading[i].btn, arrow_fading[i].frame);

// rm_menu has no text of its own, just the buttons
if (page_header != -1)
{
    // filler page: the button that opened it, then the title, the description and COMING SOON
    var _y = MENU_MARGIN * 2;
    draw_sprite(page_header, 0, floor((_gui_w - sprite_get_width(page_header)) / 2), _y);
    _y += sprite_get_height(page_header) + 10;

    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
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

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
