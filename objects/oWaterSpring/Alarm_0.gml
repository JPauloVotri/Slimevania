if (instance_exists(oGame) && oGame.startRoomRevealRemaining > 0) {
    alarm[0] = 1;
    exit;
}

drop = instance_create_layer(x, y, "Effects", oDropOfWater);

drop.inst = self;
drop.y += 12;
