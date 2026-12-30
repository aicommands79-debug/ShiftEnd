extends Node3D

const Sound := preload("res://scripts/sound.gd")
const K := preload("res://ui/kit.gd")
const Guide := preload("res://ui/guide_ghost.svg")
const Actor := preload("res://scripts/ai/hunter.gd")
const NAMES := ["PHASE DOOR","FLOODLIGHT","WALL LASER"]
const TINT := [Color("81c8fb"),Color("fff7a4"),Color("fd785a")]
var game
var drops := {}
var serial := 0
var fed := 0
var threshold := 0
var fullness := 0.
var tours := {}
var rage := {}
var scout_cd := {}
var assist_cd := {}
var scan_camera: Camera3D
var pulse := 0.
var hunger := 0.
var gates := []
var warp_lock := {}
var next_scout := 0.
var scan_left := 0.

func setup(parent_game: Node) -> void:
	game = parent_game
	threshold = randi_range(7,20)
	scan_camera = Camera3D.new()
	scan_camera.fov = 92.
	add_child(scan_camera)
	scan_camera.current = false
	if multiplayer.is_server():
		if randf()<.055:
			var spots := []
			for item in game.items:
				if item.kind in ["ammo_box","battery","medkit"]: spots.append(item.pos)
			if not spots.is_empty(): _spawn(spots.pick_random()+Vector3(.65,.72,0),false)

