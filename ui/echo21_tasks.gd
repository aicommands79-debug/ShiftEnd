extends CanvasLayer
## ECHO21 — diegetic fullscreen station tasks for the YANKI campaign.
##
## Integration API
##   signal completed(id: String)   — the open station task was solved
##   signal cancelled               — the operator walked away (ESC / close_task)
##   open_task(id) -> bool          — opens a task; id must be a key of STATION_GAME
##   is_open() -> bool
##   close_task()                   — closes the task and emits `cancelled`
##   game_kind() -> String          — which interaction the open task runs
##   solve_for_test() -> bool       — TEST ONLY helper, completes the open task
##
## Station mapping (all ten existing IDs are covered)
##   pump, breath        -> valve dial alignment (hold the needle in the band, lock)
##   filter              -> route trace (rotate pipe tiles, verify the flow)
##   tissue              -> sample sorting (sort glyphs into the right trays)
##   wave, hangar_trap   -> wave sync (match freq/phase of a drifting target)
##   voice               -> wave cancellation (balance inverse signals)
##   code, hangar_lure   -> sequence calibration (watch, then repeat)
##   core, hangar_power  -> wire matching (bridge identical endpoints)
##
## Every task is driven by real mouse or keyboard input, shows live state and
## progress, punishes mistakes with a retriable fail state (never fatal) and
## can never be completed with a single click. The host game is expected to
## pause simulation while a task is open; the layer itself never blocks render.

const K := preload("res://ui/kit.gd")
const Sound := preload("res://scripts/sound.gd")

signal completed(id: String)
signal cancelled

const STATIONS := ["pump","breath","filter","tissue","wave","voice","code","core","hangar_power","hangar_lure","hangar_trap"]
const STATION_GAME := {
	"pump":"valve", "breath":"valve",
	"filter":"trace",
	"tissue":"sort",
	"wave":"wave", "voice":"wave", "hangar_trap":"wave",
	"code":"sequence", "hangar_lure":"sequence",
	"core":"wiring", "hangar_power":"wiring",
}

const STATION_PARAMS := {
	"pump":{"stages":2,"band":0.16,"drift":0.72,"hold":1.5,"gust":0.0},
	"breath":{"stages":2,"band":0.13,"drift":1.0,"hold":1.7,"gust":0.65},
	"filter":{},
	"tissue":{"total":6},
	"wave":{"freq":2.45,"phase":1.1},
	"voice":{"freq":0.95,"phase":-2.45,"invert":true},
	"hangar_trap":{"freq":2.7,"phase":1.8,"wander":true},
	"code":{"len":4,"beat":0.78,"labels":["KALP","NEFES","ÇIĞLIK","SESSİZLİK"]},
	"hangar_lure":{"len":5,"beat":0.64,"labels":["ALÇAK","ORTA","TİTREŞİM","YÜKSEK"]},
	"core":{"pairs":4},
	"hangar_power":{"pairs":5},
}

const STATION_META := {
	"pump":{"title":"POMPA","sub":"İbreyi yeşil aralıkta tut. Çubuk dolunca iki vanayı sırayla kilitle.","keys":"A / D   İbreyi ayarla      ENTER   Kilitle      İbreyi sürükleyebilir veya − / + tuşlarına basılı tutabilirsin."},
	"breath":{"title":"SON NEFES","sub":"Nefes ritmini dengele. Çubuk dolunca kilitle. İki kaydı da sustur.","keys":"A / D   İbreyi ayarla      ENTER   Kilitle      İbreyi sürükleyebilir veya − / + tuşlarına basılı tutabilirsin."},
	"filter":{"title":"FİLTRE HATTI","sub":"Boruları döndür. Girişi çıkışa bağla ve akışı doğrula.","keys":"Yön tuşları   Seç      BOŞLUK   Döndür      ENTER   Doğrula      Boruyu döndürmek için üzerine dokun."},
	"tissue":{"title":"DOKU ANALİZİ","sub":"Her numuneyi üzerindeki işarete göre ayır. Tepsiyi seç, tekrar dokunarak onayla.","keys":"Sol / Sağ   Tepsiyi seç      ENTER   Onayla"},
	"wave":{"title":"BEYİN DALGASI","sub":"Turuncu dalgayı yeşille üst üste getir. Çubuk dolunca kilitle.","keys":"Sol / Sağ   Frekans      Yukarı / Aşağı   Faz      ENTER   Kilitle      Dalga üzerinde yatay ve dikey sürükle."},
	"voice":{"title":"SES BASTIRMA","sub":"Ters dalgaların tepe ve çukurlarını karşılıklı hizala. Sinyal sönünce kilitle.","keys":"Sol / Sağ   Frekans      Yukarı / Aşağı   Faz      ENTER   Kilitle      Dalga üzerinde yatay ve dikey sürükle."},
	"code":{"title":"HAFIZA KİLİDİ","sub":"Işıkları izle. Kayıt durunca aynı sırayla düğmelere bas.","keys":"1   2   3   4      Tuşları kullan veya işaretlere dokun."},
	"core":{"title":"SİNİR AĞI","sub":"Soldaki bir ucu seç, sağdaki eşiyle bağla. Hatalı bir bağ tüm hattı sıfırlar.","keys":"Yön tuşları   Ucu seç      ENTER   Bağla      Aynı simgeli iki uca sırayla dokun."},
	"hangar_power":{"title":"HANGAR GÜCÜ","sub":"Beş güç hattını eşleştir. Sol uçtan başla ve sağdaki aynı simgeyi seç.","keys":"Yön tuşları   Ucu seç      ENTER   Bağla      Aynı simgeli iki uca sırayla dokun."},
	"hangar_lure":{"title":"SES TUZAĞI","sub":"Frekans dizisini izle. Işıklar sönünce aynı sırayla sinyal gönder.","keys":"1   2   3   4      Tuşları kullan veya işaretlere dokun."},
	"hangar_trap":{"title":"TUZAK REZONANSI","sub":"Turuncu dalgayı kayan yeşil hedefle eşleştir. Çubuk dolunca kilitle.","keys":"Sol / Sağ   Frekans      Yukarı / Aşağı   Faz      ENTER   Kilitle      Dalga üzerinde yatay ve dikey sürükle."},
}

var _saved := {}
var _glass: ColorRect
var _open_id := ""
var _game: Control
var _resolve := 0.0
var _mouse_changed := false
var _mouse_before := Input.MOUSE_MODE_VISIBLE
var _controller: Node
var _controller_process_before := false
var _controller_physics_before := false

var root: Control
var host: Control
var title_label: Label
var sub_label: Label
var tag_label: Label
var progress_label: Label
var fails_label: Label
var hint_label: Label
var dim: ColorRect

func _ready() -> void:
	layer = 42
	_build_chrome()

