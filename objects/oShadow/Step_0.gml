if (scriptedCutscene) exit;

// TODO: Encontrar um lugar melhor para isso
var _dir = keys.right - keys.left;
if (_dir != 0) {
    facing = _dir;
    image_xscale = facing;
}
if (recharge > 0) {
    recharge -= delta_time / 1000000;
    if (recharge <= 0) {
        recharge = 0;
    }
}

#region Máquina de estados e movimento
    stateMachine.update();
    var _startX = x;
    move(velocity);

    var _walking = x != _startX && stateMachine.state.name != PLAYER_STATES.DASHING;
    var _sprite = _walking ? sWalkingShadow : sIdleShadow;
    if (sprite_index != _sprite) {
        sprite_index = _sprite;
        image_index = 0;
    }
#endregion
