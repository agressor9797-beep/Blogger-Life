# Internal resolution governor. Pure wall-clock policy; no RenderingServer or telemetry polling.
# The viewport/camera/UI are owned by the game. This class only proposes quantized 3D scales.
extends RefCounted

const TIERS := [0.50, 0.55, 0.60, 0.65]
# Separate ladder: diagnostics and legacy low/medium levels keep their 50–65% range.
const ULTRA_TIERS := [0.50, 0.55, 0.60, 0.65, 0.75, 0.85, 0.95, 1.0]
var _tiers: Array = TIERS
const WINDOW_US := 1_000_000
const SETTLE_US := 1_500_000
const LONG_US := 72_000
const SEVERE_US := 51_000
const DISCONTINUITY_US := 350_000
const PROBE_GRACE_US := 6_000_000
const MAX_RETRY_S := 128
var tier := 0
var changes := 0
var _previous_us := -1
var _ignore_until := 0
var _sum_us := 0
var _n := 0
var _late := 0
var _hitches := 0
var _outlier_streak := 0
var _slow_windows := 0
var _severe_windows := 0
var _healthy_us := 0
var _raise_after_us := 0
var _probe_until_us := 0
var _retry_s := 8

func reset(start_scale: float, now_us: int, ultra:bool=false) -> void:
	_tiers = ULTRA_TIERS if ultra else TIERS
	tier = 0
	for i in range(1, _tiers.size()):
		if absf(float(_tiers[i]) - start_scale) < absf(float(_tiers[tier]) - start_scale):
			tier = i
	changes = 0
	_retry_s = 8
	_raise_after_us = 0
	_probe_until_us = 0
	discontinuity(now_us)

func scale_value() -> float:
	return float(_tiers[tier])

func _clear_window() -> void:
	_n = 0
	_sum_us = 0
	_late = 0
	_hitches = 0

func discontinuity(now_us: int) -> void:
	_previous_us = -1
	_ignore_until = now_us + SETTLE_US
	_slow_windows = 0
	_severe_windows = 0
	_healthy_us = 0
	_outlier_streak = 0
	_clear_window()

# Feed the actual callback timestamp, not scaled game delta or a monitor's averaged FPS.
# No sorting, allocations, GPU readback, file IO or per-frame property writes.
func sample(now_us: int) -> bool:
	var dt := now_us - _previous_us
	var first := _previous_us < 0
	_previous_us = now_us
	if first or now_us < _ignore_until:
		return false
	if dt <= 0 or dt >= DISCONTINUITY_US:
		discontinuity(now_us)
		return false
	if dt > LONG_US:
		_outlier_streak += 1
		# One isolated input/resource/GC hitch shouldn't reduce image quality.
		# Consecutive long frames do represent sustained overload.
		if _outlier_streak == 1:
			# One isolated hitch does not justify a downgrade. A recurring
			# hitch also must not look like spare capacity for a resize.
			_hitches += 1
			_healthy_us = 0
			return false
		dt = mini(dt, LONG_US)
	else:
		_outlier_streak = 0
	_sum_us += dt
	_n += 1
	if dt > 39_000:
		_late += 1
	if _sum_us < WINDOW_US:
		return false
	var mean_us := float(_sum_us) / float(_n)
	var late_ratio := float(_late) / float(_n)
	var elapsed := _sum_us
	var hitches := _hitches
	_clear_window()
	if mean_us > 34_600.0 or late_ratio > 0.20 or hitches >= 3:
		_slow_windows += 1
		_severe_windows = _severe_windows + 1 if mean_us >= SEVERE_US and late_ratio >= 0.80 else 0
		_healthy_us = 0
		if _slow_windows < 2 or tier == 0:
			return false
		if now_us <= _probe_until_us:
			_retry_s = mini(MAX_RETRY_S, _retry_s * 2)
		_raise_after_us = now_us + _retry_s * 1_000_000
		_probe_until_us = 0
		# On Ultra, two *consecutive* severely overloaded windows (<20 FPS)
		# can cross two existing rungs instead of spending several seconds at
		# another predictably expensive scale. Mild load, the legacy profile,
		# isolated stalls and the quality-up probe keep their original policy.
		# Only the already-authorized 3D resolution changes, never art controls.
		var drop := 2 if _tiers == ULTRA_TIERS and _severe_windows >= 2 else 1
		tier = maxi(0, tier - drop)
	elif mean_us <= 33_900.0 and late_ratio <= 0.10 and hitches == 0:
		_slow_windows = 0
		_severe_windows = 0
		_healthy_us += elapsed
		if _healthy_us < 12_000_000 or now_us < _raise_after_us or tier >= _tiers.size() - 1:
			return false
		# At the 30-FPS cap there is no directly observable GPU headroom.
		# A single cautious quality probe, with increasing backoff after failed probes.
		tier += 1
		_probe_until_us = now_us + SETTLE_US + PROBE_GRACE_US
	else:
		_slow_windows = 0
		_severe_windows = 0
		_healthy_us = 0
		return false
	changes += 1
	discontinuity(now_us)
	return true
