extends Node
## Ambience, directional cues and adaptive heartbeat for the second campaign.
## One local submix keeps the global menu volume and first campaign untouched.

const Sound := preload("res://scripts/sound.gd")
const LEVEL := {
	"dinleyici": -1.0, "suret": -1.0, "koro": -1.0,
	"jump": -2.0, "hit": -3.0, "thud": -3.0,
	"whisper": -2.0, "breath": -4.0, "radio": -2.0,
	"machine": -4.0, "door": -4.0, "pickup": -2.0,
	"error": -3.0, "pulse": -2.0, "save": -2.0,
	"step": -9.0, "splash": -9.0, "ending": -1.0,
	"bukucu": -1.0, "hangar_boss": -1.0, "rivet": -4.0,
	"arc": -4.0, "melee": -3.0, "wounded": -2.0, "fold": -4.0,
}
const TAKES := {"step": 3, "splash": 3, "whisper": 2}
const DUCK := {
	"dinleyici": 1.4, "suret": 1.6, "koro": 2.3, "jump": .9,
	"whisper": 2.6, "radio": .5, "ending": 5.5,
	"bukucu": 1.6, "hangar_boss": 2.0,
}
## Positional cues that reuse an existing stem as-is (no p2_ prefix).
const CUE_STEM := {
	"bukucu": "feral_3",
	"hangar_boss": "feral_1",
	"suret": "feral_0",
	"koro": "feral_2",
	"rivet": "rivet_shot",
	"arc": "arc_shot",
	"melee": "iron_bite",
	"wounded": "creature_hit",
	"fold": "hull_scrape",
}
var _bus: StringName
var _beds: Array[AudioStreamPlayer] = []
var _heart: AudioStreamPlayer
var _score: AudioStreamPlayer
var _flat: Array[AudioStreamPlayer] = []
var _space: Array[AudioStreamPlayer3D] = []
var _take: Dictionary = {}
var _cooldown: Dictionary = {}
var _stage := 0
var _active := 0
var _threat := 0.0
var _stress := 0.0
var _duck := 0.0
var _silent := false
var _rng := RandomNumberGenerator.new()
var _audible := DisplayServer.get_name() != "headless"

func _ready() -> void:
	if not _audible:
		set_process(false)
		return
	_bus = StringName("Echo_%s" % get_instance_id())
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, _bus)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -2.0
	AudioServer.add_bus_effect(index, limiter)
	for i in 2:
		_beds.append(_player())
	_heart = _player()
	_heart.stream = Sound.clip("heartbeat_loop")
	_score = _player()
	_score.stream = Sound.clip("tension_loop")
	for i in 8:
		_flat.append(_player())
		var source := AudioStreamPlayer3D.new()
		add_child(source)
		source.bus = _bus
		source.unit_size = 5.5
		source.max_db = 0.0
		source.max_distance = 32.0
		_space.append(source)

func _exit_tree() -> void:
	if not _audible or _bus == &"":
		return
	var index := AudioServer.get_bus_index(_bus)
	if index > 0:
		# Detach every voice first so nothing can keep routing into a dying bus.
		for bed in _beds:
			bed.stop()
			bed.bus = &"Master"
		_stop_voices()
		for player in _flat:
			player.bus = &"Master"
		_heart.bus = &"Master"
		_score.bus = &"Master"
		for spot in _space:
			spot.bus = &"Master"
		AudioServer.remove_bus(index)
	_bus = &""

func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.bus = _bus
	player.volume_db = -80
	return player

func _stop_voices() -> void:
	_heart.stop()
	_score.stop()
	_score.volume_db = -80.
	for player in _flat:
		player.stop()
	for spot in _space:
		spot.stop()

func _set_muted(on: bool) -> void:
	if _bus == &"":
		return
	var index := AudioServer.get_bus_index(_bus)
	if index >= 0:
		AudioServer.set_bus_mute(index, on)

