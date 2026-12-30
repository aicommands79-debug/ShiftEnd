extends Node
## Local hallucinations. No colliders, RPC, input capture or modifications to player aim.
const Sound := preload("res://scripts/sound.gd")
const Phase := preload("res://scripts/brood.gd").Phase
enum Face { LISTENER, INSECT, MIMIC, QUEEN, WATCHER, BREACHER, CRAWLER, BRUTE, MAW, MOURNER }
enum Intensity { FULL, REDUCED, OFF }
# Each rig has a lens position, attack direction, inhale time, travel and hold.
const SHOTS := [
	[preload("res://assets/models/blind_stalker.glb"),"rupture",Vector2(1.35,1.13),Vector2(.38,.12),.32,.19,.34,"ffcbb9"],
	[preload("res://assets/models/skitter.glb"),"rattle",Vector2(.36,1.04),Vector2(.06,.83),.17,.14,.26,"b2e9ff"],
	[preload("res://assets/models/mimic_warden.glb"),"split",Vector2(1.84,.72),Vector2(-.79,-.08),.43,.19,.40,"ff975a"],
	[preload("res://assets/models/matriarch.glb"),"hive_cry",Vector2(1.84,1.50),Vector2(-.22,.49),.38,.24,.48,"f7b4a1"],
	[preload("res://assets/models/ceiling_watcher.glb"),"lens_snap",Vector2(-.45,.98),Vector2(0,-1.12),.22,.17,.33,"97ccff"],
	[preload("res://assets/models/breacher.glb"),"iron_bite",Vector2(1.94,.98),Vector2(.69,-.37),.29,.23,.36,"ffab75"],
	[preload("res://assets/models/hull_crawler.glb"),"hull_scrape",Vector2(.78,1.15),Vector2(-.52,.78),.18,.15,.29,"a1e8da"],
	[preload("res://assets/models/rust_brute.glb"),"boiler",Vector2(1.99,1.12),Vector2(-.28,-.62),.46,.25,.47,"ff804a"],
	[preload("res://assets/models/cupboard_maw.glb"),"rupture",Vector2(.0,.73),Vector2(.25,-.4),.16,.14,.63,"edbf85"],
	[preload("res://assets/models/mourner.glb"),"hive_cry",Vector2(2.30,1.11),Vector2(-.37,.68),.21,.22,.65,"e3dac8"],
]
var intensity := Intensity.FULL
var _event := ""
var _animators: Array[AnimationPlayer] = []
var fired := {}
var rest := 0.0
var face := -1
var age := 0.0
var impact := false
# Draw without replacement. The bag, timing and audio are local to the player.
var _rng := RandomNumberGenerator.new()
var _bag: Array[int] = []
var _last := -1
var _anchor := Vector3.INF
var _travel := 0.0
var _next_distance := 0.0
var _on_feed := false
var _monitor_delay := -1.0
var _side := 1.0
var _speed := 1.0
var _slant := 0.0
var _pitch := 1.0
var _stage := SubViewport.new()
var _lens := Camera3D.new()
var _key := OmniLight3D.new()
var _models: Array[Node3D] = []
var _fx: ShaderMaterial
var _image := TextureRect.new()
var _shadow := ColorRect.new()
var _shade := ColorRect.new()
var _voice: AudioStreamPlayer