func _build_chrome() -> void:
	if root != null:
		return
	root = Control.new()
	root.name = "Echo21Tasks"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.hide()
	add_child(root)
	dim = K.box(root,Rect2(0,0,1440,810),Color("121614"))
	for rim in [[9,"434942"],[12,"252c27"],[20,"080b09"],[24,"394339"],[26,"0d100f"]]:
		K.box(root,Rect2(0,0,1440,810).grow(-float(rim[0])),Color(rim[1]))
	for x in [15,1425]:
		for y in [15,795]:
			K.box(root,Rect2(x-4,y-4,8,8),Color("657067"))
			K.box(root,Rect2(x-3,y,6,2),Color("1b211d"))
	for y in [178,722]:
		K.box(root,Rect2(62,y,1316,1),Color("4e9a84"))
	for i in 77:
		var h := 10 if i%5==0 else 4
		K.box(root,Rect2(62+i*17,178,1,h),Color("4e9a8488"))
	_glass = K.glass(root)
	title_label = K.label(root, Rect2(72,52,850,70), "", K.DISPLAY, 52, Color("d8ddd6"))
	sub_label = K.label(root, Rect2(74,125,920,36), "", K.MONO, 18, Color("d8ddd6"))
	tag_label = K.label(root, Rect2(1000,60,352,28), "", K.MONO, 18, Color("4e9a84"), HORIZONTAL_ALIGNMENT_RIGHT)
	progress_label = K.label(root, Rect2(1000,92,352,40), "", K.HEAD, 27, Color("d8ddd6"), HORIZONTAL_ALIGNMENT_RIGHT)
	fails_label = K.label(root, Rect2(1000,136,352,28), "", K.HEAD, 19, Color("ff8f7e"), HORIZONTAL_ALIGNMENT_RIGHT)
	hint_label = K.label(root, Rect2(72,736,1030,34), "", K.HEAD, 20, Color("c6d1d0"))
	host = Control.new()
	host.name = "Host"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)
	var exit := Control.new()
	exit.position = Vector2(1120,726)
	exit.size = Vector2(256,56)
	exit.mouse_filter = Control.MOUSE_FILTER_STOP
	exit.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
			close_task())
	root.add_child(exit)
	K.box(exit,Rect2(0,0,256,56),Color("24332c"))
	K.label(exit, Rect2(0,12,256,32), "GERİ DÖN    [ ESC ]", K.HEAD, 21, Color("d8ddd6"), HORIZONTAL_ALIGNMENT_CENTER)

func setup(controller: Node = null) -> void:
	_controller = controller

func _process(delta: float) -> void:
	if _open_id.is_empty() or _game == null:
		return
	progress_label.text = K.t(_game.progress_text())
	_glass.material.set_shader_parameter("fault",minf(1.,_game.flash*3.))
	fails_label.text = K.t("HATA   %d     /     TEKRAR DENE" % _game.fails) if _game.flash > 0. else ""
	if _resolve > 0.0:
		_resolve -= delta
		if _resolve <= 0.0:
			_finish_open(true)

# ---------------------------------------------------------------- public API

func open_task(id: String) -> bool:
	if not STATION_GAME.has(id):
		push_warning("Echo21Tasks: unknown station " + id)
		return false
	if root == null:
		_build_chrome()
	if is_open():
		if _open_id == id:
			return true
		close_task()
	var meta: Dictionary = STATION_META[id]
	var kind: String = STATION_GAME[id]
	_open_id = id
	_resolve = 0.0
	title_label.text = meta["title"]
	sub_label.text = meta["sub"]
	tag_label.text = "USV-04    //    %02d" % [STATIONS.find(id)+1]
	hint_label.text = meta["keys"]
	progress_label.text = ""
	fails_label.text = ""
	if _saved.has(id):
		_game = _saved[id]
		_saved.erase(id)
		_game.process_mode = Node.PROCESS_MODE_INHERIT
		_game.show()
	else:
		_game = _make_game(kind)
		host.add_child(_game)
		_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_game.mouse_filter = Control.MOUSE_FILTER_STOP
		_game.setup(STATION_PARAMS.get(id, {}))
		_game.solved.connect(_on_solved)
	_mouse_before = Input.mouse_mode
	_mouse_changed = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_freeze_controller()
	root.show()
	return true

func is_open() -> bool:
	return not _open_id.is_empty()

func close_task() -> void:
	if _open_id.is_empty():
		return
	if _game != null and not _game.done:
		_game.hide()
		_game.process_mode = Node.PROCESS_MODE_DISABLED
		_game.pointer = -1
		if _game is Valve or _game is WaveSync: _game.dragging = false
		if _game is Valve:
			_game.hold_minus = false
			_game.hold_plus = false
		_saved[_open_id] = _game
		_game = null
	elif _game != null and _game.done:
		_finish_open(true)
		return
	_teardown()
	cancelled.emit()

func clear_saved() -> void:
	for game in _saved.values(): game.queue_free()
	_saved.clear()

func game_kind() -> String:
	if _open_id.is_empty():
		return ""
	return STATION_GAME[_open_id]

func solve_for_test() -> bool:
	## Test-only helper. Completes the open task; never call from gameplay.
	if not OS.has_feature("editor"): return false
	if _game == null or _game.done:
		return false
	_game.solve_for_test()
	return true

# ---------------------------------------------------------------- internals

func _make_game(kind: String) -> Control:
	match kind:
		"wiring": return Wiring.new()
		"valve": return Valve.new()
		"sequence": return SequenceGame.new()
		"wave": return WaveSync.new()
		"sort": return SortTrays.new()
		"trace": return RouteTrace.new()
	return null

func _on_solved() -> void:
	if _resolve <= 0.0:
		_resolve = 0.5

func _finish_open(success: bool) -> void:
	var id := _open_id
	_teardown()
	if success and not id.is_empty():
		completed.emit(id)

func _teardown() -> void:
	_open_id = ""
	_resolve = 0.0
	if _game != null:
		if _game.solved.is_connected(_on_solved):
			_game.solved.disconnect(_on_solved)
		_game.hide()
		_game.set_process(false)
		_game.queue_free()
		_game = null
	root.hide()
	if _mouse_changed:
		Input.mouse_mode = _mouse_before
		_mouse_changed = false
	_restore_controller()

func _freeze_controller() -> void:
	if not is_instance_valid(_controller):
		return
	_controller_process_before = _controller.is_processing()
	_controller_physics_before = _controller.is_physics_processing()
	_controller.set_process(false)
	_controller.set_physics_process(false)

func _restore_controller() -> void:
	if not is_instance_valid(_controller):
		return
	_controller.set_process(_controller_process_before)
	_controller.set_physics_process(_controller_physics_before)

func _unhandled_key_input(event: InputEvent) -> void:
	if _open_id.is_empty():
		return
	if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		close_task()
		return
	if root.visible and _resolve <= 0.0 and _game != null and not _game.done and _game.key_input(event):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()

# ================================================================= inner games