func _bed_for(stage: int) -> String:
	if stage >= 5:
		return "p2_bed3_loop"
	if stage == 4:
		return "ambience_loop"
	return "p2_bed%d_loop" % stage

func setup(stage: int) -> void:
	if not _audible:
		return
	var resumed := _silent
	_silent = false
	_set_muted(false)
	_threat = 0.0
	_stress = 0.0
	_duck = 0.0
	_cooldown.clear()
	_stop_voices()
	if _stage == stage and not resumed:
		return
	_stage = clampi(stage, 1, 5)
	_active = 1 - _active
	var current := _beds[_active]
	current.stream = Sound.clip(_bed_for(_stage))
	current.volume_db = -80
	current.play()

func silence() -> void:
	# Launch quiet: stop every voice and mute only this submix.
	# The cinematic bus is separate and is left untouched.
	if not _audible:
		return
	_silent = true
	_threat = 0.0
	_stress = 0.0
	_duck = 0.0
	_cooldown.clear()
	for bed in _beds:
		bed.stop()
	_stop_voices()
	_set_muted(true)

func tension(amount: float) -> void:
	_threat = clampf(amount, 0.0, 1.0)

func cue(kind: String, position: Vector3 = Vector3.INF) -> void:
	if not _audible or _silent or not LEVEL.has(kind):
		return
	# A sustained overlap or repeated interaction must not create a stack of voices.
	var now := Time.get_ticks_msec()
	if now < int(_cooldown.get(kind, 0)):
		return
	var creature := kind in ["dinleyici","suret","koro","bukucu","hangar_boss"]
	_cooldown[kind] = now + (3700 if creature else (410 if DUCK.has(kind) else 90))
	var sample: String = CUE_STEM.get(kind, "p2_" + kind)
	if TAKES.has(kind):
		var count := int(TAKES[kind])
		var take := (int(_take.get(kind, _rng.randi_range(0, count-1))) + _rng.randi_range(1, count-1)) % count
		_take[kind] = take
		sample += str(take)
	var volume := float(LEVEL[kind]) - _rng.randf_range(0, 1.2)
	var pitch := _rng.randf_range(.94, 1.055)
	if kind == "hangar_boss": pitch *= .69
	if kind == "suret": pitch *= .84
	_duck = maxf(_duck, float(DUCK.get(kind, 0)))
	if position.is_finite():
		for spot in _space:
			if not spot.playing:
				spot.global_position = position
				spot.stream = Sound.clip(sample)
				spot.volume_db = volume
				spot.pitch_scale = pitch
				spot.play()
				return
	else:
		for player in _flat:
			if not player.playing:
				player.stream = Sound.clip(sample)
				player.volume_db = volume
				player.pitch_scale = pitch
				player.play()
				return

func _process(delta: float) -> void:
	if _silent:
		return
	_stress = move_toward(_stress, _threat, delta * (2.5 if _threat > _stress else .74))
	_duck = maxf(0.0, _duck - delta)
	# Leave the foreground clear for directional warning calls.
	if not _score.playing and _stress > .38:
		_score.play()
	var target_gain := .54 * smoothstep(.25,.9,_stress) * (.36 if _duck > 0. else 1.)
	_score.volume_linear = move_toward(_score.volume_linear, target_gain, delta * (.95 if _duck > 0. else .23))
	if _score.playing and _stress < .1 and _score.volume_linear < .001:
		_score.stop()
	var gain := db_to_linear(-3.5 - 2.0*_stress - 5.0*minf(1, _duck*2.0))
	for i in 2:
		var bed := _beds[i]
		if not bed.playing:
			continue
		bed.volume_linear = move_toward(bed.volume_linear, gain if i == _active else 0.0, delta * .83)
		if i != _active and bed.volume_linear < .001:
			bed.stop()
	if _stress > .015:
		_heart.pitch_scale = .82 + .93*_stress
		_heart.volume_linear = .40 * _stress**1.35
		if not _heart.playing:
			_heart.play()
	elif _heart.playing:
		_heart.stop()
