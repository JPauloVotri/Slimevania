if (isDying) exit;

var _dt = 1 / game_get_speed(gamespeed_fps);
dashCooldown = max(0, dashCooldown - _dt);
shotCooldown = max(0, shotCooldown - _dt);
if (automaticCommands) commands = choose_commands();
var _direction = (commands[$ "right"] ?? false) - (commands[$ "left"] ?? false);
var _jump = commands[$ "jump"] ?? false;
var _fall = commands[$ "fall"] ?? false;
var _dash = commands[$ "dash"] ?? false;
var _shoot = commands[$ "shoot"] ?? false;
commands.jump = false;
commands.fall = false;
commands.dash = false;
commands.shoot = false;

if (!isDashing) {
    var _player = instance_find(oPlayer, 0);
    if (_direction != 0) {
        facing = _direction;
    } else if (automaticCommands && _player != noone && _player.x != x) {
        facing = sign(_player.x - x);
    }

    if (_dash && dashCooldown <= 0) {
        isDashing = true;
        dashSteps = max(1, round(DASH_DURATION / _dt));
        dashCooldown = DASH_COOLDOWN;
        dashHit = false;
        shotFrame = -1;
        velocityReminder.rewrite(0, 0);
    }
}

var _grounded = velocity.y >= 0 && on_solid();
ignoreSlopeUp = isDashing || !_grounded;
ignoreSlopeDown = ignoreSlopeUp;
var _sprite = sIdleBoss;

if (isDashing) {
    move_dash();
    _sprite = sWalkingBoss;
} else {
    if (_grounded && _fall && !place_meeting(x, y + 1, oBlock)) {
        var _platform = instance_place(x, y + 1, oOneWayBlock);
        if (_platform != noone) {
            var _drop = _platform.bbox_top - bbox_bottom + 1;
            if (!place_meeting(x, y + _drop, oBlock) && !check_room_limits_collision(0, _drop)) {
                y += _drop;
                velocityReminder.y = 0;
                _grounded = false;
                ignoreSlopeUp = true;
                ignoreSlopeDown = true;
            }
        }
    }
    if (_grounded && _jump) {
        velocity.y = -JUMP_SPEED;
        velocityReminder.y = 0;
        ignoreSlopeUp = true;
        ignoreSlopeDown = true;
    }
    velocity.x = _direction * MOVE_SPEED;
    if (velocity.x == 0) velocityReminder.x = 0;
    velocity.y = min(velocity.y + GRAVITY, MAX_FALL_SPEED);
    move(velocity);

    if (shotFrame >= 0) update_shot(_dt);
    if (_shoot && shotFrame < 0 && shotCooldown <= 0) {
        shotFrame = 0;
        shotFacing = facing;
        shotCooldown = SHOT_COOLDOWN;
    }
    if (shotFrame >= 0) {
        _sprite = sShootingBoss;
    } else if (velocity.y < 0) {
        _sprite = sJumpingBoss;
    } else if (!on_solid()) {
        _sprite = sFallingBoss;
    } else if (velocity.x != 0) {
        _sprite = sWalkingBoss;
    }
}

image_xscale = shotFrame >= 0 ? shotFacing : facing;
if (sprite_index != _sprite) {
    sprite_index = _sprite;
    image_index = 0;
}
image_speed = 1;
if (isDashing || shotFrame >= 0) {
    image_speed = 0;
    image_index = isDashing ? 2 : floor(shotFrame);
}
