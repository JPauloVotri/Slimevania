function boss_overlap(_box, _left, _top, _right, _bottom) {
    return _box.left <= _right && _box.right >= _left && _box.top <= _bottom && _box.bottom >= _top;
}

/// Projeta caixas até o primeiro bloqueio, incluindo o trecho percorrido entre amostras.
function boss_trace_threat(_kind, _key, _x, _y, _vx, _vy, _left, _top, _right, _bottom, _steps, _dt) {
    var _path = [];
    var _tti = infinity;
    var _bossX = x;
    var _bossY = y;
    for (var _i = 0; _i < _steps; _i++) {
        var _nextX = _x + _vx;
        var _nextY = _y + _vy;
        var _blocked = false;
        if (collision_rectangle(_nextX + _left, _y + _top, _nextX + _right, _y + _bottom, oBlock, true, false) != noone) {
            if (_kind == BOSS_ATTACK.SHOT) break;
            _nextX = _x;
            _vx = 0;
            _blocked = true;
        }
        if (collision_rectangle(_nextX + _left, _nextY + _top, _nextX + _right, _nextY + _bottom, oBlock, true, false) != noone
                || (_vy > 0 && collision_line(_nextX, _y + _bottom, _nextX, _nextY + _bottom, oOneWayBlock, true, false) != noone)) {
            _nextY = _y;
            _vy = 0;
            _blocked = true;
        }
        var _box = { left: min(_x, _nextX) + _left, top: min(_y, _nextY) + _top,
            right: max(_x, _nextX) + _right, bottom: max(_y, _nextY) + _bottom };
        array_push(_path, _box);
        // Considera a inércia imediata da ação atual, limitada pela geometria.
        if (_i < 4 && boss_position_clear(_bossX + velocity.x, _bossY + velocity.y)) {
            _bossX += velocity.x;
            _bossY += velocity.y;
        }
        if (boss_overlap(_box, bbox_left + _bossX - x, bbox_top + _bossY - y,
                bbox_right + _bossX - x, bbox_bottom + _bossY - y)) _tti = min(_tti, (_i + 1) * _dt);
        if ((_vx == 0 && _vy == 0) || (_kind == BOSS_ATTACK.SHOT && _blocked)) break;
        _x = _nextX;
        _y = _nextY;
    }
    return { kind: _kind, key: _key, path: _path, tti: _tti };
}

function boss_threats(_dt) {
    var _threats = [];
    var _o = observations;
    if (_o.dashing && abs(_o.vx) + abs(_o.vy) > 0 && point_distance(x, y, _o.x, _o.y) < 155) {
        var _steps = max(1, ceil(target.DASH_DURATION / _dt - target.stateMachine.time));
        var _reach = target.DASH_HIT_REACH[target.sizeLevel];
        array_push(_threats, boss_trace_threat(BOSS_ATTACK.DASH, lastObservedDash, _o.x, _o.y, _o.vx, _o.vy,
            -_reach, _o.top - _o.y, _reach, _o.bottom - _o.y, _steps, _dt));
    }
    for (var _i = array_length(handledProjectiles) - 1; _i >= 0; _i--) {
        if (!instance_exists(handledProjectiles[_i])) array_delete(handledProjectiles, _i, 1);
    }
    var _steps = ceil(.55 / _dt);
    var _boss = id;
    with (oProjectile) {
        if (object_index != oProjectile || hasImpacted || point_distance(x, y, other.x, other.y) > SPEED * _steps + 48) continue;
        var _projectile = id;
        with (_boss) {
            array_push(_threats, boss_observe_projectile(_projectile, _steps, _dt));
        }
    }
    return _threats;
}

function boss_observe_projectile(_shot, _steps, _dt) {
    return boss_trace_threat(BOSS_ATTACK.SHOT, _shot.id, _shot.x, _shot.y, _shot.velocity.x, _shot.velocity.y,
        _shot.bbox_left - _shot.x, _shot.bbox_top - _shot.y, _shot.bbox_right - _shot.x,
        _shot.bbox_bottom - _shot.y, _steps, _dt);
}

