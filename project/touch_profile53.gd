extends RefCounted

# A separate settings file so input tuning can never replace an appearance or a save.
const PATH = "user://touch53.cfg"
const SECTION = "apartment_touch"
const DEFAULT_ZONE := 0.08
var deadzone := DEFAULT_ZONE
var sensitivity := 1.0
var look_sensitivity := 1.0
var floating := false

func load_profile(path: String = PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return
	deadzone = _number(cfg.get_value(SECTION, "deadzone", DEFAULT_ZONE), DEFAULT_ZONE, 0.02, 0.30)
	sensitivity = _number(cfg.get_value(SECTION, "sensitivity", 1.0), 1.0, 0.60, 1.50)
	look_sensitivity = _number(cfg.get_value(SECTION, "look_sensitivity", 1.0), 1.0, 0.50, 2.0)
	var enabled = cfg.get_value(SECTION, "floating", false)
	floating = enabled if typeof(enabled) == TYPE_BOOL else false

func save_profile(path: String = PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "deadzone", deadzone)
	cfg.set_value(SECTION, "sensitivity", sensitivity)
	cfg.set_value(SECTION, "look_sensitivity", look_sensitivity)
	cfg.set_value(SECTION, "floating", floating)
	return cfg.save(path)

func reset() -> void:
	deadzone = DEFAULT_ZONE
	sensitivity = 1.0
	look_sensitivity = 1.0
	floating = false

func analog(offset: Vector2, radius: float) -> Vector2:
	# The threshold is radial; its outer edge maps continuously to zero. The curve
	# preserves angle and full-scale travel at every sensitivity and every frame rate.
	var travel := offset.length() / maxf(radius, 1.0)
	if travel <= deadzone: return Vector2.ZERO
	var t := minf(1.0, (travel - deadzone) / (1.0 - deadzone))
	return offset.normalized() * pow(t, 1.0 / sensitivity)

static func _number(value: Variant, fallback: float, lo: float, hi: float) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT: return fallback
	var v := float(value)
	return clampf(v, lo, hi) if is_finite(v) else fallback