func _ghost(at: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = Guide
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.pixel_size = .85/Guide.get_height()
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = Color(.44,1.24,2.8)
	sprite.position = at
	add_child(sprite)
	return sprite

func _glow(at: Vector3,color: Color,power: float,radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = radius
	lamp.shadow_enabled = false
	add_child(lamp)
	return lamp

func feed(at: Vector3) -> void:
	fed += 1
	_meal.rpc(at,float(fed)/threshold)
	if fed>=threshold:
		fed = 0
		threshold = randi_range(7,20)
		_spawn(Vector3(at.x,game.world.deck_at(at-Vector3.UP)*6.+.83,at.z),true)

@rpc("authority","call_local","reliable")
func _meal(at: Vector3,ratio: float) -> void:
	fullness = ratio if ratio<1. else 0.
	hunger = 1.
	var start: Vector3 = game.me.eye_pos()+game.me.beam_dir()*1.7+Vector3.UP*.33
	if start.distance_to(at)>12.: start = at+Vector3(1.3,1.4,0.)
	var sprite := _ghost(start)
	sprite.scale = Vector3.ONE*.32
	var jaw := MeshInstance3D.new()
	var mouth := SphereMesh.new()
	mouth.radius = .16
	mouth.height = .32
	jaw.mesh = mouth
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("041327")
	jaw.material_override = black
	sprite.add_child(jaw)
	jaw.position.y = .055
	jaw.scale = Vector3(1.,.12,1.)
	var travel := sprite.create_tween()
	travel.tween_property(sprite,"position",at+Vector3.UP*.17,.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	travel.parallel().tween_property(sprite,"scale",Vector3.ONE*2.4,.33)
	travel.parallel().tween_property(jaw,"scale:y",1.2,.3)
	travel.tween_callback(func(): Sound.at(self,at,"guide_chomp",-3.))
	travel.tween_property(jaw,"scale:y",.05,.07)
	travel.parallel().tween_property(sprite,"scale",Vector3(2.6,1.6,2.6),.07)
	travel.tween_property(sprite,"scale",Vector3.ONE*.75,.24).set_trans(Tween.TRANS_BACK)
	travel.tween_property(sprite,"position:y",at.y+1.2,.38)
	travel.parallel().tween_property(sprite,"modulate:a",0.,.38)
	travel.tween_callback(sprite.queue_free)

func _spawn(pos: Vector3, reveal: bool) -> void:
	serial += 1
	_cache.rpc(serial,pos,randi_range(0,2),reveal)

@rpc("authority","call_local","reliable")
func _cache(id: int,pos: Vector3,kind: int,reveal: bool) -> void:
	var gem := MeshInstance3D.new()
	var box := PrismMesh.new()
	box.size = Vector3(.29,.34,.29)
	gem.mesh = box
	gem.material_override = game.world._coating(TINT[kind],1.2)
	gem.position = pos
	add_child(gem)
	var lamp := _glow(pos,TINT[kind],1.55 if reveal else .15,3.)
	drops[id] = [gem,kind,lamp,reveal]
	if reveal:
		game.notify(K.t("RELIC FOUND")+"   /   "+K.t(NAMES[kind]))
		Sound.flat(self,"p2_save",-5.)

func near(p: Node) -> int:
	if p.relic>=0: return -1
	for id in drops:
		var gem: Node3D = drops[id][0]
		if p.eye_pos().distance_to(gem.position)<2.4 and game.hunters._clear(p.eye_pos(),gem.position):
			return id
	return -1

func take(p: Node) -> bool:
	var id := near(p)
	if id<0: return false
	p.relic = drops[id][1]
	_pickup.rpc(id,p.pid)
	return true

@rpc("authority","call_local","reliable")
func _pickup(id: int,pid: int) -> void:
	if not drops.has(id): return
	var data: Array = drops[id]
	data[0].queue_free()
	data[2].queue_free()
	if game.me.pid==pid:
		game.notify(K.t(NAMES[data[1]])+"   /   "+K.t(["STEP THROUGH A WALL","LIGHT THE DECK","CUT A PATH"][data[1]]))
		Sound.flat(self,"p2_pickup",-3.)
	drops.erase(id)

func distract(p: Node,amount: int) -> void:
	if p.health-amount>35 or game.elapsed<assist_cd.get(p.pid,0.) or game.brood.phase>=game.Brood.Phase.DUEL: return
	for enemy in game.hunters.actors:
		if enemy.state in [Actor.Mode.STALK,Actor.Mode.CHASE] and enemy.position.distance_to(p.position)<7.:
			game.hunters._stun(enemy,2.6)
			assist_cd[p.pid] = game.elapsed+70.
			_decoy.rpc(enemy.eye())
			return

@rpc("authority","call_local","reliable")
func _decoy(at: Vector3) -> void:
	var sprite := _ghost(at)
	Sound.at(self,at,"guide_2",-1.)
	var t := sprite.create_tween()
	t.tween_property(sprite,"position",at+Vector3(1.1,.8,0),.44)
	t.tween_property(sprite,"position",at+Vector3(-1.1,.45,0),.65)
	t.tween_property(sprite,"modulate:a",0.,.32)
	t.tween_callback(sprite.queue_free)

func rescue(p: Node) -> void:
	p.rising = true
	p.health = 1
	p.grace = 5.
	p.velocity = Vector3.ZERO
	p.progress = 0.
	rage[p.pid] = 0.
	_anger.rpc(p.pid)

@rpc("authority","call_local","reliable")
func _anger(pid: int) -> void:
	var p = game.squad.get_node_or_null(str(pid))
	if not p: return
	var boss = game.brood.boss
	var sprite := _ghost(game.world.SEAL+Vector3.UP*1.5)
	var lamp := _glow(sprite.position,Color("f22919"),4.,7.)
	lamp.reparent(sprite,true)
	Sound.at(self,sprite.position,"guide_1",-1.)
	var t := sprite.create_tween()
	t.tween_property(sprite,"position",p.position+Vector3.UP*1.55,.54)
	t.parallel().tween_property(sprite,"modulate",Color(4.,.12,.08),.52)
	t.parallel().tween_property(sprite,"scale",Vector3.ONE*4.6,.62)
	t.tween_callback(func(): Sound.flat(self,"guide_rage",-3.))
	for i in 3:
		t.tween_property(sprite,"position",boss.eye()+Vector3(.1,0.,0.),.29)
		t.tween_callback(func(): Sound.at(self,sprite.position,"iron_bite",-2.))
		t.tween_property(sprite,"position",boss.eye()+Vector3(1.6 if i%2==0 else -1.6,.45,-1.),.25)
	t.tween_property(sprite,"position",p.position+Vector3.UP*.82,.52)
	t.parallel().tween_property(sprite,"modulate",Color(.32,1.4,2.4,.72),.52)
	t.tween_property(sprite,"scale",Vector3(1.6,2.8,1.6),.42)
	t.parallel().tween_property(sprite,"modulate:a",0.,.42)
	t.tween_callback(sprite.queue_free)
	if game.me.pid==pid:
		pulse = 3.25
		game.startle.cancel()

func tick(dt: float) -> void:
	for p in game.squad.get_children():
		if game.depth.forged and not p.deep:
			p.deep = true
			p.ammo = maxi(p.ammo,24)
			p.equip(p.Slot.RIVETER)
		if p.armored:
			p.shield = minf(90.,p.shield+dt*8.)
		if p.rising:
			var elapsed: float = rage.get(p.pid,0.)+dt
			rage[p.pid] = elapsed
			var boss = game.brood.boss
			if elapsed<2.4 and boss.state not in [Actor.Mode.DEAD,Actor.Mode.DORMANT]:
				game.brood._stun(boss,.85)
				if int(elapsed*2.)!=int((elapsed-dt)*2.): boss.hit_flash()
			if elapsed>=3.25:
				p.rising = false
				p.armored = true
				p.health = 160
				p.shield = 90.
				p.wound = 0.
				p.grace = 2.
				p.stamina = 100.
				rage.erase(p.pid)
				game._cue.rpc(p.position,"surge_on")
		if p.scouting and (p.marked>=0 or game.elapsed>=tours.get(p.pid,0.) or p.hp_state!=0 or game.depth.inside):
			p.scouting = false
			_end_scan.rpc(p.pid)
		if not gates.is_empty() and game.elapsed>=warp_lock.get(p.pid,0.) and p.hp_state==0 and not p.carried:
			for pair in gates:
				if p.position.distance_to(pair[0])<1.24:
					p.position = pair[1]
					p.snapshot = p.position
					p.velocity = Vector3.ZERO
					warp_lock[p.pid] = game.elapsed+2.
					game._cue.rpc(p.position,"hull_scrape")
					break

func _process(dt: float) -> void:
	pulse = maxf(0.,pulse-dt)
	hunger = maxf(0.,hunger-dt)
	scan_left = maxf(0.,scan_left-dt)
	next_scout = maxf(0.,next_scout-dt)
	if pulse>0. and is_instance_valid(game.me) and is_instance_valid(game.brood.boss):
		var dir: Vector3 = (game.brood.boss.eye()-game.me.eye_pos()).normalized()
		game.me._aim = Vector2(atan2(-dir.x,-dir.z),asin(dir.y))

@rpc("authority","call_local","reliable")
func _begin_scan(pid: int,spot: Vector3,dir: Vector3) -> void:
	if game.me.pid!=pid: return
	scan_camera.position = spot+Vector3.UP*2.65
	scan_camera.look_at(scan_camera.position+dir-Vector3.UP*.31)
	scan_camera.make_current()
	scan_left = 4.
	next_scout = 60.
	Sound.guide(self)

@rpc("authority","call_local","reliable")
func _end_scan(pid: int) -> void:
	if game.me.pid==pid:
		game.me.camera.make_current()
		scan_left = 0.

func _path(start: Vector3,dir: Vector3) -> Array:
	var path := []
	var level: float = game.world.deck_at(start)*6.
	var last := 0
	for i in 640:
		var spot := start+dir*(i*.5)
		var base := Vector3(snappedf(spot.x,8.),level,snappedf(spot.z,8.))
		if level==0. and (base.z>64.)!=(start.z>68.): break
		if not path.is_empty():
			var prev: Vector3 = path.back()
			if base==prev: continue
			if base.x!=prev.x and base.z!=prev.z: path.append(Vector3(prev.x,level,base.z))
		path.append(base)
		if game.world.breach_tiles.has(base): last = path.size()
	return path.slice(0,last)

func activate(p: Node,event: String) -> void:
	var dir: Vector3 = -p.basis.z
	var path := _path(p.position,dir)
	if path.is_empty(): return
	if event=="scout":
		if game.elapsed<scout_cd.get(p.pid,0.) or game.brood.phase>=game.Brood.Phase.OPEN or p.marked>=0: return
		for i in range(1,path.size()):
			if game.world.breach_tiles.has(path[i]):
				p.scouting = true
				tours[p.pid] = game.elapsed+4.
				scout_cd[p.pid] = game.elapsed+60.
				_begin_scan.rpc(p.pid,path[i],dir)
				return
		return
	match p.relic:
		0:
			var found := false
			for i in range(1,path.size()):
				var a: Vector3 = path[i-1]
				var b: Vector3 = path[i]
				if not game.world.breach_tiles.has(a): continue
				var side: int = game.world.DIRS.find(Vector2i((b.x-a.x)/8.,(b.z-a.z)/8.))
				if not game.world.breach_tiles[a].walls.has(side): continue
				for j in range(i,path.size()):
					if game.world.breach_tiles.has(path[j]):
						_gate.rpc(a+(b-a)*.31,path[j]+(path[j-1]-path[j])*.31)
						found = true
						break
				break
			if not found:
				game._cue.rpc(p.position,"flashlight_click")
				return
		1: _lights.rpc(p.position)
		2:
			var end: Vector3 = p.eye_pos()+dir*(p.position.distance_to(path.back())+3.6)
			_blast.rpc(path,p.eye_pos(),end)
			for actor in game.hunters.actors:
				if actor.kind==Actor.Kind.MATRIARCH or actor.state in [Actor.Mode.DORMANT,Actor.Mode.DEAD]: continue
				if actor.eye().distance_to(Geometry3D.get_closest_point_to_segment(actor.eye(),p.eye_pos(),end))>2.65: continue
				if actor.take_damage(10000):
					actor.send_at.clear()
					if not multiplayer.get_peers().is_empty(): game.hunters._died.rpc(actor.breed)
					game.hunters.killed.emit(actor.breed,actor.kind)
					game.brood.register_hit(p,{"kind":actor.kind,"killed":true})
		_: return
	p.relic = -1

@rpc("authority","call_local","reliable")
func _gate(a: Vector3,b: Vector3) -> void:
	gates.append([a,b])
	gates.append([b,a])
	for point: Vector3 in [a,b]:
		_glow(point+Vector3.UP,TINT[0],3.,4.)
		var rim := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = .85
		ring.outer_radius = .95
		rim.mesh = ring
		rim.material_override = game.world._coating(TINT[0],2.)
		add_child(rim)
		rim.position = point+Vector3.UP*1.27
		rim.rotation = Vector3(PI/2.,atan2(b.x-a.x,b.z-a.z),0)
		rim.scale.z = 1.38
	Sound.at(self,a,"surge_on")

@rpc("authority","call_local","reliable")
func _lights(at: Vector3) -> void:
	for base: Vector3 in game.world.breach_tiles:
		if absf(base.y-at.y)<3. and base.distance_to(at)<17.:
			_glow(base+Vector3.UP*3.,TINT[1],6.,10.)
	Sound.at(self,at,"surge_on")

@rpc("authority","call_local","reliable")
func _blast(path: Array,origin: Vector3,end: Vector3) -> void:
	game.world.breach(path)
	Sound.at(self,origin,"wall_laser",0.,70.)
	var ray := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.54,.54,origin.distance_to(end))
	ray.mesh = box
	ray.material_override = game.world._coating(TINT[2],5.)
	add_child(ray)
	ray.position = origin.lerp(end,.5)
	ray.look_at(end)
	var t := ray.create_tween()
	t.tween_property(ray,"scale",Vector3(.01,.01,1.),.56)
	t.tween_callback(ray.queue_free)
	for base: Vector3 in path:
		var lamp := _glow(base+Vector3.UP*2.,TINT[2],7.,9.)
		lamp.create_tween().tween_property(lamp,"light_energy",.28,1.25)
