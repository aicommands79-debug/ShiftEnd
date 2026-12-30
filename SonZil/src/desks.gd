extends Node3D
## One opaque mesh per moving piece. Furniture-local UVs keep varnish and paint
## fixed to each object even when its gravity is switched off.

const FINISH := preload("res://desks_finish.gdshader")
const CONTACT := preload("res://desks_contact.gdshader")
const WOOD := 0
const PAINT := 1
const METAL := 2
const RULED := 3
const CLOTH := 4
const BULB := 5
const FRAME := Color("26514e")
const LEATHER := Color("50352a")
const SHOE := Color("202425")
const BRASS := Color("b4965c")
const STEEL := Color("b6b4a1")
const PAPER := Color("ddd3b4")
const BOOKS := [Color("344c66"),Color("813d32"),Color("59725f"),Color("c69550"),Color("371f23")]

var _rng := RandomNumberGenerator.new()
var _paint := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
var _groups: Array[Node3D] = []
var _tables: Array[Node3D] = []
var _chairs: Array[Node3D] = []
var _rests: Array[Transform3D] = []
var _spots: Array[Node3D] = []
var _contacts: Array[Node3D] = []
var _floating := false
var _clock := 0.0

# These arrays are consumed by _bake() and reused for the next mesh.
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _modes := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _offset := Vector2.ZERO
var _local := Transform3D.IDENTITY

func _point(p: Vector3,n: Vector3,uv: Vector2,color: Color,finish: int) -> void:
	_vertices.append(_local*p)
	_normals.append(_local.basis*n)
	_uvs.append(uv)
	_modes.append(Vector2(finish,0))
	_colors.append(color)

func _quad(a: int,b: int,c: int,d: int) -> void:
	_indices.append_array(PackedInt32Array([a,c,b,a,d,c]))

func _bake(parent: Node3D, shadow: bool = false) -> MeshInstance3D:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_TEX_UV] = _uvs
	data[Mesh.ARRAY_TEX_UV2] = _modes
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,_shade if shadow else _paint)
	var part := MeshInstance3D.new()
	parent.add_child(part)
	part.mesh = mesh
	if shadow:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vertices.clear()
	_normals.clear()
	_uvs.clear()
	_modes.clear()
	_colors.clear()
	_indices.clear()
	return part

# Most trim uses a simple box. For the exposed boards, wrap the edges
# in small facets with blended normals to catch the long light reflections.
func _box(center: Vector3, size: Vector3, color: Color, finish: int = CLOTH, radius: float = 0.) -> void:
	var half := size*.5
	var core := half - Vector3.ONE*radius
	var slices := 4 if radius > 0 else 2
	var offset := _offset + Vector2(center.x,center.y+center.z)
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for side: float in [-1.,1.]:
			var base := _vertices.size()
			for j in slices:
				for i in slices:
					var p := Vector3.ZERO
					p[axis] = half[axis]*side
					p[u] = (half[u] if i == 0 or i == slices-1 else core[u]) * (-1 if i < slices/2 else 1)
					p[v] = (half[v] if j == 0 or j == slices-1 else core[v]) * (-1 if j < slices/2 else 1) * side
					var n := Vector3.ZERO
					n[axis] = side
					if radius > 0:
						var inset := p.clamp(-core,core)
						n = (p-inset).normalized()
						p = inset + n * radius
					var uv := Vector2(p.x if axis != 0 else p.z,p.y if axis != 1 else p.z)
					_point(center+p,n,uv+offset,color,finish)
					if i > 0 and j > 0:
						var a := base+(j-1)*slices+i-1
						_quad(a,a+1,a+1+slices,a+slices)

# Capped metal tubing and fasteners. Optional radius taper for the lamp.
func _rod(a: Vector3, b: Vector3, r: float, color: Color, finish: int = PAINT, end_r: float = -1., segments: int = 8) -> void:
	if end_r < 0:
		end_r = r
	var t := (b-a).normalized()
	var u := t.cross(Vector3.RIGHT if absf(t.x) < .9 else Vector3.BACK).normalized()
	var v := t.cross(u)
	var h := a.distance_to(b)
	var base := _vertices.size()
	for i in segments+1:
		var phi := i*TAU/segments
		var radial := u*cos(phi)+v*sin(phi)
		var normal := (radial + t*((r-end_r)/h)).normalized()
		var p := a + radial*r
		var q := b + radial*end_r
		_point(p,normal,_offset+Vector2(phi*r,0),color,finish)
		_point(q,normal,_offset+Vector2(phi*r,h),color,finish)
		_point(p,-t,_offset+Vector2(p.x,p.z),color,finish)
		_point(q,t,_offset+Vector2(q.x,q.z),color,finish)
		var j := base+4*i
		if i > 0:
			_quad(j-4,j,j+1,j-3)
		if i >= 2 and i < segments:
			_indices.append_array(PackedInt32Array([base+2,j-2,j+2,base+3,j+3,j-1]))

