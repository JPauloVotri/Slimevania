if (instance_number(oGame) > 1) {
    instance_destroy();
    return;
}

var _minimapPosition = new Vector2(8, 8);
var _menuMapPosition = new Vector2(16, 36);
var _menuMapSize = new Vector2(
    view_get_wport(0) div 16 - 2,
    (view_get_hport(0) - 27) div 9 - 2
);

roomManager = new RoomManager();
musicManager = new MusicManager();
if (!instance_exists(oScenery)) instance_create_depth(0, 0, 1000, oScenery);
if (!instance_exists(oSceneryFront)) instance_create_depth(0, 0, -100, oSceneryFront);
miniMapDraw = new MapDraw(roomManager.map, _minimapPosition, 5, 5);
menuMapDraw = new MapDraw(roomManager.map, _menuMapPosition, _menuMapSize.x, _menuMapSize.y);
menuMapCenter = new Vector2(0, 0);
isPaused = false;
startRoomRevealDuration = 0;
if (room == room_0_0 && variable_global_exists("startRoomRevealDuration")) {
    startRoomRevealDuration = global.startRoomRevealDuration;
    global.startRoomRevealDuration = 0;
}
startRoomRevealRemaining = startRoomRevealDuration;
introPending = startRoomRevealDuration > 0;
introShadow = noone;
introTime = 0;
gunScenePlayed = false;
gunSceneShadow = noone;
gunSceneTime = 0;
gunSceneShots = 0;
demoEnding = false;
demoShadow = noone;
demoJumpTime = 0;
demoPlayerGround = undefined;
demoFade = 0;
demoSelection = 0;
demoButtons = ["Recomeçar", "Sair"];

function prepare_demo_ending() {
    demoEnding = true;
    if (deathPlayer != noone) {
        // Um tiro já em voo ainda pode derrotar o boss no mesmo frame.
        deathPlayer = noone;
        audio_resume_all();
    }
    with (oPlayer) {
        isDying = false;
        start_cutscene();
        actorManager.healActor(hits);
        if (!set_size_level(0)) {
            // Dá espaço para recuperar o tamanho se o jogador estiver encostado na arena.
            x = room_width * .5;
            y = 288;
            set_size_level(0);
        }
        sprite_index = ANIM_SPRITES.idle[sizeLevel];
        image_speed = 1;
        shotsOnLevel = 0;
        shotFrame = -1;
        velocity.rewrite(0, 0);
        velocityReminder.rewrite(0, 0);
    }
}

function start_demo_celebration() {
    // A abertura na parede direita fica acima do primeiro degrau da arena.
    demoShadow = instance_create_layer(room_width - 17, 296, "Game", oShadow);
    demoShadow.scriptedCutscene = true;
    demoShadow.image_xscale = -1;
    var _direction = sign(demoShadow.x - oPlayer.x);
    if (_direction != 0) {
        oPlayer.facing = _direction;
        oPlayer.image_xscale = _direction;
    }
}

function demo_button_bounds(_index) {
    var _cx = floor(display_get_gui_width() * .5);
    var _top = floor(display_get_gui_height() * .5) + 24 + _index * 28;
    return [_cx - 58, _top, _cx + 58, _top + 22];
}

