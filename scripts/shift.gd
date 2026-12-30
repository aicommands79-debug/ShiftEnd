extends Node3D

const Operator := preload("res://scripts/operator.gd")
const Hunters := preload("res://scripts/hunters.gd")
const Hud := preload("res://ui/hud.gd")
const Bunker := preload("res://scripts/bunker.gd")
const Atmosphere := preload("res://scripts/atmosphere.gd")
const Sound := preload("res://scripts/sound.gd")
const Brood := preload("res://scripts/brood.gd")
const Phase := Brood.Phase
const NEED := [2,1,2,1]
const CRANK := 3.2
const REVIVE := 2.6
const SURGE_DURATION := 14.0
const HEAL := 15
const AMMO_MAX := 36
const AMMO_PACK := 12
const WEAPON_NAMES := ["RIVET GUN", "ARC CUTTER"]
const WEAPON_DMG := [1, 3, 5]
const WEAPON_COST := [1, 2, 1]
const WEAPON_RANGE := [32.0, 24.0, 38.0]
const WEAPON_CD := [0.42, 0.68, 0.58]
const WEAPON_NOISE := [44.0, 54.0, 55.0]
const WEAPON_STAGGER := [0.15, 0.65, 0.72]
const GATE := 19
const TERMINAL := 18
const GEN := 14
const EXTRAS := 22

signal finished(won: bool, report: String)
var world: Bunker
var air: Node3D
var squad: Node3D
var me: Operator
var hunters := Hunters.new()
var brood := Brood.new()
var hud := Hud.new()
var memories = preload("res://scripts/memories.gd").new()
var depth = preload("res://scripts/depth.gd").new()
var spirit = preload("res://scripts/spirit.gd").new()
var items: Array[Dictionary] = []
var models: Dictionary[int,Node3D] = {}
var wheels: Array[Node3D] = []
var taken: Dictionary[int,bool] = {}
var fuses: int = 0
var bank: int = 0
var power: int = 0
var installed: Array[int] = [0,0,0,0]
var running: Array[bool] = [false,false,false,false]
var extraction: float = 0.0
var elapsed: float = 0.0
var active: bool = false
var checkpoint := false
var _checkpoint_spawn := Vector3(0,0,69.2)
var feed: int = -1
var camera_station := TERMINAL
var purge_zone := -1
var purge_panel := -1

func configure_desks(special: int, district: int) -> void:
	purge_zone = district
	purge_panel = items.size()+special
	for i in world.desks.size():
		var d := world.desks[i]
		var main := i==special
		d.sign.text = ("POWER" if main else "CCTV")+"   /   %02d" % (i+1)
		if main:
			d.kind = "purge"
			d.strip.emission = Color("ffad32")
			d.screen.text = "4 CELLS   /   "+Bunker.AREAS[district].to_upper()
		items.append(d)

func _purge(p: Operator) -> void:
	if not multiplayer.is_server() or world.restored>=0 or p.cells!=4:
		return
	p.cells = 0
	var cleared := PackedInt32Array()
	for actor in hunters.actors:
		if actor==brood.boss or actor.state in [Hunters.Mode.DEAD,Hunters.Mode.DORMANT]:
			continue
		var foot := actor.floor_position()
		if foot.z<68 and world._area(foot)==purge_zone:
			cleared.append(actor.breed)
	_restore.rpc(cleared)

@rpc("authority","call_local","reliable")
func _restore(cleared: PackedInt32Array) -> void:
	world.restore_lights(purge_zone)
	for index in cleared:
		hunters.actors[index].kill_remote()
	var area := Bunker.AREAS[purge_zone].to_upper()
	items[purge_panel].screen.text = "ONLINE   /   "+area
	items[purge_panel].strip.emission = Color("79ffac")
	notify(area+"   /   LIGHTS ON   /   CLEARED %d" % cleared.size())
	Sound.flat(self,"generator_start",-8)

var locked: bool = false
var target: int = -1
var kills: int = 0
var crawler_kills: int = 0
var brute_kills: int = 0
var has_cutter_squad: bool = false
var surge_state: int = 0
var surge_left: float = 0.0
var hit_until: float = 0.0
var hit_kill: bool = false
var _watch: Camera3D
var _fx: ShaderMaterial
var haunt := preload("res://scripts/haunt.gd").new()
var startle := preload("res://scripts/startle.gd").new()
var _heart: AudioStreamPlayer
var _score: AudioStreamPlayer
var _timer: float = 0.0
var _surge_timer: float = 0.0
var _fire_cd: Dictionary[int,float] = {}
var _local_fire_at := 0.0
var _shot_id := 0
var _previews: Dictionary[int,int] = {}
var _last: Dictionary[int,Dictionary] = {}
var _workers: Dictionary[int,int] = {}
var _spectator: int = -1
var guide := Vector3.INF
var arrived := false
var rear := INF
var _rear_timer := 0.
var _focus := OmniLight3D.new()
var objective: String = ""
var objective_detail: String = ""
var guide_line := ""
var guide_left := 0.
var _rescue_pid := -1
var _danger_at := 0.
var _was_carried := false
var _next_guide: float = 0.0
var _fuse_goal := -1

func build(group: Node3D) -> void:
	squad = group
	world = (load("res://scenes/bunker.tscn") as PackedScene).instantiate() as Bunker
	add_child(world)
	add_child(_focus)
	_focus.omni_range = 3.5
	_focus.light_volumetric_fog_energy = .15
	_focus.hide()
	items.assign(world.items)
	items.append_array(world.shelters)
	haunt.name = "Haunt"
	add_child(haunt)
	haunt.setup(self)
	for i: int in TERMINAL:
		_place(i)
	for i: int in range(EXTRAS, items.size()):
		if items[i].kind in ["ammo_box", "arc_cutter", "light_surge", "battery", "medkit"]:
			_place(i)
	hunters.name = "Hunters"
	add_child(hunters)
	hunters.alert.connect(notify)
	hunters.caught.connect(damage_operator)
	hunters.killed.connect(_on_killed)
	brood.name = "Brood"
	add_child(brood)
	air = Atmosphere.new()
	air.name = "Atmosphere"
	add_child(air)
	air.setup(world,hunters)
	_watch = Camera3D.new()
	_watch.fov = 81
	add_child(_watch)
	var post := CanvasLayer.new()
	post.layer = 1
	add_child(post)
	var rect := ColorRect.new()
	post.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx = ShaderMaterial.new()
	_fx.shader = preload("res://shaders/horror_post.gdshader")
	rect.material = _fx
	add_child(startle)
	startle.setup(post,rect)
	var overlay := CanvasLayer.new()
	overlay.layer = 3
	add_child(overlay)
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart = Sound.flat(self,"heartbeat_loop",-70)
	_score = Sound.flat(self,"tension_loop",-80)

