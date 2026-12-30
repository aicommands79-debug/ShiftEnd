extends Node3D

const Layout = preload("res://scripts/deck_layout.gd")
const DIRS = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const DARK = Color(.047,.083,.094)
const WHITE = Color(.59,.67,.65)
const TEAL = Color(.072,.42,.35)
const ICE = Color(.62,.95,.89,2.8)
const BRASS = Color(.87,.42,.09,1.55)
var cells := {}
var batches := {}
var high := {}
var ramps := {}
var sealed := {}
var level := 0
var y := 0.
var blocked := false
var material := ShaderMaterial.new()
var groups := {}

func block(p: Vector3,s: Vector3,c: Color,yaw:=0.,pitch:=0.) -> void:
	var key := Vector3i(floori(p.x/32.),level,floori(p.z/32.))
	if not batches.has(key): batches[key] = []
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	batches[key].append([Transform3D(basis.scaled_local(s),p),c])

func build(world: Node,stage: Node,en: bool) -> void:
	material.shader = preload("res://shaders/archive_panels.gdshader")
	material.set_shader_parameter("oxide",stage.OXIDE)
	for deck in [-1,0,1]:
		cells[deck] = {}
		groups[deck] = Node3D.new()
		add_child(groups[deck])
		for cell in world.deck_cells[deck]: cells[deck][cell] = true
	for ramp in Layout.inclines():
		var a := Vector2i(ramp.a.x/8,ramp.a.z/8)
		var b := Vector2i(ramp.b.x/8,ramp.b.z/8)
		var other := roundi(ramp.b.y/6.)
		var mid := (a+b)/2
		for deck in [0,other]:
			ramps[Vector3i(mid.x,deck,mid.y)] = [a,b,other]
			cells[deck][mid] = true
	# Three clear-span annexes with different silhouettes.
	for j in 3:
		var center: Vector2i = [Vector2i(0,-12),Vector2i(-18,3),Vector2i(17,4)][j]
		for x in range(-3,4):
			for z in range(-3,4):
				high[center+Vector2i(x,z)] = j
				cells[0][center+Vector2i(x,z)] = true
		var p := Vector3(center.x*8,0,center.y*8)
		var title: String = (["ORBITAL DOCK","BIORESERVE","INDUCTION"] if en else ["YÖRÜNGE RIHTIMI","BİYOSFER","İNDÜKSİYON"])[j]
		var sign_node: Label3D = stage._sign(p+Vector3.UP*10.,title,"aaffea",1.25)
		sign_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		for i in 8:
			var angle := (i+.5)*TAU/8.
			var post := p+Vector3(0,0,16).rotated(Vector3.UP,angle)
			block(post+Vector3.UP*12.,Vector3(1.35,24,1.35),DARK,angle)
			block(post+Vector3.UP*13.,Vector3(1.42,.35,1.42),BRASS,angle)
			block(post+Vector3.UP*20.,Vector3(2.,1.,21.),WHITE,angle)
			if j==1: stage._prop("garden",post+Vector3.RIGHT*2.)
		for k in 3:
			for i in 32:
				var angle := TAU*(i+.5)/32.
				var radius := 5.+k*2.
				block(p+Vector3(0,8.+k*3.,radius).rotated(Vector3.UP,angle),Vector3(radius*.2,.25,.38),ICE if j!=2 else BRASS,angle)
		for i in 32:
			var angle := TAU*(i+.5)/32.
			for radius in [8.,22.]:
				var foot := p+Vector3(0,0,radius).rotated(Vector3.UP,angle)
				if i%4==1: block(foot+Vector3.UP*3.6,Vector3(.26,7.2,.26),DARK,angle)
				block(foot+Vector3.UP*7.2,Vector3(radius*.204,.35,2.),DARK,angle)
				block(foot+Vector3.UP*8.2,Vector3(radius*.205,.09,.1),BRASS,angle)
				block(foot+Vector3.UP*7.75,Vector3(.08,1.,.08),WHITE,angle)
				block(foot+Vector3.UP*.025,Vector3(radius*.18,.04,.14),BRASS,angle)
		for k in 6:
			block(p+Vector3.UP*(k*.66+.33),Vector3(13-k*.5,.66,13-k*.5),DARK if k%2 else TEAL)
		var feature: Node3D = stage._prop(["research","garden","core"][j],p+Vector3.UP*4.)
		feature.scale *= 5.
		for i in range(-2,3):
			var q := p+Vector3(i*8,0,-20)
			if j==0:
				block(q+Vector3.UP*15.,Vector3(.5,16,.5),DARK)
				block(q+Vector3.UP*7.,Vector3(6,.4,2.),BRASS)
				stage._body("player_unit",q+Vector3.BACK,PI,1.,"Idle")
			elif j==1:
				for height in [0.,7.4]:
					stage._prop("garden",q+Vector3.UP*height)
					block(q+Vector3.UP*(height+3.),Vector3(6,.12,1.),ICE)
			else:
				for k in 9:
					block(q+Vector3.UP*(k*1.5+.75),Vector3(4,1.35,4),DARK)
					block(q+Vector3.UP*(k*1.5+1.45),Vector3(4.1,.12,4.1),ICE)
		for side in [-1,1]:
			var tag: Label3D = stage._sign(p+Vector3(side*24,12,0),"0%d   /   USV–04"%(j+1),"d6f8ef",1.8)
			tag.rotation.y = -side*PI*.5
		stage._light(p+Vector3.UP*9.,"89ffdd",9.,29.)
	# New laboratories in the unused bays south of the main concourse.
	for side in [-1,1]:
		for z in range(1,4):
			var cell := Vector2i(side*2,z)
			cells[0][cell] = true
			var p := Vector3(side*16,0,z*8)
			stage._prop("garden" if side<0 else "tank",p+Vector3(side*2,0,0))
			stage._body("player_unit",p+Vector3(-1,0,1.7),side*1.2,1.,"Idle")
			stage._light(p+Vector3.UP*5.,"b2ffe6",3.,10.)
	for office in world.OFFICES:
		sealed[office] = true
		sealed[office+Vector3i(0,0,-1)] = true
	for deck in [-1,0,1]:
		level = deck
		for c: Vector2i in cells[deck]:
			var key := Vector3i(c.x,deck,c.y)
			if ramps.has(key):
				var r: Array = ramps[key]
				var delta: Vector2i = r[1]-r[0]
				var yaw := atan2(delta.x,delta.y)
				var middle := Vector3(c.x*8,r[2]*5.,c.y*8)
				for h in [0.,9.]:
					block(middle+Vector3.UP*(h-.12),Vector3(8,.24,12.81),DARK,yaw,-atan2(10.*r[2],8.))
				for side in [-1,1]:
					block(middle+Vector3(side*3.93,4.,0).rotated(Vector3.UP,yaw),Vector3(.14,19.,8.),WHITE,yaw)
					block(middle+Vector3(side*2.,.04,0).rotated(Vector3.UP,yaw),Vector3(.14,.06,12.8),BRASS,yaw,-atan2(10.*r[2],8.))
				continue
			var p := Vector3(c.x*8,deck*10,c.y*8)
			var tall: bool = deck==0 and high.has(c)
			var h := 24. if tall else 9.
			block(p+Vector3.DOWN*.15,Vector3(8,.3,8),Color(.21,.28,.3))
			block(p+Vector3.UP*(h+.15),Vector3(8,.3,8),DARK)
			block(p+Vector3.UP*(h-.35),Vector3(8,.68,2.4),WHITE)
			for side in [-1,1]:
				block(p+Vector3(0,h-.72,side*.77),Vector3(6.8,.06,.22),ICE)
				block(p+Vector3(side*3.6,h-.5,0),Vector3(.44,1.,8.),DARK)
				if c.y==0 and deck==0:
					block(p+Vector3(0,.012,side*1.45),Vector3(8,.02,.085),TEAL)
			for d: Vector2i in DIRS:
				var n := c+d
				var v := Vector3(d.x,0,d.y)
				var yaw := atan2(v.x,v.z)
				var neighbor := Vector3i(n.x,deck,n.y)
				var open: bool = cells[deck].has(n) and not sealed.has(neighbor)
				if ramps.has(neighbor):
					var ramp: Array = ramps[neighbor]
					open = c==(ramp[0] if deck==0 else ramp[1])
				if open and (not tall or high.has(n)): continue
				var bottom := 9. if open else 0.
				var wall := p+v*3.94
				block(wall+Vector3.UP*((h+bottom)*.5),Vector3(8,h-bottom,.12),WHITE,yaw)
				if not open:
					for lift in range(4,int(h),5):
						block(wall-v*.12+Vector3.UP*lift,Vector3(8,.88,.22),DARK,yaw)
						for dx in [-2.5,0.,2.5]:
							block(wall+Vector3(dx,lift,-.24).rotated(Vector3.UP,yaw),Vector3(2.24,.55,.06),TEAL,yaw)
					block(wall-v*.08+Vector3.UP*1.35,Vector3(8,2.7,.15),DARK,yaw)
					block(wall-v*.17+Vector3.UP*2.4,Vector3(8,.16,.07),TEAL,yaw)
					block(wall-v*.19+Vector3.UP*.19,Vector3(7.4,.055,.08),ICE,yaw)
					if sealed.has(neighbor):
						block(wall-v*.25+Vector3.UP*2.,Vector3(3.,4.,.12),DARK,yaw)
						block(wall-v*.35+Vector3.UP*3.6,Vector3(2.4,.12,.07),BRASS,yaw)
				for side in [-1,1]:
					block(wall+Vector3(side*3.7,(bottom+h)*.5,-.21).rotated(Vector3.UP,yaw),Vector3(.44,h-bottom,.49),DARK,yaw)
	level = 0
	var box := BoxMesh.new()
	box.material = material
	for key in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = box
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i][0])
			mm.set_instance_custom_data(i,batches[key][i][1])
		var chunk := MultiMeshInstance3D.new()
		chunk.multimesh = mm
		chunk.visibility_range_end = 132.
		groups[key.y].add_child(chunk)
	batches.clear()
	show_level()

