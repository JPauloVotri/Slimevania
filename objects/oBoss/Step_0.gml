if (isDying || oGame.isPaused || oGame.deathPlayer != noone) exit;

var _player = instance_find(oPlayer, 0);
var _valid = instance_exists(_player) && !_player.isDying && !_player.in_cutscene()
    && _player.x >= 0 && _player.x < room_width && _player.y >= 0 && _player.y < room_height;
if (!_valid) {
    if (bossPosture != BOSS_POSTURE.DORMANT) {
        boss_cancel_actions();
        bossPosture = BOSS_POSTURE.DORMANT;
        target = noone;
    }
    if (automaticCommands || instance_exists(_player)) exit;
}

var _dt = 1 / game_get_speed(gamespeed_fps);
boss_tick(_dt);
if (!automaticCommands && !_valid && bossPosture == BOSS_POSTURE.DORMANT) bossPosture = BOSS_POSTURE.COMBAT;
if (_valid) {
    target = _player;
    if (bossPosture == BOSS_POSTURE.DORMANT) bossPosture = BOSS_POSTURE.COMBAT;
    boss_observe(_dt);
}

platformId = boss_platform(x, y);
var _grounded = velocity.y >= 0 && platformId != noone;
var _controls = {};
if (bossPosture == BOSS_POSTURE.STAGGERED && staggerTime <= 0) bossPosture = BOSS_POSTURE.COMBAT;
if (bossPosture != BOSS_POSTURE.STAGGERED && dashTime <= 0 && defenseTime <= 0) {
    if (_valid && automaticCommands) {
        var _threats = boss_threats(_dt);
        boss_update_reaction(_threats, _grounded, _dt);
        if (dashTime <= 0 && defenseTime <= 0) {
            boss_update_focus(_threats, _dt);
            _controls = boss_navigate(_grounded);
        }
    } else {
        _controls = commands;
    }
}

if (!automaticCommands) {
    commands = { left: commands[$ "left"] ?? false, right: commands[$ "right"] ?? false };
}
boss_apply_controls(_controls, _grounded, _dt);
boss_present();