func start(ids: Array) -> void:
	for i: int in ids.size():
		var p := squad.get_node(str(ids[i])) as Operator
		p.hp_state = 0
		p.health = 100
		p.lit = true
		p.cells = 1
		p.bleed = 0
		p.grace = 0
		p.carried = false
		p.crossed = false
		p.guide_cell = true
		p.guide_guard = true
		p.progress = 0
		p.stamina = 100
		p.charge = 100
		p.weapon = -1
		p.hand = Operator.Slot.LAMP
		p.shelter = -1
		p.marked = -1
		p.warning = 0
		p.doomed = 0
		p.swing = 0
		p.ammo = 0
		p.chitin = 0
		p.echo_ammo = 0
		p.flash_cd = 0.0
		p.wound = 0.0
		p._feed_timer = 0.0
		p.has_cutter = false
		p._recoil = 0.0
		p._muzzle_left = 0.0
		p.velocity = Vector3.ZERO
		p.position = world.spawns[i]
		p.snapshot = p.position
		p.rotation = Vector3.ZERO
		p._aim = Vector2.ZERO
		p._predicted.clear()
		p._applied = Vector3.ZERO
		p._remote_tick = -1
		p._remote_velocity = Vector3.ZERO
		p._correction = Vector3.ZERO
		p._wait = 1
		p.playing = true
		p.step.connect(hunters.noise)
		if p.mine:
			me = p
			me.command.connect(command)
			me.camera.make_current()
	kills = 0
	crawler_kills = 0
	brute_kills = 0
	has_cutter_squad = false
	surge_state = 0
	surge_left = 0.0
	_fire_cd.clear()
	hunters.setup(world,squad)
	brood.setup(self)
	hud.bind(self,me)
	for module in [memories,depth,spirit]:
		module.name = module.get_script().resource_path.get_file().get_basename()
		add_child(module)
		module.setup(self)
	active = true

func preferences(sensitivity: float, grain: bool, performance: bool, scares: int = 0) -> void:
	startle.intensity = scares
	startle.quality(performance)
	me.sensitivity = sensitivity
	_fx.set_shader_parameter("noise_gain",1.0 if grain else 0.0)
	get_viewport().scaling_3d_scale = .50 if performance else 1.
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if performance else Viewport.SCREEN_SPACE_AA_FXAA
	me.lamp.shadow_enabled = not performance
	if air:
		air.set_performance(performance)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		world._env.ssao_enabled = not performance
		world._env.glow_enabled = not performance
	for child: Node in world.get_node("Architecture").find_children("*","GeometryInstance3D",true,false):
		var piece := child as GeometryInstance3D
		if not piece.has_meta("full_range"):
			piece.set_meta("full_range",piece.visibility_range_end)
		var full: float = piece.get_meta("full_range")
		piece.visibility_range_end = minf(39.0,full) if performance else full

func lock(value: bool) -> void:
	locked = value
	if locked:
		startle.cancel()
	me.blocked = value or feed>=0
	hud.visible = not value

func _first_aid() -> Node3D:
	var kit := Node3D.new()
	var enamel := world._coating(Color("e2efeb"),.18)
	var green := world._coating(Color("22efa0"),1.45)
	for data: Array in [
		[Vector3(0,.155,0),Vector3(.49,.29,.29),enamel],
		[Vector3(0,.155,0),Vector3(.502,.065,.303),world._lamp_iron],
		[Vector3(0,.31,0),Vector3(.21,.02,.065),green],
		[Vector3(0,.31,0),Vector3(.065,.021,.21),green]]:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = data[1]
		piece.mesh = box
		piece.material_override = data[2]
		piece.position = data[0]
		kit.add_child(piece)
	for i in 4:
		var cross := Label3D.new()
		cross.text = "+"
		cross.font = preload("res://ui/fonts/Anton-Regular.ttf")
		cross.font_size = 80
		cross.pixel_size = .0038
		cross.modulate = Color("43ffae")
		cross.outline_size = 6
		cross.rotation.y = i * PI/2
		cross.position = Vector3.UP*.154 + Vector3.BACK.rotated(Vector3.UP,cross.rotation.y) * (.157 if i%2==0 else .257)
		kit.add_child(cross)
	return kit

func _place(i: int) -> void:
	var d: Dictionary = items[i]
	var object := _first_aid() if d.kind=="medkit" else (load("res://assets/models/%s.glb" % d.kind) as PackedScene).instantiate() as Node3D
	add_child(object)
	object.position = d.pos
	object.rotation.y = d.yaw
	models[i] = object
	if d.kind=="medkit":
		return
	var keep_mats: bool = d.kind in ["ammo_box", "arc_cutter", "light_surge","fuse","battery"]
	for child: Node in object.find_children("*","MeshInstance3D",true,false):
		var part := child as MeshInstance3D
		for s: int in part.mesh.get_surface_count():
			if keep_mats:
				var src := part.mesh.surface_get_material(s) as StandardMaterial3D
				if src and src.resource_name in ["Warm", "Light", "Alarm", "Screen"]:
					var glow := src.duplicate() as StandardMaterial3D
					glow.emission_enabled = true
					glow.emission = Color("56ddff") if d.kind=="battery" else Color("ffbe61")
					glow.emission_energy_multiplier = 0.72 if d.kind == "light_surge" else 0.34
					part.set_surface_override_material(s, glow)
			else:
				part.set_surface_override_material(s,world._metal)
	if d.kind=="generator":
		var wheel := (load("res://assets/models/handwheel.glb") as PackedScene).instantiate() as Node3D
		object.add_child(wheel)
		wheel.position = Vector3(0,1.12,.795)
		for child: Node in wheel.find_children("*","MeshInstance3D",true,false):
			(child as MeshInstance3D).material_override = world._metal
		wheels.append(wheel)
		var label := Label3D.new()
		label.name = "Panel"
		label.position = Vector3(0,2.027,.75)
		label.font = preload("res://ui/fonts/ShareTechMono-Regular.ttf")
		label.font_size = 36
		label.pixel_size = .0034
		label.outline_size = 8
		label.shaded = true
		object.add_child(label)
		_panel(i-GEN)

func _panel(g: int) -> void:
	var label := models[GEN+g].get_node("Panel") as Label3D
	label.text = "G%02d   " % (g+1) + ("ONLINE" if running[g] else "FUSES  %d/%d" % [installed[g], NEED[g]])
	label.modulate = Color("6affac") if running[g] else Color("ffaf4e")

func _unhandled_input(event: InputEvent) -> void:
	if memories.busy or not active or locked or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if feed>=0:
		get_viewport().set_input_as_handled()
		match event.physical_keycode:
			KEY_E: close_feed()
			KEY_A,KEY_LEFT: _feed(feed-1)
			KEY_D,KEY_RIGHT: _feed(feed+1)
	elif me.hp_state==2 and event.physical_keycode==KEY_E:
		_spectate(true)

func _feed(index: int) -> void:
	feed = wrapi(index,0,world.cameras.size())
	me.blocked = true
	_watch.global_transform = world.cameras[feed]
	_watch.make_current()
	Sound.flat(self,"radio_static",-12.0)

func close_feed() -> void:
	feed = -1
	me.blocked = locked
	me.camera.make_current()

