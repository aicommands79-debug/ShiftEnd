extends Node3D
## The Mourner is a personal apparition. The host decides deadlines and deaths.
const Operator := preload("res://scripts/operator.gd")
const Sound := preload("res://scripts/sound.gd")
const Phase := preload("res://scripts/brood.gd").Phase
const Scare := preload("res://scripts/startle.gd")
const WAIT := 6.0
const MAW_CHANCE := .035
var game
var rng := RandomNumberGenerator.new()
var delay := {}
const LOOT_CHANCE := .15
var supplies := {}
var found := ""
var found_until := 0.
var checked := {}
var listened := {}
var approach_axis := Vector3.ZERO
var visitor: Node3D
var vent := Camera3D.new()
var current := -1
var previous := -1
var fatal := false
var breath: AudioStreamPlayer
var _glint := OmniLight3D.new()

func setup(shift: Node3D) -> void:
	game = shift
	rng.randomize()
	add_child(vent)
	vent.fov = 83
	visitor = preload("res://assets/models/mourner.glb").instantiate()
	add_child(visitor)
	visitor.hide()
	for mesh: MeshInstance3D in visitor.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			mat.vertex_color_use_as_albedo = true
			mat.roughness = .91
			mat.albedo_texture = preload("res://assets/models/cuticle.png")
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE*1.9
			if mat.resource_name=="Eye":
				mat.emission_enabled = true
				mat.emission = Color("ffebc1")
				mat.emission_energy_multiplier = 1.4
			mesh.set_surface_override_material(i,mat)
	visitor.add_child(_glint)
	_glint.position = Vector3(.52,2.37,1.06)
	_glint.light_color = Color("e6d4b8")
	_glint.light_energy = .69
	_glint.omni_range = 2.35

func occupied(index: int) -> bool:
	for p: Operator in game.squad.get_children():
		if p.shelter==index:
			return true
	return false

func infested(index: int) -> bool:
	if not checked.has(index):
		checked[index] = rng.randf()<MAW_CHANCE
	return checked[index]

func listen(p: Operator,index: int) -> void:
	if index<0 or game.items[index].kind!="refuge":
		return
	var unsafe := infested(index)
	_reading.rpc(p.pid,index,unsafe)

@rpc("authority","call_local","reliable")
func _reading(pid: int,index: int,unsafe: bool) -> void:
	if game.me.pid==pid:
		listened[index] = unsafe
		Sound.flat(self,"intake" if unsafe else "radio_beep",-9).pitch_scale = .64 if unsafe else .88
		game.notify("BREATHING   /   USE ANOTHER SHELTER" if unsafe else "SILENT   /   SHELTER CLEAR")

func enter(p: Operator, index: int) -> void:
	if occupied(index) or p.doomed>0:
		return
	game._cue.rpc(p.position,"door_heavy")
	if infested(index):
		checked[index] = false
		listened.erase(index)
		_kill(p,true)
		return
	if game.items[index].get("room",false):
		_search_room(p,index)
	p.shelter = index
	p.lit = false
	p.progress = 0
	p.velocity = Vector3.ZERO
	game._last[p.pid].use = game.elapsed+.48

# Roll once per room, on the host. Leave unused supplies for a teammate.
func _search_room(p: Operator,index: int) -> void:
	if not supplies.has(index):
		supplies[index] = rng.randi_range(1,3) if rng.randf()<LOOT_CHANCE else 0
	var result := ""
	match supplies[index]:
		1:
			if p.health < 100:
				result = "FIRST AID   +%d HP" % mini(game.HEAL,100-p.health)
				p.health = mini(100,p.health+game.HEAL)
		2:
			if p.weapon>=0 and p.ammo<game.AMMO_MAX:
				result = "AMMO   +%d" % mini(6,game.AMMO_MAX-p.ammo)
				p.ammo = mini(game.AMMO_MAX,p.ammo+6)
		3:
			if p.cells<4:
				result = "BATTERY   +1"
				p.cells += 1
	if not result.is_empty():
		supplies[index] = 0
		_found.rpc(p.pid,result)

@rpc("authority","call_local","reliable")
func _found(pid: int, result: String) -> void:
	if game.me.pid==pid:
		found = result
		found_until = game.elapsed+3.5
		Sound.flat(self,"fuse_insert",-10)

func leave(p: Operator) -> void:
	p.shelter = -1
	game._last[p.pid].use = game.elapsed+.48
	game._cue.rpc(p.position,"door_heavy")
	if p.marked>=0 and p.warning<=0:
		_kill(p,false)
	else:
		p.grace = maxf(p.grace,1.5)

func _kill(p: Operator, maw: bool) -> void:
	p.shelter = -1
	p.lit = false
	p.progress = 0
	p.marked = -1
	p.warning = 0
	p.doomed = 1.55
	p.grace = 2
	game.notify.rpc(p.nick+("   /   SHELTER MAW" if maw else "   /   TAKEN BY THE MOURNER"))
	_fatal.rpc(p.pid,maw)

