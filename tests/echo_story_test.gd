extends SceneTree
## Play the campaign through real station IDs and the choices returned by page.
## Run with Godot --headless --path . --script tests/echo_story_test.gd

const Story := preload("res://scripts/echo_story.gd")
const Layout := preload("res://scripts/echo_layout.gd")
const ORDER := ["Kalp", "Nefes", "Çığlık", "Sessizlik"]
const ENDINGS := {"burn":"I", "join":"II", "split":"III"}
var story: Story
var stations := {}
var options: Array = []
var effects: Array[String] = []
var snapshots := {}
var finale := ""
var route := 0
var failures := 0
var checks := 0

func _initialize() -> void:
	for deck: int in Layout.DECKS:
		for room: Array in Layout.DECKS[deck]:
			for station: Array in room[5]:
				var id: String = station[0]
				_check(not stations.has(id) and Layout.ACTIONS.has(id), "Station ID " + id)
				stations[id] = deck
	# Exercise both dialogue paths, each side of the rescue requirement, and
	# every final decision, including declining help but later rescuing Ali.
	_play("promise", false, false, "lie", "burn")
	_play("decline", false, false, "truth", "join")
	_play("promise", true, false, "truth", "burn")
	_play("decline", true, true, "lie", "join")
	_play("promise", true, true, "truth", "split")
	_play("decline", true, true, "truth", "split")
	print("Echo story: %d routes, %d checks, %d failures" % [route,checks,failures])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("Route %d: %s" % [route,message])

func _page(person: String, title: String, text: String, buttons: Dictionary) -> void:
	_check(not person.is_empty() and not title.is_empty() and not text.is_empty(), "Empty dialogue")
	options = buttons.values()
	_check(not options.is_empty(), "No response for " + title)

func _changed(id: String) -> void:
	_check(story.has(id) and not snapshots.has(id), "Invalid or duplicated change " + id)
	snapshots[id] = story.flags.duplicate()

func _travel(stage: int) -> void:
	_check(stage == story.stage + 1 and stage <= 3, "Invalid travel")
	story.stage = stage

func _finish(key: String, title: String, epilogue: String) -> void:
	_check(finale.is_empty() and title != "" and epilogue != "", "Invalid ending")
	finale = key

func _act(id: String) -> void:
	if stations.has(id):
		_check(stations[id] == story.stage, "Wrong deck for " + id)
	else:
		_check(id in options, "Missing dialogue button %s in %s" % [id,options])
	options = []
	effects.clear()
	story.interact(id)

func _goal(ids: Array) -> void:
	_check(story.targets() == ids, "Expected %s, got %s" % [ids,story.targets()])
	_check(story.goal() != "" and story.hint() != "", "Missing guidance")
	for id: String in ids:
		_check(stations.get(id) == story.stage, "Unreachable objective " + id)

func _blocked(ids: Array) -> void:
	for id: String in ids:
		var before := story.flags.duplicate()
		_act(id)
		_check(effects == ["error"] and options == ["close"], "Missing lock on " + id)
		_check(before == story.flags and finale == "", "Lock bypassed " + id)

func _depart(id: String) -> void:
	_goal([id])
	var origin := story.stage
	_act(id)
	_check("close" in options and story.stage == origin, "Travel needs explicit confirmation")
	_act("depart")
	_check(story.stage == origin+1, "Transfer failed " + id)

func _pressure() -> void:
	_act("pump")
	_check(story.pressure == 1, "Initial pump setting")
	# +3 modulo ten visits every reading. All but 6 must reject the lock.
	for i in 10:
		var value := (1+3*i)%10
		_check(story.pressure == value, "Pump wrap at " + str(value))
		if value != 6:
			_act("lock")
			_check("error" in effects and not story.has("pump"), "Incorrect pressure accepted")
			_act("adjust")
			_check(story.pressure == value, "Retry reset pressure")
		_act("plus")
	_act("minus")
	_check(story.pressure == 9, "Pressure underflow")
	_act("plus")
	_act("minus")
	_act("plus")
	_act("plus")
	_check(story.pressure == 6, "Pressure solution")
	_act("lock")
	_check("machine" in effects and story.has("pump"), "Pump did not engage")
	_act("pump")
	_check("lock" not in options, "Solved pump can be changed")

