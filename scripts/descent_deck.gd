extends Node3D

const Ship := preload("res://scripts/echo_shuttle.gd")
const Cast := preload("res://scripts/echo_cast.gd")
const K := preload("res://ui/kit.gd")
const PLAN := [
	"####.####",
	"#.......#",
	"#.#.#.#.#",
	"#.......#",
	"#.#...#.#",
	"#.......#",
	"#.#.#.#.#",
	"#.......#",
	"####.####"]
const PORTS := [Vector2i(4,1),Vector2i(1,5),Vector2i(7,5),Vector2i(4,8),Vector2i(1,1)]
const NAMES := ["KÖPRÜ","REAKTÖR","KARGO","KAPSÜL","REVİR"]
const COLORS := ["54dec9","ff8155","ffcb70","95dbff","cba9ff"]
const DIR := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const HUB := Vector2i(4,4)
const STEP := 6.
var cam := Camera3D.new()
var glow := SpotLight3D.new()
var crew := []
var enemies := []
var screens := []
var parts := []
var shutter: MeshInstance3D
var grille: MeshInstance3D
var flash := []
var markers := []
var space := Node3D.new()
var shuttle: Node3D
var earth := MeshInstance3D.new()
var escape_pod := Node3D.new()
var vent := Vector3(100,0,0)
var hero := Vector3.ZERO
var yaw := 0.
var pitch := 0.
var bob := 0.
var lamps := []
var skins := {}

func point(c: Vector2i) -> Vector3:
	return Vector3(c.x-4,0,c.y-4)*STEP

func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/STEP)+4,roundi(p.z/STEP)+4)

func open(c: Vector2i) -> bool:
	return c.x>=0 and c.x<9 and c.y>=0 and c.y<9 and PLAN[c.y][c.x]=="."

func path(a: Vector2i,b: Vector2i) -> Array:
	var q := [a]
	var prev := {a:a}
	for c in q:
		if c==b: break
		for d in DIR:
			var n: Vector2i = c+d
			if open(n) and not prev.has(n):
				prev[n]=c
				q.append(n)
	var result := []
	while b!=a and prev.has(b):
		result.push_front(b)
		b=prev[b]
	return result

func box(p: Vector3,s: Vector3,col: String,e:=0.) -> MeshInstance3D:
	var obj := Ship._box(self,p,s,col,e)
	var id := col+str(e)
	if skins.has(id): obj.material_override=skins[id]
	else: skins[id]=obj.material_override
	return obj

func prop(id: String,p: Vector3,height: float) -> Node3D:
	var obj := (load("res://assets/models/"+id+".glb") as PackedScene).instantiate() as Node3D
	add_child(obj)
	var bound := AABB()
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		var rect: AABB = mesh.global_transform*mesh.get_aabb()
		bound = rect if bound.size==Vector3.ZERO else bound.merge(rect)
	var ratio := height/maxf(.1,bound.size.y)
	var wrapper := Node3D.new()
	add_child(wrapper)
	obj.reparent(wrapper)
	obj.position -= Vector3(bound.get_center().x,bound.position.y,bound.get_center().z)
	wrapper.scale=Vector3.ONE*ratio
	wrapper.position=p
	var anim := obj.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if anim and anim.has_animation("Idle"): anim.play("Idle")
	return wrapper

func sign_at(p: Vector3,t: String,col: String,angle:=0.) -> void:
	var l := Label3D.new()
	l.text=t
	l.font=K.HEAD
	l.font_size=72
	l.pixel_size=.005
	l.no_depth_test=false
	l.shaded=false
	l.modulate=Color(col)
	l.position=p
	l.rotation.y=angle
	add_child(l)

