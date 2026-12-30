extends SceneTree
## Desktop / mobile layout captures. Pass -- --echo-test [--touch] to isolate story saves.
const Session := preload("res://scripts/session.gd")
var app: Session
var game: Node3D
var count := 0
var prefix := "echo"

func _initialize() -> void:
	main.call_deferred()

func photo(label: String) -> void:
	for i in 5:
		await RenderingServer.frame_post_draw
	var output := "res://build/%s-%s.png" % [prefix,label]
	root.get_texture().get_image().save_png(output)
	print(output)
	count += 1

func place(pos: Vector3,point: Vector3) -> void:
	game.me.position = pos+Vector3.UP*.005
	var dir: Vector3 = point-game.me.camera.global_position
	game.me.rotation.y = atan2(-dir.x,-dir.z)
	game.me.camera.rotation.x = asin(dir.normalized().y)
	game._sense()

func main() -> void:
	if "--echo-test" not in OS.get_cmdline_user_args():
		quit(2)
		return
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	if app.menu.mobile: prefix = "touch-echo"
	await photo("home")
	app.handle("echo")
	game = app.echo_game
	await photo("title")
	game.choose("start")
	await photo("start")
	place(Vector3(.28,0,15.17),Vector3(1.45,1.52,13.73))
	await photo("face")
	game._control("use")
	await photo("talk")
	game.choose("promise")
	game.choose("close")
	game._control("map")
	await photo("map")
	game.choose("close")
	game.pause()
	await photo("pause")
	game.choose("close")
	place(Vector3(-.22,0,28.4),Vector3(-5,1.6,27.84))
	await photo("orbit")
	game._travel(2)
	game.choose("close")
	place(Vector3(-13.36,0,2.44),Vector3(-14.3,1.54,-3.0))
	await photo("lab")
	game.story.flags = {"tissue":true,"wave":true,"cem":true}
	game.story.interact("code")
	await photo("puzzle")
	game.choose("close")
	game._spawn("suret",Vector3(-14,0,-.4),2.)
	await photo("suret")
	game._travel(3)
	game.choose("close")
	place(Vector3(.64,0,-10.74),Vector3(.05,1.37,-16.32))
	game.story.flags = {"mirror":true,"voice":true,"breath":true,"truth":true,"ali":true}
	game.hud.task.text = game.story.goal()
	await photo("core")
	game.story.interact("core")
	await photo("final")
	game.choose("split")
	place(Vector3(0,0,-10.2),Vector3(0,1.53,-14))
	await photo("koro")
	game.story.interact("escape")
	await photo("end")
	game.choose("home")
	app._ambience.stop()
	await create_timer(.56).timeout
	print("Captured frames ",count)
	quit()



