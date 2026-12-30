extends RefCounted
## The same rescue craft flies in the cutscene and stands in the hangar.
## The origin is the pad center, bow faces -Z. The belly clears the trap by 5.6 m.

const SHELL := "c9cebf"
const IRON := "38434b"
const RUBBER := "15212a"
const PAINT := "c75d32"
const CYAN := "82e3ee"

static func _finish(color: String, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.metallic = .35
	mat.roughness = .49
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = glow
	return mat

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _finish(color, glow)
	part.position = pos
	parent.add_child(part)
	return part

static func _box(parent: Node3D, pos: Vector3, extent: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	return _part(parent, mesh, pos, color, glow)

static func _drum(parent: Node3D, pos: Vector3, top: float, bottom: float, length: float, color: String, glow := 0.0) -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.radial_segments = 16
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = length
	return _part(parent, tube, pos, color, glow)

# A ring specifies z, x, y, half width and half height. Octagonal sections
# keep the silhouette hard-edged even at the shallow launch camera angle.
static func _loft(parent: Node3D, sections: Array, color: String, glow := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var last := PackedVector3Array()
	for row: Array in sections:
		var ring := PackedVector3Array()
		for p in [Vector2(-.68,1),Vector2(.68,1),Vector2(1,.55),Vector2(1,-.55),Vector2(.68,-1),Vector2(-.68,-1),Vector2(-1,-.55),Vector2(-1,.55)]:
			ring.append(Vector3(row[1]+p.x*row[3],row[2]+p.y*row[4],row[0]))
		for i in 8:
			var j := (i+1)%8
			if last.is_empty():
				st.add_vertex(ring[j])
				st.add_vertex(ring[i])
				st.add_vertex(Vector3(row[1],row[2],row[0]))
			else:
				for point in [last[i], last[j], ring[i], ring[i], last[j], ring[j]]:
					st.add_vertex(point)
		last = ring
	var end: Array = sections.back()
	for i in 8:
		st.add_vertex(last[i])
		st.add_vertex(last[(i+1)%8])
		st.add_vertex(Vector3(end[1],end[2],end[0]))
	st.generate_normals()
	st.index()
	_part(parent,st.commit(),Vector3.ZERO,color,glow)

static func build() -> Node3D:
	var ship := Node3D.new()
	ship.name = "RescueShuttle"
	_loft(ship,[[-7,0,6.63,.35,.24],[-6,0,6.73,1.29,.64],[-3.1,0,7.13,2.07,1.42],[-1.8,0,7.24,2.2,1.55],[4.5,0,7.24,2.2,1.55],[6.6,0,7.07,1.7,1.32]],SHELL)
	_loft(ship,[[-6.5,0,6.27,.92,.2],[-4,0,6.1,1.92,.38],[-1.5,0,6.05,2.22,.45],[4.58,0,6.05,2.22,.45],[6.66,0,6.28,1.68,.57]],IRON)
	_loft(ship,[[-5.92,0,7.15,1.18,.18],[-3.28,0,8.12,1.66,.57],[-2.1,0,8.28,1.48,.57]],RUBBER)
	_loft(ship,[[-5.43,0,7.46,1.22,.15],[-3.62,0,8.24,1.48,.29]],"27586b",.42)
	_box(ship,Vector3(0,8.08,-4.57),Vector3(.12,.1,2.44),IRON).rotation.x = -.47
	_box(ship,Vector3(0,7.36,6.7),Vector3(2.26,2.56,.23),IRON)
	_box(ship,Vector3(0,7.26,6.84),Vector3(1.94,2.21,.15),RUBBER)
	_box(ship,Vector3(0,8.19,6.93),Vector3(1.7,.1,.09),CYAN,2.5)
	_box(ship,Vector3(0,6.09,6.94),Vector3(2.1,.12,.36),PAINT)
	for side: float in [-1.0,1.0]:
		_loft(ship,[[-3.2,1.74*side,6.74,.23,.12],[.3,3.2*side,6.68,1.77,.35],[3.4,4.26*side,6.64,2.8,.34],[5.5,4.48*side,6.64,2.55,.18]],SHELL)
		_loft(ship,[[2.2,6.04*side,6.71,.12,.10],[3.4,6.53*side,6.64,.55,.38],[5.55,6.54*side,6.64,.53,.22]],PAINT)
		_loft(ship,[[.55,1.41*side,8.5,.17,.21],[4.5,1.41*side,9.68,.23,1.82],[6.27,1.41*side,9.55,.21,1.94]],IRON)
		_box(ship,Vector3(1.41*side,11.49,5.34),Vector3(.48,.14,1.86),PAINT)
		_box(ship,Vector3(6.99*side,6.73,4.21),Vector3(.2,.19,1.36),"ff633c" if side < 0 else CYAN,2.85)
		_box(ship,Vector3(2.21*side,7.6,1.5),Vector3(.08,.84,6.2),RUBBER)
		_box(ship,Vector3(2.21*side,8.16,1.5),Vector3(.1,.12,6.2),PAINT)
		for window in 6:
			_box(ship,Vector3(2.26*side,7.65,window*.9-.94),Vector3(.06,.41,.63),CYAN,.7)
		var x := 3.7*side
		_drum(ship,Vector3(x,7.10,2.06),.94,.81,6.7,IRON).rotation.x = PI*.5
		for z: float in [-1.19,-.42,3.65,5.32]:
			_drum(ship,Vector3(x,7.10,z),.965,.965,.28,PAINT if z < 0 else RUBBER).rotation.x = PI*.5
		_drum(ship,Vector3(x,7.10,-1.37),.81,.81,.1,RUBBER).rotation.x = PI*.5
		_drum(ship,Vector3(x,7.10,-1.45),.23,.23,.08,"ffde92",2.5).rotation.x = PI*.5
		_drum(ship,Vector3(x,7.10,5.82),.76,.92,.87,IRON).rotation.x = PI*.5
		_drum(ship,Vector3(x,7.10,6.27),.64,.62,.08,CYAN,1.4).rotation.x = PI*.5
		for z: float in [.04,4.05]:
			_drum(ship,Vector3(x,6.33,z),.58,.94,1.29,RUBBER)
			_drum(ship,Vector3(x,5.72,z),.97,.97,.17,IRON)
			_drum(ship,Vector3(x,5.63,z),.76,.76,.08,CYAN,2.2)
		if DisplayServer.get_name() == "headless": continue
		var serial := Label3D.new()
		serial.font = preload("res://ui/fonts/BarlowCondensed-SemiBold.ttf")
		serial.text = "S  /  04"
		serial.font_size = 72
		serial.pixel_size = .012
		serial.position = Vector3(1.65*side,9.42,5.06)
		serial.rotation.y = side*PI*.5
		serial.modulate = Color(SHELL)
		serial.outline_size = 0
		ship.add_child(serial)
	return ship