func light(p: Vector3,col: String,power: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=Color(col)
	l.light_energy=power
	l.omni_range=7.
	l.distance_fade_enabled=true
	l.distance_fade_begin=12.
	l.distance_fade_length=7.
	return l

func build(mobile: bool) -> void:
	var env := WorldEnvironment.new()
	env.environment=Environment.new()
	var sky := env.environment
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("020611")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("769bad")
	sky.ambient_light_energy=.24
	sky.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	sky.glow_enabled=not mobile
	add_child(env)
	add_child(cam)
	cam.current=true
	cam.fov=75
	cam.far=550.
	cam.add_child(glow)
	glow.light_color=Color("ffe7c9")
	glow.light_energy=3.
	glow.spot_range=17.
	glow.spot_angle=35.
	for z in 9:
		for x in 9:
			var c := Vector2i(x,z)
			if not open(c): continue
			var p := point(c)
			var port := PORTS.find(c)
			var tint: String = COLORS[port] if port>=0 else ("73e2e9" if (x+z)%3 else "fc9952")
			box(p-Vector3.UP*.1,Vector3(6,.2,6),"24333e")
			box(p+Vector3.UP*3.8,Vector3(6,.2,6),"12212b")
			for i in [-1,1]:
				box(p+Vector3(i*2,.01,0),Vector3(.045,.02,5.95),tint,.45)
				box(p+Vector3(i*1.85,3.58,0),Vector3(.21,.24,6),"435965")
				for j in [-1,1]:
					box(p+Vector3(i*2.84,1.83,j*2.84),Vector3(.31,3.66,.31),"425764")
			for i in 4:
				var dir: Vector2i = DIR[i]
				var normal := Vector3(dir.x,0,dir.y)
				var center := p+normal*2.97
				var wall := not open(c+dir)
				if wall:
					box(center+Vector3.UP*1.8,Vector3(6,3.8,.12) if i%2==0 else Vector3(.12,3.8,6),"314352")
					for h in [.42,2.92]:
						box(center-normal*.09+Vector3.UP*h,Vector3(6,.12,.15) if i%2==0 else Vector3(.15,.12,6),"13212a")
					box(center-normal*.11+Vector3.UP*.68,Vector3(5,.04,.15) if i%2==0 else Vector3(.15,.04,5),tint,.8)
					if port>=0: sign_at(center-normal*.18+Vector3.UP*2.38,NAMES[port],tint,-PI*i/2)
				elif i<2:
					box(center+Vector3.UP*3.42,Vector3(6,.45,.3) if i==0 else Vector3(.3,.45,6),"26313c")
			box(p+Vector3.UP*3.55,Vector3(2.2,.08,.25),tint,2.2)
			lamps.append(light(p+Vector3.UP*3.18,tint,1.5))
			if c!=HUB and (x+z)%2==0:
				var side := 1 if x%2==0 else -1
				for j in 3:
					box(p+Vector3(side*2.6,3.1+j*.13,.1),Vector3(.13,.11,5.8),"583d32" if j==0 else "17232b")
				box(p+Vector3(side*2.68,1.25,1.97),Vector3(.46,2.5,.85),"101b23")
				box(p+Vector3(side*2.41,1.7,1.97),Vector3(.12,.12,.49),tint,1.7)
			if port>=0:
				var item := prop(["terminal","p2prop_core","crate","p2prop_pod","p2prop_surgery"][port],p+Vector3(1.74,0,0),1.7)
				if port<3: parts.append(prop(["fuse","battery","spanner"][port],p+Vector3(1.74,1.85,0),.48))
				item.rotation.y=-PI/2
	shutter=box(Vector3(3,1.8,0),Vector3(.2,3.6,6),"995235")
	grille=box(Vector3(0,.2,3.5),Vector3(5.7,.28,1.6),"827265")
	for axis in [Vector3.LEFT,Vector3.FORWARD]:
		flash.append(light(axis*4.+Vector3.UP*1.75,"ffe3bf",6.))
	for i in 2:
		markers.append(box(Vector3.ZERO,Vector3(.52,.12,.52),"ffb253" if i==0 else "63eefa",3.))
	reset_devices()
	box(Vector3(0,.55,-2.2),Vector3(4.6,1.1,1),"1a2830")
	for i in 4:
		var x := (i-1.5)*1.07
		box(Vector3(x,1.53,-2.35),Vector3(1.,.76,.12),"101517")
		screens.append(box(Vector3(x,1.53,-2.27),Vector3(.9,.65,.03),"196578",.55))
		sign_at(Vector3(x,1.53,-2.2),"0"+str(i+1),"baffef")
	for i in 3:
		var actor := Cast.new()
		add_child(actor)
		actor.setup("derya" if i==0 else "cem")
		actor.position=Vector3((i-1)*2.,0,-.55)
		if i==2: actor.scale*=.91
		crew.append(actor)
	for id in ["blind_stalker","rust_brute","ceiling_watcher","hull_crawler"]:
		var m := prop(id,Vector3.ZERO,2.25 if enemies.size()<2 else 1.32)
		m.hide()
		enemies.append(m)
	for j in 12:
		var p := vent+Vector3(0,0,-j*4)
		for i in [-1,1]:
			box(p+Vector3(i*1.15,1,0),Vector3(.12,2,4),"394652")
			box(p+Vector3(0,1+i,0),Vector3(2.4,.1,4),"222c37")
			box(p+Vector3(i*1.01,1,0),Vector3(.1,2,.15),"111720")
		box(p+Vector3(0,1.91,0),Vector3(.68,.04,.13),"ffa559",2.)
		if j%2==0: light(p+Vector3.UP*1.54,"ff9944",1.)
	orbit()
	reset_view()

func reset_devices() -> void:
	shutter.hide()
	grille.hide()
	for m in markers+flash: m.hide()

func orbit() -> void:
	add_child(space)
	space.position=Vector3(0,150,0)
	shuttle=Ship.build()
	space.add_child(shuttle)
	shuttle.scale=Vector3.ONE*.45
	space.add_child(earth)
	var sphere := SphereMesh.new()
	sphere.radius=43.
	sphere.height=86.
	earth.mesh=sphere
	earth.position=Vector3(14,-32,-63)
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://shaders/descent.gdshader")
	earth.material_override=mat
	var sun := OmniLight3D.new()
	space.add_child(sun)
	sun.position=Vector3(-5,10,6)
	sun.omni_range=30
	sun.light_energy=25
	space.add_child(escape_pod)
	Ship._drum(escape_pod,Vector3.ZERO,.65,.8,1.9,"e3dccb")
	Ship._drum(escape_pod,Vector3.ZERO,.81,.81,.4,"e8652a")
	for j in 12:
		var a := TAU*j/12.
		var arm := Vector3(cos(a),0,sin(a))
		var rod := Ship._box(escape_pod,arm*1.65+Vector3.UP*3.,Vector3(.035,6.8,.035),"b6c7ca")
		rod.rotation=Quaternion(Vector3.UP,(arm*1.65+Vector3.UP*3.).normalized()).get_euler()
		var canopy := SphereMesh.new()
		canopy.radius=3.65
		canopy.height=3.25
		canopy.is_hemisphere=true
		if j==0: Ship._part(escape_pod,canopy,Vector3.UP*6.,"e96634",.24)
		Ship._box(escape_pod,arm*3.28+Vector3.UP*6.,Vector3(.24,.38,.24),"ebe5ce",.26)
	escape_pod.hide()
	space.hide()

func reset_view() -> void:
	hero=Vector3(0,0,2.1)
	yaw=0.
	pitch=0.
	walk(Vector2.ZERO,0.)

func walk(axis: Vector2,dt: float) -> void:
	var motion := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)*dt*3.65
	for i in [0,2]:
		var test := hero
		test[i]+=motion[i]
		var ok := true
		for x in [-.4,.4]:
			for z in [-.4,.4]:
				if not open(cell(test+Vector3(x,0,z))): ok=false
		for c in PORTS:
			if test.distance_to(point(c)+Vector3(1.74,0,0))<1.28: ok=false
		if absf(test.x)<2.65 and absf(test.z+2.2)<.9: ok=false
		if ok: hero=test
	bob+=motion.length()
	cam.position=hero+Vector3.UP*(1.63+.035*sin(bob*2.7))
	cam.rotation=Vector3(pitch,yaw,0)

func watch(i: int) -> void:
	cam.position=Vector3(0,1.58,1.65)
	cam.rotation=Vector3(-.12,0,0)
	if i<0: return
	var axis: Vector3 = [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i]
	cam.position=axis*1.3+Vector3.UP*(2.8 if i!=2 else .4)
	cam.look_at(axis*6.+Vector3.UP*(2.72 if i==2 else 1.1))
