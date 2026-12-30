extends CharacterBody3D
const Sound := preload("res://scripts/sound.gd")
const SLOTS := ["lamp_battery", "wrench", "rivet_gun", "probe_arc"]
const TOOLS := ["rescue_lamp", "spanner", "rivet_gun", "arc_cutter"]

class Inventory:
	extends RefCounted

	var contents: Dictionary = {
		"lamp_battery": {"ammo": 100, "max": 100, "name": "lamp_battery"},
		"battery_spare": {"ammo": 2, "max": 5, "name": "battery_spare"},
		"wrench": {"ammo": 1, "max": 1, "name": "wrench", "melee": true},
		"rivet_gun": {"ammo": 12, "max": 36, "name": "rivet_gun"},
		"probe_arc": {"ammo": 4, "max": 16, "name": "probe_arc"},
		"reload_spare": {"ammo": 12, "max": 36, "name": "reload_spare"},
		"chitin": {"ammo": 0, "max": 99, "name": "chitin"},
		"held_tool": 0,
		"lamp_on": true
	}

	func state() -> Dictionary:
		return contents.duplicate(true)

signal foot(radius: float)
signal inventory_changed(state: Dictionary)
var camera := Camera3D.new()
var beam := SpotLight3D.new()
var fill := OmniLight3D.new()
var _helmet := SpotLight3D.new()
var _muzzle := OmniLight3D.new()
var _hull := CollisionShape3D.new()
var lamp_on := true
var sensitivity := .0024
var stamina := 100.
var life := 100.
var low := false
var sprint := false
var touch_axis := Vector2.ZERO
var touch_run := false
var touch_low := false
var flash := 0.
var decoy := 0.
var hurt := 0.
var held_tool := 0
var held_mesh: Node3D
var held_item := "lamp_battery"
var _models: Array[Node3D] = []
var _finish := ShaderMaterial.new()
var inventory: Dictionary = Inventory.new().state()
var _sway := Vector2.ZERO
var _motion := 0.
var _step := .7
var _tired := false
var _eye := 1.62
var chitin := 0
var _battery_drain := 0.0
var _feed := 0.
var _recoil := 0.
var _swing := 0.
var _swap := 0.
var _muzzle_left := 0.
var _gun_finish := ShaderMaterial.new()
var _cooldowns := {}

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.78
	capsule.radius = .31
	_hull.shape = capsule
	_hull.position.y = .89
	add_child(_hull)
	camera.near = .045
	camera.fov = 76
	camera.position.y = _eye
	add_child(camera)
	camera.make_current()
	camera.add_child(beam)
	beam.position = Vector3(-.1,-.08,0)
	beam.light_color = Color("ffefda")
	beam.light_energy = 3.6
	beam.spot_angle = 32
	beam.spot_angle_attenuation = 2.75
	beam.spot_range = 17.
	beam.spot_attenuation = 1.12
	beam.light_specular = .47
	beam.light_cull_mask = 1
	beam.shadow_enabled = true
	beam.shadow_bias = .03
	camera.add_child(fill)
	fill.light_color = Color("cbdfec")
	fill.light_energy = .38
	fill.omni_range = 3.45
	fill.light_cull_mask = 1
	camera.add_child(_helmet)
	_helmet.light_color = Color("d9efff")
	_helmet.light_cull_mask = 1
	_helmet.light_specular = .22
	_helmet.spot_range = 7.5
	_helmet.spot_angle = 54.
	_helmet.spot_angle_attenuation = 1.3
	camera.add_child(_muzzle)
	_muzzle.position = Vector3(.18,-.09,-.62)
	_muzzle.visible = false
	_muzzle.light_indirect_energy = 0.
	_muzzle.omni_range = 8.5
	_finish.shader = preload("res://shaders/worklight.gdshader")
	_finish.set_shader_parameter("band",Color("7be3cf"))
	_gun_finish.shader = preload("res://shaders/worklight.gdshader")
	_gun_finish.set_shader_parameter("band",Color("ffb45e"))
	for i in TOOLS.size(): _models.append(_model(i))
	select_slot(held_tool)
	_hold(0.)

