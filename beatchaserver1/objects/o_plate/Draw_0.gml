// Amber crate stencil and pulsing corner brackets.
draw_set_color($281232);
draw_rectangle(x + 1, y + 1, x + 15, y + 15, false);
draw_set_color($32BCFF);
draw_rectangle(x + 4, y + 4, x + 12, y + 12, false);
draw_set_color($281232);
draw_rectangle(x + 5, y + 5, x + 11, y + 11, false);
draw_set_color($32BCFF);
for (var j = 5; j <= 10; j++) draw_rectangle(x + j, y + j, x + j + 1, y + j + 1, false);
draw_set_color(merge_color($32BCFF, c_white, power(1 - global.beat_progress, 3)));
for (var i = 0; i < 4; i++)
{
    var _dx = (i mod 2 == 0) ? 1 : -1;
    var _dy = (i < 2) ? 1 : -1;
    var _x = x + (_dx == 1 ? 0 : 16);
    var _y = y + (_dy == 1 ? 0 : 16);
    draw_rectangle(_x, _y, _x + 4 * _dx, _y + _dy, false);
    draw_rectangle(_x, _y, _x + _dx, _y + 4 * _dy, false);
}
draw_set_color(c_white);