function update_demo_ending() {
    musicManager.update();
    if (demoFade >= 1) {
        var _clicked = false;
        if (inputKeys.uiUp.check_pressed() || inputKeys.uiDown.check_pressed()) {
            demoSelection = 1 - demoSelection;
            sfx(sndMenuMove, .4, 0);
        }
        var _mx = device_mouse_x_to_gui(0);
        var _my = device_mouse_y_to_gui(0);
        for (var _i = 0; _i < array_length(demoButtons); _i++) {
            var _bounds = demo_button_bounds(_i);
            if (mouse_check_button_pressed(mb_left)
                    && point_in_rectangle(_mx, _my, _bounds[0], _bounds[1], _bounds[2], _bounds[3])) {
                demoSelection = _i;
                _clicked = true;
            }
        }
        if (_clicked || inputKeys.confirm.check_pressed() || keyboard_check_pressed(vk_space)) {
            if (demoSelection == 0) {
                audio_stop_all();
                game_restart();
            } else {
                game_end();
            }
        }
        return;
    }

    if (is_undefined(demoPlayerGround)) {
        with (oPlayer) {
            // Desce das plataformas para que os dois se encontrem no piso da arena.
            velocity.x = 2 * sign(clamp(x, 102, 530) - x);
            if (on_solid() && velocity.y >= 0) {
                collide_y();
                if (instance_place(x, y + 1, oOneWayBlock) != noone
                        && !place_meeting(x, y + 2, oBlock)) y += 2;
            }
            velocity.y = min(velocity.y + GRAVITY, MAX_FALL_SPEED);
            move(velocity);
            if (y >= 311 && x >= 101 && x <= 531 && on_solid()) {
                other.demoPlayerGround = y;
                velocity.rewrite(0, 0);
            }
        }
    }
    if (demoShadow == noone) return;

    var _dt = min(delta_time / 1000000, .1);
    var _targetX = clamp(oPlayer.x, 102, 530) + 26;
    if (demoJumpTime == 0 && (demoShadow.x > _targetX || is_undefined(demoPlayerGround))) {
        with (demoShadow) {
            var _oldX = x;
            x = max(_targetX, x - 116 * _dt);
            sprite_index = x < _oldX ? sWalkingShadow : sIdleShadow;
            y = lerp(296, 312, clamp((566 - x) / 18, 0, 1));
        }
        return;
    }

    var _period = .48;
    var _playerStartsAt = 3 * _period;
    var _previous = demoJumpTime;
    demoJumpTime += _dt;
    if (_previous == 0 || floor(_previous / _period) < floor(demoJumpTime / _period)) {
        sfx(sndJump, .55);
    }
    demoShadow.sprite_index = sIdleShadow;
    demoShadow.y = 312 - 22 * sin(pi * ((demoJumpTime mod _period) / _period));

    if (demoJumpTime >= _playerStartsAt) {
        var _playerTime = demoJumpTime - _playerStartsAt;
        var _phase = (_playerTime mod _period) / _period;
        if (_previous < _playerStartsAt || floor((_previous - _playerStartsAt) / _period) < floor(_playerTime / _period)) {
            sfx(sndJump, .7);
        }
        oPlayer.y = demoPlayerGround - 25 * sin(pi * _phase);
        oPlayer.play_animation(_phase < .5 ? "jump" : "fall");
        oPlayer.image_index = min(oPlayer.image_number - 1, floor((_phase * 2 mod 1) * oPlayer.image_number));
        demoFade = min(1, _playerTime / 3);
    }
}

function update_gun_scene() {
    var _dt = delta_time / 1000000;
    gunSceneTime += _dt;

    // Dois ciclos completos da animação, com o disparo no quadro 4.
    var _windup = .65;
    if (gunSceneTime < _windup) return;

    var _animationSpeed = sprite_get_speed(sShootingShadow);
    var _shotDuration = sprite_get_number(sShootingShadow) / _animationSpeed;
    var _shotInterval = _shotDuration + .12;
    var _releaseTime = 4 / _animationSpeed;
    while (gunSceneShots < 2 && gunSceneTime >= _windup + gunSceneShots * _shotInterval + _releaseTime) {
        var _shot = instance_create_layer(gunSceneShadow.x + 6, gunSceneShadow.y + 11, "Game", oProjectile);
        _shot.sprite_index = sProjectileShadow;
        _shot.launch(new Vector2(1, 0));
        sfx_at(sndShoot, _shot.x, _shot.y, .7, .08);
        gunSceneShots++;
    }

    var _shrinkAt = _windup + _shotInterval + _shotDuration;
    var _walkAt = _shrinkAt + .25;
    with (gunSceneShadow) {
        if (other.gunSceneTime < _shrinkAt) {
            sprite_index = sShootingShadow;
            image_speed = 0;
            image_index = min(image_number - 1,
                floor(((other.gunSceneTime - _windup) mod _shotInterval) * _animationSpeed));
            exit;
        }

        if (mask_index != sIdleMediumShadow) {
            mask_index = sIdleMediumShadow;
            sprite_index = sIdleMediumShadow;
            image_index = 0;
            image_speed = 1;
            sfx(sndShrink, .45);
        }

        if (other.gunSceneTime >= _walkAt) {
            // O vão no chão vai de x=576 a x=592. A Sombra cai pelo centro.
            x = min(584, x + 54 * _dt);
            if (x == 584) {
                sprite_index = sIdleMediumShadow;
                velocity.y += 420 * _dt;
                y += velocity.y * _dt;
            } else {
                sprite_index = sWalkingMediumShadow;
            }
        }
    }
}
powerupNotice = undefined;
powerupNoticeReadyAt = 0;
pauseBackground = noone;
deathPlayer = noone;
deathFrozen = false;
respawnPending = false;

