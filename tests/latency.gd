extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var client := "--client" in OS.get_cmdline_user_args()
	if client:
		app.menu.host_ip = "127.0.0.1"
		app.menu.port = 17777
		app.handle("connect")
		while app.stage == "connecting":
			await process_frame
		if app.stage != "lobby":
			quit(1)
			return
		app.handle("ready")
	else:
		app.handle("host")
		app.handle("ready")
		while app.roster.size() < 2 or not app._can_start():
			await process_frame
		app.handle("start")
	while app.stage != "active":
		await process_frame
	var p = app.shift.me
	p.touch_enabled = true
	p.touch_run = true
	var peak := 0.0
	var jumps := 0
	var remote = app.squad.get_node("1")
	var remote_travel := 0.0
	var remote_peak := 0.0
	for i in 660:
		if app.stage != "active":
			quit(1)
			return
		var before: Vector3 = p.position
		var before_remote: Vector3 = remote.position
		p.touch_axis = Vector2(0, -1 if (i / 64) % 2 == 0 else 1) if i < 512 else Vector2.ZERO
		await physics_frame
		var step := before.distance_to(p.position)
		remote_travel += before_remote.distance_to(remote.position)
		remote_peak = maxf(remote_peak, before_remote.distance_to(remote.position))
		peak = maxf(peak, step)
		if step > .30:
			jumps += 1
	var error: float = p.position.distance_to(p.snapshot)
	print("peak_step=",peak," jumps=",jumps," final_error=",error," ack=",p.acknowledged," remote_travel=",remote_travel," remote_peak=",remote_peak)
	var failed: bool = client and (jumps > 0 or error > .25 or remote_travel < 10 or p.acknowledged < 500)
	if not client:
		await create_timer(1.2).timeout
	app.handle("leave")
	await create_timer(.25).timeout
	quit(int(failed))