func reset(pos: Vector3,yaw: float) -> void:
	position = pos+Vector3.UP*.012
	rotation.y = yaw
	camera.rotation = Vector3.ZERO
	stamina = 100.
	life = 100.
	_tired = false
	low = false
	touch_low = false
	sprint = false
	_sway = Vector2.ZERO
	_motion = 0.
	flash = 0.
	decoy = 0.
	hurt = 0.
	velocity = Vector3.ZERO
	_eye = 1.62
	_battery_drain = 0.0
	_cooldowns.clear()
	_feed = 0.
	_recoil = 0.
	_swing = 0.
	_swap = 0.
	_muzzle_left = 0.
	touch_axis = Vector2.ZERO
	touch_run = false
	_step = .7
	# Defaults and the selected item are (re)initialized on every reset.
	reset_inventory()
	_hold(0.)

func aim(delta: Vector2) -> void:
	rotation.y = wrapf(rotation.y-delta.x*sensitivity,-PI,PI)
	camera.rotation.x = clampf(camera.rotation.x-delta.y*sensitivity,-1.47,1.47)
	_sway += delta*.000043
	_sway = _sway.limit_length(.019)

func tick(dt: float) -> void:
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	axis = (axis+touch_axis).limit_length()
	low = Input.is_physical_key_pressed(KEY_CTRL) or touch_low
	if stamina<=0: _tired = true
	if stamina>24: _tired = false
	sprint = (Input.is_physical_key_pressed(KEY_SHIFT) or touch_run) and not low and not _tired and axis.length()>.1
	stamina = clampf(stamina+(-17. if sprint else 12.)*dt,0,100)
	var v := (transform.basis*Vector3(axis.x,0,axis.y))*(1.9 if low else 6.4 if sprint else 3.8)
	velocity.x = move_toward(velocity.x,v.x,dt*38.)
	velocity.z = move_toward(velocity.z,v.z,dt*38.)
	velocity.y = -1. if is_on_floor() else velocity.y-18.*dt
	var height := 1.22 if low else 1.78
	(_hull.shape as CapsuleShape3D).height = height
	_hull.position.y = height*.5
	move_and_slide()
	var speed := get_position_delta().length()/dt
	if speed>.34:
		_motion += dt*(12.2 if sprint else 6.6 if low else 9.4)
		_step -= speed*dt
		if _step<=0.:
			_step = 1.87 if sprint else 1.24 if low else 1.54
			foot.emit(0. if low else 26. if sprint else 8.4)
	else:
		_motion = lerpf(_motion,roundf(_motion/PI)*PI,minf(dt*12,1))
	_update_tools(dt)
	_sway = _sway.lerp(Vector2.ZERO,minf(dt*11,1))
	_eye = lerpf(_eye,1.07 if low else 1.62,minf(dt*11.,1))
	camera.fov = lerpf(camera.fov,82. if sprint else 76.,minf(dt*6.,1.))
	_hold(sin(_motion)*(.032 if sprint else .018))