func _occlusion(x: float,z: float,rx: float,rz: float,alpha: float) -> void:
	var start := _vertices.size()
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		var p := Vector3(x+(uv.x*2.-1.)*rx,.005,z+(1.-uv.y*2.)*rz)
		_point(p,Vector3.UP,uv,Color(0,0,0,alpha),0)
	_quad(start,start+1,start+2,start+3)

func _solid(parent: Node3D, center: Vector3,size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	parent.add_child(body)
	body.position = center

func _book(at: Vector3, angle: float, cover: Color, height: float = .026) -> void:
	var was := _local
	_local *= Transform3D(Basis(Vector3.UP,angle),at)
	_box(Vector3(0,.0015,0), Vector3(.176,.003,.244),cover)
	_box(Vector3(0,height*.5,0),Vector3(.169,height-.006,.237),PAPER)
	_box(Vector3(0,height-.0015,0),Vector3(.176,.003,.244),cover)
	_box(Vector3(-.087,height*.5,0),Vector3(.007,height,.244),cover.darkened(.2))
	_box(Vector3(.004,height+.0004,-.047),Vector3(.097,.0007,.052),PAPER)
	for line in 3:
		var width := .083 if line == 0 else _rng.randf_range(.02,.068)
		_box(Vector3(-.038+width*.5,height+.001,-.061+.012*line),Vector3(width,.0007,.003),SHOE)
	_local = was

func _notebook() -> void:
	_local = Transform3D(Basis(Vector3.UP,_rng.randf_range(-.35,.35)),Vector3(-.196,.77,.03))
	_box(Vector3(0,.004,0),Vector3(.347,.009,.231),Color("254053"))
	for s: float in [-1.,1.]:
		_box(Vector3(.085*s,.010,0),Vector3(.167,.006,.225),PAPER,RULED)
		_box(Vector3(.085*s-.06,.0133,0),Vector3(.001,.0005,.225),Color("bc7971"))
		for k in 6:
			var l := _rng.randf_range(.03,.115)
			_box(Vector3(.085*s-.057+l*.5,.0134,.014*k-.08),Vector3(l,.0006,.0018),Color("586472"))
	_rod(Vector3(-.124,.02,.107),Vector3(.039,.02,.054),.005,Color("b97c2f"),CLOTH)
	_rod(Vector3(.039,.02,.054),Vector3(.054,.02,.049),.005,PAPER,CLOTH,.0005)
	_local = Transform3D.IDENTITY

func _satchel(s: float) -> void:
	var skin := LEATHER.lightened(_rng.randf_range(.0,.12))
	_local = Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3(.602*s,.401,.02))
	# Shoulder sling loops over the side rail.
	for side: float in [-1.,1.]:
		_rod(Vector3(.151*side,.116,-.023),Vector3(.016*side,.292,-.073),.011,LEATHER,CLOTH)
		_box(Vector3(.151*side,.12,-.02),Vector3(.039,.033,.027),BRASS,METAL,.006)
	_box(Vector3.ZERO,Vector3(.36,.272,.122),skin.darkened(.25),CLOTH,.033)
	_box(Vector3(0,.072,.016),Vector3(.369,.147,.125),skin,CLOTH,.025)
	_box(Vector3(0,-.068,.065),Vector3(.31,.102,.039),skin,CLOTH,.014)
	_box(Vector3(0,.085,.079),Vector3(.08,.036,.005),Color("bfa985"))
	for side: float in [-1.,1.]:
		_box(Vector3(.102*side,.016,.081),Vector3(.029,.247,.013),LEATHER.darkened(.33))
		_box(Vector3(.102*side,-.043,.088),Vector3(.039,.046,.008),BRASS,METAL)
		_box(Vector3(.102*side,-.043,.093),Vector3(.026,.028,.004),LEATHER)
		_box(Vector3(.046*side,.163,0),Vector3(.014,.051,.022),LEATHER)
	_box(Vector3(0,.182,0),Vector3(.103,.017,.022),LEATHER)
	_local = Transform3D.IDENTITY

