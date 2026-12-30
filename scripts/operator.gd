extends CharacterBody3D

const Sound := preload("res://scripts/sound.gd")
static var paint_cache: Dictionary[String,StandardMaterial3D] = {}
signal step(pos: Vector3, radius: float)
signal command(event: String)
var pid: int
var nick: String
var tint: Color
var mine: bool
var playing: bool = false
var blocked: bool = true
var sensitivity: float = .0024
var hp_state: int = 0
var health := 100
var headlight: SpotLight3D
var bleed: float = 0.0
# The host drives the crossing; only the carry flag and normal snapshots replicate.
var carried := false
var crossed := false
var carry_age := 0.0
var carry_from := Vector3.ZERO
var carry_to := Vector3.ZERO
var guide_cell := true
var guide_guard := true
var _veil: Sprite3D
var grace: float = 0.0
var charge: float = 100.0
var cells: int = 1
var lit: bool = true
var moving: bool = false
var sprinting: bool = false
var crouching: bool = false
var stamina: float = 100.0
var holding: bool = false
var touch_enabled := false
var touch_axis := Vector2.ZERO
var touch_run := false
var touch_low := false
var touch_use := false
# The belt stores tools independently from the hand. Only the host equips.
enum Slot { LAMP, WRENCH, RIVETER, CUTTER }
const BELT := ["LAMP","WRENCH","RIVETER","CUTTER"]
var hand := Slot.LAMP
var shelter := -1
var marked := -1
var warning := 0.0
var doomed := 0.0
var swing := 0.0
var _probe: Node3D
var _wrench: Node3D
var weapon: int = -1
var deep := false
var relic := -1
var armored := false
var rising := false
var shield := 0.
var scouting := false
var _coil: Node3D

func owns(slot: int) -> bool:
	return slot in [Slot.LAMP,Slot.WRENCH] or (slot==Slot.RIVETER and weapon>=0) or slot==Slot.CUTTER

func slot_name(slot: int) -> String:
	if slot==Slot.RIVETER and deep: return "D-21"
	if slot==Slot.CUTTER and not has_cutter:
		return "PROBE"
	return BELT[slot] if owns(slot) else "—"

func probing() -> bool:
	return hand==Slot.CUTTER and not has_cutter

func equip(slot: int) -> void:
	if not owns(slot) or shelter>=0 or doomed>0.0 or hp_state!=0:
		return
	hand = slot as Slot
	lit = slot==Slot.LAMP and charge>0
	if slot>=Slot.RIVETER and not probing():
		weapon = slot-Slot.RIVETER

func cycle(dir: int) -> void:
	for i in range(1,5):
		var slot := wrapi(hand+dir*i,0,4)
		if owns(slot):
			equip(slot)
			return

var ammo: int = 0
var chitin: int = 0
var echo_ammo: int = 0
var flash_cd: float = 0.0
var wound: float = 0.0
var _feed_timer: float = 0.0
var has_cutter: bool = false
var look: Vector2
var snapshot: Vector3
var progress: float = 0.0
var acknowledged: int = 0
var _axis: Vector2
var _fast: bool
var _low: bool
var _wait: float = 0.0
var _exhausted: bool = false
var _stride: float = 0.0
var _time: float = 0.0
var _beep: float = 0.0
var _clip: String = ""
var _rig: Node3D
var _anim: AnimationPlayer
var _aim: Vector2
var _frame: int = 0
var _last_ack: int = -1
var _predicted: Dictionary[int, Vector3] = {}
var _correction := Vector3.ZERO
var _applied := Vector3.ZERO
var _remote_previous := Vector3.ZERO
var _remote_velocity := Vector3.ZERO
var _remote_age := 0.0
var _remote_tick := -1
var _server_tick := 0
var _sent_axis := Vector2.ZERO
var _sent_flags := 0
var _sent_aim := Vector2.ZERO
var _sent_frame := -10