/// Mantém ativos apenas a apresentação da cena e o jogador que está morrendo.
function freeze_death_scene() {
    var _player = deathPlayer;
    with (all) {
        if (id != _player && object_index != oGame && object_index != oCamera) {
            instance_deactivate_object(id);
        }
    }
    deathFrozen = true;
    _player.image_speed = 1;
}

function return_to_spawn() {
    if (respawnPending) return;
    respawnPending = true;
    instance_activate_all();
    if (room != room_0_0) room_goto(room_0_0);
}

function finish_respawn() {
    deathPlayer.respawn();
    with (oEnemy) {
        if (enemyState != ENEMY_STATE.DEAD) health = MAX_LIFE;
    }
    with (oBoss) {
        if (!isDying) reset_encounter();
    }
    with (oCamera) {
        clear_death_surface();
        snap_to_player();
    }
    deathPlayer = noone;
    deathFrozen = false;
    respawnPending = false;
    audio_resume_all();
}

#region Inputs
    gamepads = []; // Variável que será usada para listagem de controles.
    inputManager = new InputManager();

    inputKeys = {
        right: inputManager.create_input()
            .add_keyboard_key(vk_right)
            .add_keyboard_key(ord("D"))
            .add_gamepad_button(gp_padr)
            .add_gamepad_left_stick(INPUT_AXIS.RIGHT),

        left: inputManager.create_input()
            .add_keyboard_key(vk_left)
            .add_keyboard_key(ord("A"))
            .add_gamepad_button(gp_padl)
            .add_gamepad_left_stick(INPUT_AXIS.LEFT),

        up: inputManager.create_input()
            .add_keyboard_key(vk_up)
            .add_keyboard_key(ord("W"))
            .add_gamepad_button(gp_padu)
            .add_gamepad_left_stick(INPUT_AXIS.UP),

        down: inputManager.create_input()
            .add_keyboard_key(vk_down)
            .add_keyboard_key(ord("S"))
            .add_gamepad_button(gp_padd)
            .add_gamepad_left_stick(INPUT_AXIS.DOWN),

        pad1: inputManager.create_input()
            .add_keyboard_key(vk_space)
            .add_gamepad_button(gp_face1),

        pad2: inputManager.create_input()
            .add_keyboard_key(ord("Z"))
            .add_keyboard_key(vk_enter)
            .add_gamepad_button(gp_face2),

        pad3: inputManager.create_input()
            .add_keyboard_key(vk_shift)
            .add_gamepad_button(gp_face3),

        shoulderRight: inputManager.create_input()
            .add_keyboard_key(ord("E"))
            .add_gamepad_button(gp_shoulderr),

        shoulderLeft: inputManager.create_input()
            .add_keyboard_key(ord("Q"))
            .add_gamepad_button(gp_shoulderl),

        start: inputManager.create_input()
            .add_keyboard_key(vk_escape)
            .add_gamepad_button(gp_start),

        uiRight: inputManager.create_input()
            .add_keyboard_key(vk_right)
            .add_keyboard_key(ord("D"))
            .add_gamepad_button(gp_padr)
            .add_gamepad_left_stick(INPUT_AXIS.RIGHT),

        uiLeft: inputManager.create_input()
            .add_keyboard_key(vk_left)
            .add_keyboard_key(ord("A"))
            .add_gamepad_button(gp_padl)
            .add_gamepad_left_stick(INPUT_AXIS.LEFT),

        uiUp: inputManager.create_input()
            .add_keyboard_key(vk_up)
            .add_keyboard_key(ord("W"))
            .add_gamepad_button(gp_padu)
            .add_gamepad_left_stick(INPUT_AXIS.UP),

        uiDown: inputManager.create_input()
            .add_keyboard_key(vk_down)
            .add_keyboard_key(ord("S"))
            .add_gamepad_button(gp_padd)
            .add_gamepad_left_stick(INPUT_AXIS.DOWN),

        next: inputManager.create_input()
            .add_keyboard_key(vk_pagedown)
            .add_keyboard_key(ord("E"))
            .add_gamepad_button(gp_shoulderr),

        previous: inputManager.create_input()
            .add_keyboard_key(vk_pageup)
            .add_keyboard_key(ord("Q"))
            .add_gamepad_button(gp_shoulderl),

        start: inputManager.create_input()
            .add_keyboard_key(vk_escape)
            .add_gamepad_button(gp_start),

        confirm: inputManager.create_input()
            .add_keyboard_key(vk_enter)
            .add_gamepad_button(gp_face1),

        cancel: inputManager.create_input()
            .add_gamepad_button(gp_face2),
    };
#endregion

