frameDuration = 6;
fadeDuration = 1.5;
playFadeHalfDuration = 1.5;
playFadeTime = -1;
slideTime = 0;
slideCount = sprite_get_number(sCutsceneIntro);
sideBarWidth = 8;
var _minPanDistance = 24;
backgroundViewportWidth = room_width - 2 * sideBarWidth;
var _spriteWidth = sprite_get_width(sCutsceneIntro);
var _spriteHeight = sprite_get_height(sCutsceneIntro);
var _fitScale = min(
    (backgroundViewportWidth - _minPanDistance) / _spriteWidth,
    (room_height - _minPanDistance) / _spriteHeight
);
var _coverScale = 1.08 * max(backgroundViewportWidth / _spriteWidth, room_height / _spriteHeight);
backgroundWidth = round(_spriteWidth * _coverScale);
backgroundHeight = round(_spriteHeight * _coverScale);
finalFrameWidth = round(_spriteWidth * _fitScale);
finalFrameHeight = round(_spriteHeight * _fitScale);
panDirections = [
    [-1, 0],
    [0, 1],
    [0, -1],
    [1, 0],
    [0, 1],
    [0, -1],
    [-1, 0],
];

buttonWidth = 72;
buttonHeight = 24;
buttonGap = 4;
buttonLeft = 12;
buttonLabels = ["Play", "Sair"];
buttonTop = room_height - 12 - array_length(buttonLabels) * (buttonHeight + buttonGap) + buttonGap;
selectedButton = 0;
hoveredButton = -1;
usingGamepad = false;
previousMouseX = mouse_x;
previousMouseY = mouse_y;

menuInput = new InputManager();
upInput = menuInput.create_input()
    .add_gamepad_button(gp_padu)
    .add_gamepad_left_stick(INPUT_AXIS.UP);
downInput = menuInput.create_input()
    .add_gamepad_button(gp_padd)
    .add_gamepad_left_stick(INPUT_AXIS.DOWN);
confirmInput = menuInput.create_input()
    .add_gamepad_button(gp_face1);

function button_top(_index) {
    return buttonTop + _index * (buttonHeight + buttonGap);
}
