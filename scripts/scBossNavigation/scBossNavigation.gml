/// Testes das superfícies com a mesma máscara usada pelo movimento de oActor.
function boss_platform(_x, _y) {
    var _solid = instance_place(_x, _y + 1, oBlock);
    if (_solid != noone) return _solid;
    if (place_meeting(_x, _y, oOneWayBlock)) return noone;
    return instance_place(_x, _y + 1, oOneWayBlock);
}

function boss_position_clear(_x, _y) {
    return !check_room_limits_collision(_x - x, _y - y) && !place_meeting(_x, _y, oBlock);
}

function boss_walkable(_from, _to, _y) {
    var _dir = sign(_to - _from);
    repeat (abs(_to - _from)) {
        _from += _dir;
        if (!boss_position_clear(_from, _y) || boss_platform(_from, _y) == noone) return false;
    }
    return true;
}

/// Simula a mesma integração por pixels do ator e guarda as posições até o pouso.
function boss_simulate_route(_direction, _travel, _jump, _drop = 0, _dash = false) {
    var _px = x;
    var _py = y + _drop;
    var _vy = _jump ? -JUMP_SPEED : velocity.y;
    var _rx = _dash ? 0 : velocityReminder.x;
    var _ry = _jump || _drop > 0 || _dash ? 0 : velocityReminder.y;
    var _points = [];
    var _airborne = _jump || _drop > 0 || boss_platform(_px, _py) == noone;
    for (var _step = 0; _step < 96; _step++) {
        var _dashing = _dash && _step < _travel;
        if (_step < _travel) _rx += (_dashing ? DASH_SPEED : MOVE_SPEED) * _direction;
        var _dx = sign(_rx) * floor(abs(_rx));
        _rx -= _dx;
        repeat (abs(_dx)) {
            _px += sign(_dx);
            if (!boss_position_clear(_px, _py)) return undefined;
        }

        if (_dashing) {
            array_push(_points, { x: _px, y: _py });
            continue;
        }

        _vy = min(_vy + GRAVITY, MAX_FALL_SPEED);
        _ry += _vy;
        var _dy = sign(_ry) * floor(abs(_ry));
        _ry -= _dy;
        var _signY = sign(_dy);
        repeat (abs(_dy)) {
            var _nextY = _py + _signY;
            var _surface = _signY > 0 ? boss_platform(_px, _py) : noone;
            if (_surface != noone) {
                if (_airborne && _py - y > 152) return undefined;
                _vy = 0;
                _ry = 0;
                if (_airborne || _step >= _travel - 1) {
                    array_push(_points, { x: _px, y: _py });
                    return { x: _px, y: _py, points: _points, surface: _surface };
                }
                break;
            }
            if (!boss_position_clear(_px, _nextY)) return undefined;
            _py = _nextY;
            _airborne = true;
        }
        array_push(_points, { x: _px, y: _py });
    }
    return undefined;
}

function boss_drop_offset() {
    if (platformId == noone || place_meeting(x, y + 1, oBlock)) return 0;
    var _oneWay = instance_place(x, y + 1, oOneWayBlock);
    if (_oneWay == noone) return 0;
    var _offset = round(_oneWay.bbox_top - bbox_bottom + 1);
    for (var _dy = 1; _dy <= _offset; _dy++) {
        if (!boss_position_clear(x, y + _dy)) return 0;
    }
    return _offset;
}

function boss_make_plan(_direction, _travel, _jump, _drop, _edge = undefined) {
    var _route = boss_simulate_route(_direction, _travel, _jump, _drop);
    if (is_undefined(_route)) return undefined;
    return { direction: _direction, travel: _travel, jump: _jump, drop: _drop, edge: _edge,
        startPlatform: platformId, landing: _route };
}

function boss_find_edge(_direction) {
    for (var _distance = 1; _distance <= 112; _distance++) {
        var _edge = x + _distance * _direction;
        if (!boss_position_clear(_edge, y)) return undefined;
        if (boss_platform(_edge, y) == noone) {
            var _travel = ceil(_distance / MOVE_SPEED);
            var _plan = boss_make_plan(_direction, _travel, false, 0, _edge);
            if (!is_undefined(_plan) && _plan.landing.y > y + 8) return _plan;
            return undefined;
        }
    }
    return undefined;
}

