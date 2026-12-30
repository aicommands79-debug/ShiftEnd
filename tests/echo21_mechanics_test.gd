extends SceneTree

const Walker := preload("res://scripts/echo_walker.gd")
const Hunt := preload("res://scripts/echo_hunt.gd")
const World := preload("res://scripts/echo_world.gd")
const Hud := preload("res://ui/echo_hud.gd")
const Story := preload("res://scripts/echo_story.gd")

var failures := 0
var warp_count := 0
var checks := 0

func _initialize() -> void:
	await _run_tests()
	print("ECHO21_MECHANICS: %d checks, %d failures" % [checks,failures])
	quit(1 if failures > 0 else 0)

func _check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _run_tests() -> void:
	var walker := Walker.new()
	root.add_child(walker)
	await process_frame

	walker.select_slot(2)
	walker.inventory.rivet_gun.ammo = 2
	walker.inventory.reload_spare.ammo = 0
	var shot: Dictionary = walker.inventory_action("primary")
	_check(shot.fired and walker.inventory.rivet_gun.ammo == 1, "rivet shot spends one round")
	var fast_repeat: Dictionary = walker.inventory_action("primary")
	_check(not fast_repeat.fired and fast_repeat.message == "cooldown", "primary action is cooldown gated")
	walker._update_tools(.5)
	shot = walker.inventory_action("primary")
	_check(shot.fired and walker.inventory.rivet_gun.ammo == 0, "second rivet shot spends the last round")
	walker._update_tools(.5)
	shot = walker.inventory_action("primary")
	_check(not shot.fired and shot.message == "no_ammo", "empty rivet gun cannot fire infinite ammunition")

	walker._update_tools(.5)
	walker.inventory.reload_spare.ammo = 3
	var reload: Dictionary = walker.inventory_action("reload")
	_check(reload.fired and walker.inventory.rivet_gun.ammo == 3, "reload transfers finite spare rounds")
	_check(walker.inventory.reload_spare.ammo == 0, "reload consumes the spare-round pool")
	walker.select_slot(3)
	var cut: Dictionary = walker.inventory_action("primary")
	_check(cut.fired and cut.kind=="arc" and walker.inventory.rivet_gun.ammo==1,"arc uses two rounds from the same belt")
	walker._update_tools(.7)
	_check(walker.inventory_action("primary").message=="no_ammo","arc cannot consume a single round")
	var echo: Dictionary = walker.inventory_action("secondary")
	_check(echo.fired and echo.kind=="echo" and walker.inventory.probe_arc.ammo==3,"alternate fire uses echo ammo")
	walker._update_tools(.6)
	_check(walker.inventory_action("primary").fired==false,"emergency feed is slow")
	walker._update_tools(.2)
	_check(walker.inventory.rivet_gun.ammo==2,"emergency feed eventually returns one round")
	walker._update_tools(30.)
	_check(walker.inventory.rivet_gun.ammo==6,"emergency feed stops at six")

	walker.inventory.battery_spare.ammo = 1
	walker.select_slot(0)
	var drop: Dictionary = walker.inventory_action("drop")
	_check(drop.fired and drop.kind=="drop" and walker.inventory.battery_spare.ammo==0,"dropping a battery consumes the spare cell")
	walker._update_tools(.3)
	drop = walker.inventory_action("drop")
	_check(not drop.fired and drop.message=="no_battery_spare","cannot drop batteries indefinitely")
	_check(walker.add_supply("battery_spare")==1 and walker.inventory.battery_spare.ammo==1,"recovered spare cell can be picked up")
	var lure: Dictionary = walker.inventory_action("decoy")
	_check(lure.fired and walker.decoy==8. and not walker.inventory_action("decoy").fired,"sound lure is cooldown gated")
	_check(walker.inventory.battery_spare.ammo==1,"sound lure does not consume physical battery")
	walker.inventory.lamp_battery.ammo=1
	walker._update_tools(6.)
	_check(not walker.lamp_on and walker.inventory.lamp_battery.ammo==0,"depleted lamp switches off")
	_check(not walker.inventory_action("lamp").fired,"cannot enable drained lamp")
	walker._update_tools(7.)
	_check(walker.inventory.lamp_battery.ammo==12,"reserve battery stops recharging at twelve")
	_check(walker.inventory_action("reload").fired and walker.lamp_on and walker.inventory.battery_spare.ammo==0,"reload uses spare cell and turns lamp on")
	walker.select_slot(1)
	_check(not walker.lamp_on and walker.inventory_action("primary").kind=="melee","wrench swing replaces lamp")
	walker._update_tools(.8)
	var before_stamina := walker.stamina
	_check(walker.inventory_action("secondary").damage==68. and walker.stamina<before_stamina,"heavy strike consumes stamina")
	_check(walker.inventory_action("lamp").fired and walker.held_tool==0,"F equips lamp from any slot")

	walker.chitin = 1
	walker.inventory.chitin.ammo = 1
	walker.select_slot(3)
	walker.inventory.probe_arc.ammo = 0
	var crafted: Dictionary = walker.inventory_action("craft")
	_check(crafted.fired and walker.inventory.probe_arc.ammo == 4, "craft converts earned chitin into echo rounds")
	_check(walker.chitin == 0, "craft consumes chitin")
	var snapshot: Dictionary = walker.inventory_state()
	snapshot.probe_arc.ammo = 0
	_check(walker.inventory.probe_arc.ammo == 4, "inventory state is a deep copy")
	walker.restore_inventory(snapshot)
	_check(walker.inventory.probe_arc.ammo == 0, "restore accepts a safe inventory snapshot")
	walker.restore_inventory({"held_tool":99,"rivet_gun":{"ammo":-83},"chitin":44,"lamp_battery":{"ammo":800}})
	_check(walker.held_tool==3 and walker.inventory.rivet_gun.ammo==0 and walker.inventory.lamp_battery.ammo==100,"bad save values are clamped")
	walker.reset_inventory()
	_check(walker.held_tool==0 and walker.lamp_on and walker.inventory.rivet_gun.ammo==12 and walker.chitin==0,"new campaign restores starting equipment")
	walker.select_slot(2)
	walker.inventory_action("reload")
	var damage := 0.
	for n in 24:
		var round_result := walker.inventory_action("primary")
		damage += round_result.damage
		walker._update_tools(.43)
	_check(damage>=720.,"one starting loadout can defeat the exposed boss without a recharge")
	walker.queue_free()
	await process_frame

	var world := World.new()
	root.add_child(world)
	await process_frame
	world.build(5)
	var boss := Hunt.new()
	root.add_child(boss)
	boss.setup(world, "hangar_boss", Vector3.ZERO, 0.0)
	var boss_health: float = boss.health
	_check(not boss.take_hit(10000.0, "rivet"), "boss is invulnerable before trap activation")
	_check(boss.health == boss_health and not boss.boss_trapped, "pre-trap hits leave boss health unchanged")
	boss.enable_boss_trap()
	_check(boss.boss_trapped, "zero-argument boss trap exposes the core")
	_check(boss.take_hit(10000.0, "rivet"), "boss dies after trap activation")
	_check(boss.health == 0.0, "post-trap lethal hit reaches zero health")
	boss.queue_free()
	await process_frame

	world.build(4)
	var start := Vector3.ZERO
	var destination := Vector3.ZERO
	var found_route := false
	for cell: Vector2i in world.rooms:
		var next := cell + Vector2i.DOWN
		if world.connected(cell,next) and not world.safe_human_zone(World.center(cell)) and not world.safe_human_zone(World.center(next)):
			var route: PackedVector3Array = world.route(World.center(cell), World.center(next))
			if route.size() > 1:
				start = World.center(cell)
				destination = World.center(next)
				found_route = true
				break
	_check(found_route, "stage 4 provides an open route for the stalker")
	if found_route:
		var bukucu := Hunt.new()
		root.add_child(bukucu)
		bukucu.setup(world, "bukucu", start, 0.0)
		bukucu._path = world.route(start, destination)
		bukucu._warp_timer = 4.9
		bukucu.warp_requested.connect(_on_warp_requested)
		bukucu.tick(0.2, destination, false, true)
		bukucu.tick(5.1, destination, false, true)
		_check(warp_count == 1, "nearby stalking emits warp_requested")
		_check(bukucu.position.distance_to(start) > 0.0, "bukucu advances along the valid route")
		bukucu.queue_free()
	world.queue_free()
	await process_frame

	await _hud_tests()