func _spectate(cycle: bool) -> void:
	var alive: Array[Operator] = []
	for p: Operator in squad.get_children():
		if p.hp_state == 0:
			alive.append(p)
	if alive.is_empty():
		return
	if cycle or _spectator < 0 or _spectator >= alive.size():
		_spectator = (_spectator+1)%alive.size()
	var p := alive[_spectator]
	_watch.global_transform = p.camera.global_transform
	for unit: Operator in squad.get_children():
		unit._rig.visible = unit!=p and unit.hp_state!=2 and unit.shelter<0
	_watch.make_current()

func _speak(line: String, effort := false) -> void:
	guide_line = line
	guide_left = 3.3 if effort else 2.5
	Sound.guide(self,effort)

@rpc("authority","call_local","reliable")
func _aid(pid: int, cell: bool) -> void:
	if me.pid == pid:
		_speak("I gave your lamp a little light." if cell else "I can shield you for a moment. Run!",not cell)

func _process(dt: float) -> void:
	if not active or memories.busy:
		return
	elapsed += dt
	guide_left = maxf(0.,guide_left-dt)
	if me.carried and not _was_carried:
		startle.cancel()
		_speak("Stay close. I will carry you.",true)
	_was_carried = me.carried
	brood.record_left = maxf(0.0,brood.record_left-dt)
	hit_until = maxf(0.0, hit_until - dt)
	if surge_state == 2:
		surge_left = maxf(0.0, surge_left - dt)
	haunt.present(dt)
	var view := get_viewport().get_camera_3d()
	world.update_zones(squad,view if view else me.camera)
	for p: Operator in squad.get_children():
		if p.progress>0:
			for g: int in 4:
				if not running[g] and p.position.distance_to(items[GEN+g].use)<3.5:
					wheels[g].rotate_z(-dt*5.4)
	if feed>=0 and me.hp_state!=0:
		close_feed()
	if me.hp_state==2:
		_spectate(false)
	var risk := 0. if depth.inside else hunters.danger(me.position)
	if haunt.fatal or me.doomed>0:
		if startle.face>=0:
			startle._animate(dt)
	elif not depth.inside and not me.rising and not me.carried and not locked and me.hp_state == 0 and me.progress <= 0.0 and me.shelter<0 and me.marked<0:
		startle.tick(dt,me.position,brood.phase,feed>=0,risk)
	else:
		startle.cancel()
	_fx.set_shader_parameter("danger",risk)
	_fx.set_shader_parameter("dark",0.0 if me.lit else 1.0)
	_fx.set_shader_parameter("injured",1.0 if me.hp_state==1 else minf(.68,me.wound*.25))
	_fx.set_shader_parameter("cctv",1.0 if feed>=0 or me.hp_state==2 else 0.0)
	_fx.set_shader_parameter("feed",1.0 if feed>=0 else 0.0)
	var alert := 1.-smoothstep(1.,15.,rear) if is_finite(rear) else 0.
	var heartbeat := -55.0 + risk*51.
	if alert>0.:
		heartbeat = maxf(heartbeat,-32.+alert*29.)
	_heart.volume_db = lerpf(_heart.volume_db,-5.0 if me.hp_state==1 else heartbeat,minf(1,dt*6))
	_heart.pitch_scale = 1.+alert*.52
	_score.volume_linear = move_toward(_score.volume_linear,.58*smoothstep(.35,.93,alert),dt*.22)
	var guide_turn := not arrived and brood.phase in [Phase.PUMP,Phase.LOCKER] and guide.is_finite() and me.position.distance_to(guide)<10.
	_focus.visible = (arrived or guide_turn) and me.shelter<0 and me.hp_state==0 and feed<0
	if me.carried:
		_focus.visible = true
		_focus.position = me.eye_pos()+me.beam_dir()*.6
		_focus.light_color = Color("6fcfff")
		_focus.light_energy = 5.0+.5*sin(elapsed*6.)
	elif _focus.visible:
		_focus.position = guide.lerp(me.eye_pos(),.16)
		_focus.light_color = Color.WHITE if me.marked>=0 else Color("92dfff")
		_focus.light_energy = (.85 if guide_turn else 2.7 if me.marked>=0 else 1.38) + .24*sin(elapsed*4.)

func _physics_process(dt: float) -> void:
	if active and multiplayer.is_server():
		if not depth.inside and brood.phase<=Phase.HUNT: memories.tick(dt)
		if not memories.busy:
			depth.tick(dt)
			spirit.tick(dt)
	if memories.busy: return
	if active:
		world.update_shutters(squad,dt)
	if not active:
		return
	target = find_target(me)
	_rear_timer -= dt
	if _rear_timer<=0:
		_rear_timer = .09
		rear = hunters.rear_distance(me) if not depth.inside and me.hp_state==0 and me.shelter<0 and feed<0 else INF
	_next_guide -= dt
	if _next_guide <= 0.0 and me.hp_state==0:
		_next_guide = .24
		_guide()
	if feed>=0 and me.position.distance_to(items[camera_station].use)>3.3:
		close_feed()
	if not multiplayer.is_server():
		return
	if depth.inside: return
	haunt.tick(dt)
	var alive := 0
	var together := brood.exit_ready()
	for p: Operator in squad.get_children():
		if p.hp_state==1:
			p.bleed = maxf(0,p.bleed-dt)
			if p.bleed<=0:
				p.hp_state = 2
				notify.rpc(p.nick+"  /  SIGNAL LOST")
			else:
				together = false
		elif p.hp_state==2 and checkpoint:
			p.hp_state = 0
			p.health = 100
			p.lit = true
			p.cells = 1
			p.bleed = 0.
			p.doomed = 0.
			p.marked = -1
			p.warning = 0.
			p.shelter = -1
			p.grace = 4.
			p.wound = 0.
			p.weapon = 0
			p.equip(Operator.Slot.RIVETER)
			p.ammo = 12
			var lane := p.get_index()%2
			var row := floori(float(p.get_index())/2.)
			p.position = _checkpoint_spawn+Vector3(float(lane)*1.8,0.,float(row)*1.8)
			p.snapshot = p.position
			p.velocity = Vector3.ZERO
			p.progress = 0.
			p.playing = true
			alive += 1
			together = false
			notify.rpc(p.nick+"   /   CHECKPOINT")
		elif p.hp_state==0:
			alive += 1
			if p.shelter>=0 or p.doomed>0 or p.position.distance_to(items[GATE].use)>4.45:
				together = false
			if p.guide_cell and p.cells==0 and p.charge<2. and not p.carried and p.shelter<0 and p.doomed<=0:
				p.guide_cell = false
				p.charge = 25.
				_aid.rpc(p.pid,true)
			if not p.carried and not p.rising and not p.scouting:
				_work(p,dt)
	if alive==0:
		if checkpoint:
			for p: Operator in squad.get_children():
				if p.hp_state==1:
					p.hp_state = 2
			return
		_finish.rpc(false,elapsed)
		return
	brood.tick(dt)
	if together:
		extraction += dt
	elif extraction>0:
		extraction = 0.0
	_timer += dt
	if power==4 and _timer>.1:
		_timer = 0
		if multiplayer.get_peers().size()>0:
			_clock.rpc(extraction,memories.cooldown,memories.interval,memories.blocked_by)
	if surge_state == 2:
		_surge_timer += dt
		if _surge_timer >= 0.25:
			_surge_timer = 0.0
			if multiplayer.get_peers().size() > 0:
				_surge_sync.rpc(surge_left)
		if surge_left <= 0.0:
			_end_surge.rpc()
	if extraction>=8:
		_finish.rpc(true,elapsed)


