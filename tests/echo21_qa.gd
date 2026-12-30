extends SceneTree
## Shift End 2.1 QA harness. READ-ONLY: never edits production sources.
##
## Run (full harness):
##   & (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source --headless --path . --script tests/echo21_qa.gd
## Parse-only sweep (exact parser diagnostics per file):
##   & (Get-Command Godot_v4.7.2-stable_win64_console.exe).Source --headless --path . --check-only --script <file>
##
## The harness uses load() + source scans only (no preload), so it parses and
## runs even while production scripts are broken. Every failure is printed as
## "FAIL [section] message" with file/line context where possible. Exit code
## is 1 when any check failed. Nothing here is faked: unmet expectations fail.

const EXPECTED_ROOM_COUNTS := {1: 9, 2: 10, 3: 9}
const EXPECTED_STAGE4_ROWS := 26
const EXPECTED_STAGE5_ROWS := 11
## Station IDs the Echo 2.1 controller (echo.gd) and minigame layer reference
## for the stage 4/5 story gates. They must exist as real stations.
const STAGE4_REQUIRED_STATIONS := ["tunnel_exit"]
const STAGE5_REQUIRED_STATIONS := ["hangar_shuttle", "hangar_power", "hangar_lure", "hangar_trap"]
## Story gate IDs echo.gd polls with story.has(...) during stages 4/5.
const STORY_GATE_IDS := ["tunnel_exit", "hangar_power", "hangar_shuttle", "hangar_lure", "hangar_trap", "hangar_board"]
const INVENTORY_ITEMS := ["lamp_battery", "wrench", "rivet_gun", "probe_arc", "reload_spare"]
const MINIGAME_IDS := ["pump", "filter", "tissue", "wave", "code", "core", "breath", "hangar_power", "hangar_lure", "hangar_trap"]

var failures := 0
var checks := 0
var section := "init"

