extends SceneTree
## --headless --fixed-fps 30 --script tests/echo21_cinema_test.gd -- --cine-sets
## Use -- --cine-shots with a renderer for one frame per set and the takeoff.
const Cinema := preload("res://ui/echo21_cinematics.gd")
const Ship := preload("res://scripts/echo_shuttle.gd")
var failures := 0
var checked := 0
var finished := []
var renders := false
var output := "res://build/cine21/"

func _initialize() -> void:
	_run.call_deferred()

func _check(valid: bool, description: String) -> void:
	checked += 1
	if not valid:
		failures += 1
		push_error(description)

func _snapshot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(output+tag+".png")==OK,"Save "+tag)

func _run() -> void:
	renders = "--cine-shots" in OS.get_cmdline_user_args()
	if renders:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var shuttle := Ship.build()
	var bounds := AABB()
	for mesh: MeshInstance3D in shuttle.find_children("*","MeshInstance3D",true,false):
		var box := mesh.transform*mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	_check(bounds.position.y >= 5.5 and bounds.end.y <= 12.,"Hull clears boss and hangar")
	_check(bounds.size.x > 12. and bounds.size.x < 16.,"Wings in hangar")
	shuttle.free()
	var cine := Cinema.new()
	root.add_child(cine)
	cine.finished.connect(func(id: String): finished.append(id))
	_check(Cinema.CLIPS.size()>=17,"All story beats")
	_check(Cinema.SUBTITLES.launch.is_empty(),"No text in takeoff")
	_check(Cinema.CLIPS.launch.slate.is_empty(),"No slate in takeoff")
	for id: String in Cinema.CLIPS:
		var duration: float = Cinema.CLIPS[id].duration
		for cue: Array in Cinema.CLIP_AUDIO[id]:
			_check(cue[0] < duration and ResourceLoader.exists("res://assets/audio/%s.wav" % cue[1]),"Missing cue "+str(cue))
		var count := finished.size()
		cine.play(id)
		_check(cine.is_playing() and cine.visible,"Playback starts for "+id)
		if "--cine-sets" in OS.get_cmdline_user_args() or renders:
			_check(cine._stage and cine._stage.camera.current,"Active camera for "+id)
			 # Each set is sampled at a fixed time even when shader compilation runs slowly.
		cine.set_process(false)
		var samples := [duration*.5]
		if id=="launch": samples = [.94,2.85,4.85,6.12]
		if id=="ghost_sacrifice": samples = [1.64,3.39,4.7]
		var index := 0
		for sec: float in samples:
			cine._process(sec-cine._elapsed)
			_check(cine._fade.modulate.a < .9,"Visible shot "+id)
			if id=="launch":
				cine.skip()
				_check(cine.is_playing() and cine._subtitle.text.is_empty(),"No skip or caption in takeoff")
			if renders:
				for i in 5: await RenderingServer.frame_post_draw
				await _snapshot(id+str(index))
			index += 1
		cine._process(duration-cine._elapsed+.05)
		_check(finished.size()==count+1 and finished.back()==id,"Finished once "+id)
		_check(cine.visible==(id=="launch"),"End state "+id)
		_check(not cine.is_playing() and cine._players.is_empty(),"Playback stopped "+id)
		await process_frame
	if renders:
		await _snapshot("black")
		var pixels := root.get_texture().get_image()
		pixels.resize(1,1,Image.INTERPOLATE_LANCZOS)
		_check(pixels.get_pixel(0,0)==Color.BLACK,"Black screen at launch end")
	cine.play("distress")
	cine.skip()
	cine.skip()
	var id: String = await cine.finished
	_check(id=="distress" and not cine.visible,"Skip emits correct clip once")
	cine.queue_free()
	await process_frame
	print("ECHO21_CINEMA %d checks, %d failures" % [checked,failures])
	quit(1 if failures else 0)