func _enter(order: Array) -> void:
	_act("code")
	_check(story.samples.is_empty(), "Samples did not reset")
	for word: String in order:
		_act("key_" + word)
		_check("key_" + word not in options, "Repeated sample " + word)

func _calibrate() -> void:
	_act("code")
	_act("key_Nefes")
	_check("close" in options, "Cannot cancel a partial sequence")
	if route == 1:
		var rejected := 0
		for a in ORDER:
			for b in ORDER:
				if b == a: continue
				for c in ORDER:
					if c in [a,b]: continue
					for d in ORDER:
						if d in [a,b,c] or [a,b,c,d] == ORDER: continue
						_enter([a,b,c,d])
						_check("wrong" in effects and "code" in options and not story.has("code"), "Bad sequence accepted")
						rejected += 1
		_check(rejected == 23, "Did not try every wrong order")
	_enter(ORDER)
	_check("machine" in effects and story.has("code"), "Correct sample order rejected")
	_act("code")
	_check(options == ["close"], "Solved sample lock reopened")

func _play(pledge: String, band: bool, rescue: bool, verdict: String, decision: String) -> void:
	route += 1
	story = Story.new()
	snapshots.clear()
	finale = ""
	story.page.connect(_page)
	story.changed.connect(_changed)
	story.effect.connect(effects.append)
	story.travel.connect(_travel)
	story.finished.connect(_finish)
	var reverse := route % 2 == 0
	_goal(["derya"])
	_blocked(["pump","filter","shuttle"])
	for record in ["manifest","sleep","call","tape1"]:
		_act(record)
		_check(story.has(record) and "radio" in effects, "Missing recording " + record)
	_act("derya")
	_act(pledge)
	_check(snapshots["derya"].has(pledge), "Derya choice missing from checkpoint")
	_goal(["pump","filter"])
	if band: _act("band")
	_act("derya")
	_check("return" not in options, "Early shuttle key")
	if reverse:
		_act("filter")
		_goal(["pump"])
		_pressure()
	else:
		_pressure()
		_goal(["filter"])
		_act("filter")
	_goal(["derya"])
	_blocked(["shuttle"])
	_act("derya")
	_act("return")
	_depart("shuttle")

	_goal(["cem"])
	_blocked(["tissue","wave","code","lift"])
	_act("cem")
	if reverse: _act("ask")
	_act("meet")
	_goal(["tissue","wave"])
	_act("tape2")
	_act("glass")
	var exposure := "expose_hurt" if reverse else "expose"
	_act(exposure)
	_check(story.has("glass") and exposure in effects, "False Derya encounter")
	_act("ali")
	_check(("knock" in options) == band, "Bracelet requirement")
	if band:
		_act("wrong")
		_check("wrong" in effects and not story.has("ali"), "Wrong knock woke Ali")
		if rescue:
			_act("ali")
			_act("knock")
			_check(story.has("ali") and "thud" in effects, "Three knocks failed")
	var second := "tissue" if reverse else "wave"
	_act("wave" if reverse else "tissue")
	_goal([second])
	_blocked(["code"])
	_act(second)
	_goal(["code"])
	_calibrate()
	_goal(["cem"])
	_blocked(["lift"])
	_act("cem")
	_act(verdict)
	_check(snapshots["verdict"].has(verdict), "Cem choice missing from checkpoint")
	_depart("lift")

	_goal(["mirror"])
	_blocked(["breath","voice","core","escape"])
	_act("memory")
	_act("tape3")
	_act("mirror")
	_goal(["voice","breath"])
	second = "voice" if reverse else "breath"
	_act("breath" if reverse else "voice")
	_goal([second])
	_blocked(["core"])
	_act(second)
	_goal(["core"])
	_blocked(["escape"])
	_act("core")
	_check(("split" in options) == (rescue and verdict == "truth"), "Third ending eligibility")
	_check("burn" in options and "join" in options and "close" in options, "Missing final choices")
	_act(decision)
	_check(snapshots["run"].has(decision), "Decision missing from checkpoint")
	_goal(["escape"])
	_blocked(["core"])
	_check(story.ending == "", "Ending fired before escape")
	_act("escape")
	_check(finale == ENDINGS[decision] and story.ending == finale, "Unexpected ending " + finale)
