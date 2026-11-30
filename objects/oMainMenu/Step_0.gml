if (playFadeTime >= 0) {
    playFadeTime = min(playFadeHalfDuration, playFadeTime + delta_time / 1000000);
    if (playFadeTime >= playFadeHalfDuration) {
        global.startRoomRevealDuration = playFadeHalfDuration;
        room_goto(room_0_0);
    }
    exit;
}

slideTime += delta_time / 1000000;

if (!gamepad_is_connected(menuInput.gamepad)) {
    usingGamepad = false;
    for (var _pad = 0; _pad < gamepad_get_device_count(); _pad++) {
        if (gamepad_is_connected(_pad)) {
            menuInput.gamepad = _pad;
            break;
        }
    }
}
menuInput.run();

var _clicked = mouse_check_button_pressed(mb_left);
hoveredButton = -1;
for (var _i = 0; _i < array_length(buttonLabels); _i++) {
    var _top = button_top(_i);
    if (point_in_rectangle(mouse_x, mouse_y, buttonLeft, _top,
        buttonLeft + buttonWidth, _top + buttonHeight)) {
        hoveredButton = _i;
        break;
    }
}

if (_clicked || mouse_x != previousMouseX || mouse_y != previousMouseY) {
    usingGamepad = false;
}
previousMouseX = mouse_x;
previousMouseY = mouse_y;

var _padNavigate = upInput.check_pressed() || downInput.check_pressed();
var _padConfirm = confirmInput.check_pressed();
var _keyboardNavigate = keyboard_check_pressed(vk_up) || keyboard_check_pressed(vk_down)
    || keyboard_check_pressed(ord("W")) || keyboard_check_pressed(ord("S"));
var _keyboardConfirm = keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space);

if (_padNavigate || _padConfirm) usingGamepad = true;
if (_keyboardNavigate || _keyboardConfirm) usingGamepad = false;
if (_padNavigate || _keyboardNavigate) selectedButton = 1 - selectedButton;

var _activatedButton = -1;
if (_clicked && hoveredButton != -1) {
    _activatedButton = hoveredButton;
} else if (_keyboardConfirm || _padConfirm) {
    _activatedButton = selectedButton;
}

if (_activatedButton != -1) {
    if (_activatedButton == 0) {
        playFadeTime = 0;
    } else {
        game_end();
    }
}
