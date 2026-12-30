extends Node
## A shared, server-owned expedition. The vault sits below the live decks and
## has its own collision and lighting. No navigation links connect the two.
const Sound := preload("res://scripts/sound.gd")
const K := preload("res://ui/kit.gd")
const HUNT := preload("res://scripts/brood.gd").Phase.HUNT
const PIT := Vector3(0,-6,-8)
const BASE := Vector3(0,-126,0)
const DOCK := Vector3(0,0,44)
const ANVIL := Vector3.ZERO
const PARTS := [Vector3(-35,0,18),Vector3(0,0,-32),Vector3(35,0,18)]
const SAMPLES := [Vector3(-32,0,0),Vector3(0,-6,24),Vector3(40,6,0),Vector3(-40,6,-24),Vector3(40,0,16)]
const LIFT := 10
const BENCH := 11
const FLIGHT := 3.8
var game
var forged := false
var inside := false
var needed := 0
var tubes := 0
var parts := 0
var _taken := {}
var _samples: Array[Node3D] = []
var _pieces: Array[Node3D] = []
var _shaft: Node3D
var _floor21: Node3D
var _kit: Node3D
var _motion: CanvasLayer
var _number: Label
var _dial: ColorRect
var _going_down := false
var _time_left := 0.
var _materials := {}
var _environment: Environment
var _old_env: Environment
var _old_camera: Camera3D
var _closed := false

func setup(shift: Node) -> void:
	game = shift
	set_process(false)

func _tr(turkish: String, english: String) -> String:
	return turkish if TranslationServer.get_locale().begins_with("tr") else english

func tick(dt: float) -> void:
	if inside:
		if _time_left > 0.:
			_time_left -= dt
			if _time_left <= 0.:
				_land.rpc(_going_down)
		return
	if game.brood.phase != HUNT or forged: return
	if not needed:
		_open_lab.rpc(randi_range(3,5))
	if tubes >= needed and game.memories.complete and not _shaft.visible:
		_reveal.rpc()

@rpc("authority","call_local","reliable")
func _open_lab(count: int) -> void:
	needed = count
	for pos: Vector3 in SAMPLES:
		var pod := Node3D.new()
		add_child(pod)
		pod.position = pos
		_samples.append(pod)
		_disc(pod,Vector3(0,.45,0),.17,.9,"273535")
		_disc(pod,Vector3(0,.93,0),.22,.07,"!65bfab")
		_disc(pod,Vector3(0,1.17,0),.096,.37,"!bcffe1")
		for y in [1.,1.38]: _disc(pod,Vector3(0,y,0),.13,.07,"596565")
		_sign(pod,Vector3(0,1.69,0),"T  /  %02d" % _samples.size(),.15)
	_shaft = Node3D.new()
	add_child(_shaft)
	_shaft.position = PIT
	_shaft.hide()
	_dock(_shaft,Vector3.ZERO,"−21")

func _dock(parent: Node3D, pos: Vector3, level: String) -> void:
	_disc(parent,pos+Vector3.UP*.092,1.97,.025,"!4e9a84")
	_disc(parent,pos+Vector3.UP*.114,1.88,.03,"132225")
	for i in 24:
		var angle := TAU*i/24.
		var p := pos+Vector3(0,.14,1.68).rotated(Vector3.UP,angle)
		_box(parent,p,Vector3(.09,.02,.28),"!e1b76a",angle)
	_sign(parent,pos+Vector3.UP*1.62,level,.54)
	_sign(parent,pos+Vector3.UP*.98,"01   /   02   /   ···   /   30",.11)
	_light(parent,pos+Vector3.UP*2.,Color("71ffe0"),2.8,6.)

@rpc("authority","call_local","reliable")
func _reveal() -> void:
	_shaft.show()
	_shaft.scale = Vector3.ONE*.02
	_shaft.create_tween().set_trans(Tween.TRANS_SINE).tween_property(_shaft,"scale",Vector3.ONE,.8)
	Sound.guide(self)
	game.notify(_tr("Gizli asansör açıldı. Rehberi izle.","Service lift revealed. Follow the guide."))
	game._next_guide = 0.

