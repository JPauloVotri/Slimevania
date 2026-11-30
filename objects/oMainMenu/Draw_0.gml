var _interval = floor(slideTime / frameDuration);
var _frame = _interval mod slideCount;
var _elapsed = slideTime - _interval * frameDuration;
var _panDirection = panDirections[_frame];
var _panProgress = _elapsed / frameDuration - 0.5;
var _isFinalFrame = _frame == slideCount - 1;
var _width = _isFinalFrame ? finalFrameWidth : backgroundWidth;
var _height = _isFinalFrame ? finalFrameHeight : backgroundHeight;
var _spaceX = backgroundViewportWidth - _width;
var _spaceY = room_height - _height;
var _backgroundX = sideBarWidth + _spaceX * 0.5 + _panDirection[0] * abs(_spaceX) * _panProgress;
var _backgroundY = _spaceY * 0.5 + _panDirection[1] * abs(_spaceY) * _panProgress;
var _halfFade = fadeDuration * 0.5;
var _fadeOut = clamp(1 - (frameDuration - _elapsed) / _halfFade, 0, 1);
var _fadeIn = _interval > 0 ? clamp(1 - _elapsed / _halfFade, 0, 1) : 0;
var _fade = max(_fadeOut, _fadeIn);
_fade = _fade * _fade * (3 - 2 * _fade);
if (playFadeTime >= 0) {
    var _playFade = playFadeTime / playFadeHalfDuration;
    _fade = lerp(_fade, 1, _playFade * _playFade * (3 - 2 * _playFade));
}

draw_clear(make_color_rgb(18, 18, 18));
var _previousFilter = gpu_get_texfilter();
gpu_set_texfilter(true);
draw_sprite_stretched_ext(sCutsceneIntro, _frame, _backgroundX, _backgroundY,
    _width, _height, c_white, 1);
gpu_set_texfilter(_previousFilter);

draw_set_color(c_black);
draw_rectangle(0, 0, sideBarWidth, room_height, false);
draw_rectangle(room_width - sideBarWidth, 0, room_width, room_height, false);

draw_set_font(ftPixelOperator);
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
var _focusedButton = usingGamepad ? selectedButton : hoveredButton;
for (var _i = 0; _i < array_length(buttonLabels); _i++) {
    var _top = button_top(_i);
    var _right = buttonLeft + buttonWidth;
    var _bottom = _top + buttonHeight;
    var _selected = _i == _focusedButton;

    if (_selected) {
        draw_set_alpha(0.65);
        draw_set_color(c_black);
        draw_rectangle(buttonLeft, _top, _right, _bottom, false);
        draw_set_alpha(1);
    }

    var _textX = buttonLeft + 8;
    var _textY = _top + buttonHeight * 0.5;
    draw_set_color(c_black);
    draw_text_transformed(_textX + 1, _textY + 1, buttonLabels[_i], 1.25, 1.25, 0);
    draw_set_color(_selected ? make_color_rgb(175, 240, 190) : c_white);
    draw_text_transformed(_textX, _textY, buttonLabels[_i], 1.25, 1.25, 0);
}
if (_fade > 0) {
    draw_set_color(c_black);
    draw_set_alpha(_fade);
    draw_rectangle(0, 0, room_width, room_height, false);
    draw_set_alpha(1);
}
draw_set_color(c_white);
draw_set_font(-1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