# Select on pickup, so rounding a bend cannot keep swapping the marker
# between two decks. Use walking distance, including one-way drop links.
func _next_fuse() -> int:
	if _fuse_goal >= 0 and not taken.has(_fuse_goal):
		return _fuse_goal
	var nav := get_world_3d().navigation_map
	var best := INF
	_fuse_goal = -1
	for i in 6:
		if taken.has(i):
			continue
		var target_pos: Vector3 = items[i].pos
		target_pos.y = roundf(target_pos.y/6.0)*6.0
		var route := NavigationServer3D.map_get_path(nav,me.position,target_pos,true)
		if route.is_empty() or route[-1].distance_to(target_pos)>1.6:
			continue
		var length := 0.0
		for j in range(1,route.size()):
			length += route[j-1].distance_to(route[j])
		if length<best:
			_fuse_goal = i
			best = length
	return _fuse_goal

func _guide() -> void:
	guide = Vector3.INF
	arrived = false
	var anchor := Vector3.INF
	objective_detail = ""
	var station := -1
	var goal := Vector3.INF
	if depth.inside:
		objective = depth.objective()
		goal = depth.goal(me)
		if goal.is_finite(): guide = goal+Vector3.UP
		return
	match brood.phase:
		Phase.LOG:
			objective = "Check the bridge recorder"
			station = TERMINAL
		Phase.PUMP:
			objective = "Restart the pump relay"
			goal = Bunker.RELAY + Vector3.LEFT*1.6
			anchor = Bunker.RELAY + Vector3.UP*1.76
		Phase.LOCKER:
			objective = "Open rescue locker 07"
			goal = Bunker.LOCKER + Vector3.BACK*1.55
			anchor = Bunker.LOCKER + Vector3.UP*1.6
		Phase.HUNT:
			if fuses<6:
				objective = "Recover the ship fuses"
				station = _next_fuse()
			elif (world.systems & 1)==0:
				objective = "Open pressure valve V1"
				station = 20
			elif (world.systems & 2)==0:
				objective = "Close breaker B1"
				station = 21
			elif power<4:
				var g := running.find(false)
				objective = "Start generator G%d" % (g+1)
				station = GEN+g
			elif not memories.complete:
				objective = "Sinyali bekle" if TranslationServer.get_locale().begins_with("tr") else "Wait for the signal"
				objective_detail = memories.signal_status()
				goal = Bunker.RELAY
			elif not depth.forged:
				objective = depth.objective()
				goal = depth.goal(me)
				if not goal.is_finite(): return
				anchor = goal+Vector3.UP
			elif brood.pieces<Brood.PIECES:
				objective = "Hunt skitters for seals"
				objective_detail = "EXPLORE ALL DECKS"
				var nearest := INF
				for bug in brood.pack:
					if bug.state in [Hunters.Mode.DEAD,Hunters.Mode.DORMANT]:
						continue
					var range_sq := me.position.distance_squared_to(bug.position)
					if range_sq<nearest:
						goal = bug.position
						nearest = range_sq
			else:
				objective = "Assemble the quarantine key"
				goal = Bunker.SEAL + Vector3.FORWARD*2
				anchor = Bunker.SEAL + Vector3(0,2.,-.65)
		Phase.OPEN:
			objective = "Enter quarantine"
			goal = Bunker.SEAL + Vector3.BACK*6
		Phase.DUEL,Phase.LAST:
			objective = "Kill the Matriarch" if brood.phase==Phase.LAST else "Break the outer shell"
			objective_detail = "3    /    D-21"
			if brood.boss.visible:
				goal = brood.boss.position
		Phase.PURSUIT:
			objective = "Flee to the pump transmitter"
			goal = Bunker.RELAY + Vector3.LEFT*1.6
			anchor = Bunker.RELAY + Vector3.UP*1.76
		Phase.DEFEND:
			objective = "Protect the transmitter"
			objective_detail = "CLEAR SKITTERS" if brood.jammed else ("HOLD THE RING" if brood.charging else "RETURN TO THE RING")
			goal = Bunker.RELAY + Vector3.LEFT*1.6
			anchor = Bunker.RELAY + Vector3.UP*1.76
		Phase.EVAC:
			objective = "Regroup at the airlock"
			station = GATE
	if me.marked>=0 and me.shelter<0:
		station = -1
		goal = items[me.marked].door
		objective = "Hide from the Mourner"
		anchor = items[me.marked].use + Vector3.UP*.38
		objective_detail = "%s   /   %d M     %.1f s" % [shelter_name(me.marked),ceili(me.position.distance_to(goal)),me.warning]
	if station >= 0:
		var d: Dictionary = items[station]
		anchor = d.use + Vector3.UP*.39
		goal = d.use
		goal.y = roundf(goal.y/6.0)*6
		if d.kind!="fuse":
			goal += Vector3.BACK.rotated(Vector3.UP,d.yaw)*1.15
	if me.marked<0 and me.shelter<0 and not me.carried and feed<0:
		var rescue: Operator
		for ally: Operator in squad.get_children():
			if ally.hp_state==1 and (not rescue or me.position.distance_squared_to(ally.position)<me.position.distance_squared_to(rescue.position)):
				rescue = ally
		if rescue:
			goal = rescue.position
			anchor = goal+Vector3.UP*1.32
			station = -1
			if _rescue_pid!=rescue.pid and guide_left<=0.:
				_speak("Someone is down. Follow me!")
				_rescue_pid = rescue.pid
		else:
			_rescue_pid = -1
		if elapsed>=_danger_at and guide_left<=0. and brood.phase!=Phase.OPEN:
			for enemy in hunters.actors:
				if enemy.state not in [Hunters.Mode.STALK,Hunters.Mode.CHASE] or enemy.position.distance_squared_to(me.position)>36.:
					continue
				if hunters._clear(enemy.eye(),me.eye_pos()):
					_speak("Watch out! Something is close.")
					_danger_at = elapsed+18.
					break
	if brood.phase==Phase.DUEL and me.crossed and me.marked<0: return
	if not goal.is_finite():
		# Stay visible while the next wave or navigation update is pending.
		guide = me.eye_pos()+me.beam_dir()*4.-Vector3.UP*.55
		return
	var nav := get_world_3d().navigation_map
	var distance := me.position.distance_to(goal)
	var route := PackedVector3Array()
	if NavigationServer3D.map_get_iteration_id(nav)>0:
		route = NavigationServer3D.map_get_path(nav,me.position,goal,true)
		if route.size()>1 and route[-1].distance_to(goal)<2.0:
			distance = me.position.distance_to(route[0])+route[-1].distance_to(goal)
			for i in range(1,route.size()):
				distance += route[i-1].distance_to(route[i])
	if objective_detail.is_empty():
		objective_detail = "%s   /   %s   /   %d M" % [Hud.DECK_TAGS[world.deck_at(goal)+1],world.sector(goal).to_upper(),roundi(distance)]
	if anchor.is_finite() and (distance < (8. if me.marked>=0 else 5.) or (target>=0 and target==station)):
		guide = anchor
		arrived = true
		return
	guide = goal
	for point: Vector3 in route:
		if me.position.distance_to(point)>2.25:
			guide = point
			break
	guide.y += .65