func _nearest(p: Node, spots: Array, offset: Vector3, first: int) -> int:
	var best := INF
	var index := -1
	for i in spots.size():
		if _taken.has(i+first): continue
		var distance: float = p.position.distance_squared_to(offset+spots[i])
		if distance < best:
			best = distance
			index = i+first
	return index

func _target(p: Node) -> int:
	if _time_left>0. or needed==0 or game.brood.phase!=HUNT: return -1
	if inside:
		if forged: return LIFT
		if parts==PARTS.size(): return BENCH
		return _nearest(p,PARTS,BASE,5)
	if forged: return -1
	if tubes<needed: return _nearest(p,SAMPLES,Vector3.ZERO,0)
	return LIFT if _shaft.visible else -1

func _point(id: int) -> Vector3:
	if id<0: return Vector3.INF
	if id==LIFT: return BASE+DOCK if inside else PIT
	if id==BENCH: return BASE+ANVIL
	return SAMPLES[id] if id<5 else BASE+PARTS[id-5]

func goal(p: Node) -> Vector3:
	return _point(_target(p))

func objective() -> String:
	if inside:
		if forged: return _tr("Asansörle geri dön","Return by lift")
		if parts==PARTS.size(): return _tr("Merkezde silahı birleştir","Build the weapon at the central forge")
		return _tr("Silah parçalarını topla","Recover weapon components")+"   %d / 3" % parts
	if tubes<needed: return _tr("Deney tüplerini topla","Collect sample tubes")+"   %d / %d" % [tubes,needed]
	return _tr("Rehberi bodrum asansörüne kadar izle","Follow the guide to the basement lift")

func _near(p: Node) -> int:
	if p.hp_state!=0 or p.shelter>=0 or p.doomed>0 or p.marked>=0: return -1
	var id := _target(p)
	if id<0 or p.position.distance_to(_point(id))>2.75: return -1
	if not inside and not game._clear(p.eye_pos(),_point(id)+Vector3.UP*1.16): return -1
	return id

func prompt(p: Node) -> String:
	var id := _near(p)
	if id<0: return ""
	var text := _tr("Tüpü al","Take tube")
	if id==LIFT:
		text = _tr("Ekiple yukarı çık","Return with team") if inside else _tr("Ekiple −21. kata in","Descend with team to −21")
	elif id==BENCH: text = _tr("Silahı üret","Forge weapon")
	elif id>=5: text = _tr("Parçayı al","Take component")
	return "E    /    "+text

func interact(p: Node) -> bool:
	if not multiplayer.is_server(): return false
	var id := _near(p)
	if id<0: return false
	if id==LIFT:
		for other in game.squad.get_children():
			if other.scouting or other.hp_state==1 or other.doomed>0. or other.marked>=0 or other.shelter>=0:
				game.notify.rpc(_tr("Önce ekibi güvene al.","Get the team to safety first."))
				return true
		_depart.rpc(not inside)
	else:
		_take.rpc(id)
	return true

@rpc("authority","call_local","reliable")
func _take(id: int) -> void:
	if _taken.has(id): return
	_taken[id] = true
	if id==BENCH:
		forged = true
		_kit.show()
		Sound.flat(self,"generator_start",-8.)
		game.notify(_tr("Silah hazır. Asansöre dön.","Weapon ready. Return to the lift."))
	elif id>=5:
		parts += 1
		_pieces[id-5].hide()
		Sound.flat(self,"fuse_insert",-4.)
		game.notify(_tr("Silah parçası","Weapon component")+"   %d / 3" % parts)
	else:
		tubes += 1
		_samples[id].hide()
		if tubes==needed:
			for tube in _samples: tube.hide()
		Sound.flat(self,"p2_pickup",-4.)
		game.notify(_tr("Deney tüpü","Sample tube")+"   %d / %d" % [tubes,needed])
	game._next_guide = 0.

