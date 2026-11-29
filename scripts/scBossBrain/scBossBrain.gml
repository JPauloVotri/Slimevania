enum BOSS_POSTURE { DORMANT, INTRO, COMBAT, FOCUS, STAGGERED, DEAD }
enum BOSS_ACTION { IDLE_BRIEF, MOVE, JUMP, FALL, DROP_PLAN, EVADE, DEFENSIVE_DASH,
    SHOOT_WINDUP, SHOOT_RELEASE, SHOOT_RECOVERY, HURT, DIE }
enum BOSS_ATTACK { NONE, DASH, SHOT }

function boss_log(_event) {
    if (debugBoss) show_debug_message("Boss: " + _event);
}

function boss_cancel_actions() {
    movementPlan = undefined;
    pendingThreat = undefined;
    shotTime = 0;
    shotDirection = undefined;
    shotRecoveryFrame = -1;
    dashTime = 0;
    guardTime = 0;
    projectileGuardActive = false;
    defenseTime = 0;
    recoveryTime = 0;
    focusConfirmed = false;
    focusElapsed = 0;
    evidenceTime = 0;
    evidenceAttack = BOSS_ATTACK.NONE;
    contradictionTime = 0;
    expectedAttack = BOSS_ATTACK.NONE;
    routeDirection = 0;
    navigationDelay = 0;
}

function boss_tick(_dt) {
    if (shotRecoveryFrame >= 0) {
        shotRecoveryFrame += sprite_get_speed(sShootingBoss) * _dt;
        if (shotRecoveryFrame >= sprite_get_number(sShootingBoss)) shotRecoveryFrame = -1;
    }
    dashCooldown = max(0, dashCooldown - _dt);
    dodgeCooldown = max(0, dodgeCooldown - _dt);
    shotCooldown = max(0, shotCooldown - _dt);
    recoveryTime = max(0, recoveryTime - _dt);
    focusCooldown = max(0, focusCooldown - _dt);
    staggerTime = max(0, staggerTime - _dt);
    staggerCooldown = max(0, staggerCooldown - _dt);
    flashTime = max(0, flashTime - _dt);
    focusBreakTime = max(0, focusBreakTime - _dt);
    navigationDelay = max(0, navigationDelay - _dt);
}

function boss_observe(_dt) {
    var _state = target.stateMachine.state.name;
    var _dash = _state == PLAYER_STATES.DASHING;
    var _windup = target.shotFrame >= 0 && target.shotFrame < target.SHOT_RELEASE_FRAME;
    timeSinceDash += _dt;
    timeSinceShot += _dt;
    if (_dash && target.dashSerial != lastObservedDash) {
        lastObservedDash = target.dashSerial;
        timeSinceDash = 0;
    }
    if (_windup && !sawShotWindup) timeSinceShot = 0;
    sawShotWindup = _windup;
    var _clear = collision_line(x, y + 8, target.x, target.y + 8, oBlock, true, false) == noone;
    observations = {
        x: target.x, y: target.y, vx: target.velocity.x, vy: target.velocity.y,
        left: target.bbox_left, right: target.bbox_right, top: target.bbox_top, bottom: target.bbox_bottom,
        facing: target.facing, state: _state, dashing: _dash, windup: _windup,
        supported: target.on_solid(), clear: _clear
    };
    historyTime += _dt;
    if (historyTime >= .025 || array_length(history) == 0) {
        historyTime = 0;
        history[historyIndex] = { x: target.x, y: target.y };
        historyIndex = (historyIndex + 1) mod 24;
    }

    var _o = observations;
    var _toward = sign(x - _o.x);
    var _distance = abs(x - _o.x);
    var _approaching = _o.vx * _toward > .7;
    var _sample = history[(historyIndex - min(5, array_length(history)) + 24) mod 24];
    var _closing = abs(_sample.x - x) - _distance > 3;
    var _aligned = abs(y - _o.y) < 23 || (y - _o.y) * _o.vy > 0 && abs(y - _o.y) < 37;
    var _canDash = array_contains(target.powersList, "powerDash");
    dashConfidence = 0;
    if (_canDash && timeSinceDash >= target.DASH_RECHARGE * .9 && _clear && _distance <= 112 && _aligned) {
        dashConfidence = .19 + (_approaching ? .31 : 0) + (_closing ? .16 : 0)
            + (_o.facing == _toward ? .17 : 0) + (_distance < 75 ? .12 : 0);
        if (_o.vx * _toward < -.65) dashConfidence *= .34;
    }
    if (_o.dashing && expectedAttack == BOSS_ATTACK.DASH) dashConfidence = .78;

    shotConfidence = 0;
    if (_windup && _clear && !is_undefined(target.shotDirection)) {
        var _dx = x - _o.x;
        var _dy = y - _o.y;
        var _aim = target.shotDirection;
        var _along = _dx * _aim.x + _dy * _aim.y;
        var _miss = abs(_dx * _aim.y - _dy * _aim.x);
        if (_along > 0 && _along < 260 && _miss < 26) shotConfidence = .92;
    } else if (_clear && target.can_shoot() && _distance < 175 && _aligned && _o.facing == _toward) {
        shotConfidence = abs(_o.vx) < .6 ? .44 : .28;
    }
}

function boss_leave_focus(_reason) {
    boss_log("FOCUS_BREAK " + _reason);
    bossPosture = BOSS_POSTURE.COMBAT;
    focusBreakTime = .12;
    expectedAttack = BOSS_ATTACK.NONE;
    focusCooldown = .5;
    focusConfirmed = false;
    focusElapsed = 0;
    evidenceTime = 0;
    contradictionTime = 0;
}

function boss_update_focus(_threats, _dt) {
    var _hypothesis = dashConfidence >= shotConfidence ? BOSS_ATTACK.DASH : BOSS_ATTACK.SHOT;
    if (bossPosture == BOSS_POSTURE.FOCUS) {
        focusElapsed += _dt;
        var _confidence = expectedAttack == BOSS_ATTACK.DASH ? dashConfidence : shotConfidence;
        contradictionTime = _confidence < .35 ? contradictionTime + _dt : 0;
        if (!is_undefined(pendingThreat)) return;
        if (focusConfirmed && array_length(_threats) == 0) {
            boss_leave_focus("attack_resolved");
        } else if (focusElapsed >= 1) {
            boss_leave_focus("timeout");
        } else if (focusElapsed >= .12 && contradictionTime >= .08 && !focusConfirmed) {
            boss_leave_focus("contradiction");
        }
        return;
    }

    if (focusCooldown > 0 || max(dashConfidence, shotConfidence) < .72 || observations.dashing) {
        evidenceTime = 0;
        return;
    }
    if (evidenceAttack != _hypothesis) evidenceTime = 0;
    evidenceAttack = _hypothesis;
    evidenceTime += _dt;
    if (evidenceTime < .12) return;

    bossPosture = BOSS_POSTURE.FOCUS;
    expectedAttack = _hypothesis;
    shotDirection = undefined;
    shotTime = 0;
    focusConfirmed = false;
    focusElapsed = 0;
    contradictionTime = 0;
    boss_log("FOCUS_ENTER " + string(_hypothesis));
}