/// Retorna a direção de saída do player da sala.
/// @param {Real} _x Posição X do player.
/// @param {Real} _y Posição Y do player.
/// @returns {Struct.Vector2}
function get_transition_direction(_x, _y) {
    var _out_left   = _x < 0;
    var _out_right  = _x >= room_width;
    var _out_top    = _y < 0;
    var _out_bottom = _y >= room_height;

    return new Vector2(_out_right - _out_left, _out_bottom - _out_top);
}

/// Alterna o estado de pausa do jogo.
function toggle_pause_game() {
    isPaused = !isPaused;

    if (isPaused) {
        instance_deactivate_all(true);
        audio_pause_all();
        sfx(sndPause, .6, 0);
        open_pause_menu();
        menuMapCenter.rewriteRW(roomManager.get_current_room_position());
    } else {
        instance_activate_all();
        audio_resume_all();
    }
}

function show_powerup_notice(_notice) {
    powerupNotice = _notice;
    powerupNoticeReadyAt = 0;
    isPaused = true;
    audio_pause_all();
}

/// Mantém a câmera ativa para desenhar a cena congelada e a janela.
function freeze_for_powerup_notice(_camera) {
    var _game = id;
    with (all) {
        if (id != _game && id != _camera) instance_deactivate_object(id);
    }
    powerupNoticeReadyAt = current_time + 1500;
}

function close_powerup_notice() {
    powerupNotice = undefined;
    isPaused = false;
    // Enter também é a tecla de tiro.
    inputKeys.pad2.fully_press();
    instance_activate_all();
    audio_resume_all();
}

/// Cria e abre o menu de pausa com as opções disponíveis para o jogador.
/// @returns {Id.Instance.oMenu} A instância do menu de pausa aberta.
function open_pause_menu() {
    var _options = [
        new MenuOption("Continuar", function(_menuInstance) {
            instance_destroy(_menuInstance);
        }),
        new MenuOption("Salvar"),
        new MenuOption("Carregar"),
        new MenuOption("Opções"),
        new MenuOption("Reiniciar", function(_menuInstance) {
            instance_destroy(_menuInstance);
            audio_stop_all();
            game_restart();
        }),
        new MenuOption("Sair", function() {
            game_end();
        }),
    ];

    return menu(0, 0, [-1, 0], [-1, 0], [4, 4, 1, 4], _options, ftPixelOperator, undefined, true, function(_menu) {
        var _cellSize = new Vector2(16, 9);
        var _margin = _cellSize.copy().scaleRW(1.5).rndRW();
        var _menuHeight = 0;

        /// @self Id.Instance.oMenu
        with (_menu) {
            inputs.previous = INPUT_KEYS.previous;
            inputs.next = INPUT_KEYS.next;

            _menuHeight = heightFull + margin.bottom;
        }

        var _mapSpace = new Vector2(
            view_get_wport(0) - _margin.x * 2,
            view_get_hport(0) - _menuHeight - _margin.y * 2
        );
        var _mapSize = new Vector2(
            _mapSpace.x div _cellSize.x,
            _mapSpace.y div _cellSize.y
        );
        var _mapPosition = new Vector2(
            _margin.x,
            view_get_hport(0) - _margin.y - _mapSize.y * _cellSize.y
        );

        menuMapDraw.set_position(_mapPosition);
        menuMapDraw.set_size(_mapSize.x, _mapSize.y);
    })
    .set_on_draw(function(_menu) {
        draw_set_color(C_MANTLE);

        /// @self Id.Instance.oMenu
        with (_menu) {
            draw_rectangle(0, heightFull + margin.bottom, view_get_wport(0), view_get_hport(0), false);
        }

        menuMapDraw.draw(roomManager.get_current_room_position(), menuMapCenter);

        // TODO: Apenas para testes. Remover depois.
        draw_set_color(c_red);
        draw_rectangle(mouse_x, mouse_y, mouse_x, mouse_y, false);
    })
    .set_option_draw(function(_menu, _option, _x, _y, _isHovered) {
        draw_set_halign(fa_center);

        /// @self Id.Instance.oMenu
        with (_menu) {
            draw_set_color(_isHovered ? colors.hover : colors.text);
            draw_text(_x + optionsSize.x div 2 - optionsBorder.left, _y, _option.label);

            if (_isHovered) {
                draw_rectangle(
                    _x - optionsBorder.left,
                    _y - optionsBorder.top,
                    _x - optionsBorder.right + optionsSize.x - 1,
                    _y - optionsBorder.top + 1,
                    false
                );
            }
        }
    })
    .set_on_destroy(function(_menu) {
        toggle_pause_game();
    });
}
