extends Node
## Editor-only integration harness. No testing commands are available to remote peers.
const Unit := preload("res://scripts/operator.gd")
const Shift := preload("res://scripts/shift.gd")
const Director := preload("res://scripts/brood.gd")
const Phase := Director.Phase
const Mode := Director.Mode
const Session := preload("res://scripts/session.gd")
var app: Session
var game: Shift
var args := OS.get_cmdline_user_args()
var server: bool
var size: int = 2
var shots: bool
var failures: int = 0
var role: String

func _ready() -> void:
	app = get_parent()
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL  "+label)
	else:
		print("PASS  ",label)

func wait_for(fn: Callable, timeout: float, label: String) -> bool:
	var end := Time.get_ticks_msec()+int(timeout*1000)
	var ok := false
	while Time.get_ticks_msec()<end:
		# Disconnect frees the squad. Don't evaluate captures from a lost shift.
		if not server and app.stage=="home" and label!="host leaves cleanly":
			break
		if fn.call():
			ok = true
			break
		await get_tree().process_frame
	check(ok,label)
	if not ok:
		_done()
	return ok

func delay(t: float) -> void:
	await get_tree().create_timer(t).timeout

func shot(id: String) -> void:
	if not shots:
		return
	for i: int in 5:
		await RenderingServer.frame_post_draw
	var folder := "res://evidence/" + ("mobile/" if args.has("--performance") else "shift/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	get_viewport().get_texture().get_image().save_png(folder+id+".png")

func _done() -> void:
	print(role," CHECKS COMPLETED failures=",failures)
	if app.stage!="home":
		app.handle("leave")
	app._ambience.stop()
	await delay(.24)
	get_tree().quit(0 if failures==0 else 1)

func run() -> void:
	shots = args.has("--shots")
	server = not args.has("--client")
	size = 4 if args.has("--four") else 2
	role = "HOST" if server else "CLIENT"
	if args.has("--solo"):
		role = "SOLO"
		size = 1
		app.handle("solo")
	elif server:
		app.menu.nick = "Ripley"
		app.menu.shade = 0
		app.handle("host")
		app.handle("ready")
		if not await wait_for(func() -> bool: return app.roster.size()==size and app._can_start(),25,"roster ready"):
			return
		await shot("lobby")
		app.handle("start")
	else:
		app.menu.nick = "Echo"
		app.menu.shade = 1
		app.menu.host_ip = "127.0.0.1"
		app.menu.port = 7777
		app.handle("connect")
		if not await wait_for(func() -> bool: return app.stage=="lobby",15,"joined ENet lobby"):
			return
		app.handle("ready")
	if not await wait_for(func() -> bool: return app.stage=="active",25,"launched"):
		return
	game = app.shift
	check(app.squad.get_child_count()==size and is_instance_valid(game.me),"local and remote spawns")
	await delay(.45)
	if size>1:
		if server:
			for u: Unit in app.squad.get_children():
				game.catch_operator(u.pid)
		if not await wait_for(func() -> bool: return app.stage=="result",8,"network all-down"):
			return
		if server:
			await delay(.65)
			app.handle("retry")
		if not await wait_for(func() -> bool: return app.stage=="active",12,"all peers resume retry"):
			return
		game = app.shift
		await delay(.4)
		check(game.me.hp_state==0 and app.squad.get_child_count()==size,"roster survives retry")
	if args.has("--opening"):
		await opening()
		return
	if args.has("--tour"):
		await tour()
		return
	if not server:
		await client()
		return
	if not await wait_for(func() -> bool: return not game.locked and game.elapsed>.5 and game.hunters.ticks>0,12,"opening finished"):
		return
	game.memories.cooldown=999.
	await host()

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


# Independent smoke pass. Follow only the route exposed on the HUD, with no
# position overrides, grace, artificial spawns, pickups or disabled damage.
func opening() -> void:
	var p := game.me
	var b := game.brood
	b._rng.seed = 913
	var flashes := 0
	for station in [18,27,28]:
		var initial := b.phase
		var end := game.elapsed+36.0
		while game.active and b.phase==initial and game.elapsed<end:
			if game.target==station:
				_key(KEY_W,false)
				_key(KEY_E,true)
				_key(KEY_E,false)
				await delay(.3)
				break
			var danger: Director.Actor
			if p.flash_cd<=0.0:
				for bug in b.pack:
					if bug.state==Mode.CHASE and bug.position.distance_to(p.position)<8 and game._clear(p.eye_pos(),bug.eye()):
						danger = bug
						break
			if danger:
				_key(KEY_W,false)
				await aim_at(danger.eye())
				_key(KEY_SPACE,true)
				_key(KEY_SPACE,false)
				await delay(.12)
				if danger.state==Mode.STUNNED:
					flashes += 1
				continue
			var goal: Vector3 = game.items[station].use
			if game.guide!=Vector3.INF and goal.distance_to(p.eye_pos())>3.4:
				goal = game.guide
			var ray := goal - p.eye_pos()
			p._aim = Vector2(atan2(-ray.x,-ray.z),clampf(asin(ray.normalized().y),-.42,.42))
			_key(KEY_W,true)
			await delay(.08)
		_key(KEY_W,false)
		print("WALK t=",snappedf(game.elapsed,.1)," at=",p.position," guide=",game.guide," flashes=",flashes)
		check(b.phase==initial+1 and p.hp_state==0,"walked alive to station %d" % station)
		if b.phase==initial:
			break
	check(p.weapon==0 and flashes>0,"survived opening with flashlight and found riveter")
	print("Opening scares: ",game.startle.fired)
	_done()


func tour() -> void:
	await shot("hub")
	game.me._aim = Vector2(PI/2, -0.08)
	await delay(.3)
	await shot("corridor")
	game.me.lit = false
	await delay(.25)
	await shot("unlit")
	game.me.lit = true
	if args.has("--light-only"):
		_done()
		return
	for i: int in [0,2,5,14,16,18,23,24]:
		stand(i)
		await delay(.25)
		await shot("station_%d"%i)
	# Frame Aft Armory and Surge Bay approaches + new creatures + 14s emergency surge.
	var p := game.me
	for u: Unit in app.squad.get_children():
		u.grace = 120.0
	p.position = Vector3(40.2, -5.97, -32.0)
	p._aim = Vector2(-PI * 0.5, -0.05)
	await delay(.28)
	await shot("armory")
	p.position = Vector3(-40.2, -5.97, 48.0)
	p._aim = Vector2(PI * 0.5, -0.05)
	await delay(.28)
	await shot("surge_bay")
	# Capture active Brute in Surge Bay before and during the 14s light surge.
	var brute := game.hunters.actors[6]
	p.position = brute.floor_position() + Vector3(5.2, 0.03, 0.0)
	var look := brute.floor_position() + Vector3.UP * 1.1 - (p.position + Vector3.UP * 1.62)
	p._aim = Vector2(atan2(-look.x, -look.z), asin(look.normalized().y))
	await delay(.25)
	await shot("brute_dark")
	game._begin_surge("TEST")
	await delay(.45)
	await shot("brute_surge")
	p.position = Vector3(39.0, -5.97, -32.0)
	p._aim = Vector2(-PI * 0.5, -0.04)
	await delay(.3)
	await shot("armory_surge")
	# Equip Arc Cutter for viewmodel check against a Hull Crawler.
	p.has_cutter = true
	p.weapon = 1
	var crawler := game.hunters.actors[4]
	p.position = crawler.floor_position() + Vector3(3.4, 0.03, 0.0)
	var clook := crawler.floor_position() + Vector3.UP * 0.65 - (p.position + Vector3.UP * 1.62)
	p._aim = Vector2(atan2(-clook.x, -clook.z), asin(clook.normalized().y))
	await delay(.25)
	await shot("crawler_cutter")
	p.weapon = 0
	p.position = Vector3(0, 0.03, 5.2)
	p._aim = Vector2(0.0, -0.04)
	await delay(.4)
	await shot("hub_surge")
	game._end_surge()
	await delay(.25)
	stand(18)
	await delay(.25)
	for i: int in 4:
		game._feed(i)
		await delay(.15)
		await shot("camera_%d"%i)
	game.close_feed()
	await measure()
	_done()

func measure() -> void:
	await delay(.65)
	print("Display vsync=",DisplayServer.window_get_vsync_mode()," engine_limit=",Engine.max_fps," screen_hz=",DisplayServer.screen_get_refresh_rate())
	var start := Time.get_ticks_usec()
	var delta: Array[float] = []
	var last := start
	while last-start < 3500000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		delta.append((now-last)/1000.)
		last = now
	delta.sort()
	print("RENDER frames=",delta.size()," average_fps=",snappedf(delta.size()*1e6/(last-start),.1)," frame_ms_95=",delta[int(.95*delta.size())]," frame_ms_99=",delta[int(.99*delta.size())]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," physics_hz=",Engine.physics_ticks_per_second," physics_ms=",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)

func stand(i: int) -> void:
	var d: Dictionary = game.items[i]
	var p := game.me
	var target: Vector3 = d.use
	var at := target+Vector3.BACK.rotated(Vector3.UP,d.yaw)*1.55
	if i in [0,3,5,10]:
		at = target+Vector3.FORWARD*1.55
	if i in [2, 23]:
		at = target+Vector3.LEFT*1.55
	at.y = d.pos.y + .025
	p.position = at
	p.velocity = Vector3.ZERO
	var ray := target-at-Vector3.UP*1.62
	p._aim = Vector2(atan2(-ray.x,-ray.z),asin(ray.normalized().y))

func host() -> void:
	var own := game.me
	if size>1:
		if not await wait_for(func() -> bool:
			for u: Unit in app.squad.get_children():
				if u!=own and u.position.z>=game.world.spawns[u.get_index()].z-.18:
					return false
			return true,8,"host receives client movement"):
			return
		if not await wait_for(func() -> bool:
			for u: Unit in app.squad.get_children():
				if u!=own and u.lit:
					return false
			return true,10,"client flashlight replicated on host"):
			return
		game.command("light")
		await delay(.55)
		check(not own.lit,"host flashlight toggled")
		await shot("co_op")
		if shots:
			await measure()
		var friend := app.squad.get_child(1) as Unit
		if own.position.distance_to(friend.position)>2.4:
			own.position = friend.position + Vector3.LEFT*1.45
		game.catch_operator(friend.pid)
		await delay(.32)
		check(friend.hp_state==1 and friend.bleed>24,"25-second downed state")
		await hold_for(2.85)
		check(friend.hp_state==0 and friend.health==50,"co-op revive with 50 HP")
	else:
		game.command("light")
		await delay(.14)
		check(not own.lit,"solo lamp toggle")
	check(game.hunters.ticks>0,"host AI decisions")
	if size>1:
		check(game.hunters.actors[0].floor_position().distance_to(game.world.nests[0])>.3,"hunter navigates bunker")
	# Host positions the fixture next to each objective. Normal ray checks, RPCs,
	# timers, and keyboard input drive the interactions. AI has a separate suite.
	for u: Unit in app.squad.get_children():
		u.grace=300.
	var b := game.brood
	check(own.weapon==-1 and own.ammo==0 and own.chitin==0 and own.echo_ammo==0,"start empty-handed")
	game.command("weapon_0")
	await delay(.16)
	stand(23)
	await delay(.2)
	game.command("use")
	check(own.weapon==-1 and not own.has_cutter,"no early weapon via pickup or swap")
	stand(18)
	await delay(.2)
	game.command("use")
	check(b.phase==Phase.PUMP and game.feed<0,"first E plays bridge recorder")
	await delay(.15)
	game.command("use")
	check(game.feed==0,"terminal CCTV")
	game.close_feed()
	game.command("light")
	stand(27)
	await delay(.35)
	check(game.target==27,"pump in reach")
	await shot("relay")
	game.command("use")
	check(b.phase==Phase.LOCKER,"relay enables locker")
	await delay(.18)
	stand(28)
	await delay(.3)
	await shot("locker")
	check(game.target==28,"locker in reach")
	if not await wait_for(func() -> bool: return b.pack.any(func(x): return x.visible),4,"first natural skitter"):
		return
	check(b.pack[0]._core!=null and b.boss._core!=null,"animated models have glowing cores")
	game.command("use")
	check(b.phase==Phase.HUNT and own.weapon==0 and own.ammo==12,"rescue locker equips team")
	b._wave_in = 500
	for bug in b.pack:
		bug.transition(Mode.DORMANT)
	stand(29)
	await delay(.24)
	game.command("use")
	check(b.phase==Phase.HUNT and not game.world._seal_link.enabled,"sealed without key and power")
	stand(6)
	await delay(.25)
	game.command("use")
	await delay(.14)
	check(own.cells==2,"battery cache")
	own.charge = 5
	game.command("cell")
	check(own.cells==1 and own.charge>99,"swap battery")
	await delay(.14)
	var before_drop := game.items.size()
	game.command("drop")
	check(own.cells==0 and game.items.size()==before_drop+1,"drop battery")
	# New weapon, ammo, light surge, and combat contracts.
	stand(22)
	await delay(.22)
	check(game.target==22,"ammo box in reach")
	game.command("use")
	await delay(.14)
	check(own.ammo==24,"ammo box adds 12")
	stand(23)
	await delay(.22)
	check(game.target==23,"arc cutter in reach")
	game.command("use")
	await delay(.16)
	check(own.has_cutter and game.has_cutter_squad and own.weapon==1,"arc cutter unlocked and equipped")
	game.command("weapon_0")
	await delay(.12)
	check(own.weapon==0,"swap to rivet gun")
	game.command("weapon_1")
	await delay(.12)
	check(own.weapon==1,"swap to arc cutter")
	stand(24)
	await delay(.22)
	check(game.target==24,"light surge capacitor in reach")
	game.command("use")
	await delay(.16)
	check(game.surge_state==1,"light surge ready")
	game.command("surge")
	await delay(.18)
	check(game.surge_state==2 and game.world.surge and game.surge_left>13.0 and game.surge_left<=14.0,"14s all-lights surge activated")
	# Verify single-use behavior by completing the surge timer and retrying.
	game.surge_left = 0.05
	await delay(.25)
	check(game.surge_state==3 and not game.world.surge,"light surge expired and lights restored")
	game.command("surge")
	await delay(.14)
	check(game.surge_state==3 and not game.world.surge,"light surge is strictly single-use")
	# Shoot both Hull Crawlers and the Rust Brute to verify weapon combat & contracts.
	for breed: int in [4, 5, 6]:
		var foe := game.hunters.actors[breed]
		var ammo_need := 10
		if own.ammo < ammo_need:
			own.ammo = 36
		var is_brute := breed == 6
		if is_brute:
			own.weapon = 1
		else:
			own.weapon = 0
		var guard := 0
		while foe.state != 6 and guard < 12:
			guard += 1
			var target_pt := foe.floor_position() + Vector3.UP * (1.15 if is_brute else 0.72)
			var chosen := foe.floor_position() + Vector3(0.0, 0.03, 3.0)
			for off: Vector3 in [Vector3(0,0,3.0), Vector3(0,0,-3.0), Vector3(3.0,0,0), Vector3(-3.0,0,0), Vector3(0,0,1.8), Vector3(1.8,0,0)]:
				var cand := foe.floor_position() + Vector3(off.x, 0.03, off.z)
				if game._clear(cand + Vector3.UP * 1.62, target_pt):
					chosen = cand
					break
			own.position = chosen
			var delta := target_pt - (own.position + Vector3.UP * 1.62)
			own._aim = Vector2(atan2(-delta.x, -delta.z), asin(delta.normalized().y))
			await delay(.06)
			game.command("fire")
			await delay(.72 if is_brute else .46)
		check(foe.state == 6, "weapon eliminated breed %d" % breed)
	check(game.crawler_kills == 2 and game.brute_kills == 1 and game.contracts_done() == 4, "all 4 ship contracts completed")
	await hunt()
	for i: int in 6:
		stand(i)
		await delay(.19)
		check(game.target==i,"fuse available %d" % i)
		game.command("use")
	check(game.fuses==6 and game.bank==6,"all fuses collected")
	stand(17)
	await delay(.23)
	check(game.target==17,"G4 in reach")
	game.command("use")
	await delay(.16)
	check(game.installed[3]==0,"G4 waits for breaker")
	stand(21)
	await delay(.23)
	check(game.target==21,"breaker in reach")
	game.command("use")
	await delay(.18)
	check((game.world.systems & 2)==0,"breaker waits for valve")
	stand(20)
	await delay(.23)
	check(game.target==20,"valve in reach")
	game.command("use")
	await delay(.18)
	check((game.world.systems & 1)==1,"valve V1 opened")
	stand(21)
	await delay(.23)
	game.command("use")
	await delay(.18)
	check((game.world.systems & 2)==2,"breaker B1 closed")
	for g: int in 4:
		stand(14+g)
		await delay(.23)
		for j in 12:
			if game.target==14+g and game.depth.prompt(own)=="": break
			var point: Vector3=game.items[14+g].use
			var spot: Vector3=point+Vector3.BACK.rotated(Vector3.UP,j*PI/6)*1.4
			spot.y=game.items[14+g].pos.y+.025
			own.position=spot
			own.velocity=Vector3.ZERO
			await aim_at(point)
			await delay(.12)
		check(game.find_target(own)==14+g,"generator in reach %d" % g)
		for f: int in game.NEED[g]:
			game.command("use")
			await delay(.13)
		await hold_for(3.42)
		check(game.power==g+1,"generator stage %d" % (g+1))
	check(game.bank==0 and game.hunters.power==4,"power and inventory synchronized")
	stand(19)
	await delay(.4)
	check(game.extraction==0 and not b.exit_ready(),"all generators alone cannot unlock extraction")
	await shot("online")
	if size>1 and not args.has("--regroup"):
		if not await wait_for(func() -> bool: return app.squad.get_child_count()==1,9,"remote leaves without resetting shift"):
			return
		check(b.pieces==3,"shared key retained after disconnect")
	var m = game.memories
	m.cooldown = 65.
	m.interval = 65.
	await delay(.5)
	check(m.cooldown<65. and m.cooldown>61.,"automatic relay timer runs at triple rate")
	var before_hide: float = m.cooldown
	own.shelter = 0
	m.tick(.01)
	check(m.cooldown==before_hide and m.blocked_by==1,"relay explains hidden teammate")
	own.shelter = -1
	m.tick(.01)
	check(m.blocked_by==0,"relay resumes without input")
	for i in 8:
		m.cooldown=0.
		await delay(.25)
		print("Memory ",m.scene)
		while m.busy:
			if m.scene==m.PAST:
				m.pos=m._dest()
				m._investigate(m.pos,m.discovered)
			elif m.scene==m.KEYS and m.safe_input<=0 and m.escape<0:
				m._press(m.TONES[m.progress])
			await delay(.4)
		if m.complete: break
	check(m.complete,"archive complete")
	m.cooldown=999.
	var d = game.depth
	for i in 12:
		if d.forged and not d.inside: break
		var dest = d.goal(own)
		if not dest.is_finite(): break
		own.position=dest+Vector3.UP*.05
		own.velocity=Vector3.ZERO
		print(d.objective()," ",d.interact(own))
		await delay(.25)
		while d._time_left>0: await delay(.2)
	check(d.forged and not d.inside,"D21 forged and returned")
	if not await finale():
		return
	if args.has("--regroup"):
		stand(19)
		await delay(.32)
		check(game.extraction==0.0,"exit waits for all operators")
		var offset := -1.4
		for u: Unit in app.squad.get_children():
			if u!=own:
				u.position = Vector3(offset,.02,-8.1)
				offset+=1.4
	check(app.stage=="active" and game.power==4,"progress retained")
	stand(19)
	if not await wait_for(func() -> bool: return app.stage=="echo",20,"extraction completed"):
		return
	check(app.echo_game!=null and app.echo_game.story.stage==1,"automatic handoff to Yanki")
	await shot("extracted")
	app._finish_echo()
	await delay(.3)
	check(app.stage=="home","return from campaign")
	if size>1:
		_done()
		return
	app.handle("solo")
	if not await wait_for(func() -> bool: return app.stage=="active" and app.shift.elapsed>.5,15,"new shift"):
		return
	game = app.shift
	check(app.stage=="active" and game.power==0 and game.fuses==0,"fresh attempt")
	check(game.brood.phase==Phase.LOG and game.brood.pieces==0 and game.me.echo_ammo==0 and game.me.weapon==-1,"retry clears weapons, loot, quarantine and story")
	game.catch_operator(1)
	await delay(.19)
	check(app.stage=="result" and app.menu.page=="result","all down ends shift")
	app.handle("retry")
	if not await wait_for(func() -> bool: return app.stage=="active" and not app.shift.locked and app.shift.elapsed>.5,15,"retry after wipe"):
		return
	game = app.shift
	game.checkpoint = true
	game.brood._stage(Phase.OPEN)
	game.brood._stage(Phase.DUEL)
	game.catch_operator(game.me.pid)
	# No teammate remains here. The server advances an all-down squad to the
	# checkpoint on its next tick, so inspect the downed state synchronously.
	check(game.me.hp_state==1 and game.me.bleed==25.0,"boss death enters bleedout")
	if not await wait_for(func() -> bool: return app.stage=="active" and game.me.hp_state==0 and game.me.health==100 and game.me.position.distance_to(game._checkpoint_spawn)<3.0,5,"boss checkpoint respawn"):
		return
	check(game.brood.phase==Phase.DUEL and game.checkpoint,"boss checkpoint keeps phase")
	game.active=false
	app.handle("leave")
	await delay(.16)
	check(app.stage=="home" and app.squad.get_child_count()==0,"clean menu return")
	_done()

func aim_at(point: Vector3) -> void:
	var ray := point-game.me.eye_pos()
	game.me._aim = Vector2(atan2(-ray.x,-ray.z),asin(ray.normalized().y))
	await delay(.055)


func hunt() -> void:
	var b := game.brood
	var p := game.me
	var target := b.pack[0]
	b._rng.seed = 174
	p.weapon = 0
	p.ammo = 36
	# Isolate the last-hit fixture in the still-sealed tank. Other hunters in
	# the busy bridge can intercept a shot before it reaches the test skitter.
	var next_wave := b._wave_in
	b._wave_in = 60.
	p.position = Vector3(0,.02,89.)
	await delay(.25)
	var nest := Vector3(0,.02,84.4)
	b._wake(target,nest,p.position)
	await aim_at(target.eye())
	await shot("skitter")
	game.command("flash")
	game.command("slot2")
	check(target.state==Mode.STUNNED and target.hp==1 and p.flash_cd>0,"pulse stuns without a kill")
	var checked_dry := false
	var checked_reset := false
	var valid := true
	for i in 28:
		var old := b.pieces
		var dry := b.dry
		var prev := p.chitin
		if i>0:
			b._wake(target,nest,p.position)
		await aim_at(target.eye())
		game.command("fire")
		# Host damage is synchronous. A wave can reuse the dead actor during cooldown.
		if target.state!=Mode.DEAD or p.chitin!=prev+1:
			print("Shot ",i," state=",target.state," chitin=",prev,"/",p.chitin," kills=",b.swarm_kills)
			valid = false
		if b.pieces>old:
			checked_reset = b.dry==0
		elif old<3 and b.dry==dry+1:
			checked_dry = true
		await delay(.45)
		if b.pieces==3 and p.chitin>=4:
			break
	b._wave_in = next_wave
	check(valid and p.chitin==b.swarm_kills,"one material per last hit")
	check(checked_reset and checked_dry and b.pieces==3,"failed rolls boost chance and each fragment resets it")
	print("SEAL TEST kills=",b.swarm_kills," pieces=",b.pieces)
	check(b.phase==Phase.HUNT and not b.exit_ready(),"key alone cannot unlock extraction")
	await shot("seals")
	if size==4:
		var client := app.squad.get_child(1) as Unit
		var baseline := p.chitin
		await delay(.4)
		b._wake(b.pack[2],Vector3(.95,.02,-1.4),client.position)
		b._stun(b.pack[2],9.5)
		if not await wait_for(func() -> bool: return client.chitin==1,9,"client earns material with own last hit"):
			return
		check(p.chitin==baseline and b.pieces==3,"client kill cannot credit host or overflow shared key")


func finale() -> bool:
	var b := game.brood
	var p := game.me
	var boss := b.boss
	stand(29)
	await delay(.32)
	await shot("quarantine")
	game.command("use")
	check(b.phase==Phase.OPEN and game.world._seal_link.enabled,"three seals assembled at quarantine")
	await delay(1.17)
	p.position = Vector3(0,.02,72)
	p._aim = Vector2(PI,.04)
	await delay(.22)
	if not await wait_for(func() -> bool: return b.phase==Phase.DUEL,8,"entering tank wakes boss"):
		return false
	b._wave_in = 300
	await aim_at(boss.eye())
	game.command("fire")
	check(p.deep and boss.hp<boss.max_hp and boss.damage_floor>0,"D21 equipped")
	await delay(.5)
	await shot("matriarch")
	for i in 8:
		if b.phase!=Phase.DUEL:
			break
		await aim_at(boss.eye())
		game.command("fire")
		await delay(.72)
	if not await wait_for(func() -> bool: return b.phase==Phase.PURSUIT,1,"D21 breaks armor and starts chase"):
		return false
	check(boss.hp>0 and boss.damage_floor>0,"cannot skip pursuit")
	b._wave_in=300
	await delay(4.)
	p.position = Vector3(.1,.02,58)
	p._aim = Vector2(PI,0)
	if not await wait_for(func() -> bool: return boss.state==Mode.DORMANT,10,"duct ambush signalled"):
		return false
	await shot("pursuit")
	await delay(1.4)
	check(boss.visible and boss.position.distance_to(p.position)<18,"boss flanks fleeing player")
	stand(27)
	if not await wait_for(func() -> bool: return b.in_pulse_range(),13,"boss drawn close to relay"):
		return false
	await delay(.26)
	game.command("use")
	check(b.phase==Phase.DEFEND,"pulse defense started")
	await delay(.56)
	check(b.pack.any(func(x): return x.visible),"transmitter attracts a live wave")
	# Isolate one attacker at the transmitter to exercise both pause and resume.
	b._wave_in=300
	for bug in b.pack:
		bug.transition(Mode.DORMANT)
	var jammer := b.pack[0]
	b._wake(jammer,game.world.RELAY+Vector3(-1.0,.03,.5),p.position)
	jammer.transition(Mode.CHASE)
	await aim_at(jammer.eye())
	var charge := b.charge
	await delay(.16)
	check(b.jammed and b.charge==charge,"swarm stops charging")
	game.command("flash")
	game.command("slot2")
	await delay(.22)
	check(not b.jammed and b.charge>charge,"flash clears jam")
	game.command("fire")
	await delay(.6)
	check(jammer.state==Mode.DEAD,"defender clears the attacker")
	p.position = Vector3(-1.8,.02,26.9)
	await aim_at(game.world.RELAY + Vector3.UP*1.33)
	await delay(.38)
	await shot("defense")
	if not await wait_for(func() -> bool: return b.phase==Phase.LAST,19,"full 16s pulse exposes core"):
		return false
	check(boss.damage_floor==0 and boss.state==Mode.STUNNED,"final damage enabled")
	b._wave_in = 300
	await delay(.53)
	await aim_at(boss.eye())
	check(p.position.distance_to(boss.position)>1.9,"stagger keeps the boss out of the player's camera")
	await shot("exposed")
	for i in 18:
		if b.exit_ready():
			break
		await aim_at(boss.eye())
		game.command("fire")
		await delay(.72)
	if not await wait_for(func() -> bool: return b.exit_ready(),1,"mandatory kill opens airlock"):
		return false
	check(boss.state==Mode.DEAD and b.charge>=Director.CHARGE_TIME,"boss dead after discharge")
	if shots:
		_key(KEY_TAB,true)
		await shot("logbook")
		_key(KEY_TAB,false)
	return true


func hold_for(seconds: float) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await delay(seconds)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await delay(.08)

func client() -> void:
	var initial_z: float = game.me.snapshot.z
	_key(KEY_W,true)
	if not await wait_for(func() -> bool: return game.me.snapshot.z < initial_z-.22,6,"forward movement acknowledged by host"):
		_key(KEY_W,false)
		return
	_key(KEY_W,false)
	await delay(.14)
	game.command("light")
	var remote := app.squad.get_node("1") as Unit
	if not await wait_for(func() -> bool: return not remote.lit and not game.me.lit,10,"both lights synchronized"):
		return
	check(game.hunters.received>0,"AI network snapshots")
	if size==2 and not await wait_for(func() -> bool: return game.me.hp_state==0 and game.me.health==50,12,"client receives revive health"):
		return
	if not await wait_for(func() -> bool: return game.me.weapon==0 and game.brood.phase==Phase.HUNT,28,"locker equips client"):
		return
	if not await wait_for(func() -> bool: return game.brood.pieces==3 and remote.chitin>=4,50,"shared seals and remote chitin"):
		return
	check(game.me.chitin==0 and game.me.echo_ammo==0 and game.brood.swarm_kills>0,"non-killer gains no personal items")
	if size==4 and game.me==app.squad.get_child(1):
		var target := game.brood.pack[2]
		if not await wait_for(func() -> bool: return target.state==Mode.STUNNED,6,"replicated skitter stun"):
			return
		await delay(.28)
		await aim_at(target.eye())
		await delay(.24)
		game.command("fire")
		check(game.me._recoil > 0.0, "local shot feedback before server reply")
		if not await wait_for(func() -> bool: return game.me.chitin==1,3,"client last hit credited"):
			return
	if not await wait_for(func() -> bool: return game.fuses==6,22,"fuse progress replicated"):
		return
	if not await wait_for(func() -> bool: return game.power==4,31,"four cranks replicated"):
		return
	check(game.bank==0 and game.running.count(true)==4,"shared inventory and power")
	if args.has("--regroup"):
		if not await wait_for(func() -> bool: return game.brood.phase==Phase.DUEL and game.brood.boss.visible,100,"quarantine open and Matriarch present"):
			return
		if not await wait_for(func() -> bool: return game.brood.phase==Phase.DEFEND and game.brood.charge>0,45,"pulse progress replicated"):
			return
		if not await wait_for(func() -> bool: return game.brood.exit_ready(),40,"boss death unlocks clients"):
			return
		if not await wait_for(func() -> bool: return game.extraction>1,8,"exit timer replicates"):
			return
		if not await wait_for(func() -> bool: return app.stage=="echo",24,"team extracted"):
			return
		app._finish_echo()
	await delay(.4)
	app.handle("leave")
	await delay(.2)
	_done()