# One self-contained snapshot. A subsequent packet repairs any dropped state.
var motion: PackedByteArray:
	get:
		var b := PackedByteArray()
		b.resize(37)
		b.encode_u32(0, _server_tick)
		b.encode_u32(4, acknowledged)
		for i in 3:
			b.encode_s16(8 + i*2, clampi(roundi(snapshot[i]*100), -32768, 32767))
		b.encode_half(14, look.x)
		b.encode_half(16, look.y)
		var timers := [charge,stamina,bleed,progress,flash_cd,wound,warning,doomed,swing]
		for i in timers.size():
			b.encode_half(18 + i*2, timers[i])
		b[36] = int(sprinting) | int(moving)<<1 | int(crouching)<<2
		return b
	set(b):
		if b.size() != 37 or b.decode_u32(0) <= _server_tick:
			return
		_server_tick = b.decode_u32(0)
		acknowledged = b.decode_u32(4)
		snapshot = Vector3(b.decode_s16(8),b.decode_s16(10),b.decode_s16(12)) * .01
		look = Vector2(b.decode_half(14),b.decode_half(16))
		charge = b.decode_half(18)
		stamina = b.decode_half(20)
		bleed = b.decode_half(22)
		progress = b.decode_half(24)
		flash_cd = b.decode_half(26)
		wound = b.decode_half(28)
		warning = b.decode_half(30)
		doomed = b.decode_half(32)
		swing = b.decode_half(34)
		sprinting = bool(b[36] & 1)
		moving = bool(b[36] & 2)
		crouching = bool(b[36] & 4)
var _torch: Node3D
var _rivet_vm: Node3D
var _cutter_vm: Node3D
var _muzzle: OmniLight3D
var _muzzle_left: float = 0.0
var _recoil: float = 0.0
var _finish := ShaderMaterial.new()
var _gun_finish := ShaderMaterial.new()
var _swap: float = 0.0
var _previous: float = 100.
var _sway: Vector2
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var lamp: SpotLight3D = $Head/Beam
@onready var _beam_energy: float = lamp.light_energy
@onready var _beam_range: float = lamp.spot_range
@onready var _beam_angle: float = lamp.spot_angle
@onready var beacon: OmniLight3D = $Beacon
@onready var capsule: CollisionShape3D = $Capsule