# Inventory timing advances with the character simulation, never while a
# dialogue, station terminal or cinematic owns the input.
func _update_tools(dt: float) -> void:
	flash = maxf(0,flash-dt)
	decoy = maxf(0,decoy-dt)
	hurt = maxf(0,hurt-dt)
	_recoil = maxf(0.,_recoil-dt*5.8)
	_swing = maxf(0.,_swing-dt)
	_swap = maxf(0.,_swap-dt)
	_muzzle_left = maxf(0.,_muzzle_left-dt)
	for key: String in _cooldowns:
		_cooldowns[key] = maxf(0.,_cooldowns[key]-dt)

	# Same emergency feed and rechargeable reserve as the USV-04 equipment.
	if inventory.rivet_gun.ammo < 6:
		_feed += dt
		while _feed >= 2.9 and inventory.rivet_gun.ammo < 6:
			_feed -= 2.9
			add_supply("rivet_gun")
	else:
		_feed = 0.
	# Part 1 battery rules: only an equipped, lit lamp drains the cell; an
	# unlit lamp trickles back to a 12 reserve on its own.
	if lamp_on and held_tool==0:
		_battery_drain += dt*.21
		var drained := floori(_battery_drain)
		if drained > 0:
			inventory.lamp_battery.ammo = maxi(0,inventory.lamp_battery.ammo-drained)
			_battery_drain -= drained
			if inventory.lamp_battery.ammo==0: lamp_on = false
			_emit_inventory_changed()
	elif inventory.lamp_battery.ammo < 12:
		_battery_drain -= dt*1.8
		if _battery_drain <= -1.:
			var recovered := floori(-_battery_drain)
			_battery_drain += recovered
			inventory.lamp_battery.ammo = mini(12,inventory.lamp_battery.ammo+recovered)
			_emit_inventory_changed()

func _hold(bob: float) -> void:
	camera.position.y = _eye+bob
	camera.rotation.z = sin(_motion*.5)*.003+hurt*.023
	var lit: bool = lamp_on and held_tool==0 and int(inventory.lamp_battery.ammo)>0
	beam.visible = lit or flash>9.55
	var voltage := smoothstep(0.,20.,float(inventory.lamp_battery.ammo))
	beam.light_energy = lerpf(1.7,3.32,voltage)+maxf(0.,flash-9.55)*38.
	beam.spot_range = lerpf(9.,17.,voltage)
	fill.light_energy = (.32 if lit else .13)+maxf(0.,flash-9.65)*8.
	_helmet.light_energy = .34 if lit else 1.14
	_muzzle.visible = _muzzle_left > 0.
	_finish.set_shader_parameter("on",float(lit))
	_gun_finish.set_shader_parameter("on",.55+_recoil*.4)
	if not is_instance_valid(held_mesh): return
	var dip := sin(_swap*PI/.5)*.11 + (.018 if sprint else 0.)
	var kick := _recoil*.065
	var sway := Vector3(-_sway.x,_sway.y+bob*.24-dip,kick)
	match held_tool:
		0:
			held_mesh.position = Vector3(-.152,-.112,-.21)+sway
			held_mesh.rotation = Vector3(.072-dip*1.8,-.26+_sway.x*1.8,.12-bob)
		1:
			var arc := sin(clampf(_swing/.42,0.,1.)*PI)
			held_mesh.position = Vector3(.18-.16*arc,-.16+bob-.068*arc,-.31-.09*arc)+sway
			held_mesh.rotation = Vector3(-.49-arc*1.12,.18,.22+arc*.66)
		2:
			held_mesh.position = Vector3(.172,-.155,-.29)+sway
			held_mesh.rotation = Vector3(.03+_recoil*.14,-.05+_sway.x*1.4,-.02-bob)
		3:
			held_mesh.position = Vector3(.195,-.175,-.33)+sway
			held_mesh.rotation = Vector3(.02+_recoil*.119,-.07+_sway.x*1.4,-.02-bob)

func sight(to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position,to,1,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)

func facing(p: Vector3) -> bool:
	if camera.is_position_behind(p): return false
	return Rect2(0,0,1440,810).grow(-16.).has_point(camera.unproject_position(p))

func select_slot(index: int) -> void:
	if index < 0 or index >= SLOTS.size(): return
	var changed := index != held_tool
	held_tool = index
	held_item = SLOTS[index]
	if changed:
		lamp_on = index == 0 and inventory.lamp_battery.ammo > 0
		_swap = .16
		_sound("flashlight_click",-13.)
	if not _models.is_empty():
		for i in _models.size(): _models[i].visible = i==index
		held_mesh = _models[index]
		_hold(0.)
	_emit_inventory_changed()

func cycle_slot(delta: float) -> void:
	if delta != 0: select_slot(posmod(held_tool+signi(int(signf(delta))),SLOTS.size()))

