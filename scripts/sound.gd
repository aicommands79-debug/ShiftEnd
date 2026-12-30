extends RefCounted

static var library: Dictionary[String, AudioStream] = {}
static var ui_enabled := true
static var _next_hover := 0
static var _take := -1
static var _strain := 0
static var _guide_source: AudioStreamPlayer

static func ui(node: Node, pressed := false) -> void:
	if not ui_enabled or not node.is_inside_tree(): return
	var now := Time.get_ticks_msec()
	if not pressed and now < _next_hover: return
	_next_hover = now + (230 if pressed else 145)
	# A menu page may disappear on press. Keep the click alive through the transition.
	var player := flat(node.get_tree().root, "relay_press" if pressed else "relay_hover", -13. if pressed else -18.)
	player.pitch_scale = randf_range(.76,.83) if pressed else randf_range(.88,.94)

static func guide(node: Node, effort := false) -> void:
	if is_instance_valid(_guide_source):
		_guide_source.stop()
		_guide_source.queue_free()
	if effort:
		_strain = 1 - _strain
	else:
		_take = (_take + randi_range(1,3)) % 4
	_guide_source = flat(node, "guide_%d" % (4 + _strain if effort else _take), -2.)
	_guide_source.pitch_scale = .89 if effort else 1.

static func task(node: Node, sample: String, volume: float) -> void:
	if not ui_enabled or not node.is_inside_tree(): return
	if sample in ["p2_pulse","watcher_ping","crank"]:
		var now := Time.get_ticks_msec()
		if now < int(node.get_meta("next_tick",0)): return
		node.set_meta("next_tick", now + 78)
		var previous := node.get_node_or_null("StationTick") as AudioStreamPlayer
		if is_instance_valid(previous):
			previous.stop()
			previous.name = "SpentTick"
			previous.queue_free()
		var tick := flat(node, sample, volume - 3.)
		tick.name = "StationTick"
		tick.pitch_scale = 1.13 if sample == "crank" else .95
		ui(node)
	else:
		# Let the confirmation ring out even as the solved task is removed.
		flat(node.get_tree().root if sample == "p2_save" else node, sample, volume)
		if sample in ["p2_machine","p2_save","fuse_insert"]: ui(node,true)

static func clip(id: String) -> AudioStream:
	if not library.has(id):
		var stream: AudioStreamWAV = load("res://assets/audio/%s.wav" % id)
		if id.ends_with("_loop"):
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		library[id] = stream
	return library[id]

static func flat(node: Node, id: String, volume: float) -> AudioStreamPlayer:
	var source := AudioStreamPlayer.new()
	node.add_child(source)
	source.stream = clip(id)
	source.volume_db = volume + float({"arc_shot":-2.5,"rivet_shot":-1.5,"surge_on":-2.,"surge_off":-2.,"p2_save":2.,"p2_error":2.}.get(id,0.))
	source.finished.connect(source.queue_free)
	if DisplayServer.get_name() != "headless":
		source.play()
	elif not id.ends_with("_loop"):
		source.queue_free()
	return source

static func at(node: Node, pos: Vector3, id: String, volume: float = 0.0, radius: float = 24.0) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	node.add_child(source)
	source.global_position = pos
	source.stream = clip(id)
	source.volume_db = volume + float({"arc_shot":-2.5,"rivet_shot":-1.5,"generator_start":-2.,"generator_loop":-2.5,"breacher_step":-2.}.get(id,0.))
	source.max_distance = radius
	source.unit_size = 4.0
	source.pitch_scale = randf_range(0.94, 1.06)
	source.finished.connect(source.queue_free)
	if DisplayServer.get_name() != "headless":
		source.play()
	elif not id.ends_with("_loop"):
		source.queue_free()
	return source