func show_level() -> void:
	for deck in groups: groups[deck].visible = deck==level

func travel(pos: Vector2,delta: Vector2,unlocked: bool) -> Vector2:
	blocked = false
	for step in [Vector2(delta.x,0),Vector2(0,delta.y)]:
		if step.is_zero_approx(): continue
		var proposed: Vector2 = pos+step
		var probe: Vector2 = proposed+step.normalized()*.48
		var cell := Vector2i((probe/8.).round())
		var key := Vector3i(cell.x,level,cell.y)
		if not cells[level].has(cell): continue
		if sealed.has(key) or (not unlocked and level==0 and probe.distance_to(Vector2(32,0))<3.):
			blocked = true
			continue
		if ramps.has(key):
			var r: Array = ramps[key]
			var axis := Vector2(r[1]-r[0]).normalized()
			var offset := probe-Vector2(cell)*8.
			if absf(offset.cross(axis))>3.45: continue
		pos = proposed
	var c := Vector2i((pos/8.).round())
	var k := Vector3i(c.x,level,c.y)
	if ramps.has(k):
		var r: Array = ramps[k]
		var axis := Vector2(r[1]-r[0]).normalized()
		var t := clampf(.5+(pos-Vector2(c)*8.).dot(axis)/8.,0.,1.)
		y = 10.*r[2]*t
		var deck: int = r[2] if t>.5 else 0
		if level!=deck:
			level = deck
			show_level()
	else: y = level*10.
	return pos