class Base extends Control:
	signal solved
	const K := preload("res://ui/kit.gd")
	const Sound := preload("res://scripts/sound.gd")
	const MINT := Color("4e9a84")
	const AMBER := Color("dca458")
	const RED := Color("a63a3a")
	const MILK := Color("d8ddd6")
	const STEEL := Color("43544a")
	const INKS := [MINT,MILK,AMBER,Color("93b69e")]

	var fails := 0
	var done := false
	var flash := 0.0
	var glow := 0.0
	var t := 0.0
	var params := {}
	var rng := RandomNumberGenerator.new()
	var pointer := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		rng.randomize()

	func setup(p: Dictionary) -> void:
		params = p

	func cue(sample: String, volume := -6.0) -> void:
		if DisplayServer.get_name() == "headless":
			return
		Sound.task(self, sample, volume)

	func fail() -> void:
		fails += 1
		flash = 0.6
		cue("p2_error", -5.0)

	func win() -> void:
		if done:
			return
		done = true
		glow = 0.8
		cue("p2_save", -4.0)
		solved.emit()

	func progress_text() -> String:
		return ""

	func key_input(_event: InputEvent) -> bool:
		return false

	func solve_for_test() -> void:
		win()

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta)
		glow = maxf(0.0, glow - delta)
		queue_redraw()

	func pulse() -> float:
		return 0.5 + 0.5 * sin(t * 6.0)

	func text_c(font: Font, cx: float, y: float, s: String, size: int, color: Color) -> void:
		s = K.t(s)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		draw_string(font, Vector2(cx - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)

	func draw_glyph(center: Vector2, radius: float, glyph: int, color: Color) -> void:
		match glyph % 6:
			0:
				draw_arc(center, radius, 0.0, TAU, 28, color, maxf(2.5, radius * 0.22))
			1:
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0, -radius),
					center + Vector2(radius * 0.92, radius * 0.72),
					center + Vector2(-radius * 0.92, radius * 0.72)]), color)
			2:
				draw_rect(Rect2(center - Vector2(radius * 0.82, radius * 0.82), Vector2(radius * 1.64, radius * 1.64)), color)
			3:
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0, -radius),
					center + Vector2(radius * 0.85, 0),
					center + Vector2(0, radius),
					center + Vector2(-radius * 0.85, 0)]), color)
			4:
				draw_line(center + Vector2(-radius * 0.8, -radius * 0.8), center + Vector2(radius * 0.8, radius * 0.8), color, maxf(2.5, radius * 0.26))
				draw_line(center + Vector2(radius * 0.8, -radius * 0.8), center + Vector2(-radius * 0.8, radius * 0.8), color, maxf(2.5, radius * 0.26))
			5:
				draw_circle(center, radius * 0.8, color)

	func overlays() -> void:
		if flash > 0.0:
			draw_rect(Rect2(0, 0, 1440, 810), Color(1.0, 0.16, 0.2, 0.2 * minf(1.0, flash * 2.2)))
		if glow > 0.0:
			draw_rect(Rect2(0, 0, 1440, 810), Color(0.42, 0.95, 0.84, 0.14 * minf(1.0, glow * 2.0)))
		if done:
			draw_rect(Rect2(512,358,416,94),Color("03181af5"))
			draw_rect(Rect2(512,358,416,94),MINT,false,2.)
			text_c(K.HEAD, 720.0, 420.0, "TAMAMLANDI", 44, MINT)

	func key_down(event: InputEvent) -> bool:
		return event is InputEventKey and event.pressed and not event.echo

	# A real touch and its emulated mouse press represent the same gesture.
	# Retain only one pointer for drags and ignore any emulated duplicate.
	func _gui_input(event: InputEvent) -> void:
		if event.device == InputEvent.DEVICE_ID_EMULATION: return
		if event is InputEventScreenTouch:
			if event.pressed and pointer == -1: pointer = event.index
			if pointer!=event.index: return
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.position = event.position
			press.pressed = event.pressed and not event.canceled
			if not press.pressed: pointer = -1
			_pointer(press)
			accept_event()
		elif event is InputEventScreenDrag and pointer==event.index:
			var motion := InputEventMouseMotion.new()
			motion.position = event.position
			_pointer(motion)
			accept_event()
		elif event is InputEventMouse:
			_pointer(event)

	func _pointer(_event: InputEvent) -> void:
		pass

	func click_at(event: InputEvent, pos: Vector2, radius: float) -> bool:
		return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and pos.distance_to(event.position) <= radius

# ------------------------------------------------------------------ wiring

