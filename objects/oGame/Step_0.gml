#macro KEY_STUTTER_DELAY 20
#macro KEY_STUTTER_INTERVAL 10

if (startRoomRevealRemaining > 0) exit;

if (demoEnding) {
    update_demo_ending();
    exit;
}

if (introShadow != noone) {
    var _dt = delta_time / 1000000;
    introTime += _dt;

    // O jogador se ergue antes de a Sombra virar para a saída.
    oPlayer.image_yscale = lerp(.55, 1, clamp((introTime - .8) / .45, 0, 1));
    if (introTime >= .8) oPlayer.image_speed = 1;
    if (introTime < 1.45) exit;

    with (introShadow) {
        if (sprite_index != sWalkingShadow) {
            sprite_index = sWalkingShadow;
            image_index = 0;
            image_xscale = 1;
        }
        x += 114 * _dt;

        // Desce da margem e sobe o degrau de pedra junto à saída.
        y = lerp(281, 313, clamp((x - 368) / 64, 0, 1))
            - 16 * clamp((x - 528) / 16, 0, 1);
    }
    if (introShadow.bbox_left < room_width) exit;

    instance_destroy(introShadow);
    introShadow = noone;
    oPlayer.end_cutscene();
    musicManager.update();
    exit;
}

if (gunSceneShadow != noone) {
    update_gun_scene();
    if (gunSceneShadow.bbox_top < room_height) exit;

    instance_destroy(gunSceneShadow);
    gunSceneShadow = noone;
    oPlayer.end_cutscene();
    musicManager.update();
    exit;
}

if (!is_undefined(powerupNotice)) {
    if (powerupNoticeReadyAt > 0 && current_time >= powerupNoticeReadyAt
            && keyboard_check_pressed(vk_enter)) close_powerup_notice();
    exit;
}

if (deathPlayer != noone) {
    // Na própria sala inicial, espera a reativação sem depender de um Room Start.
    if (respawnPending && room == room_0_0) finish_respawn();
    exit;
}

if (inputKeys.start.check_pressed() && !isPaused) {
    toggle_pause_game();
}

if (isPaused) {
    var _map = roomManager.map;
    var _dir = new Vector2(
        inputKeys.right.check_stutter(KEY_STUTTER_DELAY, KEY_STUTTER_INTERVAL) -
        inputKeys.left.check_stutter(KEY_STUTTER_DELAY, KEY_STUTTER_INTERVAL),
        inputKeys.down.check_stutter(KEY_STUTTER_DELAY, KEY_STUTTER_INTERVAL) -
        inputKeys.up.check_stutter(KEY_STUTTER_DELAY, KEY_STUTTER_INTERVAL)
    );

    menuMapCenter.addRW(_dir);
    menuMapCenter = menuMapDraw.clamp_center(menuMapCenter);

    return;
}

musicManager.update();

#region Transição de salas pela posição do Player
    if (instance_exists(oPlayer)) {
        var _dir = get_transition_direction(oPlayer.x, oPlayer.y);

        roomManager.change_room(_dir);
        miniMapDraw.update_alpha(new Vector2(oPlayer.x, oPlayer.y));
    }
#endregion