function boss_route_score(_route) {
    var _vertical = abs(_route.y - target.y);
    var _distance = abs(_route.x - target.x);
    var _risk = point_distance(_route.x, _route.y, target.x, target.y) < 28 ? 65 : 0;
    var _cover = collision_line(_route.x, _route.y + 8, target.x, target.y + 8, oBlock, true, false) != noone;
    return _vertical * 1.5 + abs(_distance - 135) * .36 + _risk + (_cover ? 18 : 0);
}

function boss_choose_route() {
    var _best = undefined;
    var _score = boss_route_score({x:x, y:y}) - 8;
    var _plans = [];
    for (var _dir = -1; _dir <= 1; _dir += 2) {
        if (target.y > y + 18) array_push(_plans, boss_find_edge(_dir));
        for (var _travel = 8; _travel <= 48; _travel += 8) {
            array_push(_plans, boss_make_plan(_dir, _travel, true, 0));
        }
    }
    for (var _i = 0; _i < array_length(_plans); _i++) {
        var _plan = _plans[_i];
        if (is_undefined(_plan)) continue;
        var _value = boss_route_score(_plan.landing);
        if (_value < _score) {
            _score = _value;
            _best = _plan;
        }
    }
    return _best;
}

function boss_navigate(_grounded) {
    if (!is_undefined(movementPlan)) {
        var _plan = movementPlan;
        if (!is_undefined(_plan.edge)) {
            if (stuckTime > .12 || !instance_exists(_plan.landing.surface)
                    || !boss_position_clear(x + _plan.direction, y)
                    || (platformId == noone && abs(x - _plan.edge) > MOVE_SPEED + 1)) {
                movementPlan = undefined;
            } else {
                var _dir = _plan.direction;
                if (!_grounded || (x - _plan.edge) * _dir >= 0) {
                    movementPlan = undefined;
                    routeDirection = 0;
                    return { direction: 0 };
                }
                return { direction: _dir, dropPlan: true };
            }
        } else {
            if (_plan.jump || _plan.drop > 0 || (!_grounded && _plan.travel > 0)) {
                var _controls = { direction: _plan.travel > 0 ? _plan.direction : 0,
                    jump: _plan.jump, drop: _plan.drop };
                _plan.travel--;
                _plan.jump = false;
                _plan.drop = 0;
                return _controls;
            }
            movementPlan = undefined;
        }
    }
    if (!_grounded) return { direction: 0 };

    // Se o jogador já está abaixo da plataforma, descer por ela é uma rota direta.
    // A pontuação da patrulha não deve mandar o boss procurar a borda primeiro.
    if (target.bbox_bottom > bbox_bottom + 2) {
        var _offset = boss_drop_offset();
        if (_offset > 0) {
            var _landing = boss_simulate_route(0, 0, false, _offset);
            if (!is_undefined(_landing) && _landing.y > y) {
                routeDirection = 0;
                return { direction: 0, drop: _offset, dropPlan: true };
            }
        }
    }

    var _dx = target.x - x;
    var _toward = sign(_dx);
    var _distance = abs(_dx);
    if (navigationDelay <= 0) {
        routeDirection = _distance > 190 ? _toward : (_distance < 100 ? -_toward : patrolDirection);
        patrolDirection *= -1;
        navigationDelay = random_range(.38, .62);
        var _blocked = routeDirection != 0 && !boss_walkable(x, x + 4 * routeDirection, y);
        if (_blocked || abs(target.y - y) > 18) {
            movementPlan = boss_choose_route();
            if (!is_undefined(movementPlan)) return boss_navigate(_grounded);
        }
    }
    if (routeDirection != 0 && !boss_walkable(x, x + 4 * routeDirection, y)) {
        routeDirection *= -1;
        if (!boss_walkable(x, x + 4 * routeDirection, y)) routeDirection = 0;
    }
    return { direction: routeDirection };
}