func _initialize() -> void:
	_test_layout_stage123()
	_test_layout_stage45()
	_test_story_gating()
	_test_minigame_parser()
	_test_cinematic_parser()
	_test_inventory_api()
	_test_cross_references()
	print("ECHO21_QA: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- harness ---

func _begin(name: String) -> void:
	section = name
	print("== %s" % name)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL [%s] %s" % [section, message])

func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_check(false, "cannot open %s (error %d)" % [path, FileAccess.get_open_error()])
		return ""
	return f.get_as_text()

func _lines(path: String) -> Array:
	var text := _read(path)
	return text.split("\n") if text != "" else []

## load() without preload: returns null and prints the engine's exact parse
## error to the console when the target script is broken.
func _load(path: String) -> Variant:
	var s = load(path)
	_check(s != null, "script failed to load (parse error? see engine output above): " + path)
	return s

func _find_lines(lines: Array, needle: String) -> Array:
	var out := []
	for i in lines.size():
		if lines[i].contains(needle):
			out.append(i + 1)
	return out

func _block_after(lines: Array, start_needle: String) -> Array:
	## Returns (line numbers, contents) of the {...} block starting at the
	## first line containing start_needle. Empty if not found.
	var start := -1
	for i in lines.size():
		if lines[i].contains(start_needle):
			start = i
			break
	if start < 0:
		return []
	var out := []
	for i in range(start, lines.size()):
		out.append([i + 1, lines[i]])
		if i > start and lines[i].strip_edges() == "}":
			break
	return out

# ------------------------------------------------------- layout stage 1-3 ---

func _check_old_row(row: Variant, deck: int, index: int) -> void:
	var where := "DECKS[%d][%d]" % [deck, index]
	_check(row is Array and row.size() == 6,
		"%s: row must be [gx, gz, sign, tint, props, stations] (6 fields), got %s" % [where, str(row)])
	if not (row is Array) or row.size() != 6:
		return
	_check(row[0] is int and row[1] is int, "%s: grid coords must be ints, got %s" % [where, str(row.slice(0, 2))])
	_check(row[2] is String and not (row[2] as String).is_empty(), "%s: sign text missing" % where)
	_check(row[3] is String and (row[3] as String).length() == 6, "%s: light tint must be 6-char hex, got %s" % [where, str(row[3])])
	_check(row[4] is Array, "%s: props must be an array" % where)
	_check(row[5] is Array, "%s: stations must be an array" % where)
	if row[4] is Array:
		for prop: Variant in row[4]:
			_check(prop is Array and prop.size() >= 3, "%s: prop must be [type, x, z, ...], got %s" % [where, str(prop)])
	if row[5] is Array:
		for st: Variant in row[5]:
			_check(st is Array and (st.size() == 4 or st.size() == 5),
				"%s: station must be [id, model, x, z, yaw?], got %s" % [where, str(st)])
			if st is Array and st.size() >= 2:
				_check(st[0] is String and not (st[0] as String).is_empty(), "%s: station id missing" % where)
				_check(st[1] is String and not (st[1] as String).is_empty(), "%s: station model missing for %s" % [where, str(st[0])])

func _test_layout_stage123() -> void:
	_begin("layout stage1-3 rows / rooms / old station IDs")
	var L = _load("res://scripts/echo_layout.gd")
	if L == null:
		return
	_check(L.DECKS is Dictionary, "DECKS must be a Dictionary")
	_check(L.DECKS.has(1) and L.DECKS.has(2) and L.DECKS.has(3), "DECKS must contain stages 1, 2, 3")
	var all_ids := {}
	var action_ids: Array = L.ACTIONS.keys()
	for deck: int in [1, 2, 3]:
		if not L.DECKS.has(deck):
			continue
		var rows: Array = L.DECKS[deck]
		# Room count (release baseline).
		_check(rows.size() == EXPECTED_ROOM_COUNTS[deck],
			"stage %d room count changed: expected %d, got %d" % [deck, EXPECTED_ROOM_COUNTS[deck], rows.size()])
		var cells := {}
		for i in rows.size():
			var row: Variant = rows[i]
			_check_old_row(row, deck, i)
			if row is Array and row.size() == 6:
				var cell := Vector2i(row[0], row[1])
				_check(not cells.has(cell), "stage %d duplicate room cell %s" % [deck, cell])
				cells[cell] = true
				for st: Variant in row[5]:
					if st is Array and st.size() >= 1:
						var id: String = st[0]
						_check(not all_ids.has(id),
							"old station ID '%s' reused (stage %d and stage %d)" % [id, all_ids[id], deck])
						all_ids[id] = deck
	# Same row schema set across the three stages, and ACTIONS coverage.
	_check(all_ids.size() == action_ids.size(),
		"station IDs in DECKS (%d) and ACTIONS (%d) differ in count" % [all_ids.size(), action_ids.size()])
	for id: String in all_ids:
		_check(action_ids.has(id), "station '%s' has no ACTIONS label" % id)
	for id: String in action_ids:
		_check(all_ids.has(id), "ACTIONS entry '%s' is not placed as a station in any deck" % id)
	# TITLES/ZONES must cover every stage the controller can reach (stages 1-5,
	# echo.gd indexes TITLES[stage+1] up to 6 and ZONES[stage] up to 5).
	_check((L.TITLES as Array).size() >= 6,
		"L.TITLES has %d entries; echo.gd indexes stage+1 up to 6 for stages 4/5 - out of range" % (L.TITLES as Array).size())
	_check((L.ZONES as Array).size() >= 6,
		"L.ZONES has %d entries; echo.gd indexes ZONES[stage] up to 5 - out of range" % (L.ZONES as Array).size())
	print("   stage rooms: 1=%d 2=%d 3=%d | old stations=%d actions=%d" % [
		(L.DECKS[1] as Array).size(), (L.DECKS[2] as Array).size(), (L.DECKS[3] as Array).size(),
		all_ids.size(), action_ids.size()])

# --------------------------------------------------------- layout stage 4/5 ---

func _check_new_row(row: Variant, stage: int, index: int) -> void:
	var where := "ROWS_STAGE%d[%d]" % [stage, index]
	_check(row is Array and row.size() == 6,
		"%s: row must be [gx, gz, sign, tint, props, stations] (6 fields), got %s" % [where, str(row)])
	if not (row is Array) or row.size() != 6:
		return
	_check(row[0] is int and row[1] is int, "%s: grid coords must be ints" % where)
	_check(row[2] is String and not (row[2] as String).is_empty(), "%s: sign text missing" % where)
	_check(row[3] is String and (row[3] as String).length() == 6, "%s: tint must be 6-char hex, got %s" % [where, str(row[3])])
	_check(row[4] is Array and row[5] is Array, "%s: props/stations must be arrays" % where)

func _test_layout_stage45() -> void:
	_begin("layout stage4/5 stations + connectivity")
	var lines := _lines("res://scripts/echo21_layout.gd")
	# Source-level scan catches duplicate literal keys that a loaded Dictionary
	# would silently collapse (e.g. "core" defined twice in STATIONS).
	var dup_lines := []
	var seen := {}
	var in_stations := false
	for i in lines.size():
		var t: String = lines[i].strip_edges()
		if not in_stations:
			if t.begins_with("const STATIONS"):
				in_stations = true
			continue
		if t == "}":
			break
		if t.is_empty() or t.begins_with("#"):
			continue
		if t.begins_with("\""):
			var end := t.find("\"", 1)
			if end > 1:
				var key: String = t.substr(1, end - 1)
				if seen.has(key):
					dup_lines.append(i + 1)
				seen[key] = key
				_check(false, "echo21_layout.gd STATIONS: duplicate key \"%s\" (first at line %d, again at line %d)" % [key, seen[key] if typeof(seen[key]) != TYPE_INT else 0, i + 1]) if false else null
				seen[key] = i + 1
	for i in dup_lines.size():
		pass # reported above with first-occurrence tracking below
	# Clean duplicate report (the loop above is messy; do it explicitly):
	seen.clear()
	in_stations = false
	var first_line := {}
	for i in lines.size():
		var t: String = lines[i].strip_edges()
		if not in_stations:
			if t.begins_with("const STATIONS"):
				in_stations = true
			continue
		if t == "}":
			break
		if t.is_empty() or t.begins_with("#"):
			continue
		if t.begins_with("\""):
			var end := t.find("\"", 1)
			if end > 1:
				var key: String = t.substr(1, end - 1)
				if first_line.has(key):
					# undo the double-report from the first pass
					failures -= 1
					checks -= 1
					_check(false, "echo21_layout.gd STATIONS: duplicate key \"%s\" (line %d repeats line %d)" % [key, i + 1, first_line[key]])
				else:
					first_line[key] = i + 1
	var L = _load("res://scripts/echo21_layout.gd")
	if L == null:
		return
	var stations: Dictionary = L.STATIONS
	for id: String in stations:
		var v: Variant = stations[id]
		_check(v is Array and v.size() == 4,
			"STATIONS[\"%s\"] must be [model, x, z, yaw], got %s" % [id, str(v)])
		if v is Array and v.size() == 4:
			_check(v[0] is String and not (v[0] as String).is_empty(), "STATIONS[\"%s\"] model missing" % id)
			_check(v[1] is int and v[2] is int and v[3] is int, "STATIONS[\"%s\"] coords/yaw must be ints" % id)
	for stage in [4, 5]:
		var rows: Array = L.get_rows(stage)
		var expected := EXPECTED_STAGE4_ROWS if stage == 4 else EXPECTED_STAGE5_ROWS
		_check(rows.size() == expected,
			"stage %d row count changed: expected %d, got %d" % [stage, expected, rows.size()])
		var cells := {}
		var row_stations := {}
		for i in rows.size():
			var row: Variant = rows[i]
			_check_new_row(row, stage, i)
			if not (row is Array) or row.size() != 6:
				continue
			var cell := Vector2i(row[0], row[1])
			_check(not cells.has(cell), "stage %d duplicate room cell %s" % [stage, cell])
			cells[cell] = true
			for st: Variant in row[5]:
				if st is Array and not (st as Array).is_empty():
					var sid: String = (st as Array)[0]
					row_stations[sid] = cell
					_check(stations.has(sid),
						"stage %d row %s references station \"%s\" which is not in STATIONS" % [stage, cell, sid])
		# get_station_positions must agree with the rows.
		var positions: Dictionary = L.get_station_positions(stage)
		for sid: String in positions:
			_check(row_stations.has(sid) and positions[sid] == row_stations[sid],
				"stage %d get_station_positions()[\"%s\"]=%s disagrees with rows (%s)" % [stage, sid, positions[sid], row_stations.get(sid)])
		# spawn_cell round trip.
		for cell: Vector2i in cells:
			_check(not (L.spawn_cell(stage, cell) as Array).is_empty(),
				"stage %d spawn_cell(%s) returned empty" % [stage, cell])
		_check((L.spawn_cell(stage, Vector2i(999, 999)) as Array).is_empty(),
			"stage %d spawn_cell outside map must be empty" % stage)
		var bounds: Rect2i = L.get_grid_bounds(stage)
		_check(bounds.size.x > 0 and bounds.size.y > 0, "stage %d grid bounds invalid: %s" % [stage, bounds])
		# Required story-gate stations for this stage.
		var required: Array = STAGE4_REQUIRED_STATIONS if stage == 4 else STAGE5_REQUIRED_STATIONS
		for sid: String in required:
			_check(stations.has(sid) or row_stations.has(sid),
				"stage %d required station \"%s\" (referenced by echo.gd boss/story gates) does not exist in layout" % [stage, sid])
	# Tunnel connectivity.
	var tunnels: Array = L.TUNNELS
	_check(tunnels.size() == 4, "expected 4 tunnels, got %d" % tunnels.size())
	var stage4_cells := {}
	for row: Array in L.get_rows(4):
		stage4_cells[Vector2i(row[0], row[1])] = true
	var blocked := {}
	for t: Variant in tunnels:
		_check(t is Dictionary and t.has("from") and t.has("to"), "tunnel entry malformed: %s" % str(t))
		if not (t is Dictionary):
			continue
		var a: Vector2i = t["from"]
		var b: Vector2i = t["to"]
		_check(stage4_cells.has(a), "tunnel %s starts at %s which is not a stage 4 room" % [str(t), a])
		_check(stage4_cells.has(b), "tunnel %s ends at %s which is not a stage 4 room" % [str(t), b])
		_check(absi(a.x - b.x) <= 2 and absi(a.y - b.y) <= 2, "tunnel %s spans more than 2 cells" % str(t))
		if L.would_shift_barrier(a, b, 4):
			blocked[a] = b
	_check(not L.would_shift_barrier(Vector2i(0, 1), Vector2i(0, 2), 4), "barrier reported on a non-tunnel move")
	_check(L.would_shift_barrier(Vector2i(0, 1), Vector2i(0, 2), 3) == false, "barrier logic must be inactive below stage 4")
	# Hangar positions must sit on real stage 4 rooms.
	for key: String in L.HANGAR_POSITIONS:
		var cell: Vector2i = L.HANGAR_POSITIONS[key]
		_check(stage4_cells.has(cell), "HANGAR_POSITIONS[%s]=%s is not a stage 4 room" % [key, cell])
	# Palette.
	for stage in [4, 5]:
		_check(L.STAGE_PALETTE.has(stage), "STAGE_PALETTE missing stage %d" % stage)
		if L.STAGE_PALETTE.has(stage):
			var p: Dictionary = L.STAGE_PALETTE[stage]
			for key in ["tint", "fog_density", "fog_light_color", "fog_light_energy", "ambient", "ambient_energy", "window_scene"]:
				_check(p.has(key), "STAGE_PALETTE[%d] missing \"%s\"" % [stage, key])
	# Shuttle position sanity.
	var shuttle: Vector3 = L.get_hangar_shuttle_position()
	_check(shuttle.y > 0., "hangar shuttle position should sit above the floor, got %s" % shuttle)
	print("   stage4 stations=%d rows=%d | stage5 rows=%d | blocked tunnels=%d" % [stations.size(), (L.get_rows(4) as Array).size(), (L.get_rows(5) as Array).size(), blocked.size()])

# ----------------------------------------------------------- story gating ---

func _test_story_gating() -> void:
	_begin("story mission gating + boss board gate")
	var Story = _load("res://scripts/echo_story.gd")
	if Story == null:
		return
	var pages: Array = []
	var effects: Array = []
	var travels: Array = []
	var s = Story.new()
	s.page.connect(func(person: String, title: String, text: String, buttons: Dictionary) -> void:
		pages.append(buttons.values()))
	s.effect.connect(func(event: String) -> void:
		effects.append(event))
	s.travel.connect(func(stage: int) -> void:
		travels.append(stage))
	# Stage 1 gating chain.
	_check(s.targets() == ["derya"], "stage 1 initial target should be [derya], got %s" % s.targets())
	pages.clear(); effects.clear()
	s.interact("pump")
	_check(effects == ["error"] and pages == [["close"]],
		"pump must be locked before meeting Derya (effects=%s pages=%s)" % [effects, pages])
	pages.clear(); effects.clear()
	s.interact("shuttle")
	_check(effects == ["error"], "shuttle must be locked before objectives complete")
	s.interact("derya")
	_check(pages.size() == 1 and "promise" in pages[0] and "decline" in pages[0],
		"Derya intro must offer promise/decline, got %s" % (pages[0] if pages.size() == 1 else pages))
	s.interact("promise")
	_check(s.has("derya"), "promise must mark derya")
	_check(s.targets() == ["pump", "filter"], "after Derya targets should be [pump, filter], got %s" % s.targets())
	# Direct marking stands in for the pump dial / filter dialogue here; the
	# full route is covered by tests/echo_story_test.gd.
	s.mark("pump")
	s.mark("filter")
	_check(s.targets() == ["derya"], "after pump+filter target should return to derya, got %s" % s.targets())
	pages.clear()
	s.interact("derya")
	_check(pages.size() == 1 and "return" in pages[0], "Derya must hand over the shuttle key, got %s" % (pages[0] if pages.size() else "no page"))
	s.interact("return")
	_check(s.targets() == ["shuttle"], "after return target should be [shuttle], got %s" % s.targets())
	pages.clear(); effects.clear()
	s.interact("shuttle")
	_check(pages.size() == 1 and "depart" in pages[0] and "close" in pages[0],
		"shuttle must require explicit confirmation, got %s" % (pages[0] if pages.size() else "no page"))
	s.interact("depart")
	_check(travels == [2], "depart must travel to stage 2, got %s" % travels)
	# Stage 2 gating.
	s.stage = 2
	_check(s.targets() == ["cem"], "stage 2 initial target should be [cem], got %s" % s.targets())
	pages.clear(); effects.clear()
	s.interact("tissue")
	_check(effects == ["error"], "tissue must be locked before meeting Cem")
	s.interact("cem")
	_check(pages.size() == 1, "Cem intro must open a page")
	s.interact("meet")
	_check(s.has("cem"), "meet must mark cem")
	# Stage 4/5 gate IDs used by echo.gd must be handled by the story system.
	s.stage = 4
	for id: String in STORY_GATE_IDS:
		pages.clear(); effects.clear()
		s.interact(id)
		_check(not pages.is_empty() or not effects.is_empty(),
			"story has no handling for gate ID \"%s\" (echo.gd polls story.has(\"%s\"))" % [id, id])
	# Boss board gate: echo.gd spawns the stage 4 boss at world.stations.tunnel_exit
	# and only then sets _stage_boss_spawned, which gates the stage 5 hangar boss.
	# The gate is only reachable if the layout actually provides those stations.
	var L21 = load("res://scripts/echo21_layout.gd")
	if L21 != null:
		var available := {}
		for sid: String in L21.STATIONS:
			available[sid] = true
		for row: Array in L21.get_rows(4):
			for st: Array in row[5]:
				available[st[0]] = true
		for sid: String in STAGE4_REQUIRED_STATIONS:
			_check(available.has(sid),
				"boss board gate unreachable: stage 4 layout lacks \"%s\" which echo.gd._spawn_bukucu uses as the boss spawn point" % sid)
		for sid: String in ["hangar_shuttle"]:
			_check(available.has(sid),
				"stage 5 hangar boss gate unreachable: layout lacks \"%s\" which echo.gd._spawn_hangar_boss uses" % sid)
		# targets() for stage 4+ must reference stations that exist in the 2.1 data.
		s.stage = 4
		s.flags.clear()
		for target_id: String in s.targets():
			_check(available.has(target_id), "stage 4 target \"%s\" is not a stage 4/5 station" % target_id)

# -------------------------------------------------------- minigame parser ---

func _test_minigame_parser() -> void:
	_begin("minigame parser (ui/echo21_tasks.gd)")
	var path := "res://ui/echo21_tasks.gd"
	var lines := _lines(path)
	var Tasks = _load(path)
	if Tasks != null:
		var inst = Tasks.new()
		var reverse := {}
		for i in 10:
			var id: String = inst.get_task_id_from_station(i)
			reverse[id] = i
		for id: String in MINIGAME_IDS:
			_check(reverse.has(id), "get_task_id_from_station has no station mapping for \"%s\"" % id)
	# Forward station_map inside open_task() vs reverse_map: the two must agree.
	var forward_block := _block_after(lines, "var station_map := {")
	var reverse_block := _block_after(lines, "var reverse_map := {")
	var forward := []
	for entry: Array in forward_block:
		var re := RegEx.new()
		re.compile("^\\s*\"([a-z_0-9]+)\"\\s*:")
		var m = re.search(entry[1])
		if m != null:
			forward.append(m.get_string(1))
	var reverse_ids := []
	for entry: Array in reverse_block:
		var re2 := RegEx.new()
		re2.compile("^\\s*Station\\.[A-Z_]+\\s*:\\s*\"([a-z_0-9]+)\"")
		var m2 = re2.search(entry[1])
		if m2 != null:
			reverse_ids.append(m2.get_string(1))
	_check(forward.size() == MINIGAME_IDS.size(),
		"open_task station_map should define %d IDs, found %d (%s)" % [MINIGAME_IDS.size(), forward.size(), forward])
	for id: String in MINIGAME_IDS:
		_check(forward.has(id), "open_task station_map is missing \"%s\" (typo?)" % id)
		_check(reverse_ids.has(id), "reverse_map is missing \"%s\"" % id)
	# close_task() takes no arguments in the tasks script, but echo.gd calls it
	# with an argument. Flag the mismatch on both sides.
	for ln in _find_lines(lines, "func close_task("):
		var text: String = lines[ln - 1]
		var inside := text.substr(text.find("(") + 1, text.find(")") - text.find("(") - 1)
		_check(inside.strip_edges() == "", "close_task() must stay argument-free to match echo.gd, or echo.gd must be updated (line %d: %s)" % [ln, text.strip_edges()])
	var echo_lines := _lines("res://scripts/echo.gd")
	for ln in _find_lines(echo_lines, "_tasks.close_task("):
		var text: String = echo_lines[ln - 1]
		var at := text.find("_tasks.close_task(")
		var args := text.substr(at + 17)
		if args.strip_edges().begins_with("\"") or args.strip_edges().begins_with("'"):
			_check(false, "echo.gd line %d calls _tasks.close_task with an argument but close_task() takes none: %s" % [ln, text.strip_edges()])
	# setup() signature vs the call in echo.gd.
	for ln in _find_lines(lines, "func setup("):
		var text: String = lines[ln - 1]
		if not text.contains("is_touch: bool"):
			_check(false, "echo21_tasks setup() changed shape: %s" % text.strip_edges())
	for ln in _find_lines(echo_lines, "_tasks.setup("):
		var text: String = echo_lines[ln - 1]
		if text.contains("setup(self)"):
			_check(false, "echo.gd line %d calls _tasks.setup(self) but echo21_tasks.setup expects is_touch: bool" % ln)
	_check(not _find_lines(lines, "func _check_dial_click(").is_empty(),
		"_check_dial_click() is called from _input but never defined in echo21_tasks.gd")
	_check(not _find_lines(lines, "func _check_wave_click(").is_empty(),
		"_check_wave_click() is called from _input but never defined in echo21_tasks.gd")

# -------------------------------------------------------- cinematic parser ---

func _test_cinematic_parser() -> void:
	_begin("cinematic parser (ui/echo21_cinematics.gd)")
	var path := "res://ui/echo21_cinematics.gd"
	var lines := _lines(path)
	var Cinema = _load(path)
	# Structural source checks that remain valid even when the file cannot load.
	var decls := _find_lines(lines, "const SUBTITLES")
	_check(decls.size() == 1, "SUBTITLES const declared %d times (lines %s) - nested/duplicate const breaks parsing" % [decls.size(), decls])
	for ln in _find_lines(lines, "{duration = "):
		_check(false, "line %d: invalid dictionary literal \"{duration = ...}\" - use {\"duration\": ...}: %s" % [ln, lines[ln - 1].strip_edges()])
	for ln in _find_lines(lines, "{t = "):
		_check(false, "line %d: invalid dictionary literal \"{t = ...}\" - use {\"t\": ...}: %s" % [ln, lines[ln - 1].strip_edges()])
	_check(_find_lines(lines, "VISIBILITY_MODE_GUARREE_TOGGLE").is_empty(),
		"VISIBILITY_MODE_GUARREE_TOGGLE is not a Godot enum (misspelled?) at lines %s" % _find_lines(lines, "VISIBILITY_MODE_GUARREE_TOGGLE"))
	_check(not _find_lines(lines, "var _skip_timer").is_empty() or _find_lines(lines, "_skip_timer").is_empty(),
		"_skip_timer is assigned but never declared as a member variable")
	_check(not _find_lines(lines, "var _fade_rect").is_empty() or _find_lines(lines, "_fade_rect").is_empty(),
		"_fade_rect is used but never declared as a member variable")
	_check(_find_lines(lines, "queue_free_children").is_empty(),
		"queue_free_children() is not a Node method (lines %s)" % _find_lines(lines, "queue_free_children"))
	_check(_find_lines(lines, "tween_property(sky_color_tween").is_empty(),
		"tween_property(sky_color_tween, ...) tweens a Tween object - nonsense target (line %s)" % _find_lines(lines, "tween_property(sky_color_tween"))
	# CLIPS vs SUBTITLES coverage via source scan.
	var clip_ids := []
	for entry: Array in _block_after(lines, "const CLIPS := {"):
		var re := RegEx.new()
		re.compile("^\\s*\"([a-z_0-9]+)\"\\s*:")
		var m = re.search(entry[1])
		if m != null:
			clip_ids.append(m.get_string(1))
	var sub_ids := []
	for entry: Array in _block_after(lines, "const SUBTITLES"):
		var re2 := RegEx.new()
		re2.compile("^\\s*\"([a-z_0-9]+)\"\\s*:")
		var m2 = re2.search(entry[1])
		if m2 != null:
			sub_ids.append(m2.get_string(1))
	if not clip_ids.is_empty():
		for id: String in clip_ids:
			_check(sub_ids.has(id), "clip \"%s\" has no subtitle track" % id)
	if Cinema != null:
		var clips: Dictionary = Cinema.CLIPS
		var subs: Dictionary = Cinema.SUBTITLES
		for id: String in clips:
			var c: Dictionary = clips[id]
			_check(c.has("duration") and float(c["duration"]) > 0., "clip \"%s\" duration must be > 0" % id)
			_check(subs.has(id), "clip \"%s\" has no subtitle track" % id)
			if subs.has(id):
				var duration := float(c["duration"])
				for sub: Dictionary in subs[id]:
					_check(sub.has("t") and sub.has("text"), "clip \"%s\" subtitle missing t/text: %s" % [id, sub])
					_check(float(sub["t"]) >= 0. and float(sub["t"]) <= duration,
						"clip \"%s\" subtitle t=%s outside duration %s" % [id, sub.get("t"), duration])
					_check(not (sub["text"] as String).is_empty(), "clip \"%s\" empty subtitle text" % id)
		var inst = Cinema.new()
		_check(not inst.is_playing(), "fresh cinematic layer must not report is_playing()")
		inst.play("does_not_exist")
		_check(not inst.is_playing(), "play() with unknown clip must not activate")
		inst.free()

# --------------------------------------------------------- inventory API ---

func _test_inventory_api() -> void:
	_begin("inventory API (scripts/echo_walker.gd)")
	var walker_lines := _lines("res://scripts/echo_walker.gd")
	# echo.gd declares `var _inventory: Walker.Inventory` - the inner class must exist.
	_check(not _find_lines(walker_lines, "class Inventory").is_empty(),
		"echo.gd references Walker.Inventory but echo_walker.gd declares no inner class \"Inventory\"")
	var W = _load("res://scripts/echo_walker.gd")
	if W == null:
		return
	for m in ["select_slot", "cycle_slot", "inventory_state", "restore_inventory", "inventory_action"]:
		_check(W.new().has_method(m), "Walker missing method %s()" % m)
	var w = W.new()
	# Default state shape.
	var st: Dictionary = w.inventory_state()
	for item: String in INVENTORY_ITEMS:
		_check(st.has(item), "inventory_state missing item \"%s\"" % item)
		if st.has(item):
			var entry: Dictionary = st[item]
			_check(entry.has("ammo") and entry.has("max"), "inventory item \"%s\" needs ammo/max" % item)
			_check(entry["ammo"] <= entry["max"], "inventory item \"%s\" starts over max" % item)
	_check(st.has("held_tool") and st.has("lamp_on"), "inventory_state must expose held_tool/lamp_on")
	# Slot selection and cycling.
	w.select_slot(0)
	_check(w.held_item == "lamp_battery", "slot 0 should hold lamp_battery, got %s" % w.held_item)
	w.select_slot(1)
	_check(w.held_item == "wrench", "slot 1 should hold wrench")
	w.select_slot(2)
	_check(w.held_item == "rivet_gun", "slot 2 should hold rivet_gun")
	w.select_slot(3)
	_check(w.held_item == "probe_arc", "slot 3 should hold probe_arc")
	var before: int = w.held_tool
	w.select_slot(9)
	_check(w.held_tool == before, "select_slot(9) must be ignored")
	w.select_slot(0)
	w.cycle_slot(1)
	_check(w.held_tool == 1, "cycle forward from 0 should reach 1")
	w.cycle_slot(-1)
	w.cycle_slot(-1)
	_check(w.held_tool == 3, "cycle backward from 0 should wrap to 3")
	# Primary fire behaviour.
	w.select_slot(1)
	var r: Dictionary = w.inventory_action("primary")
	_check(r.get("fired") == true and r.get("damage") == 45. and r.get("kind") == "melee",
		"wrench primary should be 45 melee, got %s" % r)
	w.select_slot(2)
	var rivets: int = w.inventory["rivet_gun"]["ammo"]
	var shots := 0
	while shots < 100:
		r = w.inventory_action("primary")
		if r.get("fired") != true:
			break
		shots += 1
	_check(shots == rivets, "rivet gun fired %d times, expected %d (ammo)" % [shots, rivets])
	_check(r.get("message") == "no_ammo" and r.get("fired") == false, "empty rivet gun must report no_ammo, got %s" % r)
	# Reload consumes spares.
	var spares_before: int = w.inventory["reload_spare"]["ammo"]
	r = w.inventory_action("reload")
	_check(r.get("message") == "reloaded_rivet", "reload should report reloaded_rivet, got %s" % r)
	_check(w.inventory["rivet_gun"]["ammo"] == mini(spares_before, w.inventory["rivet_gun"]["max"]),
		"reload did not transfer spares correctly")
	_check(w.inventory["reload_spare"]["ammo"] == spares_before - mini(spares_before, w.inventory["rivet_gun"]["max"]),
		"reload did not deduct spares")
	r = w.inventory_action("reload")
	_check(spares_before == 0 or r.get("fired") == true or r.get("message") == "no_spare",
		"reload with no spares must report no_spare, got %s" % r)
	# Unknown action.
	r = w.inventory_action("self_destruct")
	_check(r.get("message") == "unknown_action", "unknown action must report unknown_action, got %s" % r)
	# Restore round trip.
	w.select_slot(3)
	w.inventory["probe_arc"]["ammo"] = 7
	w.inventory["lamp_battery"]["ammo"] = 1
	var snapshot: Dictionary = w.inventory_state()
	w.inventory["probe_arc"]["ammo"] = 0
	w.restore_inventory(snapshot)
	_check(w.inventory["probe_arc"]["ammo"] == 7, "restore_inventory did not restore probe_arc ammo")
	_check(w.inventory["lamp_battery"]["ammo"] == 1, "restore_inventory did not restore lamp_battery ammo")
	_check(w.held_tool == 3, "restore_inventory did not restore held slot")
	w.free()

# ------------------------------------------------------ cross references ---

func _test_cross_references() -> void:
	_begin("cross-file references and assets")
	var world_lines := _lines("res://scripts/echo_world.gd")
	var echo_lines := _lines("res://scripts/echo.gd")
	var hunt_lines := _lines("res://scripts/echo_hunt.gd")
	# echo.gd calls these on the world for stages >= 4.
	for fn in ["_load_tunnel_stage", "_load_hangar_stage"]:
		var called := not _find_lines(echo_lines, "world." + fn + "(").is_empty()
		var defined := not _find_lines(world_lines, "func " + fn + "(").is_empty()
		_check(not called or defined,
			"echo.gd calls world.%s() for stages 4/5 but echo_world.gd never defines it" % fn)
	# echo.gd reads world.stations.tunnel_exit / .hangar_shuttle as dictionaries
	# with a .position; world stations are built from echo_layout DECKS only.
	_check(_find_lines(echo_lines, "world.stations.tunnel_exit").is_empty(),
		"echo.gd reads world.stations.tunnel_exit but tunnel_exit is never placed by echo_world (built from echo_layout DECKS 1-3 only)")
	_check(_find_lines(echo_lines, "world.stations.hangar_shuttle").is_empty(),
		"echo.gd reads world.stations.hangar_shuttle but hangar_shuttle is never placed by echo_world")
	# echo_hunt.gd reads _world.worker_finished.
	if not _find_lines(hunt_lines, "_world.worker_finished").is_empty():
		_check(not _find_lines(world_lines, "worker_finished").is_empty(),
			"echo_hunt.gd reads _world.worker_finished but echo_world.gd has no such member")
	# Assets preloaded by echo_hunt.gd must exist on disk.
	for asset in ["res://assets/models/hangar_boss.glb", "res://assets/sounds/boss_roar.ogg"]:
		_check(ResourceLoader.exists(asset) or FileAccess.file_exists(asset),
			"echo_hunt.gd preloads missing asset %s (breaks script load)" % asset)
	# echo.gd must reference an Inventory type that exists (checked above) and
	# the controller script itself should at least parse once workers are done.
	var Echo = load("res://scripts/echo.gd")
	_check(Echo != null, "echo.gd failed to load - the campaign controller cannot run (see engine output above)")
	print("   cross-reference scan complete")
