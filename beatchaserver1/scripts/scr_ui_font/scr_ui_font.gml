// --- the UI sheet's letter font ---
// the top row of ui_sprites has A-Z, each an 8x8 white letter in its own 16px cell (A at x 16, B at
// 32, ...). ui_font_draw spells words with them, UI_FONT_GAP px apart like OPTIONS further down the
// sheet. the sheet has no digits, so 0-9 are drawn here in code in the same blocky style (2px
// strokes, rounded corners) - see ui_font_digit_rows. anything else (punctuation etc) is skipped.

#macro UI_FONT_SPRITE ui_sprites
#macro UI_FONT_X      16 // where A's cell starts on the sheet
#macro UI_FONT_Y      0
#macro UI_FONT_PITCH  16 // px from one letter's cell to the next
#macro UI_FONT_SIZE   8  // each letter is this many px square
#macro UI_FONT_GAP    2  // px between letters, like OPTIONS
#macro UI_FONT_SPACE  2  // extra px a space adds (on top of the gaps either side of it)

// 0-9 as 8 rows of 8 ("#" = pixel), matching the sheet's letters
function ui_font_digit_rows()
{
    static _digits = [
        [".######.", "########", "##...###", "##..####", "####..##", "###...##", "########", ".######."], // 0
        ["...##...", "..###...", ".####...", "...##...", "...##...", "...##...", ".######.", ".######."], // 1
        [".######.", "########", "##....##", ".....###", "...####.", ".####...", "########", "########"], // 2
        ["#######.", "########", "......##", ".######.", ".#######", "......##", "########", "#######."], // 3
        ["##....##", "##....##", "##....##", "########", ".#######", "......##", "......##", "......##"], // 4
        ["########", "########", "##......", "#######.", "########", "......##", "########", "#######."], // 5
        [".######.", "########", "##......", "#######.", "########", "##....##", "########", ".######."], // 6
        ["########", "########", ".....###", "....###.", "...###..", "...##...", "...##...", "...##..."], // 7
        [".######.", "########", "##....##", ".######.", "########", "##....##", "########", ".######."], // 8
        [".######.", "########", "##....##", "########", ".#######", "......##", "########", ".######."], // 9
    ];
    return _digits;
}

// every glyph as its own sprite subimage - A-Z (0..25) cut from the sheet, then 0-9 (26..35) -
// each with a 1px transparent border, so nothing next to a letter on the sheet can bleed in when
// it's drawn scaled or between whole pixels. origin 1,1, so (x, y) is the letter's top-left.
// made the first time it's needed (it draws onto a surface, so call it from a Draw event)
function ui_font_sprite()
{
    static _spr = -1;
    if (_spr != -1 && sprite_exists(_spr)) return _spr;

    var _cell   = UI_FONT_SIZE + 2;
    var _surf   = surface_create(_cell, _cell);
    var _digits = ui_font_digit_rows();
    var _color  = draw_get_color();
    var _alpha  = draw_get_alpha();
    draw_set_color(c_white);
    draw_set_alpha(1);
    for (var i = 0; i < 36; i++)
    {
        surface_set_target(_surf);
        draw_clear_alpha(c_black, 0);
        if (i < 26)
        {
            draw_sprite_part(UI_FONT_SPRITE, 0, UI_FONT_X + i * UI_FONT_PITCH, UI_FONT_Y, UI_FONT_SIZE, UI_FONT_SIZE, 1, 1);
        }
        else
        {
            var _rows = _digits[i - 26];
            for (var _r = 0; _r < UI_FONT_SIZE; _r++)
            {
                for (var _c = 0; _c < UI_FONT_SIZE; _c++)
                {
                    if (string_char_at(_rows[_r], _c + 1) == "#") draw_point(1 + _c, 1 + _r);
                }
            }
        }
        surface_reset_target();

        if (i == 0) _spr = sprite_create_from_surface(_surf, 0, 0, _cell, _cell, false, false, 1, 1);
        else sprite_add_from_surface(_spr, _surf, 0, 0, _cell, _cell, false, false);
    }
    surface_free(_surf);
    draw_set_color(_color);
    draw_set_alpha(_alpha);
    return _spr;
}

// the glyph for character _ch (any case), or -1 for a space / anything the font doesn't have
function ui_font_glyph(_ch)
{
    var _code = ord(string_upper(_ch));
    if (_code >= ord("A") && _code <= ord("Z")) return _code - ord("A");
    if (_code >= ord("0") && _code <= ord("9")) return 26 + _code - ord("0");
    return -1;
}

// how wide _text comes out, in px at _scale
function ui_font_width(_text, _scale = 1)
{
    var _w = 0;
    var _n = string_length(_text);
    for (var i = 1; i <= _n; i++)
    {
        _w += (ui_font_glyph(string_char_at(_text, i)) >= 0) ? UI_FONT_SIZE : UI_FONT_SPACE;
        if (i < _n) _w += UI_FONT_GAP;
    }
    return _w * _scale;
}

// draws _text with its top-left corner at (_x, _y), _scale times the sheet's size (keep it a whole
// number so the pixels stay square), tinted _color. snapped to whole pixels
function ui_font_draw(_text, _x, _y, _color = c_white, _alpha = 1, _scale = 1)
{
    var _spr = ui_font_sprite();
    var _cx  = floor(_x);
    var _cy  = floor(_y);
    var _n   = string_length(_text);
    for (var i = 1; i <= _n; i++)
    {
        var _glyph = ui_font_glyph(string_char_at(_text, i));
        if (_glyph >= 0)
        {
            draw_sprite_ext(_spr, _glyph, _cx, _cy, _scale, _scale, 0, _color, _alpha);
            _cx += UI_FONT_SIZE * _scale;
        }
        else _cx += UI_FONT_SPACE * _scale;
        _cx += UI_FONT_GAP * _scale;
    }
}
