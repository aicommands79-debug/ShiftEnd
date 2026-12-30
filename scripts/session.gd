extends Node

const Menu := preload("res://ui/menu.gd")
const Echo := preload("res://scripts/echo.gd")
var echo_game: Echo
var descent: Node3D
const Touch := preload("res://ui/touch.gd")
var touch: Touch
const Operator := preload("res://scripts/operator.gd")
const OPERATOR := preload("res://scenes/operator.tscn")
const Shift := preload("res://scripts/shift.gd")
const Sound := preload("res://scripts/sound.gd")
const PORT := 7777
const CONNECTION_TIMEOUT_MS := 15000
const PAINTS := preload("res://ui/kit.gd").COLORS
const Cinema := preload("res://ui/echo21_cinematics.gd")
const Phase := preload("res://scripts/brood.gd").Phase
var _part1_clip: Cinema
var _seen := {}
var menu := Menu.new()
var updater := preload("res://scripts/updater.gd").new()
var roster: Dictionary = {}
var shift: Shift
var stage: String = "home"
var _loaded: Dictionary = {}
var _connected_at: int = 0
var _ambience: AudioStreamPlayer
var _round: int = 0
var _leaving: bool = false
@onready var squad: Node3D = $Squad
@onready var spawner: MultiplayerSpawner = $Spawner

var _quitting := false

func _ready() -> void:
	if get_tree().current_scene==self and not menu.mobile:
		get_tree().auto_accept_quit = false
	if menu.mobile:
		get_tree().quit_on_go_back = false
	# Client inputs end at the host. Only the host distributes state and
	# membership, so no peer-to-peer ENet relay events are required.
	(multiplayer as SceneMultiplayer).server_relay = false
	spawner.spawn_function = _operator
	add_child(menu)
	menu.action.connect(handle)
	multiplayer.connected_to_server.connect(_introduce)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_lost)
	# Finish polling ENet before despawning. Several clients can close in the
	# same poll, leaving invalid packet channels until all events are drained.
	multiplayer.peer_disconnected.connect(_departed, CONNECT_DEFERRED)
	multiplayer.peer_connected.connect(_arrived)
	menu.home()
	add_child(updater)
	updater.menu = menu
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless" and (OS.has_feature("windows") or OS.has_feature("android")):
		updater.check()
	_ambience = Sound.flat(self,"ambience_loop",-12)
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--qa"):
		var test: Node = (load("res://tests/exercise.gd") as Script).new()
		add_child(test)
	elif "--descent" in OS.get_cmdline_user_args():
		handle.call_deferred("descent")
	elif "--echo" in OS.get_cmdline_user_args():
		handle.call_deferred("echo")
	elif "--solo" in OS.get_cmdline_user_args():
		handle.call_deferred("solo")

func _process(_delta: float) -> void:
	if stage=="connecting" and Time.get_ticks_msec()-_connected_at>CONNECTION_TIMEOUT_MS:
		_failed()
	if stage!="active" or not shift or not shift.active or shift.locked or menu.page!="" or shift.feed>=0: return
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: return
	if not _seen.has("distress"):
		_part1_scene("distress")
	elif shift.power>0 and not _seen.has("lights_on"):
		_part1_scene("lights_on")
	elif shift.brood.phase==Phase.EVAC and not _seen.has("evacuation"):
		_part1_scene("evacuation")

func _part1_scene(id: String) -> void:
	_seen[id] = true
	shift.lock(true)
	if touch: touch.reset()
	var scene := Cinema.new()
	scene.process_mode = Node.PROCESS_MODE_ALWAYS
	_part1_clip = scene
	add_child(scene)
	# Freeze physics, mission timers, enemies and the operator together.
	get_tree().paused = true
	scene.play(id)
	await scene.finished
	scene.queue_free()
	_part1_clip = null
	get_tree().paused = false
	if stage=="active" and shift: shift.lock(false)

