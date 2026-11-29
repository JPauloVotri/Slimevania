draw_self();
if (!debugBoss) exit;

var _postures = ["DORMANT", "INTRO", "COMBAT", "FOCUS", "STAGGERED", "DEAD"];
var _actions = ["IDLE", "MOVE", "JUMP", "FALL", "DROP", "EVADE", "DASH", "AIM", "FIRE", "RECOVER", "HURT", "DIE"];
var _expected = ["-", "DASH", "SHOT"];
var _tti = is_undefined(pendingThreat) ? "-" : string_format(pendingThreat.tti, 1, 2);
var _landing = is_undefined(movementPlan) ? "-" : string(movementPlan.landing.x) + "," + string(movementPlan.landing.y);
var _label = _postures[bossPosture] + " / " + _actions[bossAction]
    + "\nEsperado: " + _expected[expectedAttack] + "  DASH " + string_format(dashConfidence, 1, 2)
    + "  TIRO " + string_format(shotConfidence, 1, 2)
    + "\nImpacto: " + _tti + "  Reação: " + string_format(max(0, reactionTime), 1, 2)
    + "  Recarga: " + string_format(dashCooldown, 1, 2)
    + "\nPouso: " + _landing;
var _color = draw_get_color();
var _font = draw_get_font();
draw_set_font(ftPixelOperator);
draw_set_color(c_white);
draw_text(x - 52, bbox_top - 62, _label);
draw_set_font(_font);
draw_set_color(_color);
