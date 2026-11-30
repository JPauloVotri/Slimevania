event_inherited();

MOVE_SPEED = 2.3;
JUMP_SPEED = 5.3;
GRAVITY = .15;
MAX_FALL_SPEED = 4;
DASH_SPEED = 7;
DASH_DAMAGE = 2;
DASH_DURATION = .12;
DASH_GUARD = .08;
DASH_COOLDOWN = 2.5;
DODGE_COOLDOWN = 1.4;
SHOT_WINDUP = .30;
SHOT_COOLDOWN = 1.2;
SHOT_RELEASE_FRAME = 4;
DEFENSE_RECOVERY = .15;

automaticCommands = true;
commands = {};
debugBoss = false;
actorManager = new ActorManager(self, {
    max_life: 20,
    initial_life: 20,
    can_take_damage: function(_boss) { return !_boss.isDying; },
    on_death: function(_boss) { _boss.begin_death(); }
});

function reset_encounter() {
    actorManager.healActor(hits);
    x = xstart;
    y = ystart;
    velocity.rewrite(0, 0);
    velocityReminder.rewrite(0, 0);
    facing = 1;
    image_xscale = 1;
    image_blend = c_white;
    sprite_index = sIdleBoss;
    image_index = 0;
    image_speed = 1;
    isDying = false;
    bossPosture = BOSS_POSTURE.DORMANT;
    bossAction = BOSS_ACTION.IDLE_BRIEF;
    expectedAttack = BOSS_ATTACK.NONE;
    target = noone;
    observations = undefined;
    history = [];
    historyIndex = 0;
    historyTime = 0;
    lastObservedDash = -1;
    lastPlayerDash = -1;
    timeSinceDash = 10;
    timeSinceShot = 10;
    sawShotWindup = false;
    dashConfidence = 0;
    shotConfidence = 0;
    focusElapsed = 0;
    focusBreakTime = 0;
    evidenceTime = 0;
    evidenceAttack = BOSS_ATTACK.NONE;
    focusCooldown = 0;
    contradictionTime = 0;
    focusConfirmed = false;
    pendingThreat = undefined;
    reactionTime = 0;
    handledDash = -1;
    handledProjectiles = [];
    shotCooldown = .4;
    shotTime = 0;
    shotDirection = undefined;
    shotRecoveryFrame = -1;
    dashCooldown = 0;
    dodgeCooldown = 0;
    dashTime = 0;
    dashHitPlayer = false;
    guardTime = 0;
    projectileGuardActive = false;
    defenseTime = 0;
    recoveryTime = 0;
    staggerTime = 0;
    staggerCooldown = 0;
    flashTime = 0;
    movementPlan = undefined;
    navigationDelay = 0;
    patrolDirection = 1;
    routeDirection = 0;
    platformId = noone;
    stuckTime = 0;
    with (oProjectileBoss) instance_destroy();
}

function set_commands(_commands) {
    automaticCommands = false;
    commands = _commands;
}

function receive_damage(_damage, _source = BOSS_ATTACK.SHOT) {
    if (isDying || (_source == BOSS_ATTACK.SHOT && projectileGuardActive)) return false;
    var _health = actorManager.getHealth();
    actorManager.hit(_damage);
    if (actorManager.getHealth() >= _health) return false;
    if (!isDying) {
        flashTime = .16;
        if (staggerCooldown <= 0) {
            staggerCooldown = .45;
            staggerTime = .18;
            bossPosture = BOSS_POSTURE.STAGGERED;
            bossAction = BOSS_ACTION.HURT;
            focusCooldown = .5;
            boss_cancel_actions();
        }
    }
    return true;
}

function receive_dash(_dash) {
    if (lastPlayerDash == _dash) return;
    lastPlayerDash = _dash;
    receive_damage(2, BOSS_ATTACK.DASH);
}

function begin_death() {
    isDying = true;
    bossPosture = BOSS_POSTURE.DEAD;
    bossAction = BOSS_ACTION.DIE;
    boss_cancel_actions();
    velocity.rewrite(0, 0);
    velocityReminder.rewrite(0, 0);
    with (oProjectileBoss) instance_destroy();
    oGame.roomManager.register_destroyed_instance(room, object_index, xstart, ystart);
    audio_play_sound(sndBossDefeated, 0, false);
    oGame.prepare_demo_ending();
    image_blend = c_white;
    sprite_index = sDyingBoss;
    image_index = 0;
    image_speed = 1;
}

check_room_limits_collision = function(_dx, _dy) {
    return bbox_left + _dx < 0 || bbox_right + _dx >= room_width
        || bbox_top + _dy < 0 || bbox_bottom + _dy >= room_height;
};

reset_encounter();