@rpc("authority","call_remote","unreliable_ordered",2)
func _clock(seconds: float, remaining: float, duration: float, reason: int) -> void:
	memories.cooldown = remaining
	memories.interval = duration
	memories.blocked_by = reason
	extraction = seconds

func damage_operator(pid: int, amount := 50) -> void:
	if not active or not multiplayer.is_server():
		return
	var p := squad.get_node_or_null(str(pid)) as Operator
	if depth.inside or memories.busy or not p or p.rising or p.carried or p.hp_state!=0 or p.grace>0 or p.shelter>=0 or p.doomed>0:
		return
	if p.armored:
		var blocked := mini(amount, int(p.shield))
		p.shield -= blocked
		amount -= blocked
		p.grace = 1.5
		p.health = maxi(1,p.health-amount)
		_cue.rpc(p.position,"iron_bite")
		return
	spirit.distract(p,amount)
	p.health = maxi(0,p.health-amount)
	if p.health == 0:
		catch_operator(pid)
		return
	p.wound = 9.0
	p.grace = 2.2
	if p.guide_guard and p.health<=25:
		p.guide_guard = false
		p.grace = 5.
		_aid.rpc(p.pid,false)
	_cue.rpc(p.position,"creature_hit")

func catch_operator(pid: int) -> void:
	if not active or not multiplayer.is_server():
		return
	var p := squad.get_node_or_null(str(pid)) as Operator
	if depth.inside or memories.busy or not p or p.rising or p.carried or p.hp_state!=0 or p.grace>0 or p.shelter>=0 or p.doomed>0:
		return
	if p.armored: return
	if brood.phase in [Phase.DUEL,Phase.PURSUIT,Phase.DEFEND,Phase.LAST] and p.position.z>68. and absf(p.position.x)<18.:
		spirit.rescue(p)
		return
	p.health = 0
	p.hp_state = 1
	p.bleed = 25.0
	p.lit = false
	p.wound = 0.0
	p.progress = 0
	notify.rpc(p.nick+"  /  DOWN   25 s")

func find_target(p: Operator) -> int:
	if p.shelter>=0 or p.doomed>0 or p.hp_state!=0:
		return -1
	var eye := p.eye_pos()
	var forward := p.beam_dir()
	var best: int = -1
	var score: float = -3.0
	for ally: Operator in squad.get_children():
		if ally.hp_state==1 and ally.position.distance_to(p.position)<2.6 and _clear(eye,ally.eye_pos()):
			return -2-ally.pid
	for i: int in items.size():
		if taken.has(i):
			continue
		if items[i].kind=="refuge" and p.position.distance_squared_to(items[i].door)>5.76:
			continue
		var aim: Vector3 = items[i].use
		if items[i].kind == "relay":
			var side := (eye - Bunker.RELAY).slide(Vector3.UP)
			aim = Bunker.RELAY + Vector3.UP*1.35 + side.normalized()*.77
		var delta: Vector3 = aim-eye
		var length := delta.length()
		if length>(4.5 if i==GATE else 2.92):
			continue
		var dot := forward.dot(delta.normalized())
		if dot<.38 and length>1.45:
			continue
		if dot<-.15:
			continue
		var rank := dot-length*.1
		if rank>score and _clear(eye,eye+delta.normalized()*maxf(.0,length-.30)):
			score = rank
			best = i
	return best