func _desk(index: int) -> void:
	var oak := Color("94613a").lightened(_rng.randf_range(.0,.115))
	_box(Vector3(0,.749,0),Vector3(1.148,.042,.595),oak,WOOD,.009)
	_box(Vector3(0,.703,0),Vector3(1.071,.052,.524),FRAME,PAINT,.006)
	_box(Vector3(0,.613,-.24),Vector3(1.015,.128,.019),oak.darkened(.18),WOOD,.005)
	_box(Vector3(0,.542,-.012),Vector3(1.018,.02,.459),oak.darkened(.32),WOOD,.005)
	# Pencil groove and inlaid studs.
	_box(Vector3(0,.7703,-.233),Vector3(.683,.0006,.014),oak.darkened(.53))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var foot := Vector3(.495*s,0,.221*t)
			_rod(foot,foot+Vector3.UP*.692,.021,FRAME)
			_rod(foot,foot+Vector3.UP*.043,.024,SHOE,CLOTH)
			_rod(foot+Vector3.UP*.769,foot+Vector3.UP*.771,.008,STEEL,METAL)
			_box(foot+Vector3.UP*.7709,Vector3(.011,.0006,.002),SHOE)
		_rod(Vector3(.495*s,.183,-.221),Vector3(.495*s,.183,.221),.016,FRAME)
	_rod(Vector3(-.495,.183,-.221),Vector3(.495,.183,-.221),.017,FRAME)
	# Small clusters of carved tally marks at different edges.
	for k in _rng.randi_range(1,4):
		var at := Vector3(_rng.randf_range(-.5,.38),.7706,_rng.randf_range(.17,.263))
		_local = Transform3D(Basis(Vector3.UP,_rng.randf_range(-.7,.7)),at)
		for i in _rng.randi_range(1,4):
			_box(Vector3(i*.01,0,0),Vector3(.0013,.0006,_rng.randf_range(.014,.035)),oak.darkened(.52))
	_local = Transform3D.IDENTITY
	if index in [0,5,11,7]:
		_notebook()
	elif index in [1,4,6,9]:
		_book(Vector3(-.197,.77,.04),-.26,BOOKS[index%5])
		if index in [1,9]:
			_book(Vector3(-.206,.796,.033),.18,BOOKS[(index+1)%5],.014)
	if index%3 != 1:
		_book(Vector3(.211,.552,.063),-.055,BOOKS[(index+3)%5])
	if index in [2,3,7,9]:
		_satchel(1. if index%2 else -1.)

func _chair(oak: Color) -> void:
	_box(Vector3(0,.444,0),Vector3(.435,.032,.416),oak,WOOD,.011)
	for side: float in [-1.,1.]:
		var x := side*.18
		_rod(Vector3(x,.408,-.166),Vector3(x,.408,.177),.017,FRAME)
		for d: float in [-1.,1.]:
			var foot := Vector3(x*1.135,0,.197*d)
			_rod(foot,Vector3(x,.414,.164*d),.0165,FRAME)
			_rod(foot,foot+Vector3.UP*.037,.019,SHOE,CLOTH)
			_rod(Vector3(x,.459,.158*d),Vector3(x,.461,.158*d),.006,STEEL,METAL)
		_rod(Vector3(x,.407,.164),Vector3(x,.846,.212),.017,FRAME)
		_rod(Vector3(x,.834,.211),Vector3(x,.854,.213),.018,SHOE,CLOTH)
		_rod(Vector3(x*1.08,.183,-.181),Vector3(x*1.08,.183,.181),.012,FRAME)
	_rod(Vector3(-.198,.211,.18),Vector3(.198,.211,.18),.012,FRAME)
	_local = Transform3D(Basis(Vector3.RIGHT,.111),Vector3(0,.758,.18))
	_box(Vector3.ZERO,Vector3(.456,.156,.026),oak,WOOD,.011)
	for s: float in [-1.,1.]:
		for h: float in [-1.,1.]:
			_rod(Vector3(s*.18,.048*h,-.016),Vector3(s*.18,.048*h,.044),.007,STEEL,METAL)
	_local = Transform3D.IDENTITY
