extends "res://ui/echo21_stage.gd"
## Isolated stages reuse the film lighting rig. Lobby coordinates are x,z in metres.
const LAB_Z := [0.,-7.,-14.,-21.]
const WALK_START := Vector2(0.,3.6)
const ARCHIVE := Vector2(-7.,0.)
const MUSIC := Vector2(7.,-14.)
const RETURN := Vector2(0.,5.3)
var giant: Node3D
var shards: Array[Node3D] = []
var peers := {}
var bay_door: Node3D
var halo: MeshInstance3D
var subject_id := -1
var entrance: Vector3
var leashed := false
var count := 0

func create(which: int, english: bool) -> void:
	subject_id = which
	setup("archive",6.,null)
	env.ambient_light_energy = .78
	env.fog_density = .016
	match which:
		21: _past(english)
		20,22:
			_corridor()
			actor = _body("mourner",Vector3(0,0,-6.),PI,1.1,"Walk")
			_body("terminal",Vector3(-1.8,0,.2),.54)
			_body("blast_gate",Vector3(0,0,3.8))
			rim = _light(Vector3(1.,2.,-3.),RED,7.,8.)
			_blue_guide()
			halo = _ring(Vector3(0.,1.7,.2))
		23:
			_vault()
			actor = _body("matriarch",Vector3(4.,0,-1.),PI,1.8,"Walk")
			_blue_guide()
			for i in 12:
				shards.append(_body(["skitter","blind_stalker","hull_crawler"][i%3],Vector3.ZERO,PI,.86,"Walk"))
		1,3:
			_vault()
			actor = _body("matriarch",Vector3(4.,0,-1.),PI,1.9,"Walk") if which==3 else _body("player_unit",Vector3(-2,0,6),0.,1.,"Idle")
		_:
			_corridor()
			_light(Vector3(-1.,2.3,1.6),GOLD,2.5,6.)
			rim = _light(Vector3(1.,2.,-2.),TEAL,3.3,6.)
			actor = _body("player_unit",Vector3(1.25,0,-.8),PI+.5,1.,"Idle")
			_sign(Vector3(-.3,2.95,-2.4),"USV–04     /     %02d" % which,PALE,.24)
			match which:
				0:
					_prop("research",Vector3(-.65,0,-1.))
					_body("player_unit",Vector3(-1.9,0,-2.),PI-.7,1.,"Idle")
					_prop("tank",Vector3(.4,0,-4.))
				2:
					_prop("core",Vector3(-.55,0,-1.))
					_blue_guide()
				4:
					_prop("garden",Vector3(-1.,0,-1.))
					_prop("garden",Vector3(-1.,0,-3.))
				5:
					_body("tape_desk",Vector3(-.55,0,-1.))
					_prop("lamp",Vector3(-1.6,0,-2.))
				6:
					_prop("bunk",Vector3(-1.25,0,-1.))
					_body("rescue_lamp",Vector3(0,0,.1))
				7:
					_prop("pod",Vector3(-.8,0,-1.))
					_body("skitter",Vector3(.5,0,-.8),PI,.75,"Idle")
				8:
					_body("generator",Vector3(-.85,0,-1.))
					_body("breaker_panel",Vector3(1.6,0,-4.))
				9:
					_prop("surgery",Vector3(-.9,0,-1.))
					_body("player_unit",Vector3(-1.7,0,-2.2),PI-.7,1.,"Idle")
				10:
					_body("terminal",Vector3(-1.1,0,-1.))
					_blue_guide()

func _ring(p: Vector3) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.49
	mesh.outer_radius = 1.57
	var ring := _painted(self,mesh,p,"75dfff",3.)
	ring.rotation.x = PI*.5
	return ring