func configure(data: Dictionary) -> void:
	pid = data.id
	name = str(pid)
	nick = data.nick
	tint = data.tint
	position = data.start
	snapshot = position
	var config := SceneReplicationConfig.new()
	# Continuous values need regular snapshots. Discrete values only need to
	# cross the network when they change, using the synchronizer's reliable delta.
	var changing := ["hp_state","health","lit","cells","weapon","ammo","has_cutter","chitin","echo_ammo","hand","shelter","marked","carried","deep","relic","armored","rising","shield","scouting"]
	for prop: String in ["motion"] + changing:
		var path := NodePath(".:"+prop)
		config.add_property(path)
		config.property_set_replication_mode(path,SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE if prop in changing else SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	($State as MultiplayerSynchronizer).replication_config = config

func _ready() -> void:
	mine = pid == multiplayer.get_unique_id()
	capsule.shape = capsule.shape.duplicate() as CapsuleShape3D
	camera.current = mine
	if mine:
		camera.make_current()
		headlight = SpotLight3D.new()
		headlight.name = "Helmet"
		headlight.position = Vector3(0,.09,-.06)
		headlight.light_color = Color("d9efff")
		headlight.light_cull_mask = 1
		headlight.light_specular = .22
		headlight.light_volumetric_fog_energy = .045
		headlight.spot_range = 7.5
		headlight.spot_angle = 54.
		headlight.spot_angle_attenuation = 1.3
		headlight.spot_attenuation = 1.05
		camera.add_child(headlight)
		_torch = (load("res://assets/models/rescue_lamp.glb") as PackedScene).instantiate()
		camera.add_child(_torch)
		_torch.scale = Vector3.ONE*.45
		_finish.shader = preload("res://shaders/worklight.gdshader")
		_finish.set_shader_parameter("band",tint)
		for part: Node in _torch.find_children("*","MeshInstance3D",true,false):
			var piece := part as MeshInstance3D
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.layers = 4
			piece.material_override = _finish
		_gun_finish.shader = preload("res://shaders/worklight.gdshader")
		_gun_finish.set_shader_parameter("band", Color("ffb45e"))
		_probe = _setup_viewmodel("probe")
		_wrench = _setup_viewmodel("spanner")
		_rivet_vm = _setup_viewmodel("rivet_gun")
		_coil = Node3D.new()
		camera.add_child(_coil)
		var ceramic := StandardMaterial3D.new()
		ceramic.albedo_color = Color("25353b")
		ceramic.metallic = .78
		var plasma := StandardMaterial3D.new()
		plasma.emission_enabled = true
		plasma.emission = Color("59ffdf")
		plasma.emission_energy_multiplier = 2.
		for i in 10:
			var ring := MeshInstance3D.new()
			var mesh := TorusMesh.new()
			mesh.outer_radius = .046 if i%2==0 else .043
			mesh.inner_radius = .023
			ring.mesh = mesh
			ring.layers = 4
			ring.material_override = ceramic if i%2==0 else plasma
			ring.rotation.x = PI/2
			ring.position.z = -.12-i*.023
			_coil.add_child(ring)
		_cutter_vm = _setup_viewmodel("arc_cutter")
		_muzzle = OmniLight3D.new()
		_muzzle.visible = false
		_muzzle.position = Vector3(0.18, -0.09, -0.62)
		_muzzle.light_color = Color("ffd28a")
		_muzzle.light_energy = 0.0
		_muzzle.light_indirect_energy = 0.0
		_muzzle.omni_range = 8.5
		_muzzle.shadow_enabled = false
		camera.add_child(_muzzle)
	lamp.light_cull_mask = 1
	lamp.light_color = Color("fff6e5").lerp(tint,.04 if mine else .32)
	lamp.shadow_enabled = mine
	_rig = (load("res://assets/models/player_unit.glb") as PackedScene).instantiate()
	add_child(_rig)
	_rig.visible = not mine
	for child: Node in _rig.find_children("*","AnimationPlayer",true,false):
		_anim = child as AnimationPlayer
	for part: Node in _rig.find_children("*","MeshInstance3D",true,false):
		var m := part as MeshInstance3D
		for surface: int in m.mesh.get_surface_count():
			var source := m.mesh.surface_get_material(surface) as StandardMaterial3D
			if source != null and source.resource_name in ["Visor","Shoulder"]:
				var key := tint.to_html()+source.resource_name
				if not paint_cache.has(key):
					var mat := source.duplicate() as StandardMaterial3D
					mat.albedo_color = tint
					mat.emission_enabled = true
					mat.emission = tint
					mat.emission_energy_multiplier = .018 if source.resource_name=="Visor" else .004
					paint_cache[key] = mat
				m.set_surface_override_material(surface,paint_cache[key])
	if _anim:
		for id: String in ["Idle","Walk","Sprint"]:
			if _anim.has_animation(id):
				_anim.get_animation(id).loop_mode = Animation.LOOP_LINEAR

func _setup_viewmodel(model_name: String) -> Node3D:
	var node := (load("res://assets/models/%s.glb" % model_name) as PackedScene).instantiate() as Node3D
	camera.add_child(node)
	node.scale = Vector3.ONE * 0.56
	node.visible = false
	for part: Node in node.find_children("*","MeshInstance3D",true,false):
		var piece := part as MeshInstance3D
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers = 4
		for surface: int in piece.mesh.get_surface_count():
			var mat := piece.mesh.surface_get_material(surface) as StandardMaterial3D
			if mat != null and mat.resource_name in ["Warm", "Light"]:
				var glow := mat.duplicate() as StandardMaterial3D
				glow.emission_enabled = true
				glow.emission = Color("ffbf62")
				glow.emission_energy_multiplier = 0.35
				piece.set_surface_override_material(surface, glow)
			else:
				piece.set_surface_override_material(surface, _gun_finish)
	return node


func kick(weapon_id: int) -> void:
	_recoil = 1.0 if weapon_id == 0 else 1.45
	_muzzle_left = 0.065 if weapon_id == 0 else 0.11
	if _muzzle:
		_muzzle.light_color = Color("5effdf") if weapon_id == 2 else (Color("ffd28a") if weapon_id == 0 else Color("fff0c8"))
		_muzzle.light_energy = 7.5 if weapon_id == 0 else 10.5
		_muzzle.visible = true


func eye_pos() -> Vector3:
	return head.global_position

func beam_dir() -> Vector3:
	return -head.global_basis.z

func muzzle_pos() -> Vector3:
	var right := head.global_basis.x
	var up := head.global_basis.y
	return head.global_position + beam_dir() * 0.52 + right * 0.17 - up * 0.12

func aim_delta(delta: Vector2) -> void:
	_sway = (_sway + delta*.0001).limit_length(.017)
	_aim.x = wrapf(_aim.x - delta.x*sensitivity,-PI,PI)
	_aim.y = clampf(_aim.y - delta.y*sensitivity,-1.47,1.47)

func _unhandled_input(event: InputEvent) -> void:
	if not playing or not mine or blocked or hp_state != 0:
		return
	if touch_enabled and event is InputEventMouse:
		return
	if event is InputEventMouseMotion:
		aim_delta(event.screen_relative)
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			command.emit("fire")
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			command.emit("next_slot" if mb.button_index==MOUSE_BUTTON_WHEEL_DOWN else "prev_slot")
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F: command.emit("light")
			KEY_SPACE: command.emit("flash")
			KEY_C: command.emit("relic")
			KEY_X: command.emit("scout")
			KEY_E: command.emit("use")
			KEY_R: command.emit("cell")
			KEY_Q: command.emit("drop")
			KEY_G: command.emit("fire")
			KEY_1: command.emit("slot0")
			KEY_2: command.emit("slot1")
			KEY_3: command.emit("slot2")
			KEY_4: command.emit("slot3")
			KEY_V: command.emit("surge")

func _read() -> void:
	_axis = Vector2.ZERO
	_low = false
	_fast = false
	holding = false
	if blocked or hp_state != 0 or shelter>=0 or doomed>0:
		return
	if touch_enabled:
		_axis = touch_axis
		_low = touch_low
		_fast = touch_run
		holding = touch_use
		return
	_axis = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	_low = Input.is_physical_key_pressed(KEY_CTRL)
	_fast = Input.is_physical_key_pressed(KEY_SHIFT)
	holding = Input.is_physical_key_pressed(KEY_E)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func controls(seq: int, axis: Vector2, angles: Vector2, fast: bool, low: bool, use: bool) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != pid or not playing:
		return
	if not axis.is_finite() or not angles.is_finite() or seq <= acknowledged:
		return
	_wait = 0.0
	acknowledged = seq
	_axis = axis.limit_length(1.0)
	_aim = Vector2(wrapf(angles.x,-PI,PI),clampf(angles.y,-1.47,1.47))
	_fast = fast
	_low = low
	holding = use

func _physics_process(dt: float) -> void:
	if not playing:
		return
	var server := multiplayer.is_server()
	if mine:
		_read()
		_frame += 1
		var flags := int(_fast) | int(_low)<<1 | int(holding)<<2
		var interval := 2 if _axis != Vector2.ZERO or _aim != _sent_aim or holding else 6
		if not server and (_axis != _sent_axis or flags != _sent_flags or _frame - _sent_frame >= interval):
			_sent_frame = _frame
			_sent_axis = _axis
			_sent_flags = flags
			_sent_aim = _aim
			controls.rpc_id(1,_frame,_axis,_aim,_fast,_low,holding)
	elif server:
		_wait += dt
		if _wait > .35:
			_axis = Vector2.ZERO
			holding = false
	if mine or server:
		rotation.y = _aim.x
		head.rotation.x = _aim.y
		if server:
			look = _aim
			swing = maxf(0,swing-dt)
			if hand!=Slot.LAMP or shelter>=0 or doomed>0:
				lit = false
			grace = maxf(0,grace-dt)
			if wound > 0:
				wound = maxf(0,wound-dt)
				if wound == 0 and hp_state == 0:
					health = maxi(health,50)
			flash_cd = maxf(0,flash_cd-dt)
			# The riveter's slow feed and the emergency cell prevent hard locks.
			if hp_state == 0 and weapon >= 0 and ammo < 6:
				_feed_timer += dt
				if _feed_timer >= 2.8:
					_feed_timer = 0.0
					ammo += 1
			else:
				_feed_timer = 0.0
			if not lit and charge < 12.0:
				charge = minf(12.0,charge + dt*1.8)
			if lit:
				charge = maxf(0.0,charge-dt*.21)
				if charge==0.0:
					lit = false
		else:
			_reconcile(dt)
		_drive(dt,server)
		if server:
			snapshot = position
			_server_tick += 1
		else:
			_predicted[_frame] = position - _applied
			_predicted.erase(_frame-240)
	else:
		if _remote_tick != _server_tick:
			var ticks := _server_tick - _remote_tick
			_remote_velocity = Vector3.ZERO
			if _remote_tick >= 0 and ticks > 0 and moving:
				_remote_velocity = ((snapshot - _remote_previous) / (dt*ticks)).limit_length(6.4)
			_remote_previous = snapshot
			_remote_tick = _server_tick
			_remote_age = 0.0
		_remote_age += dt
		var target := snapshot + _remote_velocity * minf(.12, _remote_age)
		position = position.lerp(target,1.0-exp(-16.0*dt))
		rotation.y = lerp_angle(rotation.y,look.x,minf(1,dt*20.0))
		head.rotation.x = lerp_angle(head.rotation.x,look.y,minf(1,dt*20.0))
	_body(dt)

func _reconcile(dt: float) -> void:
	# Compare positions at the same input frame. Subtract corrections already
	# applied since that frame so delayed feedback cannot repeatedly pull us back.
	if acknowledged > _last_ack and _predicted.has(acknowledged):
		_last_ack = acknowledged
		_correction = snapshot - (_predicted[acknowledged] + _applied)
		if _correction.length_squared() < .0064:
			_correction = Vector3.ZERO
	if carried or hp_state != 0 or shelter >= 0 or doomed > 0:
		position = snapshot
		_correction = Vector3.ZERO
		_predicted.clear()
		_applied = Vector3.ZERO
		return
	var amount := (_correction * (1.0-exp(-8.0*dt))).limit_length(3.8*dt)
	if _correction.length_squared() > 36.0:
		amount = _correction
	position += amount
	_applied += amount
	_correction -= amount

func _drive(dt: float, server: bool) -> void:
	if carried or rising or scouting or shelter>=0 or doomed>0:
		velocity = Vector3.ZERO
		moving = false
		sprinting = false
		holding = false
		return
	crouching = _low or hp_state!=0
	if stamina > 24:
		_exhausted = false
	elif stamina <= 0:
		_exhausted = true
	sprinting = _fast and not _exhausted and not crouching and not _axis.is_zero_approx()
	if server:
		stamina = clampf(stamina+(-17.0 if sprinting else 12.0)*dt,0,100)
	var dir := basis*Vector3(_axis.x,0,_axis.y) if hp_state == 0 else Vector3.ZERO
	var speed := 1.9 if crouching else (6.4 if sprinting else 3.8)
	if armored: speed *= 1.32
	velocity.x = move_toward(velocity.x,dir.x*speed,dt*38)
	velocity.z = move_toward(velocity.z,dir.z*speed,dt*38)
	velocity.y = -1.0 if is_on_floor() else velocity.y-18*dt
	move_and_slide()
	moving = get_real_velocity().length_squared() > .48 and hp_state==0 and is_on_floor()

func _body(dt: float) -> void:
	_time += dt
	var height := 1.22 if crouching else 1.78
	(capsule.shape as CapsuleShape3D).height = height
	capsule.position.y = height*.5
	var eye := .55 if rising or hp_state != 0 else (1.07 if crouching else 1.62)
	head.position.y = lerpf(head.position.y,eye,minf(1,dt*12))
	lamp.visible = lit and hand==Slot.LAMP and shelter<0 and doomed<=0 and hp_state == 0 and charge > 0
	if mine:
		headlight.visible = camera.current and hp_state == 0 and shelter < 0 and doomed <= 0
		headlight.light_energy = .46 if lamp.visible else 1.17
	# Keep peripheral light usable until the battery cuts out.
	var voltage := smoothstep(0.0, 16.0, charge)
	var pulse := smoothstep(.65, 1.7, sin(_time*27.0)+sin(_time*11.3))
	var output := lerpf(.56-.10*pulse, 1.0, voltage) if lamp.visible else 0.0
	lamp.light_energy = _beam_energy * output * (1.0 if mine else .38)
	if flash_cd > 3.62:
		lamp.light_energy *= 1.0 + 2.4 * smoothstep(3.62, 3.94, flash_cd)
	lamp.spot_range = lerpf(9.0, _beam_range, voltage)
	lamp.spot_angle = lerpf(26.0, _beam_angle, voltage)
	beacon.visible = hp_state==1
	if hp_state==1:
		beacon.light_energy = .18+.09*sin(_time*4)
		_beep -= dt
		if _beep<=0:
			Sound.at(self,global_position+Vector3.UP*.5,"radio_beep",-7)
			_beep = 1.6
	_rig.visible = not mine and hp_state!=2 and shelter<0
	if carried and not mine and not is_instance_valid(_veil):
		_veil = Sprite3D.new()
		_veil.texture = preload("res://ui/guide_ghost.svg")
		_veil.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_veil.modulate = Color(.32,.76,1.42,.78)
		_veil.position = Vector3.UP*1.15
		_veil.pixel_size = .013
		_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_veil)
	if is_instance_valid(_veil):
		_veil.visible = carried
	_rig.scale.y = .74 if crouching and hp_state==0 else 1.0
	var clip := "Downed" if hp_state!=0 else ("Idle" if not moving else ("Sprint" if sprinting else "Walk"))
	if clip != _clip and _anim and _anim.has_animation(clip):
		_clip = clip
		_anim.play(clip,.16)
	if moving:
		_stride += dt*(3.27 if sprinting else (1.44 if crouching else 2.25))
		if _stride >= 1.0:
			_stride -= 1.0
			Sound.at(self,global_position,"footstep_concrete",-23 if crouching else (-4 if sprinting else -9),16)
			if multiplayer.is_server() and not crouching:
				step.emit(position,24.0 if sprinting else 6.0)
	if mine:
		var bob := sin(_stride*TAU)*(.032 if sprinting else .018) if moving else sin(_time*2)*.003
		camera.position.y = lerpf(camera.position.y,bob,minf(1,dt*14))
		camera.fov = lerpf(camera.fov,82 if sprinting else 76,minf(1,dt*6))
		var in_hand := not rising and not scouting and not carried and hp_state==0 and camera.current and shelter<0 and doomed<=0
		_torch.visible = in_hand and hand==Slot.LAMP
		_probe.visible = in_hand and probing()
		_probe.position = Vector3(.187,-.144+bob,-.37)
		_probe.rotation = Vector3(-.26,-.39,-.06)
		_wrench.visible = in_hand and hand==Slot.WRENCH
		var arc := sin(clampf(swing/.42,0.,1.)*PI)
		_wrench.position = Vector3(.18-.16*arc,-.16+bob-.068*arc,-.31-.09*arc)
		_wrench.rotation = Vector3(-.49-arc*1.12,.18,.22+arc*.66)
		if charge>_previous+.4:
			_swap = .68
		_previous = charge
		_swap = maxf(0,_swap-dt)
		_sway = _sway.lerp(Vector2.ZERO,minf(1,dt*7))
		var dip := sin(_swap*PI/.68)*.12 + (.088 if progress>0 else .0)
		_torch.position = Vector3(-.152-_sway.x,-.112+_sway.y+bob*.24-dip,-.21)
		_torch.rotation = Vector3(.072-dip*1.8,-.26+_sway.x*1.8,.12-bob*1.2)
		_finish.set_shader_parameter("on",output)
		_recoil = maxf(0.0, _recoil - dt * 5.8)
		_gun_finish.set_shader_parameter("on", 0.55 + output * 0.55)
		var gun_dip := (.10 if progress > 0 else 0.0) + dip * 0.45
		var kick_z := _recoil * 0.065
		var kick_pitch := _recoil * 0.14
		var showing_gun := in_hand and not probing() and hand>=Slot.RIVETER and weapon>=0
		if _rivet_vm:
			_rivet_vm.visible = showing_gun and weapon == 0
			_coil.visible = _rivet_vm.visible and deep
			_rivet_vm.position = Vector3(.172-_sway.x*.9, -.155+_sway.y+bob*.22-gun_dip, -.29+kick_z)
			_rivet_vm.rotation = Vector3(.03+kick_pitch, -.05+_sway.x*1.4, -.02-bob*1.1)
		if _cutter_vm:
			_coil.transform = _rivet_vm.transform
			_cutter_vm.visible = showing_gun and weapon == 1
			_cutter_vm.position = Vector3(.195-_sway.x*.9, -.175+_sway.y+bob*.22-gun_dip, -.33+kick_z)
			_cutter_vm.rotation = Vector3(.02+kick_pitch*.85, -.07+_sway.x*1.4, -.02-bob*1.1)
		if _muzzle_left > 0.0:
			_muzzle_left -= dt
			if _muzzle_left <= 0.0 and _muzzle:
				_muzzle.visible = false
				_muzzle.light_energy = 0.0

