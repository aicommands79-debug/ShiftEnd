extends RefCounted
## Shared by mesh creation, baked navigation, and the squad map.
const STEP := 6.0
const SIZE := 8.0
const NAV := {
	-1: "res://scenes/drains_navigation.res",
	0: "res://scenes/bunker_navigation.res",
	1: "res://scenes/gallery_navigation.res"
}

static func _line(cells: Array[Vector2i], a: Vector2i, b: Vector2i) -> void:
	var step := (b-a).sign()
	assert(a.x==b.x or a.y==b.y)
	var cell := a
	while true:
		if not cells.has(cell):
			cells.append(cell)
		if cell == b:
			return
		cell += step

# Each polyline starts on an existing bay. The ribs rejoin at offset junctions
# so the outer lanes can also be used to flank a hunter.
static func _trace(cells: Array[Vector2i], path: PackedVector2Array) -> void:
	for i in range(1,path.size()):
		_line(cells,Vector2i(path[i-1]),Vector2i(path[i]))

static func ballast(cells: Array[Vector2i]) -> void:
	_trace(cells,[Vector2(-8,-4),Vector2(-10,-4),Vector2(-10,-7),Vector2(-13,-7),
		Vector2(-13,-2),Vector2(-10,-2),Vector2(-10,2),Vector2(-8,2)])
	_trace(cells,[Vector2(-13,-2),Vector2(-13,1),Vector2(-12,1),Vector2(-12,5),
		Vector2(-10,5),Vector2(-10,7),Vector2(-8,7),Vector2(-8,4)])
	_trace(cells,[Vector2(-10,5),Vector2(-10,2)])
	_trace(cells,[Vector2(-10,-4),Vector2(-10,-2)])
	_trace(cells,[Vector2(-13,-5),Vector2(-12,-5)])
	_trace(cells,[Vector2(-12,3),Vector2(-14,3)])
	_trace(cells,[Vector2(8,4),Vector2(10,4),Vector2(10,6),Vector2(13,6),
		Vector2(13,1),Vector2(12,1),Vector2(12,-3),Vector2(10,-3),Vector2(10,-2),Vector2(8,-2)])
	_trace(cells,[Vector2(8,0),Vector2(10,0),Vector2(10,4)])
	_trace(cells,[Vector2(10,2),Vector2(11,2)])
	_trace(cells,[Vector2(13,4),Vector2(12,4)])
	_trace(cells,[Vector2(12,-3),Vector2(12,-6),Vector2(10,-6),Vector2(10,-8),Vector2(6,-8)])
	_trace(cells,[Vector2(10,-3),Vector2(10,-4),Vector2(8,-4)])

static func galleries() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in [-3,0,2,5]:
		_line(cells,Vector2i(-5,z),Vector2i(5,z))
	for x: int in [-5,0,5]:
		_line(cells,Vector2i(x,-3),Vector2i(x,5))
	_line(cells,Vector2i(-6,-2),Vector2i(0,-2))
	_line(cells,Vector2i(4,-2),Vector2i(6,-2))
	_line(cells,Vector2i(2,2),Vector2i(2,5))
	_line(cells,Vector2i(-3,0),Vector2i(-3,2))
	_trace(cells,[Vector2(-5,-3),Vector2(-5,-6),Vector2(-8,-6),Vector2(-8,-8),
		Vector2(-2,-8),Vector2(-2,-5),Vector2(1,-5),Vector2(1,-3)])
	_trace(cells,[Vector2(-8,-6),Vector2(-8,-1),Vector2(-10,-1),Vector2(-10,2),
		Vector2(-8,2),Vector2(-8,4),Vector2(-5,4)])
	_trace(cells,[Vector2(-8,-3),Vector2(-10,-3)])
	_trace(cells,[Vector2(-2,-7),Vector2(3,-7),Vector2(3,-5),Vector2(6,-5),Vector2(6,-2)])
	_trace(cells,[Vector2(5,2),Vector2(8,2),Vector2(8,-1),Vector2(10,-1),Vector2(10,5),Vector2(5,5)])
	return cells

static func drains() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in [-6,-4,6]:
		_line(cells,Vector2i(-5,z),Vector2i(5,z))
	for x: int in [-5,5]:
		_line(cells,Vector2i(x,-6),Vector2i(x,6))
	_line(cells,Vector2i(0,-4),Vector2i(0,6))
	_line(cells,Vector2i(-5,2),Vector2i(-2,2))
	_line(cells,Vector2i(-2,2),Vector2i(-2,3))
	_line(cells,Vector2i(-2,3),Vector2i(0,3))
	_line(cells,Vector2i(0,2),Vector2i(5,2))
	_line(cells,Vector2i(-5,-1),Vector2i(5,-1))
	_line(cells,Vector2i(-2,-6),Vector2i(-2,-4))
	_line(cells,Vector2i(3,2),Vector2i(3,6))
	# Aft Armory: a three-bay sealed vault opening off the southern pump crawl.
	for z: int in [-5,-4,-3]:
		_line(cells,Vector2i(6,z),Vector2i(8,z))
	# Emergency Surge Bay: three bays west of the flooded south corridor.
	for x: int in [-8,-7,-6]:
		for z: int in [5,6,7]:
			if not cells.has(Vector2i(x,z)):
				cells.append(Vector2i(x,z))
	_trace(cells,[Vector2(-5,-4),Vector2(-7,-4),Vector2(-7,-7),Vector2(-10,-7),
		Vector2(-10,-2),Vector2(-8,-2),Vector2(-8,1),Vector2(-10,1),Vector2(-10,6),Vector2(-8,6)])
	_trace(cells,[Vector2(-8,0),Vector2(-5,0)])
	_trace(cells,[Vector2(-10,3),Vector2(-7,3)])
	_trace(cells,[Vector2(5,0),Vector2(8,0),Vector2(8,3),Vector2(10,3),
		Vector2(10,6),Vector2(7,6),Vector2(7,8),Vector2(3,8),Vector2(3,6)])
	_trace(cells,[Vector2(8,0),Vector2(10,0),Vector2(10,-4),Vector2(8,-4)])
	_trace(cells,[Vector2(8,3),Vector2(7,3),Vector2(7,4)])
	return cells

static func inclines() -> Array[Dictionary]:
	# Each unused bay between a and b holds a continuous 10 m ramp.
	return [
		{"a":Vector3(-48,0,0),"b":Vector3(-48,6,-16)},
		{"a":Vector3(48,0,0),"b":Vector3(48,6,-16)},
		{"a":Vector3(8,0,-8),"b":Vector3(8,6,-24)},
		{"a":Vector3(0,0,32),"b":Vector3(16,6,32)},
		{"a":Vector3(-32,0,0),"b":Vector3(-32,-6,16)},
		{"a":Vector3(32,0,0),"b":Vector3(32,-6,16)},
		{"a":Vector3(-8,0,8),"b":Vector3(-8,-6,24)},
		{"a":Vector3(0,0,-48),"b":Vector3(0,-6,-32)}
	]

static func drops() -> Array[Dictionary]:
	return [
		{"pos":Vector3(-40,6,0),"requires":1},
		{"pos":Vector3(0,6,0),"requires":0},
		{"pos":Vector3(0,0,8),"requires":2},
		{"pos":Vector3(40,0,0),"requires":0}
	]