@rpc("authority","call_local","reliable")
func _fatal(pid: int, maw: bool) -> void:
	if game.me.pid!=pid:
		return
	fatal = true
	if game.feed>=0:
		game.close_feed()
	var s: Scare = game.startle
	s.cancel()
	if s.intensity!=Scare.Intensity.OFF:
		s._trigger("fatal",Scare.Face.MAW if maw else Scare.Face.MOURNER)

# Select by walkable distance. A nearby door behind a wall may be a long detour.
func mark(p: Operator) -> bool:
	var nav := get_world_3d().navigation_map
	var best := 46.0
	var choice := -1
	var first: int = game.world.items.size()
	# Dropped batteries can be appended after the original station entries.
	for i in range(first,first+game.world.shelters.size()):
		var door: Vector3 = game.items[i].door
		if checked.get(i,false) or absf(door.y-p.position.y)>1.2 or p.position.distance_to(door)>=best or occupied(i):
			continue
		var path := NavigationServer3D.map_get_path(nav,p.position,door,true)
		if path.is_empty() or path[-1].distance_to(door)>.9:
			continue
		var d := path[0].distance_to(p.position)
		for j in range(1,path.size()):
			d += path[j-1].distance_to(path[j])
		if d<best:
			choice = i
			best = d
	if choice<0:
		return false
	# The guide must never send the player into an unchecked ambush.
	checked[choice] = false
	p.marked = choice
	p.warning = clampf(10.+best/3.2,12.,26.)
	return true

func tick(dt: float) -> void:
	for p: Operator in game.squad.get_children():
		if p.doomed>0:
			p.doomed = maxf(0,p.doomed-dt)
			if p.doomed<=0:
				p.hp_state = 2
			continue
		if p.hp_state!=0 or game.brood.phase!=Phase.HUNT:
			p.marked = -1
			p.warning = 0
			continue
		if p.marked>=0:
			p.warning -= dt
			if p.warning<=0 and p.shelter<0:
				_kill(p,false)
			elif p.warning < -WAIT:
				p.marked = -1
				p.warning = 0
				delay[p.pid] = rng.randf_range(78,137)
			elif p.shelter<0 and occupied(p.marked):
				if not mark(p):
					p.marked = -1
					delay[p.pid] = 8.0
			continue
		if p.grace>0 or p.shelter>=0:
			continue
		if not delay.has(p.pid):
			delay[p.pid] = rng.randf_range(24,45)
		delay[p.pid] -= dt
		if delay[p.pid]<=0 and not mark(p):
			delay[p.pid] = 4.0

func present(dt: float) -> void:
	var p: Operator = game.me
	if current!=p.shelter:
		current = p.shelter
		if current>=0:
			var box: Dictionary = game.items[current]
			vent.position = box.pos+Vector3.UP*1.73+Vector3.BACK.rotated(Vector3.UP,box.yaw)*.65
			if box.get("room",false):
				vent.position = box.pos+Vector3.UP*1.62-Vector3.BACK.rotated(Vector3.UP,box.yaw)*.16
			vent.rotation = Vector3(-.08,box.yaw+PI,0)
			vent.make_current()
		elif p.hp_state==0:
			p.camera.make_current()
	if previous!=p.marked:
		previous = p.marked
		game._next_guide = 0.
		if previous>=0:
			approach_axis = Vector3.FORWARD.rotated(Vector3.UP,p.rotation.y)
			if game.feed>=0:
				game.close_feed()
			Sound.flat(self,"hull_scrape",-8).pitch_scale = .57
			breath = Sound.flat(self,"heartbeat_loop",-10)
		elif is_instance_valid(breath):
			breath.stop()
			breath.queue_free()
			if not fatal:
				Sound.flat(self,"radio_beep",-11)
	visitor.visible = p.marked>=0 and p.hp_state==0
	if not visitor.visible:
		return
	var t: float = game.elapsed
	var origin := vent.position if current>=0 else p.eye_pos()
	var axis := -vent.global_basis.z if current>=0 else approach_axis
	if current<0:
		# The apparition keeps its bearing when the player looks away.
		var trail := -p.velocity.slide(Vector3.UP)
		if trail.length_squared()>1.:
			approach_axis = approach_axis.rotated(Vector3.UP,clampf(approach_axis.signed_angle_to(trail.normalized(),Vector3.UP),-dt*1.8,dt*1.8))
	axis = axis.slide(Vector3.UP).normalized()
	var d := 1.32+minf(2.8,maxf(p.warning,0.)*.36)
	var side := sin(t*.98)*.54
	if current>=0:
		d = 1.4+maxf(0.,absf(p.warning+2.75)-1.3)*.62
		side = clampf((p.warning+2.9)*.45,-2.4,2.4)
	visitor.position = origin+axis*d+axis.cross(Vector3.UP)*side-Vector3.UP*(2.31+.09*sin(t*2.6))
	visitor.look_at(Vector3(origin.x,visitor.position.y,origin.z),Vector3.UP,true)
	visitor.rotation.z = sin(t*1.7)*.06
	if is_instance_valid(breath):
		breath.pitch_scale = 1.47-clampf(p.warning/17.,0.,.66)
