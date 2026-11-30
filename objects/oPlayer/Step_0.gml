if (isDying || oGame.demoEnding || oGame.startRoomRevealRemaining > 0
        || oGame.introShadow != noone || oGame.gunSceneShadow != noone) exit;

#region Inputs
    var _keys = oGame.inputKeys;

    keys.left = _keys.left.check();
    keys.right = _keys.right.check();
    keys.up = _keys.up.check();
    keys.down = _keys.down.check();
    keys.descend = _keys.down.check_pressed(true);
    keys.jump = _keys.pad1.check_pressed(true);
    keys.jumpRelease = _keys.pad1.check_released(true);
    keys.usePower = _keys.pad3.check_pressed();
    keys.shoot = _keys.pad2.check_pressed();
    keys.aimDiagUp = _keys.shoulderRight.check();
    keys.aimDiagDown = _keys.shoulderLeft.check();
#endregion

if (in_cutscene()) {
    keys.left = 0;
    keys.right = 0;
    keys.up = 0;
    keys.down = 0;
    keys.descend = 0;
    keys.jump = 0;
    keys.jumpRelease = 0;
    keys.usePower = 0;
    keys.shoot = 0;
}

// TODO: Encontrar um lugar melhor para isso
handle_water_regen();
handle_strange_water_hit();
if (isDying) exit;

var _dir = keys.right - keys.left;
if (_dir != 0) {
    facing = _dir;
}
if (recharge > 0) {
    recharge -= delta_time / 1000000;
    if (recharge <= 0) {
        recharge = 0;
    }
}
if (handle_power_up_pickup()) exit;

#region Máquina de estados e movimento
    stateMachine.update();
    if (facing != 0) {
        image_xscale = facing;
    }
    var _startX = x;
    var _startY = y;
    move(velocity);
    if (stateMachine.state.name == PLAYER_STATES.DASHING) {
        hit_enemies_with_dash(_startX, _startY);
    }
#endregion

if (handle_power_up_pickup()) exit;

var _aimDir = new Vector2(0, 0);

if (facing != 0) {
    _aimDir.y = keys.down - keys.up;

    if (_aimDir.y == 0)
        _aimDir.rewrite(facing, keys.aimDiagDown - keys.aimDiagUp);
}

_aimDir.normalizedRW();

update_shot();
if (keys.shoot && shotFrame < 0 && _aimDir.magnitude() > 0 && can_shoot()) {
    shotFrame = 0;
    shotDirection = _aimDir;
    shotFacing = facing;
}
