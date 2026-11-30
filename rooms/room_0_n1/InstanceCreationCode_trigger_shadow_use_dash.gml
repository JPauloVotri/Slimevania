object = oShadow;

on_trigger = function(_instance) {
    var _walkSpeed = _instance.MOVEMENT_SPEED;
    _instance.MOVEMENT_SPEED = 0;

    var _ts = time_source_create(
        time_source_game, .5, time_source_units_seconds,
        function(_shadow, _walkSpeed) {
            if (instance_exists(_shadow)) {
                _shadow.keys.usePower = 1;
                _shadow.MOVEMENT_SPEED = _walkSpeed;
            }
        },
        [_instance, _walkSpeed]
    );
    time_source_start(_ts);
};
