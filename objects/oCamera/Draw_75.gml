if (oGame.demoEnding) {
    draw_set_color(c_black);
    draw_set_alpha(oGame.demoFade);
    draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
    draw_set_alpha(1);
    draw_set_color(c_white);
    if (oGame.demoFade < 1) exit;

    draw_set_font(ftPixelOperator);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(floor(display_get_gui_width() * .5), floor(display_get_gui_height() * .5), "Demo finalizada");
    for (var _i = 0; _i < array_length(oGame.demoButtons); _i++) {
        var _bounds = oGame.demo_button_bounds(_i);
        var _selected = _i == oGame.demoSelection || point_in_rectangle(
            device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _bounds[0], _bounds[1], _bounds[2], _bounds[3]);
        draw_set_color(_selected ? c_white : C_MANTLE);
        draw_rectangle(_bounds[0], _bounds[1], _bounds[2], _bounds[3], false);
        draw_set_color(_selected ? c_black : c_white);
        draw_text((_bounds[0] + _bounds[2]) * .5, (_bounds[1] + _bounds[3]) * .5, oGame.demoButtons[_i]);
    }
    draw_set_font(-1);
    draw_set_color(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    exit;
}

if (oGame.startRoomRevealRemaining <= 0) exit;
var _alpha = oGame.startRoomRevealRemaining / oGame.startRoomRevealDuration;
_alpha = _alpha * _alpha * (3 - 2 * _alpha);

draw_set_color(c_black);
draw_set_alpha(_alpha);
draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
draw_set_alpha(1);
draw_set_color(c_white);