func _vault() -> void:
	_box(Vector3(0,-.1,-3),Vector3(54,.2,65),STEEL)
	_box(Vector3(0,15,-24),Vector3(50,30,.4),INK)
	for side: float in [-1.,1.]:
		for j in 6:
			_box(Vector3(side*10,12,-18+j*6),Vector3(.5,24,.5),STEEL)
			_box(Vector3(side*9.7,10,-18+j*6),Vector3(.06,14.,.18),GOLD,2.)
			_box(Vector3(side*3,.03,-18+j*6),Vector3(.1,.02,5.),TEAL,2.)
		_body("player_unit",Vector3(side*3,0,2),0.,1.,"Idle")
	giant = _body("rust_brute",Vector3(-1,0,-10),PI,5.5,"Idle")
	_body("hull_crawler",Vector3(.05,1.7,-.3),PI,.83,"Idle",giant)
	_body("breacher",Vector3(-.55,1.,-.17),PI,.65,"Idle",giant)
	_orb(Vector3(0.,1.53,-.58),.22,TEAL,2.8,giant)
	_light(Vector3(-2.,9.,-2.),TEAL,10.,23.)
	rim = _light(Vector3(5.,4.,3.),RED,7.,18.)

func _past(english: bool) -> void:
	env.ambient_light_color = Color("fdfff4")
	env.ambient_light_energy = 1.23
	env.fog_density = .008
	env.fog_light_color = Color("a8d4da")
	var names := ["ARCHIVE","WARD","NURSERY","OPERATING ROOM","CONTAINMENT","ACOUSTICS","DORMITORY","BIOLOGY"] if english else ["ARŞİV","REVİR","SERA","AMELİYATHANE","TECRİT","AKUSTİK","YATAKHANE","BİYOLOJİ"]
	_box(Vector3(0,-.15,-10.),Vector3(22.,.3,34.),"798d92")
	_box(Vector3(0,4.35,-10.),Vector3(22.,.4,34.),"cdd2c2")
	_box(Vector3(0,2.,6.5),Vector3(22.,4.,.3),STEEL)
	_box(Vector3(0,2.,-25.),Vector3(22.,4.,.3),STEEL)
	halo = _ring(Vector3(0.,1.75,5.8))
	_sign(Vector3(0.,3.55,5.63),"RETURN" if english else "DÖNÜŞ",TEAL,.22).rotation.y = PI
	_blue_guide()
	for i in 4:
		var z: float = LAB_Z[i]
		_box(Vector3(0,4.04,z),Vector3(4.,.09,1.2),"e2fff8",1.48)
		_light(Vector3(0,3.67,z),PALE,2.3,7.)
		for side: float in [-1.,1.]:
			var idx := i*2+int(side>0.)
			var tint := TEAL if idx in [0,5] else GOLD
			_box(Vector3(side*1.72,.018,z),Vector3(.075,.03,6.6),tint,.75)
			_box(Vector3(side*6.25,2,z-3.5),Vector3(7.6,4.,.15),PALE)
			_box(Vector3(side*10,2,z),Vector3(.12,4.,7.),STEEL)
			for offset: float in [-2.38,2.38]:
				_box(Vector3(side*2.6,2,z+offset),Vector3(.32,4.,2.25),"72858a")
				_box(Vector3(side*2.4,1.75,z+offset*.58),Vector3(.055,3.48,.07),tint,1.2)
			_box(Vector3(side*2.6,3.6,z),Vector3(.4,1.,2.56),INK)
			_sign(Vector3(side*2.35,3.57,z),names[idx],tint,.15).rotation.y = -side*PI*.5
			if idx!=0:
				var d := _box(Vector3(side*2.65,1.56,z),Vector3(.16,3.11,2.53),STEEL)
				_box(Vector3(-side*.09,.24,0),Vector3(.03,.11,1.87),tint,1.3,d)
				if idx==5: bay_door = d
			if idx in [0,5]:
				_body("terminal",Vector3(side*8.85,0,z),-side*PI*.5)
				_light(Vector3(side*7.,2.,z),TEAL,3.5,6.)
				_box(Vector3(side*6.,.02,z),Vector3(6.,.03,.13),TEAL,.91)
				_body("player_unit",Vector3(side*7.6,0,z-1.82),.2,1.,"Idle")
			elif idx==2:
				_prop("garden",Vector3(side*7.,0,z))
			else:
				_prop("tank",Vector3(side*7.,0,z))
	_body("player_unit",Vector3(-1.9,0,-5.),PI,1.,"Idle")
	_body("player_unit",Vector3(2.,0,-16.),2.6,1.,"Idle")
	_body("rust_brute",Vector3(0.,0,-24.),PI,1.52,"Idle")
	for i in 10:
		_box(Vector3(-2.25+.5*i,2.,-22.4),Vector3(.07,4.,.07),STEEL)
	_sign(Vector3(0,3.65,-22.24),"A–01    /    03:16",GOLD,.2)