function boss_update_reaction(_threats, _grounded, _dt) {
    var _urgent = undefined;
    for (var _i = 0; _i < array_length(_threats); _i++) {
        var _t = _threats[_i];
        if (_t.tti == infinity) continue;
        if (_t.kind == BOSS_ATTACK.DASH ? _t.key == handledDash : array_contains(handledProjectiles, _t.key)) continue;
        if (is_undefined(_urgent) || _t.tti < _urgent.tti) _urgent = _t;
    }
    if (is_undefined(_urgent)) {
        pendingThreat = undefined;
        return;
    }
    if (bossPosture == BOSS_POSTURE.FOCUS) focusConfirmed = true;
    if (is_undefined(pendingThreat) || pendingThreat.kind != _urgent.kind || pendingThreat.key != _urgent.key) {
        pendingThreat = _urgent;
        var _fast = bossPosture == BOSS_POSTURE.FOCUS;
        reactionTime = _fast ? random_range(.035, .065) : random_range(.185, .275);
        if (_urgent.kind == BOSS_ATTACK.SHOT) reactionTime += .08;
        boss_log("REACTION_STARTED " + string(_urgent.kind) + " " + string(reactionTime));
        return;
    }
    pendingThreat = _urgent;
    reactionTime -= _dt;
    if (reactionTime > 0) return;

    if (_urgent.kind == BOSS_ATTACK.DASH) {
        handledDash = _urgent.key;
    } else {
        array_push(handledProjectiles, _urgent.key);
    }
    pendingThreat = undefined;
    if (recoveryTime <= 0 && boss_try_defense(_urgent, _threats, _grounded, _dt)) return;
    boss_log("DEFENSE_REJECTED no_safe_route_or_cooldown");
}

/// Iguala a posição prevista da hitbox ao tempo de cada ameaça, inclusive tiros simultâneos.
function boss_route_avoids(_route, _threats, _guardSteps) {
    var _points = _route.points;
    var _last = array_length(_points) - 1;
    for (var _i = 0; _i < array_length(_threats); _i++) {
        var _threat = _threats[_i];
        for (var _step = 0; _step < array_length(_threat.path); _step++) {
            var _pos = _points[min(_last, _step)];
            if (boss_overlap(_threat.path[_step], bbox_left + _pos.x - x, bbox_top + _pos.y - y,
                    bbox_right + _pos.x - x, bbox_bottom + _pos.y - y)) {
                if (_threat.kind == BOSS_ATTACK.SHOT && _step < _guardSteps) break;
                return false;
            }
        }
    }
    return point_distance(_route.x, _route.y, target.x, target.y) >= 24;
}

function boss_try_defense(_urgent, _threats, _grounded, _dt) {
    var _away = x < target.x ? -1 : 1;
    var _offset = _grounded ? boss_drop_offset() : 0;
    var _steps = ceil(.18 / _dt);
    if (dodgeCooldown <= 0) {
        var _options = _urgent.kind == BOSS_ATTACK.DASH
            ? [[0, _grounded, 0], [_away, _grounded, 0], [0, false, _offset], [_away, false, 0]]
            : [[_away, false, 0], [_away, _grounded, 0], [0, _grounded, 0], [0, false, _offset]];
        for (var _i = 0; _i < array_length(_options); _i++) {
            var _option = _options[_i];
            if (_option[0] == 0 && !_option[1] && _option[2] == 0) continue;
            var _route = boss_simulate_route(_option[0], _steps, _option[1], _option[2]);
            if (is_undefined(_route) || !boss_route_avoids(_route, _threats, 0)) continue;
            movementPlan = undefined;
            shotDirection = undefined;
            shotTime = 0;
            dodgeCooldown = DODGE_COOLDOWN;
            defenseTime = _steps * _dt;
            defenseDirection = _option[0];
            boss_start_vertical(_option[1], _option[2]);
            return true;
        }
    }
    if (_urgent.kind != BOSS_ATTACK.SHOT || dashCooldown > 0) return false;
    for (var _dir = _away; _dir != 0; _dir = _dir == _away ? -_away : 0) {
        var _route = boss_simulate_route(_dir, ceil(DASH_DURATION / _dt), false, 0, true);
        if (!is_undefined(_route) && boss_route_avoids(_route, _threats, ceil(DASH_GUARD / _dt))) {
            boss_begin_dash(_dir);
            return true;
        }
    }
    return false;
}

function boss_begin_dash(_direction) {
    facing = _direction;
    dashTime = DASH_DURATION;
    dashHitPlayer = false;
    guardTime = DASH_GUARD;
    projectileGuardActive = true;
    dashCooldown = DASH_COOLDOWN;
    movementPlan = undefined;
    shotDirection = undefined;
    shotTime = 0;
    velocityReminder.rewrite(0, 0);
}

function boss_start_vertical(_jump, _drop) {
    if (_drop > 0) {
        y += _drop;
        velocityReminder.y = 0;
    } else if (_jump) {
        velocity.y = -JUMP_SPEED;
        velocityReminder.y = 0;
    }
}