func setup(layer: CanvasLayer, post: ColorRect) -> void:
	_rng.randomize()
	_next_distance = _rng.randf_range(8.0,25.0)
	_fx = post.material
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)
	_lens.rotation.y = PI
	_lens.fov = 61.0
	_lens.near = .025
	_stage.add_child(_lens)
	_stage.add_child(_key)
	_key.omni_range = 2.4
	_key.shadow_enabled = true
	var rim := OmniLight3D.new()
	_stage.add_child(rim)
	rim.position = Vector3(.86,1.27,.3)
	rim.light_color = Color("42d1da")
	rim.light_energy = 3.8
	rim.omni_range = 3.0
	for shot: Array in SHOTS:
		var rig := (shot[0] as PackedScene).instantiate() as Node3D
		_stage.add_child(rig)
		for mesh: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(i).duplicate() as StandardMaterial3D
				preload("res://scripts/ai/hunter.gd").finish_skin(mat)
				if _models.size()>=Face.MAW:
					mat.vertex_color_use_as_albedo = true
					mat.albedo_texture = preload("res://assets/models/cuticle.png")
					mat.uv1_triplanar = true
					mat.uv1_scale = Vector3.ONE*1.9
					mat.roughness = .56
				if mat.emission_enabled:
					mat.emission_energy_multiplier = .27
					if _models.size() == Face.QUEEN:
						mat.emission = Color("f03812")
						mat.albedo_color = Color("9f1805")
				mesh.set_surface_override_material(i,mat)
		var players := rig.find_children("*","AnimationPlayer",true,false)
		_animators.append(null if players.is_empty() else players[0] as AnimationPlayer)
		if _models.size()>=Face.MAW:
			rig.rotation.y = PI
		rig.hide()
		_models.append(rig)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("010307e0"),Color("01030700")])
	var ramp := GradientTexture2D.new()
	ramp.gradient = gradient
	ramp.fill_from = Vector2(0,.5)
	ramp.fill_to = Vector2(.5,.5)
	var edge := TextureRect.new()
	edge.texture = ramp
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.color = Color.TRANSPARENT
	_shadow.add_child(edge)
	_shade.color = Color("030609")
	_image.texture = _stage.get_texture()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for control: Control in [_shadow,_shade,_image]:
		layer.add_child(control)
		layer.move_child(control,post.get_index())
		control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.hide()

func quality(fast: bool) -> void:
	_key.shadow_enabled = not fast
	_stage.size = Vector2i(768,432) if fast else Vector2i(1280,720)

func cancel() -> void:
	if face < 0:
		return
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	_end()

func _end() -> void:
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _animators[face]:
		_animators[face].stop()
	_models[face].hide()
	_image.hide()
	_shadow.hide()
	_shade.hide()
	_fx.set_shader_parameter("shock",0.0)
	face = -1
	impact = false

func _draw() -> int:
	if _bag.is_empty():
		for i in Face.MAW:
			_bag.append(i)
	var index := _rng.randi_range(0,_bag.size()-1)
	if _bag[index] == _last:
		index = (index+_rng.randi_range(1,_bag.size()-1)) % _bag.size()
	_last = _bag[index]
	_bag.remove_at(index)
	return _last

func tick(dt: float, pos: Vector3, phase: int, camera_feed: bool, danger: float) -> void:
	rest = maxf(0.0,rest-dt)
	var distance := pos.distance_to(_anchor) if _anchor.is_finite() else 0.0
	_anchor = pos
	var safe := intensity != Intensity.OFF and phase < Phase.DUEL and danger <= .65
	# One roll on entering CCTV. Switching channels does not reroll the chance.
	if camera_feed != _on_feed:
		_on_feed = camera_feed
		_monitor_delay = -1.0
		if camera_feed and safe and rest <= 0.0 and _rng.randf() < .52:
			_monitor_delay = _rng.randf_range(1.35,4.8)
	if face >= 0:
		if not safe or ((_event == "monitor") != camera_feed):
			cancel()
		else:
			_animate(dt)
		return
	if not safe or rest > 0.0:
		_monitor_delay = -1.0
		return
	if camera_feed:
		if _monitor_delay >= 0.0:
			_monitor_delay -= dt
			if _monitor_delay <= 0.0:
				_monitor_delay = -1.0
				_trigger("monitor",_draw())
		return
	# Travel, not frame count, sets the odds. Ignore network corrections and warps.
	if phase <= Phase.LOG or distance > 3.0 or distance < .0001:
		return
	_travel += distance
	if _travel >= _next_distance:
		_trigger("passage",_draw())