class Wiring extends Base:
	var count := 4
	var left_glyphs: Array = []
	var right_glyphs: Array = []
	var linked := {}
	var selected := -1
	var col := 0
	var row := 0
	var settle := 0.0

	func setup(p: Dictionary) -> void:
		super(p)
		count = int(p.get("pairs", 4))
		left_glyphs.clear()
		for i in count:
			left_glyphs.append(i)
		right_glyphs = left_glyphs.duplicate()
		for i in range(right_glyphs.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: int = right_glyphs[i]
			right_glyphs[i] = right_glyphs[j]
			right_glyphs[j] = tmp
		if count > 1 and _same_order(right_glyphs, left_glyphs):
			var swap: int = right_glyphs[0]
			right_glyphs[0] = right_glyphs[1]
			right_glyphs[1] = swap

	func _same_order(a: Array, b: Array) -> bool:
		for i in a.size():
			if a[i] != b[i]:
				return false
		return true

	func _node_pos(side: int, i: int) -> Vector2:
		var x := 246.0 if side == 0 else 1194.0
		var span := 410.0
		var top := 246.0
		var t := float(i) / maxf(1.0, float(count - 1))
		return Vector2(x, top + span * t)

	func _right_of(glyph: int) -> int:
		for i in count:
			if right_glyphs[i] == glyph:
				return i
		return -1

	func _attempt(right: int) -> void:
		if linked.values().has(right):
			cue("p2_pulse", -9.0)
			return
		var glyph: int = left_glyphs[selected]
		if right_glyphs[right] == glyph:
			linked[selected] = right
			selected = -1
			cue("fuse_insert", -6.0)
			if linked.size() == count:
				settle = 0.55
		else:
			fail()
			linked.clear()
			selected = -1

	func _pointer(event: InputEvent) -> void:
		if done:
			return
		for i in count:
			if click_at(event, _node_pos(0, i), 48.0) and not linked.has(i):
				selected = i
				col = 0
				row = i
				cue("p2_pulse", -9.0)
			elif click_at(event, _node_pos(1, i), 48.0):
				if selected >= 0:
					_attempt(i)

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		match event.keycode:
			KEY_UP:
				row = maxi(0, row - 1)
			KEY_DOWN:
				row = mini(count - 1, row + 1)
			KEY_TAB:
				col = 1-col
			KEY_LEFT:
				col = 0
			KEY_RIGHT:
				col = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if col == 0:
					if not linked.has(row):
						selected = row
						cue("p2_pulse", -9.0)
				else:
					if selected >= 0:
						_attempt(row)
			_:
				return false
		return true

	func _process(delta: float) -> void:
		super(delta)
		if settle > 0.0:
			settle -= delta
			if settle <= 0.0:
				win()

	func progress_text() -> String:
		return "KÖPRÜ   %d / %d" % [linked.size(), count]

	func solve_for_test() -> void:
		if done:
			return
		for l in count:
			linked[l] = _right_of(left_glyphs[l])
		settle = 0.0
		win()

	func _draw() -> void:
		for l in linked:
			var r: int = linked[l]
			var glyph: int = left_glyphs[l]
			var color: Color = INKS[glyph % 4]
			var a := _node_pos(0, l)
			var b := _node_pos(1, r)
			var cable := PackedVector2Array()
			for j in 49:
				var u := j/48.
				cable.append(a.bezier_interpolate(a+Vector2(460,31),b+Vector2(-460,31),b,u))
			draw_polyline(cable,Color("080b09"),14.,true)
			draw_polyline(cable,color.darkened(.5),9.,true)
			draw_polyline(cable,color,3.,true)
			draw_circle(cable[int(fmod(t*.7,1.)*48)],4.,MILK)
			draw_circle(a, 5.0, color)
			draw_circle(b, 5.0, color)
		for i in count:
			var lp := _node_pos(0, i)
			var rp := _node_pos(1, i)
			var lglyph: int = left_glyphs[i]
			var rglyph: int = right_glyphs[i]
			var lcol: Color = INKS[lglyph % 4]
			var rcol: Color = INKS[rglyph % 4]
			draw_circle(lp, 40.0, Color("0d181a"))
			draw_arc(lp, 40.0, 0.0, TAU, 32, lcol if not linked.has(i) else lcol.darkened(0.4), 3.0)
			draw_glyph(lp, 19.0, lglyph, lcol)
			draw_circle(rp, 40.0, Color("0d181a"))
			draw_arc(rp, 40.0, 0.0, TAU, 32, rcol if linked.values().has(i) else rcol.darkened(0.25), 3.0)
			draw_glyph(rp, 19.0, rglyph, rcol)
			if i == selected:
				draw_arc(lp, 50.0 + 3.0 * pulse(), 0.0, TAU, 32, MINT, 3.0)
		var cursor := _node_pos(col, row)
		var half := 52.0
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var c: Vector2 = cursor + corner * half
			draw_line(c, c - Vector2(corner.x * 14.0, 0), MINT, 3.0)
			draw_line(c, c - Vector2(0, corner.y * 14.0), MINT, 3.0)
		overlays()

# ------------------------------------------------------------------ valve

class Valve extends Base:
	const CENTER := Vector2(720, 386)
	const RADIUS := 180.0
	const MINUS := Rect2(565, 648, 84, 54)
	const PLUS := Rect2(791, 648, 84, 54)
	const LOCK := Rect2(664, 644, 112, 62)
	const METER := Rect2(560, 606, 320, 14)

	var stages := 2
	var band := 0.15
	var drift := 1.0
	var hold := 2.0
	var gust := 0.0
	var stage := 0
	var p := 0.5
	var target := 0.5
	var stability := 0.0
	var armed := false
	var disarm := 0.0
	var dragging := false
	var drag_x := 0.0
	var hold_minus := false
	var hold_plus := false

	func setup(p_dict: Dictionary) -> void:
		super(p_dict)
		stages = int(p_dict.get("stages", 2))
		band = float(p_dict.get("band", 0.15))
		drift = float(p_dict.get("drift", 1.0))
		hold = float(p_dict.get("hold", 2.0))
		gust = float(p_dict.get("gust", 0.0))
		stage = 0
		p = 0.5
		_new_band()

	func _new_band() -> void:
		if gust<=0.:
			target = .30 if stage==0 else .60
		else:
			target = rng.randf_range(.2,.29) if p >= .5 else rng.randf_range(.66,.8)
		stability = 0.0
		armed = false
		disarm = 0.9

	func _angle(v: float) -> float:
		return deg_to_rad(140.0 + 260.0 * v)

	func _inside() -> bool:
		return absf(p - target) <= band * 0.5

	func _try_lock() -> void:
		if done:
			return
		if armed and _inside():
			cue("p2_machine", -5.0)
			stage += 1
			if stage >= stages:
				win()
			else:
				_new_band()
		else:
			fail()
			stability = 0.0
			armed = false
			disarm = 0.9
			p = clampf(p + rng.randf_range(-0.3, 0.3), 0.02, 0.98)

	func _pointer(event: InputEvent) -> void:
		if done:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if MINUS.has_point(event.position):
					hold_minus = true
				elif PLUS.has_point(event.position):
					hold_plus = true
				elif LOCK.has_point(event.position):
					_try_lock()
				elif event.position.distance_to(CENTER) <= RADIUS + 60.0:
					dragging = true
					drag_x = event.position.x
			else:
				dragging = false
				hold_minus = false
				hold_plus = false
		elif event is InputEventMouseMotion and dragging:
			p = clampf(p + (event.position.x - drag_x) * 0.0016, 0.0, 1.0)
			drag_x = event.position.x

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_try_lock()
			return true
		return false

	func _process(delta: float) -> void:
		super(delta)
		if done:
			return
		var wob := (sin(t * 1.9) + sin(t * 3.1 + 1.7) * 0.6) * 0.5
		p += wob * drift * 0.17 * delta
		if gust > 0.0:
			p += sin(t * 7.3) * gust * 0.11 * delta
		var dir := 0.0
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			dir -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			dir += 1.0
		if hold_minus:
			dir -= 1.0
		if hold_plus:
			dir += 1.0
		p = clampf(p + dir * 0.24 * delta, 0.0, 1.0)
		if _inside():
			stability += delta
			disarm = 0.9
			if stability >= hold:
				if not armed:
					cue("p2_pulse", -7.0)
				armed = true
		else:
			stability = maxf(0.0, stability - delta * 1.7)
			disarm -= delta
			if disarm <= 0.0:
				armed = false
		queue_redraw()

	func progress_text() -> String:
		return "İŞLEM TAMAM" if done else "KADEME   %d / %d      DENGE   %02d%%" % [stage + 1, stages, mini(100,int(stability/hold*100.0))]

	func solve_for_test() -> void:
		if done:
			return
		while stage < stages:
			p = target
			stability = hold
			armed = true
			_try_lock()

	func _draw() -> void:
		draw_circle(CENTER,199.,Color("31261f"))
		draw_circle(CENTER,192.,Color("485249"))
		draw_circle(CENTER,186.,Color("141b16"))
		for i in 240:
			var rust := CENTER+Vector2.from_angle(i*2.395)*float(187+i%11)
			draw_circle(rust,1.+i%3,Color("91553777"))
		for i in 101:
			var axis := Vector2.from_angle(_angle(i*.01))
			draw_line(CENTER+axis*178.,CENTER+axis*(163. if i%5==0 else 171.),Color("adb7a9"),1.4,true)
			if i%10==0:
				var mark := CENTER+axis*138.
				text_c(K.MONO,mark.x,mark.y+6.,str(i if gust>0. else int(i/10.)),18,MILK)
		for side in [-1,1]:
			var x := 720.+float(side)*384.
			for i in 44:
				var y := 542.-i*7.
				var level := p if side<0 else stability/hold
				draw_rect(Rect2(x-28.,y,56.,4.),MINT if i<level*44 else Color("27332c"))
				if i%5==0: draw_line(Vector2(x+34.,y),Vector2(x+44.,y),STEEL,2.)
			text_c(K.MONO,x,581.,("%02d" % int(p*100.) if side<0 else "%.1f s" % stability),22,MILK)
		draw_arc(CENTER, RADIUS - 26.0, 0.0, TAU, 72, Color("22303255"), 2.0)
		for i in 11:
			var v := float(i) / 10.0
			var a := _angle(v)
			var dir := Vector2(cos(a), sin(a))
			draw_line(CENTER + dir * (RADIUS - 12.0), CENTER + dir * (RADIUS + 12.0), MILK.darkened(0.4), 2.5)
		var a0 := _angle(clampf(target - band * 0.5, 0.0, 1.0))
		var a1 := _angle(clampf(target + band * 0.5, 0.0, 1.0))
		draw_arc(CENTER, RADIUS, a0, a1, 24, Color(MINT.r, MINT.g, MINT.b, 0.85), 18.0)
		var na := _angle(p)
		var tip := CENTER + Vector2(cos(na), sin(na)) * (RADIUS - 24.0)
		draw_line(CENTER, tip, AMBER, 5.0)
		draw_circle(CENTER, 12.0, AMBER)
		draw_circle(CENTER, 5.0, Color("101314"))
		text_c(K.HEAD, CENTER.x, CENTER.y + 69., "AKIŞ" if gust>0. else "BASINÇ", 22, MILK.darkened(0.2))
		text_c(K.MONO, CENTER.x, CENTER.y + 103., ("%02d" % int(p * 99.0) if gust>0. else "%.1f bar" % (p*10.)), 30, MINT if _inside() else AMBER)
		draw_rect(METER.grow(4.0), Color("101a1c"))
		draw_rect(Rect2(METER.position,Vector2(METER.size.x*clampf(stability/hold,0.,1.),METER.size.y)),MINT)
		text_c(K.HEAD, 720.0, 594.0, "KİLİT HAZIR" if armed and _inside() else "DENGE", 18, MINT if armed else MILK)
		for i in stages:
			var px := 720.0 - 24.0 * float(stages - 1) + 48.0 * float(i)
			draw_circle(Vector2(px, 525.0), 8.0, MINT if i < stage else STEEL)
		draw_rect(MINUS, Color("131e20"), true)
		draw_rect(MINUS, MILK.darkened(0.5), false, 2.0)
		draw_rect(PLUS, Color("131e20"), true)
		draw_rect(PLUS, MILK.darkened(0.5), false, 2.0)
		text_c(K.HEAD, MINUS.get_center().x, MINUS.get_center().y + 10., "−", 30, MILK)
		text_c(K.HEAD, PLUS.get_center().x, PLUS.get_center().y + 10., "+", 30, MILK)
		draw_rect(LOCK, MINT if armed and _inside() else Color("131e20"), true)
		draw_rect(LOCK, MINT if armed else MILK.darkened(0.5), false, 2.0)
		text_c(K.HEAD, LOCK.get_center().x, LOCK.get_center().y + 7., "KİLİTLE", 21, Color("101314") if armed and _inside() else MILK)
		overlays()

# ------------------------------------------------------------------ sequence

class SequenceGame extends Base:
	const PAD_W := 450.0
	const PAD_H := 150.0

	var labels: Array = ["A", "B", "C", "D"]
	var seq: Array = []
	var length := 4
	var beat := 0.65
	var phase := 0
	var play_t := 0.0
	var step := 0
	var last_step := -1
	var lit := -1

	func setup(p: Dictionary) -> void:
		super(p)
		length = int(p.get("len", 4))
		beat = float(p.get("beat", 0.65))
		var src: Array = p.get("labels", ["A", "B", "C", "D"])
		labels.clear()
		for s in src:
			labels.append(str(s))
		_new_seq()

	func _new_seq() -> void:
		seq.clear()
		for i in length:
			var symbol := rng.randi_range(0, labels.size()-1)
			if i>0 and seq[i-1]==symbol: symbol = (symbol+rng.randi_range(1,labels.size()-1))%labels.size()
			seq.append(symbol)
		phase = 0
		play_t = -.85
		step = 0
		last_step = -1
		lit = -1

	func _pad_rect(i: int) -> Rect2:
		var col := i % 2
		var row := i / 2
		return Rect2(250.0 + col * (PAD_W + 40.0), 236.0 + row * (PAD_H + 36.0), PAD_W, PAD_H)

	func _press(i: int) -> void:
		if done or phase != 1:
			return
		if i == seq[step]:
			step += 1
			cue("p2_pulse", -7.0)
			if step >= seq.size():
				win()
		else:
			fail()
			phase = 0
			play_t = -.85
			step = 0
			last_step = -1
			lit = -1

	func _pointer(event: InputEvent) -> void:
		if done or phase != 1:
			return
		for i in labels.size():
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _pad_rect(i).has_point(event.position):
				_press(i)

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		var idx := -1
		match event.keycode:
			KEY_1, KEY_KP_1: idx = 0
			KEY_2, KEY_KP_2: idx = 1
			KEY_3, KEY_KP_3: idx = 2
			KEY_4, KEY_KP_4: idx = 3
			_: return false
		_press(idx)
		return true

	func _process(delta: float) -> void:
		super(delta)
		if done:
			return
		if phase == 0:
			play_t += delta
			if play_t < 0.: return
			var idx := int(play_t / beat)
			if idx >= seq.size():
				phase = 1
				lit = -1
			else:
				var within := fmod(play_t, beat)
				var on := beat * 0.55
				lit = seq[idx] if within < on else -1
				if idx != last_step:
					last_step = idx
					if lit >= 0:
						cue("watcher_ping", -8.0)
		queue_redraw()

	func progress_text() -> String:
		if done:
			return "KİLİT AÇIK"
		if phase == 0:
			return "SİNYALİ İZLE"
		return "ADIM   %d / %d" % [step, seq.size()]

	func solve_for_test() -> void:
		if done:
			return
		phase = 1
		step = 0
		while step < seq.size() and not done:
			_press(seq[step])

	func _draw() -> void:
		for i in labels.size():
			var r := _pad_rect(i)
			var color: Color = MINT.lightened(.28)
			var is_lit := lit == i
			draw_rect(r, Color(color.r, color.g, color.b, 0.85) if is_lit else Color(color.r * 0.16, color.g * 0.16, color.b * 0.18, 1.0), true)
			draw_rect(r, color if is_lit else color.darkened(0.45), false, 3.0)
			for j in 41:
				var px := r.position.x+25.+j*10.
				var amp := 2.+absf(sin(j*(i+1)*.17+t*float(is_lit)))*(15. if is_lit else 6.)
				draw_line(Vector2(px,r.end.y-20.-amp),Vector2(px,r.end.y-20.+amp),MILK if is_lit else MINT,3.)
			if is_lit:
				draw_rect(r.grow(7.0), Color(color.r, color.g, color.b, 0.3 * pulse()), false, 3.0)
			text_c(K.HEAD, r.get_center().x, r.get_center().y - 14.0, str(labels[i]), 26, Color("101314") if is_lit else MILK)
			text_c(K.MONO, r.get_center().x, r.get_center().y + 22.0, str(i + 1), 18, Color("101314") if is_lit else MILK.darkened(0.4))
		if phase == 0:
			text_c(K.HEAD, 720.0, 214.0, "İZLE", 24, AMBER)
		else:
			text_c(K.HEAD, 720.0, 214.0, "TEKRARLA", 24, MINT)
			for i in seq.size():
				var px := 720.0 - 14.0 * float(seq.size() - 1) + 28.0 * float(i)
				draw_circle(Vector2(px, 640.0), 7.0, MINT if i < step else STEEL)
		overlays()

# ------------------------------------------------------------------ wave sync

class WaveSync extends Base:
	const SCOPE := Rect2(142, 224, 1156, 345)
	const LOCK := Rect2(620, 630, 200, 58)

	var freq := 1.4
	var phase := 0.0
	var t_freq := 1.4
	var t_phase := 0.0
	var wander := false
	var invert := false
	var q := 0.0
	var meter := 0.0
	var armed := false
	var dragging := false
	var drag_at := Vector2.ZERO

	func setup(p: Dictionary) -> void:
		super(p)
		wander = bool(p.get("wander", false))
		invert = bool(p.get("invert", false))
		t_freq = p.get("freq",2.45)
		t_phase = p.get("phase",1.1)
		freq = 1.4
		phase = 0.0
		q = 0.0
		meter = 0.0
		armed = false

	func _wave_y(x: float, f: float, ph: float) -> float:
		return sin((x-.5) * f * TAU + ph)

	func _quality() -> float:
		var drift := absf(angle_difference(phase,t_phase))
		return 1.-clampf(maxf(absf(freq-t_freq)*.98,drift*.50),0.,1.)

	func _try_lock() -> void:
		if done:
			return
		if armed and q > 0.8:
			cue("p2_machine", -5.0)
			win()
		else:
			fail()
			meter = 0.
			armed = false

	func _pointer(event: InputEvent) -> void:
		if done:
			return
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				phase = fmod(phase + 0.22, TAU)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				phase = fmod(phase - 0.22, TAU)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					if LOCK.has_point(event.position):
						_try_lock()
					elif SCOPE.has_point(event.position):
						dragging = true
						drag_at = event.position
				else:
					dragging = false
		elif event is InputEventMouseMotion and dragging:
			freq = clampf(freq + (event.position.x - drag_at.x) * 0.006, 0.6, 3.2)
			phase = fmod(phase + (event.position.y - drag_at.y) * 0.02, TAU)
			drag_at = event.position

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_try_lock()
			return true
		return false

	func _process(delta: float) -> void:
		super(delta)
		if done:
			return
		if wander:
			t_freq = 2.58 + .19*sin(t*.48)
			t_phase = 1.74 + .32*sin(t*.55)
		var dir := 0.0
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			dir -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			dir += 1.0
		freq = clampf(freq + dir * 1.05 * delta, 0.6, 3.2)
		var ph_dir := 0.0
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			ph_dir -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			ph_dir += 1.0
		phase = fmod(phase + ph_dir * 2.0 * delta, TAU)
		q = _quality()
		if q > 0.86:
			meter = minf(1.,meter+delta/1.45)
			if not armed and meter >= 1.0:
				cue("p2_pulse", -7.0)
			armed = meter >= 1.0
		else:
			meter = maxf(0.0, meter - delta * 0.8)
			if meter < 1.0:
				armed = false
		queue_redraw()

	func progress_text() -> String:
		return "EŞLEŞME   %d%%" % int(q*100.)

	func solve_for_test() -> void:
		if done:
			return
		freq = t_freq
		phase = fmod(t_phase, TAU)
		q = 1.0
		meter = 1.0
		armed = true
		_try_lock()

	func _trace(f: float, ph: float, color: Color, width: float) -> void:
		var pts := PackedVector2Array()
		var n := 96
		for i in n:
			var x := float(i) / float(n - 1)
			pts.append(Vector2(SCOPE.position.x + x * SCOPE.size.x, SCOPE.get_center().y + _wave_y(x, f, ph) * 110.0))
		draw_polyline(pts, color, width)

	func _draw() -> void:
		draw_rect(SCOPE, Color("0a1416"))
		for i in 81:
			var x_tick := SCOPE.position.x+SCOPE.size.x*i/80.
			draw_line(Vector2(x_tick,SCOPE.get_center().y-5),Vector2(x_tick,SCOPE.get_center().y+5),STEEL,1.)
		draw_rect(SCOPE, STEEL, false, 2.0)
		for i in 13:
			var x := SCOPE.position.x + SCOPE.size.x * float(i) / 12.0
			draw_line(Vector2(x, SCOPE.position.y), Vector2(x, SCOPE.end.y), Color("1c2a2c"), 1.0)
		for i in 5:
			var y := SCOPE.position.y + SCOPE.size.y * float(i) / 4.0
			draw_line(Vector2(SCOPE.position.x, y), Vector2(SCOPE.end.x, y), Color("1c2a2c"), 1.0)
		draw_line(Vector2(SCOPE.position.x, SCOPE.get_center().y), Vector2(SCOPE.end.x, SCOPE.get_center().y), Color("2c3d40"), 1.5)
		_trace(t_freq,t_phase+PI if invert else t_phase,MINT,5.)
		_trace(freq,phase,AMBER,3.)
		text_c(K.HEAD,440.,209.,"HEDEF    /    %1.2f Hz     %d°" % [t_freq,roundi(rad_to_deg(wrapf(t_phase,-PI,PI)))],20,MINT)
		text_c(K.HEAD,1000.,209.,"GİRİŞ    /    %1.2f Hz     %d°" % [freq,roundi(rad_to_deg(wrapf(phase,-PI,PI)))],20,AMBER)
		draw_rect(Rect2(430, 600, 580, 16).grow(4.0), Color("101a1c"))
		draw_rect(Rect2(430, 600, 580.0 * clampf(meter, 0.0, 1.0), 16), MINT, true)
		text_c(K.HEAD,720.,585.,"KİLİT HAZIR" if armed else "SİNYAL DENGESİ",19,MINT if armed else MILK)
		draw_rect(LOCK, MINT if armed else Color("131e20"), true)
		draw_rect(LOCK, MINT if armed else MILK.darkened(0.5), false, 2.0)
		text_c(K.HEAD, LOCK.get_center().x, LOCK.get_center().y + 7., "KİLİTLE", 21, Color("101314") if armed else MILK)
		overlays()

# ------------------------------------------------------------------ sorting

class SortTrays extends Base:
	const TRAY_A := Rect2(280, 470, 400, 210)
	const TRAY_B := Rect2(760, 470, 400, 210)
	const ACCEPT := [[0, 1], [2, 3]]

	var queue: Array = []
	var total := 6
	var placed := 0
	var choice := -1

	func setup(p: Dictionary) -> void:
		super(p)
		total = int(p.get("total", 6))
		queue.clear()
		for i in total:
			queue.append(rng.randi_range(0, 3))
		placed = 0
		choice = -1

	func _confirm() -> void:
		if done or queue.is_empty() or choice < 0:
			return
		var glyph: int = queue[0]
		if ACCEPT[choice].has(glyph):
			queue.pop_front()
			placed += 1
			choice = -1
			cue("p2_pickup", -6.0)
			if placed >= total:
				win()
		else:
			fail()
			choice = -1

	func _pointer(event: InputEvent) -> void:
		if done:
			return
		if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			return
		for i in 2:
			var tray: Rect2 = TRAY_A if i == 0 else TRAY_B
			if tray.has_point(event.position):
				if choice == i:
					_confirm()
				else:
					choice = i
					cue("p2_pulse", -9.0)

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		match event.keycode:
			KEY_LEFT:
				choice = 0
				cue("p2_pulse", -9.0)
			KEY_RIGHT:
				choice = 1
				cue("p2_pulse", -9.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
			_:
				return false
		return true

	func progress_text() -> String:
		return "NUMUNE   %d / %d" % [placed, total]

	func solve_for_test() -> void:
		if done:
			return
		while not queue.is_empty() and not done:
			choice = 0 if ACCEPT[0].has(queue[0]) else 1
			_confirm()

	func _draw() -> void:
		if queue.is_empty():
			overlays()
			return
		var glyph: int = queue[0]
		var color: Color = INKS[glyph % 4]
		for side in [-1.,1.]:
			var origin := Vector2(720.+side*344.,318.)
			draw_circle(origin,116.,Color("101e19"))
			draw_arc(origin,116.,0.,TAU,80,STEEL,2.,true)
			for j in 56:
				var cell := origin+Vector2.from_angle(j*2.399+t*.03)*sqrt(j/56.)*94.
				var radius := 4.+3.*sin(j*4.7+t)+j%6
				draw_circle(cell,radius,Color("4e9a8434"))
				draw_arc(cell,radius,0.,TAU,15,Color("4e9a8477"),1.,true)
				draw_circle(cell+Vector2(2,-1),radius*.32,MINT)
			draw_line(origin-Vector2(125,0),origin+Vector2(125,0),Color("d8ddd655"))
			draw_line(origin-Vector2(0,125),origin+Vector2(0,125),Color("d8ddd655"))
		draw_circle(Vector2(720, 300), 74.0, Color("0d181a"))
		draw_arc(Vector2(720, 300), 74.0, 0.0, TAU, 40, color, 3.0 + 1.5 * pulse())
		draw_glyph(Vector2(720, 300), 38.0, glyph, color)
		text_c(K.HEAD, 720.0, 396.0, "NUMUNE", 18, MILK.darkened(0.35))
		var upcoming := mini(4, maxi(0, queue.size() - 1))
		for i in upcoming:
			var x := 720.0 - 44.0 * float(upcoming) + 88.0 * float(i) + 44.0
			draw_circle(Vector2(x, 448.0), 17.0, Color("0d181a"))
			draw_glyph(Vector2(x, 448.0), 10.0, queue[i + 1], INKS[queue[i + 1] % 4].darkened(0.2))
		for i in 2:
			var tray: Rect2 = TRAY_A if i == 0 else TRAY_B
			var picked := choice == i
			draw_rect(tray, Color("0c1517"), true)
			draw_rect(tray, MINT if picked else STEEL, false, 3.0 if picked else 2.0)
			text_c(K.HEAD, tray.get_center().x, tray.position.y + 45.0, "KÜLTÜR" if i == 0 else "ARŞİV", 26, MILK)
			for g in 2:
				var gx := tray.get_center().x - 60.0 + 120.0 * float(g)
				draw_glyph(Vector2(gx, tray.get_center().y + 22.0), 24.0, ACCEPT[i][g], INKS[ACCEPT[i][g] % 4])
			if picked:
				text_c(K.HEAD, tray.get_center().x, tray.end.y - 17.0, "ONAYLA", 19, MINT)
		overlays()

# ------------------------------------------------------------------ route trace

class RouteTrace extends Base:
	const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	const CELL := 108.0
	const PITCH := Vector2(172.,CELL)
	const ORIGIN := Vector2(204, 202)
	const COLS := 6
	const ROWS := 4
	const VERIFY := Rect2(600, 654, 240, 56)

	var tiles := {}
	var start := Vector2i.ZERO
	var goal := Vector2i.ZERO
	var path: Array = []
	var cx := 0
	var cy := 0
	var flow_t := -1.0

	func setup(_p: Dictionary) -> void:
		super(_p)
		_generate()

	func _idx(cell: Vector2i) -> int:
		return cell.y * COLS + cell.x

	func _pos_of(i: int) -> Vector2i:
		return Vector2i(i % COLS, i / COLS)

	func _in_grid(cell: Vector2i) -> bool:
		return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS

	func _cell_center(cell: Vector2i) -> Vector2:
		return ORIGIN + (Vector2(cell)+Vector2(.5,.5))*PITCH

	func _generate() -> void:
		start = Vector2i(0, rng.randi_range(0, ROWS - 1))
		goal = Vector2i(COLS - 1, rng.randi_range(0, ROWS - 1))
		var visited := {}
		path.clear()
		_dfs(start, goal, visited, path)
		tiles.clear()
		for cell in path:
			tiles[_idx(cell)] = {"open": [false, false, false, false], "rot": 0}
		for i in path.size():
			var cell: Vector2i = path[i]
			var tile: Dictionary = tiles[_idx(cell)]
			var opens: Array = tile["open"]
			if i == 0:
				opens[3] = true
			if i == path.size() - 1:
				opens[1] = true
			if i > 0:
				opens[_dir_between(cell, path[i - 1])] = true
			if i < path.size() - 1:
				opens[_dir_between(cell, path[i + 1])] = true
		for y in ROWS:
			for x in COLS:
				var i := _idx(Vector2i(x, y))
				if tiles.has(i):
					continue
				if rng.randf() < 0.45:
					continue
				var kind := rng.randi_range(0, 3)
				var opens: Array = [false, false, false, false]
				match kind:
					0:
						opens[0] = true
						opens[2] = true
					1:
						opens[0] = true
						opens[1] = true
					2:
						opens[0] = true
						opens[1] = true
						opens[2] = true
					3:
						opens[1] = true
						opens[2] = true
				tiles[i] = {"open": opens, "rot": rng.randi_range(0, 3)}
		for i in tiles:
			tiles[i]["rot"] = rng.randi_range(0, 3)
		# Both terminals start blocked, so even a lucky random layout
		# requires at least two different tiles to be turned before testing.
		for terminal: Vector2i in [start,goal]:
			var side := 3 if terminal==start else 1
			var tile: Dictionary = tiles[_idx(terminal)]
			while _opens(_idx(terminal))[side]: tile.rot = (tile.rot+1)%4

	func _dir_between(from: Vector2i, to: Vector2i) -> int:
		var d: Vector2i = to - from
		for i in 4:
			if DIRS[i] == d:
				return i
		return 3

	func _dfs(node: Vector2i, target: Vector2i, visited: Dictionary, route: Array) -> bool:
		visited[node] = true
		route.append(node)
		if node == target:
			return true
		var order: Array = [0, 1, 2, 3]
		order.shuffle()
		if rng.randf() < 0.55:
			var biased: Array = [1]
			for d in order:
				if d != 1:
					biased.append(d)
			order = biased
		for d in order:
			var nxt: Vector2i = node + DIRS[d]
			if _in_grid(nxt) and not visited.has(nxt):
				if _dfs(nxt, target, visited, route):
					return true
		route.pop_back()
		return false

	func _opens(i: int) -> Array:
		var cell: Dictionary = tiles[i]
		var rot: int = cell["rot"]
		var src: Array = cell["open"]
		var out: Array = []
		for d in 4:
			out.append(src[(d - rot + 4) % 4])
		return out

	var fed := {}

	func _flow() -> bool:
		fed.clear()
		var s := _idx(start)
		if not tiles.has(s) or not _opens(s)[3]:
			return false
		var seen := fed
		var stack: Array = [s]
		seen[s] = 3
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var opens := _opens(i)
			var pos := _pos_of(i)
			for d in 4:
				if not opens[d]:
					continue
				var np: Vector2i = pos + DIRS[d]
				if not _in_grid(np):
					continue
				var ni := _idx(np)
				if not tiles.has(ni) or seen.has(ni):
					continue
				if _opens(ni)[(d + 2) % 4]:
					seen[ni] = (d+2)%4
					stack.append(ni)
		var g := _idx(goal)
		return seen.has(g) and tiles.has(g) and _opens(g)[1]

	func _rotate(i: int) -> void:
		if not tiles.has(i) or flow_t>=0.:
			return
		tiles[i]["rot"] = (tiles[i]["rot"] + 1) % 4
		cue("crank", -7.0)

	func _verify() -> void:
		if done or flow_t >= 0.0:
			return
		if _flow():
			flow_t = 0.0
			cue("p2_machine", -5.0)
		else:
			fail()
			cue("hull_scrape", -6.0)

	func _pointer(event: InputEvent) -> void:
		if done:
			return
		if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			return
		if VERIFY.has_point(event.position):
			_verify()
			return
		var local: Vector2 = event.position - ORIGIN
		if local.x < 0.0 or local.y < 0.0:
			return
		var cell := Vector2i(int(local.x / PITCH.x), int(local.y / CELL))
		if _in_grid(cell) and tiles.has(_idx(cell)):
			cx = cell.x
			cy = cell.y
			_rotate(_idx(cell))

	func key_input(event: InputEvent) -> bool:
		if done or not key_down(event):
			return false
		match event.keycode:
			KEY_UP: cy = maxi(0, cy - 1)
			KEY_DOWN: cy = mini(ROWS - 1, cy + 1)
			KEY_LEFT: cx = maxi(0, cx - 1)
			KEY_RIGHT: cx = mini(COLS - 1, cx + 1)
			KEY_SPACE: _rotate(_idx(Vector2i(cx, cy)))
			KEY_ENTER, KEY_KP_ENTER: _verify()
			_: return false
		return true

	func _process(delta: float) -> void:
		super(delta)
		if flow_t >= 0.0:
			flow_t += delta
			if flow_t > 0.8:
				win()

	func progress_text() -> String:
		if flow_t >= 0.0:
			return "AKIŞ SAĞLANDI"
		return "HAT KOPUK" if not _flow() else "HAT HAZIR"

	func solve_for_test() -> void:
		if done:
			return
		for cell in path:
			tiles[_idx(cell)]["rot"] = 0
		if _flow():
			flow_t = 1.0
			win()

	func _draw() -> void:
		_flow()
		for y in ROWS:
			for x in COLS:
				var cell := Vector2i(x, y)
				var i := _idx(cell)
				var r := Rect2(ORIGIN + Vector2(cell) * PITCH, PITCH)
				draw_rect(r, Color("0d100f") if not tiles.has(i) else Color("111915"), true)
				draw_rect(r.grow(-3), Color("45564e75"), false, 1.0)
				if not tiles.has(i):
					continue
				var opens := _opens(i)
				var c := _cell_center(cell)
				draw_circle(c,46.,Color("19221e"))
				draw_arc(c,46.,0.,TAU,48,STEEL,2.,true)
				var pipe_color := MINT if fed.has(i) else Color("68726a")
				for d in 4:
					if opens[d]:
						var end := c+Vector2(DIRS[d])*PITCH*.5
						draw_line(c,end,Color("090e0b"),26.)
						draw_line(c,end,pipe_color,19.)
						draw_line(c,end,pipe_color.lightened(.25),5.)
						if fed.has(i):
							var progress := fmod(t*1.5,1.)
							draw_circle(c.lerp(end,1.-progress if fed[i]==d else progress),3.,MILK)
				draw_circle(c, 8.0, pipe_color.darkened(0.3))
		var sp := _cell_center(start)
		draw_rect(Rect2(sp - Vector2(PITCH.x * 0.5 + 26.0, 20.0), Vector2(26.0, 40.0)), Color("123438"), true)
		draw_rect(Rect2(sp - Vector2(PITCH.x * 0.5 + 26.0, 20.0), Vector2(26.0, 40.0)), MINT, false, 2.0)
		var gp := _cell_center(goal)
		draw_rect(Rect2(gp + Vector2(PITCH.x * 0.5, -20.0), Vector2(26.0, 40.0)), Color("342812"), true)
		draw_rect(Rect2(gp + Vector2(PITCH.x * 0.5, -20.0), Vector2(26.0, 40.0)), AMBER, false, 2.0)
		text_c(K.HEAD, sp.x - PITCH.x * 0.5 - 66.0, sp.y - 10.0, "GİRİŞ", 16, MINT)
		text_c(K.HEAD, gp.x + PITCH.x * 0.5 + 66.0, gp.y - 10.0, "ÇIKIŞ", 16, AMBER)
		var cursor := _cell_center(Vector2i(cx, cy))
		var half := PITCH * 0.5 - Vector2(4,4)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var cc := cursor + corner*half
			draw_line(cc, cc - Vector2(corner.x * 16.0, 0), AMBER, 3.0)
			draw_line(cc, cc - Vector2(0, corner.y * 16.0), AMBER, 3.0)
		draw_rect(VERIFY, MINT if _flow() else Color("131e20"), true)
		draw_rect(VERIFY, MINT if _flow() else MILK.darkened(0.5), false, 2.0)
		text_c(K.HEAD, VERIFY.get_center().x, VERIFY.get_center().y + 7.0, "AKIŞI DOĞRULA", 21, Color("101314") if _flow() else MILK)
		overlays()
