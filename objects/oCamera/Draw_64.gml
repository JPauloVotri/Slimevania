// Draw GUI
var _notice = oGame.powerupNotice;
if (!is_undefined(_notice)) {
    if (oGame.powerupNoticeReadyAt == 0) {
        if (surface_exists(viewSurface)) {
            powerupSurface = surface_create(surface_get_width(viewSurface), surface_get_height(viewSurface));
            if (surface_exists(powerupSurface)) surface_copy(powerupSurface, 0, 0, viewSurface);
        }
        oGame.freeze_for_powerup_notice(id);
    }
    draw_view(powerupSurface);

    var _width = display_get_gui_width();
    var _height = display_get_gui_height();
    var _cx = floor(_width / 2);
    var _cy = floor(_height / 2);
    var _halfWidth = min(132, floor(_width / 2) - 8);

    draw_set_color(c_black);
    draw_set_alpha(.65);
    draw_rectangle(0, 0, _width, _height, false);
    draw_set_alpha(1);
    draw_set_color(C_MANTLE);
    draw_rectangle(_cx - _halfWidth, _cy - 57, _cx + _halfWidth, _cy + 57, false);
    draw_set_color(c_white);
    draw_rectangle(_cx - _halfWidth, _cy - 57, _cx + _halfWidth, _cy + 57, true);
    draw_set_font(ftPixelOperator);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_text(_cx, _cy - 50, _notice.title);
    draw_sprite(_notice.preview, 0, _cx, _cy - 17);
    draw_text_ext(_cx, _cy + 2, _notice.description, -1, _halfWidth * 2 - 20);
    if (current_time >= oGame.powerupNoticeReadyAt) {
        draw_text(_cx, _cy + 37, "Enter para continuar");
    }
    draw_set_font(-1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    exit;
}

if (surface_exists(powerupSurface)) surface_free(powerupSurface);
powerupSurface = -1;

var _player = oGame.deathPlayer;
if (_player != noone) {
    if (!oGame.deathFrozen) {
        // A cena deste frame foi desenhada com o jogador oculto.
        if (surface_exists(viewSurface)) {
            deathSurface = surface_create(surface_get_width(viewSurface), surface_get_height(viewSurface));
            if (surface_exists(deathSurface)) surface_copy(deathSurface, 0, 0, viewSurface);
        }
        oGame.freeze_death_scene();
    }
    draw_view(surface_exists(deathSurface) ? deathSurface : viewSurface);
    var _drawX = floor((gameSize.x - min(room_width, gameSize.x)) * .5);
    var _cameraX = _drawX > 0 ? max(0, floor(x)) : x;
    draw_sprite_ext(_player.sprite_index, floor(_player.image_index),
        _drawX + _player.x - _cameraX, _player.y - y,
        _player.image_xscale, _player.image_yscale, _player.image_angle, _player.image_blend, _player.image_alpha);
}
if (instance_exists(target)) hud.draw_hearts(target);