func _input(event: InputEvent) -> void:
	if stage=="campaign_transition" or _part1_clip: return
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		handle("fullscreen")

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and get_tree().current_scene==self:
		_quit()
		return
	if what not in [NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		return
	if descent and what != NOTIFICATION_WM_GO_BACK_REQUEST:
		descent.pause()
		return
	if echo_game and what != NOTIFICATION_WM_GO_BACK_REQUEST:
		echo_game.pause()
		return
	if not is_node_ready() or not is_instance_valid(menu) or not menu.mobile:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif stage=="active" and menu.page=="":
		_pause()

func _back() -> void:
	if descent:
		descent.back()
		return
	if _part1_clip:
		_part1_clip.skip()
		return
	if stage=="campaign_transition": return
	if echo_game and menu.page == "":
		echo_game.back()
		return
	match menu.page:
		"howto": menu.home()
		"briefing": menu.home()
		"update": updater.cancel()
		"pause": handle("resume")
		"settings": menu._choose("back")
		"licenses": menu.settings()
		"waiting","lobby","address","result": handle("leave")
		"":
			if stage=="active":
				if touch and touch.log_open:
					touch.reset()
				elif shift.feed >= 0:
					shift.close_feed()
				else:
					_pause()

func _pause() -> void:
	if touch:
		touch.reset()
	shift.lock(true)
	get_tree().paused = multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	menu.pause_view()

func handle(id: String) -> void:
	match id:
		"descent":
			if stage=="home": _open_descent(false)
		"echo":
			if stage=="result" and multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
				_leave("")
			if stage!="home": return
			_open_echo(false)
		"echo_pause":
			menu.clear()
			echo_game.hud.close()
			echo_game.pause()
		"updates": updater.check(true)
		"download": updater.download()
		"cancel_update": updater.cancel()
		"browser_update": updater._browser()
		"restart_update":
			if menu.page == "updated":
				OS.set_restart_on_exit(true)
				_quit()
		"quit": _quit()
		"solo","host": _host(id=="solo")
		"connect": _connect_to_host()
		"leave": _leave("")
		"profile","ready":
			if stage=="lobby":
				if id=="ready":
					menu.save()
				if multiplayer.is_server():
					_register(1,menu.nick,menu.shade,id=="ready")
				else:
					_profile.rpc_id(1,menu.nick,menu.shade,id=="ready")
		"start","retry":
			if multiplayer.is_server() and (stage=="result" or (stage=="lobby" and _can_start())):
				menu.save()
				_begin()
		"preferences":
			if echo_game:
				echo_game.refresh(menu)
			if shift:
				shift.preferences(menu.sensitivity,menu.effects,menu.performance,menu.scares)
		"resume":
			get_tree().paused = false
			menu.clear()
			shift.lock(false)
		"fullscreen":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _echo_settings() -> void:
	menu.page = "echo_pause"
	if echo_game and echo_game.hud: echo_game.hud.overlay.hide()
	menu.settings()

func _finish_echo() -> void:
	if not echo_game: return
	echo_game.cleanup()
	echo_game = null
	stage = "home"
	_ambience.volume_db = -12
	menu.save()
	menu.home()

func _host(solo: bool) -> void:
	if stage!="home":
		return
	if not solo:
		var peer := ENetMultiplayerPeer.new()
		var err := peer.create_server(PORT,3,3)
		if err != OK:
			menu.home("Could not host on UDP 7777. Check for another active session.")
			return
		multiplayer.multiplayer_peer = peer
	stage = "lobby"
	_register(1,menu.nick,menu.shade,solo)
	if solo:
		_begin()
	else:
		menu.lobby()

func _quit() -> void:
	if _quitting: return
	_quitting = true
	# Let the mixer release active playback before destroying the audio graph.
	get_tree().paused = true
	for type in ["AudioStreamPlayer","AudioStreamPlayer3D","AudioStreamPlayer2D"]:
		for source in get_tree().root.find_children("*",type,true,false):
			source.stop()
	await get_tree().create_timer(.15,true,false,true).timeout
	get_tree().quit()

func _connect_to_host() -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(menu.host_ip,menu.port,3)
	if err != OK:
		menu.address("Could not open this address. Check IP and UDP port.")
		return
	multiplayer.multiplayer_peer = peer
	stage = "connecting"
	_connected_at = Time.get_ticks_msec()
	menu.waiting()

func _introduce() -> void:
	if stage == "connecting":
		_profile.rpc_id(1,menu.nick,menu.shade,false)

func _arrived(id: int) -> void:
	# Traffic is paced by the game. On a long RTT, ENet can otherwise
	# suppress the entire unreliable input stream before the RTT stabilizes.
	var net := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if net and net.get_peer(id):
		net.get_peer(id).throttle_configure(1500, 8, 0)
	print("Connected peer ",id)
	if multiplayer.is_server() and stage!="lobby":
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _failed() -> void:
	if stage == "connecting":
		_leave("Connection timed out. Check the address and whether the lobby is still open.",true)

func _lost() -> void:
	if stage=="campaign_transition": return
	if stage!="home":
		_leave("Host disconnected. Session closed.")

func _departed(id: int) -> void:
	if _leaving or stage=="home" or not multiplayer.is_server():
		return
	print("Disconnected peer ",id)
	var info: Dictionary = roster.get(id,{})
	roster.erase(id)
	_loaded.erase(id)
	var unit := squad.get_node_or_null(str(id))
	if unit:
		unit.queue_free()
	if stage=="loading":
		_try_spawn()
	if stage=="active" and not info.is_empty():
		shift.notify.rpc("%s  /  LINK LOST" % info.nick)
	_publish()

func _remove_shift() -> void:
	if not shift:
		return
	# The dummy renderer can invalidate a shared font material during teardown
	# after panels have changed text. Release the labels before their holders.
	if DisplayServer.get_name()=="headless":
		for sign in shift.find_children("*","Label3D",true,false):
			sign.free()
	shift.free()
	shift = null


func _leave(message: String, reconnect: bool = false, campaign := false) -> void:
	if _leaving:
		return
	_leaving = true
	stage = "home"
	get_tree().paused = false
	menu.save()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	roster.clear()
	_loaded.clear()
	_remove_shift()
	for unit: Node in squad.get_children():
		unit.free()
	_ambience.volume_db = -12
	if campaign:
		_ambience.volume_db = -80
	elif reconnect:
		menu.address(message)
	else:
		menu.home(message)
	_leaving = false

@rpc("any_peer","call_remote","reliable")
func _profile(nick: String, shade: int, toggle: bool) -> void:
	if multiplayer.is_server() and stage=="lobby":
		_register(multiplayer.get_remote_sender_id(),nick,shade,toggle)

func _register(id: int, nick: String, shade: int, toggle: bool) -> void:
	var was: Dictionary = roster.get(id,{})
	var display := nick.strip_edges().replace("\n"," ").replace("\r"," ").left(16)
	if display.is_empty():
		display = "Operator"
	roster[id] = {"nick":display,"shade":clampi(shade,0,3),"ready":toggle and not was.get("ready",false)}
	_publish()

func _publish() -> void:
	menu.refresh(roster)
	if multiplayer.get_peers().size()>0:
		_members.rpc(roster)

@rpc("authority","call_remote","reliable")
func _members(data: Dictionary) -> void:
	roster = data
	menu.refresh(data)
	if stage=="connecting" and roster.has(multiplayer.get_unique_id()):
		stage = "lobby"
		menu.lobby()

func _can_start() -> bool:
	if roster.size() != multiplayer.get_peers().size()+1:
		return false
	for person: Dictionary in roster.values():
		if not person.ready:
			return false
	return true

func _begin() -> void:
	multiplayer.multiplayer_peer.refuse_new_connections = true
	_loaded.clear()
	_round += 1
	_prepare.rpc(_round)

@rpc("authority","call_local","reliable")
func _prepare(number: int) -> void:
	stage = "loading"
	_round = number
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		menu.loading()
		# Present the loading panel before building decks and compiling shaders.
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		if stage != "loading" or _round != number:
			return
	_remove_shift()
	shift = Shift.new()
	shift.name = "Shift"
	shift.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(shift)
	shift.finished.connect(_result)
	shift.build(squad)
	_ambience.volume_db = -6
	# The host sends spawns only after each peer has its world and RPC paths.
	if multiplayer.is_server():
		_loaded[1] = true
		_try_spawn.call_deferred()
	else:
		# Wait until the locally built world has rendered before telling the
		# host it is safe to spawn players and start the shift.
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		await get_tree().process_frame
		if stage == "loading" and _round == number:
			_loaded_world.rpc_id(1,number)

@rpc("any_peer","call_remote","reliable")
func _loaded_world(number: int) -> void:
	if multiplayer.is_server() and stage=="loading" and number==_round:
		_loaded[multiplayer.get_remote_sender_id()] = true
		_try_spawn()

func _try_spawn() -> void:
	if stage!="loading" or not multiplayer.is_server():
		return
	for id: int in roster:
		if not _loaded.has(id):
			return
	var ids: Array = roster.keys()
	ids.sort()
	for i: int in ids.size():
		var id: int = ids[i]
		var info: Dictionary = roster[id]
		if not squad.has_node(str(id)):
			var entrance: Vector3 = Vector3(0,0,69.2) if shift.checkpoint else shift.world.spawns[i]
			spawner.spawn({"id":id,"nick":info.nick,"tint":PAINTS[info.shade],"start":entrance})
	_launch.rpc(ids,randi_range(0,shift.world.desks.size()-1),randi_range(0,5),shift.checkpoint)

func _operator(data: Variant) -> Node:
	var unit := OPERATOR.instantiate() as Operator
	unit.configure(data as Dictionary)
	return unit

@rpc("authority","call_local","reliable")
func _launch(ids: Array, special: int, district: int, checkpoint: bool) -> void:
	stage = "active"
	_seen.clear()
	menu.clear()
	shift.configure_desks(special,district)
	shift.checkpoint = checkpoint
	shift.start(ids)
	if menu.mobile:
		touch = Touch.new()
		shift.hud.add_child(touch)
		touch.bind(shift)
		touch.pause_requested.connect(_pause)
	shift.preferences(menu.sensitivity,menu.effects,menu.performance,menu.scares)
	shift.lock(false)
	print("Shift ",_round," active / ",squad.get_child_count()," operators")

func _result(won: bool, report: String) -> void:
	if not won:
		stage = "result"
		menu.result(false,report)
		return
	# The host has already sent the reliable victory event. Every surviving
	# session now continues locally, including co-op clients, with its own kit.
	stage = "campaign_transition"
	shift.lock(true)
	menu.clear()
	_ambience.volume_db = -80
	_campaign_transition.call_deferred()

func _open_echo(campaign: bool, gear := {}) -> void:
	stage = "echo"
	menu.clear()
	_ambience.volume_db = -80
	echo_game = Echo.new()
	add_child(echo_game)
	echo_game.launch_complete.connect(_open_descent.bind(true),CONNECT_DEFERRED)
	echo_game.leave.connect(_finish_echo,CONNECT_DEFERRED)
	echo_game.preferences.connect(_echo_settings)
	echo_game.setup(menu)
	if campaign:
		echo_game.start_campaign()
		if not gear.is_empty() and echo_game.me != null and echo_game.me.has_method("restore_inventory"):
			var snap := {}
			for key: String in ["lamp_battery","battery_spare","probe_arc","rivet_gun","chitin"]:
				if gear.has(key): snap[key] = {"ammo":int(gear[key])}
			snap["held_tool"] = int(gear.get("held_tool",0))
			snap["lamp_on"] = bool(gear.get("lamp_on",true))
			echo_game.me.restore_inventory(snap)

func _campaign_transition() -> void:
	if stage!="campaign_transition": return
	var player := shift.me
	var gear := {"lamp_battery":roundi(player.charge),"battery_spare":player.cells,
		"chitin":player.chitin,"probe_arc":8,"rivet_gun":player.ammo,
		"held_tool":player.hand,"lamp_on":player.lit}
	var cine := Cinema.new()
	cine.name = "CampaignCutscene"
	add_child(cine)
	for clip: String in ["ghost_sacrifice","approach"]:
		cine.play(clip)
		await cine.finished
		if stage!="campaign_transition":
			cine.queue_free()
			return
	cine.queue_free()
	_leave("",false,true)
	_open_echo(true,gear)

func _open_descent(campaign: bool) -> void:
	if descent: return
	if campaign:
		if not echo_game: return
		echo_game.cleanup()
		echo_game=null
	stage="descent"
	menu.clear()
	_ambience.volume_db=-80
	descent=preload("res://scripts/descent.gd").new()
	add_child(descent)
	descent.leave.connect(_finish_descent,CONNECT_DEFERRED)
	descent.setup(menu,campaign)

func _finish_descent() -> void:
	if not descent: return
	descent.queue_free()
	descent=null
	stage="home"
	_ambience.volume_db=-12
	menu.home()
