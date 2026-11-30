roomManager.restore_room();
roomManager.update_neighbor_flags();
if (respawnPending) finish_respawn();

if (introPending && room == room_0_0) {
    introPending = false;
    oPlayer.start_cutscene();
    oPlayer.image_yscale = .55;
    oPlayer.image_speed = 0;

    // A margem direita da nascente tem vista para o jogador.
    introShadow = instance_create_layer(352, 281, "Game", oShadow);
    introShadow.scriptedCutscene = true;
    introShadow.image_xscale = -1;
}

if (!gunScenePlayed && room == room_1_0 && array_contains(oPlayer.powersList, "powerGun")) {
    gunScenePlayed = true;
    oPlayer.start_cutscene();
    musicManager.stop();
    gunSceneShadow = instance_create_layer(550, 312, "Game", oShadow);
    gunSceneShadow.scriptedCutscene = true;
    gunSceneShadow.image_xscale = 1;
}