function boss_shot_clear(_sx, _sy, _ex, _ey) {
    // Testa os cantos da máscara 4 × 4 usada pelo projétil, inclusive na saída da boca.
    for (var _dx = -2; _dx <= 1; _dx += 3) {
        for (var _dy = -2; _dy <= 1; _dy += 3) {
            if (collision_line(_sx + _dx, _sy + _dy, _ex + _dx, _ey + _dy, oBlock, true, false) != noone
                    || (_ey > _sy && collision_line(_sx + _dx, _sy + _dy, _ex + _dx, _ey + _dy,
                        oOneWayBlock, true, false) != noone)) return false;
        }
    }
    return true;
}

function boss_choose_shot() {
    var _sy = y + 9;
    var _centerX = automaticCommands ? (observations.left + observations.right) * .5 : x + facing * 160;
    var _centerY = automaticCommands ? (observations.top + observations.bottom) * .5 : _sy;
    var _lead = game_get_speed(gamespeed_fps) * .17;
    var _leadX = automaticCommands ? clamp(observations.vx * _lead, -24, 24) : 0;
    var _leadY = automaticCommands ? clamp(observations.vy * _lead, -18, 18) : 0;

    // Se a previsão apontar para o chão ou uma parede, tenta o centro atual do jogador.
    for (var _factor = 1; _factor >= 0; _factor--) {
        var _ex = _centerX + _leadX * _factor;
        var _ey = _centerY + _leadY * _factor;
        var _sx = x + 4 * sign(_ex - x);
        var _distance = point_distance(_sx, _sy, _ex, _ey);
        if (_distance < 10 || _distance > 230 || !boss_shot_clear(_sx, _sy, _ex, _ey)) continue;
        return { x: _sx, y: _sy, direction: new Vector2((_ex - _sx) / _distance, (_ey - _sy) / _distance) };
    }
    return undefined;
}

function boss_update_shot(_shoot, _dt) {
    if (bossPosture != BOSS_POSTURE.COMBAT) return;
    if (!is_undefined(shotDirection)) {
        shotTime += _dt;
        if (shotTime < SHOT_WINDUP) {
            bossAction = BOSS_ACTION.SHOOT_WINDUP;
            return;
        }
        var _shot = boss_choose_shot();
        shotDirection = undefined;
        shotCooldown = SHOT_COOLDOWN;
        if (!is_undefined(_shot)) {
            bossAction = BOSS_ACTION.SHOOT_RELEASE;
            shotRecoveryFrame = SHOT_RELEASE_FRAME;
            recoveryTime = (sprite_get_number(sShootingBoss) - SHOT_RELEASE_FRAME) / sprite_get_speed(sShootingBoss);
            var _direction = _shot.direction;
            if (abs(_direction.x) > .05) facing = sign(_direction.x);
            with (instance_create_depth(_shot.x, _shot.y, depth - 1, oProjectileBoss)) {
                launch(_direction);
            }
        }
        return;
    }
    if (recoveryTime > 0) {
        bossAction = BOSS_ACTION.SHOOT_RECOVERY;
        return;
    }
    if (!_shoot || shotCooldown > 0 || focusBreakTime > 0) return;

    var _shot = boss_choose_shot();
    if (is_undefined(_shot)) return;
    shotDirection = _shot.direction;
    shotTime = 0;
    bossAction = BOSS_ACTION.SHOOT_WINDUP;
}