func inventory_action(action: String) -> Dictionary:
	match action:
		"primary","secondary":
			if held_tool==0: return _toggle_lamp()
			if _cooling("strike"): return _blocked("cooldown")
			var alternate := action=="secondary"
			if held_tool==1:
				if alternate and stamina < 10.: return _blocked("no_stamina")
				if alternate: stamina -= 10.
				_swing = .42
				_cooldowns.strike = .9 if alternate else .55
				_sound("p2_thud",-10.)
				return _success("melee","heavy_strike" if alternate else "fired",68. if alternate else 45.,2.3 if alternate else 2.1,1.6 if alternate else .8)
			return _shoot(alternate)
		"flash":
			if flash>0.: return _blocked("cooldown")
			flash = 10.
			return _success("flash","flashbang",0.,12.,2.5,5.)
		"reload":
			return _reload()
		"craft":
			if _cooling("craft"): return _blocked("cooldown")
			if chitin<=0: return _blocked("no_chitin")
			if inventory.probe_arc.ammo+4>inventory.probe_arc.max: return _blocked("ammo_full")
			chitin -= 1
			inventory.chitin.ammo = chitin
			inventory.probe_arc.ammo += 4
			_cooldowns.craft = .5
			_emit_inventory_changed()
			_sound("fuse_insert",-8.)
			return _success("craft","crafted_echo")
		"drop":
			if _cooling("drop"): return _blocked("cooldown")
			if inventory.battery_spare.ammo<=0: return _blocked("no_battery_spare")
			inventory.battery_spare.ammo -= 1
			_cooldowns.drop = .25
			_emit_inventory_changed()
			return _success("drop","cell_dropped",0.,0.,1.6)
		"decoy":
			if decoy>0.: return _blocked("cooldown")
			decoy = 8.
			return _success("lure","lure_dropped",0.,18.,2.)
		"lamp":
			if held_tool==0: return _toggle_lamp()
			select_slot(0)
			return _success("lamp","lamp_on") if lamp_on else _blocked("no_battery")
	return _blocked("unknown_action")

func _shoot(alternate: bool) -> Dictionary:
	var arc := held_tool == 3
	var ammo_key := "probe_arc" if alternate else "rivet_gun"
	var cost := 2 if arc and not alternate else 1
	if inventory[ammo_key].ammo < cost:
		return _blocked("no_echo" if alternate else "no_ammo")
	inventory[ammo_key].ammo -= cost
	_cooldowns.strike = .58 if alternate else .68 if arc else .42
	_recoil = 1. if not arc and not alternate else 1.45
	_muzzle_left = .065 if not arc and not alternate else .11
	_muzzle.light_color = Color("5effdf") if alternate else Color("fff0c8") if arc else Color("ffd28a")
	_muzzle.light_energy = 7.5 if not arc and not alternate else 10.5
	_sound("arc_shot" if alternate or arc else "rivet_shot",-5.)
	_emit_inventory_changed()
	if alternate: return _success("echo","fired",60.,38.,1.5,.75)
	if arc: return _success("arc","fired",63.,24.,1.4,.7)
	return _success("rivet","fired",34.,32.,1.2,.25)

func _toggle_lamp() -> Dictionary:
	if not lamp_on and inventory.lamp_battery.ammo<=0: return _blocked("no_battery")
	lamp_on = not lamp_on
	_sound("flashlight_click",-10.)
	_emit_inventory_changed()
	return _success("lamp","lamp_on" if lamp_on else "lamp_off")