func _clear(a: Vector3,b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty()

func shelter_name(index: int) -> String:
	return "REFUGE" if items[index].get("room",false) else "LOCKER"

func prompt() -> String:
	var deep_prompt: String = depth.prompt(me)
	if deep_prompt!="" or depth.inside: return deep_prompt
	if spirit.near(me)>=0: return "E    /    TAKE RELIC"
	if target==-1:
		return ""
	if target<0:
		return "HOLD E    /    REVIVE OPERATOR"
	match items[target].kind:
		"refuge":
			if haunt.occupied(target):
				return "OCCUPIED"
			if haunt.listened.has(target):
				return "BREATHING   /   DANGER" if haunt.listened[target] else "SILENT   /   E    /    HIDE"
			var nameplate := shelter_name(target)
			return ("LISTEN   /   CHECK " if me.hand==Operator.Slot.CUTTER else "E    /    HIDE IN ") + nameplate
		"medkit": return "E    /    FIRST AID   +15 HP" if me.health<100 else "HEALTH FULL"
		"battery": return "E    /    TAKE BATTERY" if me.cells<4 else "BATTERY PACK FULL"
		"fuse": return "E    /    RETRIEVE FUSE"
		"ammo_box":
			if me.weapon < 0: return "FIND THE RIVETER FIRST"
			return "E    /    TAKE AMMO  (+%d)" % AMMO_PACK if me.ammo < AMMO_MAX else "AMMO BELT FULL"
		"arc_cutter": return "E    /    TAKE ARC CUTTER" if me.weapon >= 0 else "LOCKED   /   FIND THE RIVETER"
		"light_surge": return "E    /    TAKE LIGHT SURGE  (14 s, 1 USE)"
		"monitor": return "E    /    CAMERA NETWORK"
		"purge":
			var area := Bunker.AREAS[purge_zone].to_upper()
			if world.restored>=0:
				return area+"   /   ONLINE"
			return ("E    /    CLEAR "+area+"   /   USE 4 CELLS") if me.cells==4 else ("CLEAR "+area+"   /   CELLS %d/4" % me.cells)
		"terminal": return "E    /    PLAY BRIDGE RECORDER" if brood.phase == Phase.LOG else "E    /    CAMERA NETWORK"
		"gate":
			if brood.exit_ready(): return "REGROUP AT AIRLOCK"
			return "QUARANTINE   /   KILL THE MATRIARCH" if power==4 else "EXIT LOCKED   /   RESTORE POWER"
		"relay":
			if power==4 and brood.phase==Phase.HUNT and not memories.complete:
				return "Otomatik · E gerekmez" if TranslationServer.get_locale().begins_with("tr") else "Automatic · No input needed"
			if brood.phase == Phase.PUMP: return "E    /    RESTART PUMP RELAY"
			if brood.phase == Phase.PURSUIT:
				return "E    /    ARM PULSE TRANSMITTER" if brood.in_pulse_range() else "LURE THE MATRIARCH CLOSER    /    24 M"
			return "PUMP RELAY    /    " + ("OFFLINE" if brood.phase == Phase.LOG else "ONLINE")
		"locker":
			if brood.phase == Phase.LOCKER: return "E    /    OPEN RESCUE LOCKER 07"
			return "LOCKER 07    /    RESTART PUMP RELAY" if me.weapon<0 else ""
		"seal":
			if brood.phase >= Phase.OPEN: return ""
			if not depth.forged: return "D-21 REQUIRED"
			if power < 4: return "QUARANTINE   /   POWER %d OF 4" % power
			if brood.pieces < Brood.PIECES: return "HUNT SKITTERS   /   SEALS %d OF %d" % [brood.pieces,Brood.PIECES]
			return "E    /    ASSEMBLE KEY AND UNSEAL NEST"
		"valve": return "V1    /    PRESSURE OPEN" if (world.systems & 1) != 0 else "E    /    TURN VALVE V1"
		"breaker":
			if (world.systems & 2) != 0:
				return "B1    /    RELAY CLOSED"
			if (world.systems & 1) == 0:
				return "B1 LOCKED   /   OPEN VALVE V1"
			return "E    /    CLOSE BREAKER B1"
		"generator":
			var g := target-GEN
			if running[g]:
				return "G%02d    /    ONLINE" % (g+1)
			if g==3 and (world.systems & 2) == 0:
				return "G4 LOCKED   /   BREAKER B1 OFF" if (world.systems & 1) != 0 else "G4 LOCKED   /   VALVE V1 + BREAKER B1"
			if installed[g]<NEED[g]:
				return "E    /    INSERT FUSE   %d/%d" % [installed[g],NEED[g]] if bank>0 else "FUSE REQUIRED   %d/%d" % [installed[g],NEED[g]]
			return ("HOLD E    /    FAST CRANK   G%02d" if me.hand==Operator.Slot.WRENCH else "HOLD E    /    CRANK   G%02d") % (g+1)
	return ""

func command(event: String) -> void:
	if memories.busy or me.rising or me.scouting or not active or me.carried or me.hp_state!=0 or locked or feed>=0:
		return
	if event=="use" and depth.prompt(me)=="" and spirit.near(me)<0 and me.shelter<0 and me.doomed<=0 and me.marked<0 and target>=0 and (items[target].kind=="monitor" or (target==TERMINAL and brood.phase != Phase.LOG)):
		camera_station = target
		_feed(0)
		return
	if multiplayer.is_server():
		_act(me,event)
	else:
		if event=="fire":
			_shot_id += 1
			_preview_shot(event)
			_request.rpc_id(1,event,_shot_id,me._aim)
		else:
			_request.rpc_id(1,event)

func _preview_shot(event: String) -> void:
	_previews.erase(_shot_id - 32)
	if depth.inside or elapsed < _local_fire_at or me.shelter >= 0 or me.doomed > 0 or me.probing():
		return
	if me.hand < Operator.Slot.RIVETER or me.weapon < 0 or brood.phase < Phase.HUNT:
		return
	if event == "fire" and me.hand == Operator.Slot.CUTTER and target >= 0 and items[target].kind == "refuge":
		return
	var w := 2 if me.deep and me.weapon==0 else me.weapon
	if me.ammo < WEAPON_COST[w]:
		return
	_local_fire_at = elapsed + WEAPON_CD[w]
	_previews[_shot_id] = w
	me.kick(w)
	Sound.at(self, me.muzzle_pos(), "deep_gun" if w==2 else ("rivet_shot" if w == 0 else "arc_shot"), -2.0, 38.0)

@rpc("any_peer","call_remote","reliable")
func _request(event: String, shot_id := 0, aim := Vector2.ZERO) -> void:
	if not active or not multiplayer.is_server():
		return
	var p := squad.get_node_or_null(str(multiplayer.get_remote_sender_id())) as Operator
	if p and aim.is_finite():
		_act(p,event,shot_id,aim)

func _act(p: Operator, event: String, shot_id := 0, aim := Vector2.ZERO) -> void:
	if memories.busy or p.scouting or p.rising or p.carried or p.hp_state!=0 or p.doomed>0:
		return
	if p.shelter>=0:
		if event=="use" and elapsed>=_last.get(p.pid,{}).get("use",0.0):
			haunt.leave(p)
		return
	if depth._time_left>0.: return
	if event=="use" and p.marked<0:
		if depth.interact(p) or spirit.take(p): return
	if event=="relic" or event=="scout":
		if not depth.inside: spirit.activate(p,event)
		return
	if event in ["slot0","slot1","slot2","slot3","next_slot","prev_slot"]:
		if event.begins_with("slot"):
			p.equip(int(event.right(1)))
		else:
			p.cycle(1 if event=="next_slot" else -1)
		return
	if p.hand==Operator.Slot.CUTTER and event=="fire":
		var cabinet := find_target(p)
		if cabinet>=0 and items[cabinet].kind=="refuge":
			if elapsed>=_fire_cd.get(p.pid,0.):
				_fire_cd[p.pid] = elapsed+.62
				haunt.listen(p,cabinet)
			return
	if p.probing() and event=="fire":
		return
	if event=="fire" and p.hand==Operator.Slot.WRENCH:
		if elapsed<_fire_cd.get(p.pid,0.) or p.stamina<15:
			return
		p.stamina -= 15
		p.swing = .42
		_fire_cd[p.pid] = elapsed+.83
		var strike := hunters.hitscan(p.eye_pos(),p.beam_dir(),2.1,1,.45)
		brood.register_hit(p,strike)
		hunters.noise(p.position,15)
		_cue.rpc(p.eye_pos(),"crank" if strike.hit else "flashlight_click")
		return
	if event == "flash" or (event == "fire" and p.hand==Operator.Slot.LAMP):
		p.equip(Operator.Slot.LAMP)
		brood.pulse(p)
		return
	if event=="fire":
		if depth.inside: return
		if p.hand<Operator.Slot.RIVETER or p.weapon < 0 or brood.phase < Phase.HUNT:
			return
		var w := 2 if p.deep and p.weapon==0 else p.weapon
		if w == 1 and not p.has_cutter:
			w = 0
			p.weapon = 0
		var last_shot: float = _fire_cd.get(p.pid, -10.0)
		if elapsed < last_shot:
			return
		var cost: int = WEAPON_COST[w]
		if p.ammo < cost:
			_cue.rpc(p.eye_pos(), "flashlight_click")
			_fire_cd[p.pid] = elapsed + .18
			return
		_fire_cd[p.pid] = elapsed + WEAPON_CD[w]
		p.ammo -= cost
		var origin := p.eye_pos()
		var dir := p.beam_dir()
		if shot_id > 0:
			dir = Vector3.FORWARD.rotated(Vector3.RIGHT,clampf(aim.y,-1.47,1.47)).rotated(Vector3.UP,wrapf(aim.x,-PI,PI))
		hunters.noise(origin, WEAPON_NOISE[w])
		var res := hunters.hitscan(origin, dir, WEAPON_RANGE[w], WEAPON_DMG[w], WEAPON_STAGGER[w], w == 2)
		brood.register_hit(p,res)
		_shot_fx.rpc(p.pid, p.muzzle_pos(), res.end, w, res.hit and res.dealt > 0, res.killed, shot_id)
		return
	if event not in ["use","light","weapon_0","weapon_1","weapon_swap","cell","drop","surge"]:
		return
	# A pickup must not swallow an immediate swap. Use the same simulation
	# clock as firing so low frame rates cannot reverse the order of inputs.
	var action := "weapon" if event.begins_with("weapon_") else event
	if not _last.has(p.pid):
		_last[p.pid] = {}
	if elapsed < _last[p.pid].get(action,-1.0):
		return
	_last[p.pid][action] = elapsed + .09
	match event:
		"weapon_0":
			if p.weapon < 0: return
			p.equip(Operator.Slot.RIVETER)
			_cue.rpc(p.eye_pos(), "flashlight_click")
		"weapon_1":
			if p.has_cutter:
				p.equip(Operator.Slot.CUTTER)
				_cue.rpc(p.eye_pos(), "flashlight_click")
		"weapon_swap":
			if p.has_cutter:
				p.equip(Operator.Slot.CUTTER if p.weapon==0 else Operator.Slot.RIVETER)
				_cue.rpc(p.eye_pos(), "flashlight_click")
		"surge":
			if surge_state == 1:
				_begin_surge.rpc(p.nick)
			elif surge_state == 3:
				notify.rpc("LIGHT SURGE DEPLETED")
			elif surge_state == 0:
				notify.rpc("FIND LIGHT SURGE IN LOWER SURGE BAY")
		"light":
			if p.hand!=Operator.Slot.LAMP:
				p.equip(Operator.Slot.LAMP)
			elif p.charge>0:
				p.lit = not p.lit
				_cue.rpc(p.eye_pos(),"flashlight_click")
		"cell":
			if p.cells>0 and p.charge<99.0:
				p.charge = 100
				p.cells -= 1
				p.equip(Operator.Slot.LAMP)
				_cue.rpc(p.position,"fuse_insert")
		"drop":
			if p.cells>0:
				var pos := p.position + Vector3.UP*.055
				p.cells -= 1
				_drop.rpc(pos)
				hunters.noise(pos,16)
		"use":
			var i := find_target(p)
			if i<0:
				return
			match items[i].kind:
				"purge":
					if p.marked<0:
						_purge(p)
				"refuge": haunt.enter(p,i)
				"relay","terminal","locker","seal":
					brood.use_station(items[i].kind,p)
				"medkit":
					if p.health<100:
						p.health = mini(100,p.health+HEAL)
						_collect.rpc(i)
				"battery":
					if p.cells<4:
						p.cells += 1
						_collect.rpc(i)
				"fuse": _collect.rpc(i)
				"ammo_box":
					if p.weapon >= 0 and p.ammo < AMMO_MAX:
						p.ammo = mini(AMMO_MAX, p.ammo + AMMO_PACK)
						_collect.rpc(i)
				"arc_cutter":
					if p.weapon < 0: return
					has_cutter_squad = true
					for ally: Operator in squad.get_children():
						ally.has_cutter = true
						if ally.hand==Operator.Slot.CUTTER:
							ally.weapon = 1
					p.equip(Operator.Slot.CUTTER)
					p.ammo = mini(AMMO_MAX, p.ammo + 10)
					_collect.rpc(i)
					_unlock_cutter.rpc()
				"light_surge":
					if surge_state == 0:
						surge_state = 1
						_collect.rpc(i)
						_set_surge_ready.rpc()
				"valve":
					if (world.systems & 1) == 0:
						_system.rpc(1,items[i].use)
						hunters.noise(items[i].use,24)
				"breaker":
					if (world.systems & 2) == 0:
						if (world.systems & 1) == 0:
							notify.rpc("OPEN VALVE V1 FIRST")
						else:
							_system.rpc(2,items[i].use)
							hunters.noise(items[i].use,24)
				"generator":
					var g := i-GEN
					if g==3 and (world.systems & 2) == 0:
						notify.rpc("G4 INTERLOCK   /   CLOSE BREAKER B1")
					elif installed[g]<NEED[g] and bank>0:
						_insert.rpc(g)
						hunters.noise(items[i].use,12)

func _work(p: Operator, dt: float) -> void:
	var i := find_target(p) if p.holding else -1
	var revive := i < -1
	var g := i-GEN
	if not revive and (g<0 or g>=4 or running[g] or installed[g]<NEED[g] or (g==3 and (world.systems & 2) == 0)):
		p.progress = 0
		_workers.erase(p.pid)
		return
	if _workers.get(p.pid,-1)!=i:
		p.progress = 0
		_workers[p.pid] = i
	var before := p.progress
	p.progress += dt/(REVIVE if revive else (1.75 if p.hand==Operator.Slot.WRENCH else CRANK))
	if not revive and (before==0 or int(before*5)!=int(p.progress*5)):
		_cue.rpc(items[i].use,"crank")
		hunters.noise(items[i].use,42)
	if p.progress<1:
		return
	p.progress = 0
	_workers.erase(p.pid)
	if revive:
		var ally := squad.get_node_or_null(str(-i-2)) as Operator
		if ally and ally.hp_state==1:
			ally.health = 50
			ally.hp_state = 0
			ally.bleed = 0
			ally.grace = 4.5
			notify.rpc(ally.nick+"  /  REVIVED")
			_cue.rpc(p.position,"radio_beep")
	else:
		_start_generator.rpc(g)
		hunters.noise(items[i].use,60)

@rpc("authority","call_local","reliable")
func _system(flag: int, pos: Vector3) -> void:
	world.activate_system(flag)
	if flag==1:
		notify("VALVE V1 OPEN   /   WEST DROP UNSEALED")
		Sound.at(self,pos,"door_heavy",-3,28)
	else:
		notify("BREAKER B1 CLOSED   /   G4 INTERLOCK RELEASED")
		Sound.at(self,pos,"crank",-2,28)

@rpc("authority","call_local","reliable")
func _drop(pos: Vector3) -> void:
	items.append({"kind":"battery","pos":pos,"use":pos+Vector3.UP*.16,"yaw":0.0})
	_place(items.size()-1)
	_cue(pos,"fuse_insert")

@rpc("authority","call_local","reliable")
func _collect(i: int) -> void:
	taken[i] = true
	models[i].hide()
	if items[i].kind=="medkit":
		notify("FIRST AID USED")
	elif items[i].kind=="fuse":
		fuses += 1
		bank += 1
		notify("FUSE RECOVERED   /   %d OF 6" % fuses)
	elif items[i].kind=="ammo_box":
		notify("AMMO RECOVERED   /   +%d" % AMMO_PACK)
	_cue(items[i].use,"fuse_insert")


@rpc("authority","call_local","reliable")
func _unlock_cutter() -> void:
	has_cutter_squad = true
	notify("CONTRACT DONE: ARC CUTTER ACQUIRED  [SLOT 4]")
	Sound.flat(self, "radio_beep", -6.0)


@rpc("authority","call_local","reliable")
func _set_surge_ready() -> void:
	surge_state = 1
	notify("LIGHT SURGE ACQUIRED   /   PRESS V (14 s, ONE USE)")
	Sound.flat(self, "radio_beep", -5.0)


@rpc("authority","call_local","reliable")
func _begin_surge(who: String) -> void:
	surge_state = 2
	surge_left = SURGE_DURATION
	_surge_timer = 0.0
	world.set_surge(true)
	world.update_zones(squad, me.camera if me else null)
	Sound.flat(self, "surge_on", -2.0)
	notify("%s: ALL LIGHTS ON   /   14 s" % who)


@rpc("authority","call_remote","unreliable_ordered",2)
func _surge_sync(remaining: float) -> void:
	if surge_state == 2:
		surge_left = remaining


@rpc("authority","call_local","reliable")
func _end_surge() -> void:
	surge_state = 3
	surge_left = 0.0
	world.set_surge(false)
	Sound.flat(self, "surge_off", -2.0)
	notify("SURGE EXHAUSTED   /   LIGHTS FAILED")


func _on_killed(_breed: int, kind: int) -> void:
	if kind!=Hunters.Kind.MATRIARCH: spirit.feed(hunters.actors[_breed].eye())
	kills += 1
	if kind == Hunters.Kind.CRAWLER:
		crawler_kills += 1
	elif kind == Hunters.Kind.BRUTE:
		brute_kills += 1
	_kill_sync.rpc(kills, crawler_kills, brute_kills, kind)


@rpc("authority","call_local","reliable")
func _kill_sync(total: int, crawlers: int, brutes: int, kind: int) -> void:
	kills = total
	crawler_kills = crawlers
	brute_kills = brutes
	if kind >= Hunters.Kind.SKITTER:
		return
	var label: String = ["MIMIC", "STALKER", "WATCHER", "BREACHER", "HULL CRAWLER", "RUST BRUTE"][kind]
	if kind == Hunters.Kind.CRAWLER and crawler_kills == 2:
		notify("CONTRACT DONE: HULL CRAWLERS CLEARED (2/2)")
		Sound.flat(self, "radio_beep", -5.0)
	elif kind == Hunters.Kind.BRUTE and brute_kills == 1:
		notify("CONTRACT DONE: RUST BRUTE ELIMINATED")
		Sound.flat(self, "radio_beep", -4.0)
	else:
		notify("%s NEUTRALIZED" % label)


@rpc("authority","call_local","reliable")
func _shot_fx(shooter_pid: int, origin: Vector3, end_pos: Vector3, weapon_id: int, hit: bool, dead: bool, shot_id: int) -> void:
	var shooter := squad.get_node_or_null(str(shooter_pid)) as Operator
	var previewed: bool = shooter != null and shooter.mine and _previews.get(shot_id,-1) == weapon_id
	if not previewed:
		Sound.at(self, origin, "deep_gun" if weapon_id==2 else ("rivet_shot" if weapon_id == 0 else "arc_shot"), -2.0, 38.0)
	if shooter and shooter.mine:
		_previews.erase(shot_id)
		if not previewed:
			shooter.kick(weapon_id)
		if hit:
			hit_until = 0.28
			hit_kill = dead
			Sound.flat(self, "creature_hit", -5.0 if dead else -9.0)
	if DisplayServer.get_name() == "headless":
		return
	var span := end_pos - origin
	var length := span.length()
	if length > 0.15:
		var beam := MeshInstance3D.new()
		var box := BoxMesh.new()
		var thick := 0.018 if weapon_id == 0 else 0.036
		box.size = Vector3(thick, thick, length)
		beam.mesh = box
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("52ffdf") if weapon_id == 2 else (Color("ffd588") if weapon_id == 0 else Color("fff2c4"))
		beam.material_override = mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		beam.global_position = origin + span * 0.5
		beam.look_at(end_pos, Vector3.UP if absf(span.normalized().y) < 0.96 else Vector3.RIGHT)
		var fade := beam.create_tween()
		fade.tween_property(beam, "scale", Vector3(0.1, 0.1, 1.0), 0.08 if weapon_id == 0 else 0.14)
		fade.tween_callback(beam.queue_free)
	if hit:
		var spark := OmniLight3D.new()
		spark.light_color = Color("ff9e4a") if weapon_id == 0 else Color("ffe9a6")
		spark.light_energy = 4.2 if dead else 2.6
		spark.omni_range = 4.2
		spark.shadow_enabled = false
		add_child(spark)
		spark.global_position = end_pos
		var st := spark.create_tween()
		st.tween_property(spark, "light_energy", 0.0, 0.14 if dead else 0.09)
		st.tween_callback(spark.queue_free)


func contracts_done() -> int:
	return (1 if has_cutter_squad else 0) + (1 if crawler_kills >= 2 else 0) + (1 if brute_kills >= 1 else 0) + (1 if surge_state >= 2 else 0)

@rpc("authority","call_local","reliable")
func _insert(g: int) -> void:
	installed[g] += 1
	bank -= 1
	_panel(g)
	_cue(items[g+GEN].use,"fuse_insert")

@rpc("authority","call_local","reliable")
func _start_generator(g: int) -> void:
	running[g] = true
	power += 1
	hunters.power = power
	world.set_power(power)
	_panel(g)
	var pos: Vector3 = items[g+GEN].use
	Sound.at(self,pos,"generator_start",1,42)
	Sound.at(self,pos,"generator_loop",-8,30)
	notify("POWER RESTORED   /   QUARANTINE ACTIVE" if power==4 else "G%02d ONLINE   /   POWER STAGE %d" % [g+1,power])

@rpc("authority","call_local","reliable")
func _cue(p: Vector3,id: String) -> void:
	Sound.at(self,p,id,-2)

@rpc("authority","call_local","reliable")
func notify(message: String) -> void:
	hud.message = message.to_upper()
	hud.until = 4.2

@rpc("authority","call_local","reliable")
func _finish(won: bool, seconds: float) -> void:
	active = false
	lock(true)
	hunters.process_mode = Node.PROCESS_MODE_DISABLED
	_heart.stop()
	_score.stop()
	for p: Operator in squad.get_children():
		p.playing = false
	if surge_state == 2:
		world.set_surge(false)
	if won:
		world.open_gate()
		Sound.flat(self,"door_heavy",-2)
	else:
		Sound.flat(self,"radio_static",-1)
	finished.emit(won,"%02d:%02d  /  %d/6 FUSES  /  %d/4 GEN  /  %d KILLS  /  %d/4 CONTRACTS" % [int(seconds/60),int(seconds)%60,fuses,power,kills,contracts_done()])
