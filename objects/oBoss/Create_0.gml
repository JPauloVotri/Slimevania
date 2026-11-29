event_inherited();

MOVE_SPEED = 2;
JUMP_SPEED = 4;
GRAVITY = .15;
MAX_FALL_SPEED = 4;
DASH_SPEED = 7;
DASH_DURATION = .2;
DASH_COOLDOWN = 1.5;
SHOT_COOLDOWN = .7;
SHOT_RELEASE_FRAME = 4;

facing = 1;
isDashing = false;
isDying = false;
dashSteps = 0;
dashCooldown = 0;
dashHit = false;
lastPlayerDash = -1;
shotFrame = -1;
shotFacing = 1;
shotCooldown = 0;
automaticCommands = true;
commands = {};

actorManager = new ActorManager(self, {
    max_life: 40,
    initial_life: 40,
    can_take_damage: function(_boss) {
        return !_boss.isDashing && !_boss.isDying;
    },
    on_death: function(_boss) {
        _boss.begin_death();
    }
});

/// Left e right são contínuos. Jump, fall, dash e shoot são consumidos no Step.
function set_commands(_commands) {
    automaticCommands = false;
    commands = {
        left: _commands[$ "left"] ?? false,
        right: _commands[$ "right"] ?? false,
        jump: _commands[$ "jump"] ?? false,
        fall: _commands[$ "fall"] ?? false,
        dash: _commands[$ "dash"] ?? false,
        shoot: _commands[$ "shoot"] ?? false
    };
}

function choose_commands() {
    var _player = instance_find(oPlayer, 0);
    if (_player == noone || _player.isDying || _player.in_cutscene()) return {};

    var _dx = _player.x - x;
    var _dy = _player.y - y;
    var _distance = abs(_dx);
    var _sameHeight = abs(_dy) < 16;
    var _clear = _sameHeight
        && collision_line(x, y + 10, _player.x, _player.y + 10, oBlock, true, false) == noone;
    var _dash = _clear && _distance >= 20 && _distance <= 76 && dashCooldown <= 0;
    var _approach = _distance > 96 || (_distance > 8 && !_clear) || _dash;
    return {
        left: _approach && _dx < 0,
        right: _approach && _dx > 0,
        jump: _dy <= -16 || (_approach && place_meeting(x + sign(_dx), y, oBlock)),
        fall: _dy >= 16,
        dash: _dash,
        shoot: _clear && _distance <= 160
    };
}

function receive_damage(_damage) {
    var _health = actorManager.getHealth();
    actorManager.hit(_damage);
    return actorManager.getHealth() < _health;
}

function receive_dash(_dash) {
    if (lastPlayerDash == _dash) return;
    lastPlayerDash = _dash;
    receive_damage(2);
}

function begin_death() {
    isDying = true;
    shotFrame = -1;
    velocity.rewrite(0, 0);
    velocityReminder.rewrite(0, 0);
    if (instance_exists(oGame)) {
        oGame.roomManager.register_destroyed_instance(room, object_index, xstart, ystart);
    }
    sprite_index = sDyingBoss;
    image_index = 0;
    image_speed = 1;
}

function update_shot(_dt) {
    var _previousFrame = shotFrame;
    shotFrame += sprite_get_speed(sShootingBoss) * _dt;
    if (_previousFrame < SHOT_RELEASE_FRAME && shotFrame >= SHOT_RELEASE_FRAME) {
        var _direction = new Vector2(shotFacing, 0);
        with (instance_create_depth(x + 4 * shotFacing, y + 10, depth - 1, oProjectileBoss)) {
            launch(_direction);
        }
    }
    if (shotFrame >= sprite_get_number(sShootingBoss)) shotFrame = -1;
}

function move_dash() {
    var _left = bbox_left;
    var _right = bbox_right;
    velocity.rewrite(facing * DASH_SPEED, 0);
    move(velocity);
    dashSteps--;
    if (velocity.x == 0) dashSteps = 0;

    if (dashHit) return;
    var _player = collision_rectangle(min(_left, bbox_left), bbox_top,
        max(_right, bbox_right), bbox_bottom, oPlayer, false, false);
    if (_player != noone) {
        dashHit = true;
        _player.actorManager.hit(2);
    }
}