func _reload() -> Dictionary:
	if _cooling("reload"): return _blocked("cooldown")
	var guns := held_tool >= 2
	var supply: Dictionary = inventory.reload_spare if guns else inventory.battery_spare
	var magazine: Dictionary = inventory.rivet_gun if guns else inventory.lamp_battery
	var missing: int = magazine.max-magazine.ammo
	if missing<=0: return _blocked("ammo_full" if guns else "battery_full")
	if supply.ammo<=0: return _blocked("no_spare" if guns else "no_battery_spare")
	if guns:
		var rounds := mini(missing,supply.ammo)
		magazine.ammo += rounds
		supply.ammo -= rounds
	else:
		supply.ammo -= 1
		magazine.ammo = magazine.max
		_battery_drain = 0.
		lamp_on = true
		if held_tool!=0: select_slot(0)
	_swap = .5
	_cooldowns.reload = .6
	_sound("fuse_insert",-8.)
	_emit_inventory_changed()
	return _success("reload","reloaded_rivet" if guns else "reloaded_lamp")

func inventory_state() -> Dictionary:
	var state := inventory.duplicate(true)
	state.held_tool = held_tool
	state.lamp_on = lamp_on
	state.chitin_count = chitin
	return state

func reset_inventory() -> void:
	inventory = Inventory.new().state()
	_cooldowns.clear()
	_battery_drain = 0.
	_feed = 0.
	chitin = 0
	lamp_on = true
	select_slot(0)

func restore_inventory(data: Variant) -> void:
	if data is Inventory: data = data.state()
	if not data is Dictionary: return
	var snapshot: Dictionary = data
	for item: String in inventory:
		if not inventory[item] is Dictionary or not snapshot.get(item) is Dictionary: continue
		var amount: Variant = snapshot[item].get("ammo")
		if amount is int or amount is float:
			inventory[item].ammo = clampi(int(amount),0,inventory[item].max)
	chitin = int(inventory.chitin.ammo)
	if snapshot.get("chitin_count") is int:
		chitin = clampi(snapshot.chitin_count,0,inventory.chitin.max)
	inventory.chitin.ammo = chitin
	if snapshot.get("held_tool") is int: select_slot(clampi(snapshot.held_tool,0,3))
	lamp_on = held_tool==0 and inventory.lamp_battery.ammo>0 and snapshot.get("lamp_on",true)==true
	if is_node_ready(): _hold(0.)
	_emit_inventory_changed()

func add_supply(key: String, amount: int = 1) -> int:
	if amount<=0 or not inventory.get(key) is Dictionary or key=="wrench": return 0
	var item: Dictionary = inventory[key]
	var count := mini(amount,item.max-item.ammo)
	if count<=0: return 0
	item.ammo += count
	if key=="chitin": chitin = item.ammo
	_emit_inventory_changed()
	return count

func award_chitin(amount: int = 1) -> void:
	add_supply("chitin",amount)

func _model(index: int) -> Node3D:
	var model := (load("res://assets/models/%s.glb" % TOOLS[index]) as PackedScene).instantiate() as Node3D
	camera.add_child(model)
	model.scale = Vector3.ONE*(.45 if index==0 else .56)
	model.visible = false
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.layers = 4
		if index==0:
			part.material_override = _finish
			continue
		for surface: int in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if source!=null and source.resource_name in ["Warm","Light"]:
				var glow := source.duplicate() as StandardMaterial3D
				glow.emission_enabled = true
				glow.emission = Color("ffbf62")
				glow.emission_energy_multiplier = .35
				part.set_surface_override_material(surface,glow)
			else:
				part.set_surface_override_material(surface,_gun_finish)
	return model

func _sound(id: String,volume: float) -> void:
	if is_inside_tree() and DisplayServer.get_name()!="headless": Sound.flat(self,id,volume)

func _blocked(message: String) -> Dictionary:
	return {"fired":false,"message":message,"damage":0.,"kind":"","range":0.,"noise":0.,"flash":0.}

func _success(kind: String,message: String,damage:=0.,reach:=0.,noise:=0.,effect:=0.) -> Dictionary:
	return {"fired":true,"message":message,"damage":damage,"kind":kind,"range":reach,"noise":noise,"flash":effect}

func _cooling(action: String) -> bool:
	return _cooldowns.get(action,0.) > 0.

func _emit_inventory_changed() -> void:
	inventory_changed.emit(inventory_state())