func explore(pos: Vector2, angles: Vector2, t: float, unlocked: bool, barred: bool) -> void:
	camera.fov = 76.
	camera.position = Vector3(pos.x,1.67+sin(t*2.5)*.06,pos.y)
	camera.rotation = Vector3(angles.y,angles.x,0)
	bay_door.visible = not unlocked
	var target := camera.position + camera.basis*Vector3(.52,-.17,-1.38)
	if barred: target = camera.position + camera.basis*Vector3(0,0,-.9)
	_guide_at(target,t)
	ghost.pixel_size = .004 if barred else .0017
	halo.scale = Vector3.ONE*(.98+.02*sin(t*4.))

func peer_at(id: int,p: Vector2) -> void:
	if not peers.has(id):
		var avatar := Sprite3D.new()
		avatar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		avatar.texture = GUIDE
		avatar.pixel_size = .006
		avatar.modulate = Color(.35,.98,.82,.69)
		add_child(avatar)
		peers[id] = avatar
	peers[id].position = Vector3(p.x,1.41,p.y)

func shot(t: float, length: float, failures: int, escape: float) -> void:
	var u := smoothstep(0.,length,t)
	match subject_id:
		20,22:
			var opening := smoothstep(2.,4.8,t) if subject_id==20 else 0.
			var retreat := smoothstep(.0,1.5,escape) if escape>=0 else 0.
			actor.position = Vector3(3.9*retreat,0,-7.+(3.9*u if subject_id==20 else minf(5.4,failures*.88)))
			actor.rotation.y = PI-retreat*1.6
			actor.scale.y = 1.1+.06*sin(t*8.)
			rim.position.z = actor.position.z+.85
			halo.scale = Vector3.ONE*maxf(opening,.001)
			_guide_at(Vector3(.45*(1.-opening),1.57,.1),t,1.-opening if subject_id==20 else .0)
			_look(Vector3(.0,1.63,2.76-opening*2.66),Vector3(0.,1.5,-3.),72.-opening*20.)
		1,3,23:
			var rupture := smoothstep(1.4,3.7,t) if subject_id==23 else 0.
			actor.position.z = -.7-4.*u
			giant.scale = Vector3.ONE*maxf(.01,5.5*(1.-rupture))
			if subject_id==23:
				for i in shards.size():
					var v := float(i)/shards.size()
					shards[i].position = Vector3(-1,2.,-10.).lerp(Vector3(-7.+14.*v,0.,3.+sin(i*4.8)*3.),rupture)
					shards[i].scale = Vector3.ONE*maxf(.001,rupture)
				_guide_at(Vector3(0.,1.77,-4.8+rupture*5.),t,rupture)
			_look(Vector3(-4.+5.*u,2.+2.*(1.-u),12.-u*5.),Vector3(0.,5.8-4.05*rupture,-6.+rupture*6.),56.-u*9.,sin(t*27.)*.022*rupture*(1.-rupture))
		_:
			if is_instance_valid(ghost): _guide_at(Vector3(-.45,1.82,.18),t)
			actor.rotation.y = PI+sin(t*.9)*.5
			_look(Vector3(-1.7+2.55*u,1.22+u*.54,3.25-.98*u),Vector3(-.2,1.36,-.58),51.-u*6.)

