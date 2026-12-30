extends Node3D
## Visual child for the Echo campaign. The gameplay parent owns steering and collision.
## +Z faces the viewer. All animation assets share the original -Z rig convention.

const KINDS := ["derya", "cem", "dinleyici", "suret", "koro"]
const Hunter := preload("res://scripts/ai/hunter.gd")
var moving := false
var talking := false
var _kind := ""
var _actor: Node3D
var _player: AnimationPlayer
var _clip: StringName

func setup(kind: String) -> void:
	if not kind in KINDS:
		push_error("Unknown Echo actor %s" % kind)
		return
	if is_instance_valid(_actor):
		_actor.queue_free()
	_kind = kind
	var scene := load("res://assets/models/echo_%s.glb" % kind) as PackedScene
	_actor = scene.instantiate() as Node3D
	add_child(_actor)
	_actor.rotation.y = PI
	if kind == "cem":
		_actor.scale = Vector3.ONE * 1.045
	for mesh: MeshInstance3D in _actor.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i).duplicate() as StandardMaterial3D
			mat.vertex_color_use_as_albedo = true
			Hunter.finish_skin(mat)
			if kind in ["derya", "cem"]:
				if mat.resource_name.contains("Composite"):
					mat.roughness = .74
					mat.normal_scale = .19
				if mat.emission_enabled:
					mat.emission_energy_multiplier = .49
			elif mat.resource_name.contains("Pharynx"):
				mat.emission_energy_multiplier = .37
			mesh.set_surface_override_material(i, mat)
	_player = _actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_clip = &""
	_process(0.0)
	_player.seek(randf() * _player.current_animation_length, true)

func _process(_delta: float) -> void:
	if _player == null:
		return
	var target: StringName = &"Walk" if moving else &"Idle"
	if talking and _player.has_animation(&"Talk"):
		target = &"Talk"
	if target == _clip:
		return
	_clip = target
	var speed := 1.0
	if moving and _kind == "dinleyici":
		speed = 1.32
	_player.get_animation(_clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(_clip, 0.14, speed)