func _trigger(event: String, which: int) -> void:
	_event = event
	fired[which] = int(fired.get(which,0))+1
	face = which
	age = 0.0
	impact = false
	_travel = 0.0
	_next_distance = _rng.randf_range(12.0,54.0)
	rest = _rng.randf_range(26.0,58.0)
	_side = -1.0 if _rng.randi_range(0,1) else 1.0
	_speed = _rng.randf_range(.91,1.16)
	_slant = _rng.randf_range(-.32,.32)
	_pitch = _rng.randf_range(.89,1.12)
	var shot: Array = SHOTS[face]
	_voice = Sound.flat(self,"intake",-5.0 if intensity==Intensity.FULL else -13.0)
	_voice.pitch_scale = clampf(.32*_speed/float(shot[4]),.72,1.5)
	_models[face].show()
	var animator := _animators[face]
	if animator:
		animator.play("Idle",0.0,1.85)
		animator.seek(0.0,true)
	_key.light_color = Color(shot[7])
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var approach: Vector2 = shot[3]
	(_shadow.get_child(0) as TextureRect).flip_h = approach.x*_side+_slant>0.
	_shadow.visible = event=="passage" and intensity==Intensity.FULL
	_shade.show()
	_animate(0.0)

func _animate(dt: float) -> void:
	age += dt*_speed
	var shot: Array = SHOTS[face]
	var t := age-float(shot[4])
	var hold: float = shot[6]
	if t >= hold+.25:
		_end()
		return
	var soft := intensity==Intensity.REDUCED
	if t >= 0.0 and not impact:
		impact = true
		_image.show()
		_voice = Sound.flat(self,shot[1],-14.0 if soft else -4.5)
		_voice.pitch_scale = _pitch
	var rush := 1.0-pow(1.0-clampf(t/float(shot[5]),0,1),3)
	var fade := 1.0-smoothstep(hold,hold+.25,t)
	var aim: Vector2 = shot[2]
	var offset: Vector2 = shot[3]*(1.0-rush)
	offset.x = offset.x*_side+_slant*(1.0-rush)
	var kick := 0.0 if soft else sin(t*52.0)*.022*fade
	var roll := offset.x*.47+kick*2.1+_slant*.24*rush
	var recoil := .16*(1.0-fade)
	match face:
		Face.MAW:
			_models[face].rotation.z = .55*rush+.14*sin(t*15.)
		Face.MOURNER:
			_models[face].rotation.z = sin(t*14.)*.042
		Face.WATCHER:
			roll += (1.0-rush)*1.38
			offset.y -= .13*rush
			_lens.rotation.x = .21
		Face.INSECT,Face.CRAWLER:
			# The second snap closes the jaws against the lens after the jump.
			recoil -= .087*sin(PI*smoothstep(.10,.31,t))
			offset.y -= .19*sin(PI*rush)
		Face.BREACHER,Face.BRUTE:
			offset.y += .056*sin(PI*smoothstep(.17,.41,t))
			roll -= .12*rush
		Face.QUEEN:
			roll += .35*smoothstep(0.0,.52,t)
			recoil -= .093*smoothstep(.22,.45,t)
		Face.MIMIC:
			roll += .32*sin(PI*smoothstep(.09,.35,t))
	if face!=Face.WATCHER:
		_lens.rotation.x = 0
	if soft:
		recoil += .52
		roll = 0.0
	_lens.position = Vector3(offset.x+kick,aim.x+offset.y+kick*.46,-aim.y-1.55*(1.0-rush)-recoil)
	_lens.rotation.z = roll
	_key.position = Vector3(-.38+.18*rush,aim.x+.21,-aim.y-.16)
	_key.light_energy = (.99+kick*10.0)*fade
	_image.modulate.a = fade*(.63 if soft else 1.0)
	_shadow.modulate.a = smoothstep(-float(shot[4]),-.06,t)*(1.-smoothstep(-.06,.04,t))
	_shade.modulate.a = smoothstep(-float(shot[4]),-.015,t)*(.28 if soft else .85)*fade
	_fx.set_shader_parameter("shock",0.0 if soft else rush*fade)