@rpc("authority","call_local","reliable")
func _depart(down: bool) -> void:
	inside = true
	_time_left = FLIGHT
	_going_down = down
	_closed = false
	game.hunters.set_physics_process(false)
	game.startle.cancel()
	if game.feed>=0: game.close_feed()
	game.me.blocked = true
	for p in game.squad.get_children():
		p.velocity = Vector3.ZERO
		p.progress = 0.
		p.holding = false
	Sound.flat(self,"shaft_ride",-4.)
	if not _motion:
		_motion = CanvasLayer.new()
		_motion.layer = 13
		add_child(_motion)
		K.box(_motion,Rect2(0,0,1440,810),Color("090f0f"))
		for x in [156,1284]:
			K.box(_motion,Rect2(x,0,3,810),Color("2d5149"))
			for j in 32:
				K.box(_motion,Rect2(x-10,j*26.,23 if j%5==0 else 9,2),K.AMBER)
		K.label(_motion,Rect2(400,170,640,50),"USV-04    //    "+_tr("SERVİS ASANSÖRÜ","SERVICE LIFT"),K.MONO,24,K.AMBER,HORIZONTAL_ALIGNMENT_CENTER)
		_number = K.label(_motion,Rect2(400,232,640,260),"",K.DISPLAY,184,K.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		K.box(_motion,Rect2(410,531,620,5),Color("30443f"))
		_dial = K.box(_motion,Rect2(410,531,620,5),K.AMBER)
		K.label(_motion,Rect2(404,557,632,54),"−01                                   −21               −30",K.MONO,18,K.FAINT,HORIZONTAL_ALIGNMENT_CENTER)
	_motion.show()
	set_process(true)
	if down: _build_floor()

func _process(dt: float) -> void:
	if not multiplayer.is_server(): _time_left = maxf(.001,_time_left-dt)
	var t := smoothstep(0.,FLIGHT-.24,FLIGHT-_time_left)
	var num := roundi(lerpf(1.,21.,t if _going_down else 1.-t))
	_number.text = "−%02d" % num
	_dial.scale.x = num/30.
	if _time_left<.52 and not _closed:
		_closed = true
		Sound.flat(self,"door_heavy",-6.)

@rpc("authority","call_local","reliable")
func _land(down: bool) -> void:
	_time_left = 0.
	set_process(false)
	_motion.hide()
	inside = down
	_floor21.visible = down
	_shaft.visible = down
	game.hunters.set_physics_process(not down)
	var index := 0
	for p in game.squad.get_children():
		if p.hp_state==0:
			_move(p,index)
			index += 1
	game.me.blocked = game.locked
	if down:
		_old_camera = get_viewport().get_camera_3d()
		if _old_camera:
			_old_env = _old_camera.environment
			_old_camera.environment = _environment
	else:
		if is_instance_valid(_old_camera): _old_camera.environment = _old_env
		game.notify(_tr("Üst katlar   /   Silah hazır","Upper decks   /   Weapon ready"))
	game._next_guide = 0.

func _move(p: Node, index: int) -> void:
	var landing := BASE+DOCK if inside else PIT
	p.position = landing+Vector3(float(index%2)*1.4-.7,.16,float(index/2)*1.4-.7)
	p.snapshot = p.position
	p._predicted.clear()
	p._remote_velocity = Vector3.ZERO
	p._applied = Vector3.ZERO
	p._correction = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.grace = 6.
	p._aim = Vector2.ZERO
	p.rotation.y = 0.
	p.head.rotation.x = 0.

func _mesh(parent: Node3D,pos: Vector3,mesh: Mesh,hex: String) -> void:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = pos
	if not _materials.has(hex):
		_materials[hex] = game.world._coating(Color(hex.trim_prefix("!")),1.65 if hex.begins_with("!") else 0.)
	model.material_override = _materials[hex]
	parent.add_child(model)

func _box(parent: Node3D,pos: Vector3,size: Vector3,hex: String,yaw:=0.) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(parent,pos,box,hex)
	parent.get_child(-1).rotation.y = yaw

func _disc(parent: Node3D,pos: Vector3,radius: float,height: float,hex: String) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = height
	disc.radial_segments = 20
	_mesh(parent,pos,disc,hex)

func _light(parent: Node3D,pos: Vector3,color: Color,energy: float,radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	parent.add_child(lamp)

func _sign(parent: Node3D,pos: Vector3,txt: String,size: float) -> void:
	var label := Label3D.new()
	label.position = pos
	label.text = txt
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = size/64.
	label.modulate = Color("afffdd")
	parent.add_child(label)

func _solid(pos: Vector3,size: Vector3,hex: String) -> void:
	_box(_floor21,pos,size,hex)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = pos
	_floor21.add_child(body)

func _build_floor() -> void:
	_environment = Environment.new()
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("b1d6df")
	_environment.ambient_light_energy = .83
	_environment.fog_enabled = true
	_environment.fog_light_color = Color("244045")
	_environment.fog_density = .013
	_floor21 = Node3D.new()
	add_child(_floor21)
	_floor21.position = BASE
	_solid(Vector3(0,-.2,0),Vector3(252,.4,176),"334046")
	_box(_floor21,Vector3(0,12,0),Vector3(252,.6,176),"142121")
	for s in [-1,1]:
		_solid(Vector3(s*126,6,0),Vector3(1,12,176),"233137")
		_solid(Vector3(0,6,s*88),Vector3(252,12,1),"233137")
	for i in range(-7,8):
		_box(_floor21,Vector3(i*16,11,0),Vector3(1,1,176),"374547")
		for j in range(-5,6):
			var base := Vector3(i*16,0,j*16)
			_box(_floor21,base+Vector3(0,10.43,0),Vector3(.33,.1,5),"!6cab9a")
			if i==0 or j==0 or (absi(i)==2 and j==1): continue
			_solid(base+Vector3.UP*5.4,Vector3(2,10.8,2),"1b272b")
			_box(_floor21,base+Vector3.UP*2.7,Vector3(2.05,.12,2.05),"!4e9a84")
			if absi(i)>3 or absi(j)>2:
				_solid(base+Vector3(0,2,5),Vector3(6,4,5),"293738")
	_dock(_floor21,DOCK,"−01")
	for target: Vector3 in PARTS+[DOCK]:
		var length := target.length()
		for side in [-1,1]:
			_box(_floor21,target*.5+target.normalized().cross(Vector3.UP)*side*.91+Vector3.UP*.015,Vector3(.055,.02,length),"!4e9a84",atan2(target.x,target.z))
		if target==DOCK: continue
		var pod := Node3D.new()
		_floor21.add_child(pod)
		pod.position = target
		_pieces.append(pod)
		_disc(pod,Vector3.UP*.43,.62,.86,"1c292e")
		_disc(pod,Vector3.UP*.88,.65,.05,"!7bd9bd")
		_box(pod,Vector3.UP*1.15,Vector3(.21,.16,.34*_pieces.size()),"9ababa")
		_sign(pod,Vector3.UP*2.4,"D–21   /   %02d"%_pieces.size(),.31)
		_light(pod,Vector3.UP*3.,Color("86ffe1"),4.,9.)
	_disc(_floor21,Vector3.UP*.47,1.5,.94,"1a2d30")
	_disc(_floor21,Vector3.UP*.95,1.54,.05,"!4e9a84")
	_sign(_floor21,Vector3.UP*3.3,_tr("MONTAJ","ASSEMBLY")+"   /   D–21",.42)
	_light(_floor21,Vector3.UP*4.,Color("91ffe6"),6.,13.)
	_kit = Node3D.new()
	_floor21.add_child(_kit)
	_box(_kit,Vector3.UP*1.65,Vector3(1.5,.26,.27),"405256")
	_box(_kit,Vector3(.82,1.65,0),Vector3(.5,.13,.13),"!91ffe6")
	_box(_kit,Vector3(-.4,1.39,0),Vector3(.17,.36,.21),"182528")
	_kit.hide()