function boss_apply_controls(_controls, _grounded, _dt) {
    var _direction = _controls[$ "direction"] ?? ((_controls[$ "right"] ?? false) - (_controls[$ "left"] ?? false));
    var _drop = _controls[$ "drop"] ?? 0;
    var _jump = _grounded && (_controls[$ "jump"] ?? false);
    if (!automaticCommands && _jump && is_undefined(boss_simulate_route(_direction, 12, true))) _jump = false;
    if (!automaticCommands && _grounded && (_controls[$ "fall"] ?? false)) {
        var _offset = boss_drop_offset();
        if (_offset > 0 && !is_undefined(boss_simulate_route(0, 0, false, _offset))) _drop = _offset;
    }
    if (!automaticCommands && (_controls[$ "dash"] ?? false) && dashCooldown <= 0 && recoveryTime <= 0) {
        var _dir = _direction == 0 ? facing : _direction;
        if (!is_undefined(boss_simulate_route(_dir, ceil(DASH_DURATION / _dt), false, 0, true))) boss_begin_dash(_dir);
    }

    ignoreSlopeUp = true;
    ignoreSlopeDown = true;
    if (dashTime > 0) {
        image_xscale = facing;
        var _startLeft = bbox_left;
        var _startRight = bbox_right;
        velocity.rewrite(facing * DASH_SPEED, 0);
        move(velocity);
        if (!dashHitPlayer) {
            var _player = collision_rectangle(min(_startLeft, bbox_left), bbox_top,
                max(_startRight, bbox_right), bbox_bottom, oPlayer, false, false);
            if (_player != noone) {
                dashHitPlayer = true;
                _player.actorManager.hit(DASH_DAMAGE);
            }
        }
        dashTime = max(0, dashTime - _dt);
        guardTime = max(0, guardTime - _dt);
        bossAction = BOSS_ACTION.DEFENSIVE_DASH;
        if (velocity.x == 0) dashTime = 0;
        if (dashTime <= 0) {
            guardTime = 0;
            recoveryTime = DEFENSE_RECOVERY;
        }
        return;
    }

    boss_start_vertical(_jump, _drop);
    if (defenseTime > 0) _direction = defenseDirection;
    if (bossPosture == BOSS_POSTURE.STAGGERED || recoveryTime > 0) _direction = 0;
    if (_direction != 0 && _grounded && !_jump && _drop == 0 && defenseTime <= 0
            && !(_controls[$ "dropPlan"] ?? false) && !boss_walkable(x, x + 4 * _direction, y)) _direction = 0;
    velocity.x = _direction * MOVE_SPEED;
    if (_direction == 0) velocityReminder.x = 0;
    velocity.y = min(velocity.y + GRAVITY, MAX_FALL_SPEED);
    var _previousX = x;
    move(velocity);
    stuckTime = _direction != 0 && x == _previousX ? stuckTime + _dt : 0;
    if (_direction != 0) facing = _direction;
    var _airborne = boss_platform(x, y) == noone;
    bossAction = _airborne ? (velocity.y < 0 ? BOSS_ACTION.JUMP : BOSS_ACTION.FALL)
        : (_direction == 0 ? BOSS_ACTION.IDLE_BRIEF : BOSS_ACTION.MOVE);
    if (_controls[$ "dropPlan"] ?? false) bossAction = BOSS_ACTION.DROP_PLAN;

    if (bossPosture == BOSS_POSTURE.STAGGERED) {
        bossAction = BOSS_ACTION.HURT;
    } else if (defenseTime > 0) {
        bossAction = BOSS_ACTION.EVADE;
        defenseTime = max(0, defenseTime - _dt);
        if (defenseTime <= 0) recoveryTime = DEFENSE_RECOVERY;
    } else {
        var _shoot = automaticCommands ? !is_undefined(observations) && !is_undefined(target) && target != noone
            : (_controls[$ "shoot"] ?? false);
        boss_update_shot(_shoot, _dt);
    }
}

function boss_present() {
    var _sprite = sIdleBoss;
    var _defending = bossAction == BOSS_ACTION.DEFENSIVE_DASH || bossAction == BOSS_ACTION.EVADE;
    var _aiming = bossAction == BOSS_ACTION.SHOOT_WINDUP || shotRecoveryFrame >= 0;
    if (_aiming) {
        _sprite = sShootingBoss;
        if (!is_undefined(shotDirection) && abs(shotDirection.x) > .05) facing = sign(shotDirection.x);
    } else if (_defending || bossAction == BOSS_ACTION.MOVE || bossAction == BOSS_ACTION.DROP_PLAN) {
        _sprite = sWalkingBoss;
    } else if (bossAction == BOSS_ACTION.JUMP) {
        _sprite = sJumpingBoss;
    } else if (bossAction == BOSS_ACTION.FALL) {
        _sprite = sFallingBoss;
    }
    image_xscale = facing;
    image_blend = flashTime > 0 ? c_yellow : (projectileGuardActive ? c_aqua
        : (bossPosture == BOSS_POSTURE.FOCUS ? merge_color(c_white, c_aqua, .48)
        : (focusBreakTime > 0 ? merge_color(c_white, c_aqua, .25 * focusBreakTime / .12) : c_white)));
    if (sprite_index != _sprite) {
        sprite_index = _sprite;
        image_index = 0;
    }
    var _airborne = _sprite == sJumpingBoss || _sprite == sFallingBoss;
    image_speed = _aiming || _defending || _airborne ? 0 : 1;
    if (_aiming) image_index = shotRecoveryFrame >= 0 ? floor(shotRecoveryFrame)
        : min(SHOT_RELEASE_FRAME - 1, floor(SHOT_RELEASE_FRAME * shotTime / SHOT_WINDUP));
    if (_airborne) image_index = min(2, floor(abs(velocity.y)));
    if (_defending) image_index = 2;

    if (bossAction == BOSS_ACTION.DEFENSIVE_DASH) {
        with (instance_create_depth(x, y, depth + 1, oTrace)) {
            sprite_index = other.sprite_index;
            image_index = other.image_index;
            image_xscale = other.image_xscale;
            image_blend = c_aqua;
            image_speed = 0;
            image_alpha = .45;
            on_step = function(_trace) {
                _trace.image_alpha -= .10;
                if (_trace.image_alpha <= 0) instance_destroy(_trace, false);
            };
        }
    }
}