func _hud_tests() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	hud.setup(false)
	hud.inventory({
		"held_tool": 2, "lamp_on": true, "chitin_count": 3,
		"lamp_battery": {"ammo": 84, "max": 100},
		"battery_spare": {"ammo": 1, "max": 5},
		"wrench": {"ammo": 1, "max": 1},
		"rivet_gun": {"ammo": 5, "max": 12},
		"probe_arc": {"ammo": 4, "max": 16},
		"reload_spare": {"ammo": 7, "max": 36},
		"chitin": {"ammo": 3, "max": 99},
	})
	_check(hud._slot_ui.size() == 4, "HUD shows all four equipment slots")
	var battery: Label = hud._slot_ui[0]["sub"]
	_check("84%" in battery.text and "AÇIK" in battery.text, "battery charge and lamp state are visible")
	var rivet: Label = hud._slot_ui[2]["sub"]
	_check(rivet.text == "5/12", "rivet rounds are visible on the gun slot")
	_check("×7" in hud._spare_label.text, "spare round pool is visible")
	_check("KİTİN 3" in hud._extra_label.text, "craft material counter is visible")
	# The property setter used by the integration worker must refresh the same widgets.
	hud.inventory_state = {"held_tool": 0, "lamp_on": true, "lamp_battery": {"ammo": 12, "max": 100}}
	_check("12%" in (hud._slot_ui[0]["sub"] as Label).text, "inventory_state setter drives the HUD")

	var world := World.new()
	root.add_child(world)
	await process_frame
	world.build(1)
	world.rooms[Vector2i(9, 9)] = [9, 9, "HANGAR", "ffffff", [], []]
	world.stations["escape"] = {"cell": Vector2i(9, 9), "pos": Vector3(126, 0, 126)}
	var story := Story.new()
	story.stage = 5
	story.mark("run")
	hud.stage = 5
	hud.chart(story, world, Vector3(0, 0, 14), 0.0)
	_check(hud.panel == "chart", "combined survey opens for stage 5")
	var here := Vector3(0, 0, 14)
	var known: Dictionary = hud._known_cells(world, story, here)
	_check(known.has(Vector2i(0, 1)), "visited room is discovered")
	_check(not known.has(Vector2i(1, -1)), "unexplored rooms stay undiscovered")
	var goals: Array[Dictionary] = [{"id": "escape", "pos": Vector3(126, 0, 126), "cell": Vector2i(9, 9)}]
	var drawn: Array[Vector2i] = hud._visible_rooms(world, known, goals)
	_check(drawn.has(Vector2i(0, 1)) and not drawn.has(Vector2i(9, 9)), "remote objective keeps fog of war")
	_check(hud._remote_goal(here,known,goals)==goals[0].pos,"remote marker uses station coordinates")
	_check(not hud._remote_goal(here,{Vector2i(9,9):true},goals).is_finite(),"visible target replaces marker")
	hud._draw_map(world,here,0.,known,goals,"TEST")
	_check(hud.overlay.has_node("RemoteGoal"),"edge marker rendered")
	_check(not drawn.has(Vector2i(1, -1)), "far unexplored rooms are not drawn")
	_check(hud.STAGE_ZONES[5] != "", "stage 5 zone caption exists")
	hud.close()
	_check(hud.panel == "", "chart closes cleanly")
	hud.queue_free()
	world.queue_free()
	await process_frame

func _on_warp_requested(_pos: Vector3) -> void:
	warp_count += 1
