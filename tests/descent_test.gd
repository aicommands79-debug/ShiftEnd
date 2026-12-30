extends SceneTree
const Run := preload("res://scripts/descent_run.gd")
const Deck := preload("res://scripts/descent_deck.gd")
var failures := 0
var app
var game
var shots := false
func _initialize():
	_run.call_deferred()
func check(value: bool,t: String):
	if not value:
		failures+=1
		push_error(t)
	else: print("PASS ",t)
func snap(id: String):
	if not shots: return
	for i in 4: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/p3_"+id+".png")
func _run():
	seed(73)
	shots=DisplayServer.get_name()!="headless"
	app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await snap("home")
	app.handle("echo")
	app.echo_game.start_campaign()
	app.echo_game.skip_clip()
	app.echo_game._end("launch","KALKIŞ","")
	for i in 3: await process_frame
	game=app.descent
	check(app.stage=="descent" and game.clip=="arrival","Kalkış to Part 3")
	game.set_process(false)
	game.film(4.)
	await snap("orbit")
	check(game.run.time==0.,"intro stops time")
	game.skip()
	game._process(.1)
	await snap("crew")
	game.pause()
	game._process(1.)
	check(game.run.time<1.,"pause stops time")
	game.back()
	var r=game.run
	var threats := [0,0,0,0]
	var preview := false
	while r.time<2400 and not r.lost:
		if game.clip!="":
			game.skip()
		if r.fault>0: r.keypad(r.code[r.index])
		for i in 4:
			if r.threat[i]>0:
				threats[i]+=1
				if i==0 and not preview:
					r.camera(i)
					game.draw_console()
					await snap("watch")
					r.camera(i)
					preview=true
				r.drive(i)
			elif r.guard[i]>0: r.drive(i)
		r.advance(.5)
		if r.phase=="backup": r.backup(.5)
		if int(r.time*2)%120==0: await process_frame
	print("Threats ",threats," power ",r.power," time ",r.time)
	check(r.phase=="duct" and not threats.has(0),"all four routes defended")
	game.skip()
	game._process(.1)
	await snap("duct")
	for j in 4:
		r.duct=(j+1)*11.
		game.use()
		game._process(.01)
	check(r.phase=="field","crawl to deck")
	await snap("field")
	for j in 3:
		game.deck.hero=game.deck.point(Deck.PORTS[j])
		for i in 3: game.use()
	check(r.loot==7,"three parts")
	game.deck.hero=game.deck.point(Deck.PORTS[3])
	for i in 4: game.use()
	check(game.clip=="" and r.mounted==3,"no early launch")
	r.time=2999.95
	game._process(.1)
	check(game.clip=="signal","radio at 50 minutes")
	game.skip()
	game.deck.hero=game.deck.point(Deck.PORTS[4])
	game.use()
	game.deck.hero=game.deck.point(Deck.PORTS[3])
	game.use()
	check(game.clip=="reveal","false friend revealed at lever")
	game.film(12.)
	await snap("copy")
	game.skip()
	game._process(9.1)
	check(game.panel=="lost","struggle kills player")
	game.resume_save()
	check(not r.friend and r.committed,"retry permits new decision")
	game.use()
	check(game.clip=="end","solo escape")
	game.film(31.)
	await snap("exit")
	game.skip()
	check(game.panel=="won","survivor")
	game.fresh()
	game.skip()
	r.time=359.99
	r.advance(.02)
	game.skip()
	r.power=0.
	r.advance(.1)
	check(r.blackout>0,"blackout window")
	game.use()
	check(r.phase=="backup","emergency escape")
	game.resume_save()
	r.threat[2]=.1
	r.advance(.2)
	check(r.lost,"breach kills")
	app._finish_descent()
	await process_frame
	app.handle("descent")
	check(app.descent.panel=="title","menu entry")
	app._finish_descent()
	app.menu.clear()
	for source in root.find_children("*","AudioStreamPlayer",true,false): source.stop()
	await create_timer(.6).timeout
	print("DESCENT DONE failures=",failures)
	quit(1 if failures else 0)
