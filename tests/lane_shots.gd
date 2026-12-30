extends SceneTree
## godot --audio-driver Dummy --fixed-fps 60 --script res://tests/lane_shots.gd
## Uses the gameplay camera, flashlight, fog, and streamed area visibility.

const OUTPUT := "res://evidence/current/lanes/"

class EmptySquad:
	extends Node3D
	var actors: Array[Node3D] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var bunker := preload("res://scenes/bunker.tscn").instantiate()
	root.add_child(bunker)
	var actor := preload("res://scenes/operator.tscn").instantiate()
	var head := actor.get_node("Head") as Node3D
	var camera := head.get_node("Camera") as Camera3D
	actor.remove_child(head)
	actor.free()
	root.add_child(head)
	camera.current = true
	var empty := EmptySquad.new()
	root.add_child(empty)
	var fog := preload("res://scripts/atmosphere.gd").new()
	root.add_child(fog)
	fog.setup(bunker, empty)
	fog.set_performance(RenderingServer.get_current_rendering_method() == "mobile")
	var counts := {}
	var shots := [
		["gantry", Vector3(-104, 0, -20), Vector3(-104.5, 0.48, -30)],
		["condenser", Vector3(104, 0, 19), Vector3(103, .02, 27)],
		["pressure", Vector3(-80, -6, -20), Vector3(-80.25, -5.55, -30)],
		["hoist", Vector3(-45, 6, -64), Vector3(-53, 6.35, -64.8)],
		["bloom", Vector3(0, 0, 51), Vector3(1.6,.72,58)],
	]
	for part: MeshInstance3D in bunker.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh or not part.mesh.resource_path.contains("/lane_"):
			continue
		var key := part.mesh.resource_path.get_file().get_slice(".", 0)
		counts[key] = counts.get(key, 0)+1
		if key == "lane_intake" and counts[key] == 1:
			shots.append(["intake", part.position + part.basis * Vector3(1.7, 0, .55),
				part.position + part.basis * Vector3(0, .32, -3.3)])
	print("Passages ", counts)
	if counts.size() != 6:
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		quit()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for test: Array in shots:
		head.position = test[1] + Vector3.UP * 1.62
		head.look_at(test[2] + Vector3.UP * 1.62)
		bunker.update_zones(empty,camera)
		for frame in 16:
			await RenderingServer.frame_post_draw
		var path: String = OUTPUT + test[0] + ".png"
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("Capture failed " + path)
			quit(1)
			return
		print("Captured ", path)
	fog.queue_free()
	bunker.queue_free()
	empty.queue_free()
	head.queue_free()
	# Let the audio driver release positional lamp loops before shutdown.
	await create_timer(.26).timeout
	quit()
