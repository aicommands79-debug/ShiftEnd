extends Control
## Every pointer keeps its initial role until release, even across buttons.
const K := preload("res://ui/kit.gd")
const Operator := preload("res://scripts/operator.gd")
const STICK := Vector2(220,598)
const PANEL := Color("091113ba")
const RIM := Color("99afa886")
const ICE := Color("c2c7b8")
const GOLD := Color("c4b089")
const PAUSE := Rect2(1302,38,94,101)
const LOG := Rect2(908,38,382,101)
signal pause_requested
var game: Node3D
var me: Operator
var log_open := false
var _roles: Dictionary[int,String] = {}
var _base := STICK
var _cooldown := 0.0
var _mode := -1
var _layout_flags := -1
var _hint := 10.0
var _buttons: Dictionary[String,Rect2] = {}

func bind(shift: Node3D) -> void:
	game = shift
	me = shift.me
	me.touch_enabled = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout()

func reset() -> void:
	_roles.clear()
	me.touch_axis = Vector2.ZERO
	me.touch_run = false
	me.touch_low = false
	me.touch_use = false
	log_open = false
	game.hud.touch_log = false
	_base = STICK
	_cooldown = 0
	queue_redraw()

func _layout() -> void:
	var mode: int = 4 if me.shelter>=0 else (3 if game.feed >= 0 else me.hp_state)
	var flags := int(me.weapon>=0) + 2*int(me.has_cutter) + 4*int(game.surge_state==1) + 8*int(game.squad.get_child_count()>1) + 16*int(me.hand)
	if mode==_mode and flags==_layout_flags:
		return
	_layout_flags = flags
	if mode != _mode:
		reset()
		_mode = mode
	_buttons.clear()
	_buttons.pause = PAUSE
	if mode==4:
		_buttons.use = Rect2(600,655,240,95)
		return
	if mode == 3:
		_buttons.previous = Rect2(734,666,180,92)
		_buttons.next = Rect2(930,666,180,92)
		_buttons.close = Rect2(1126,666,244,92)
		return
	if mode == 2:
		_buttons.cycle = Rect2(552,656,336,92)
	if mode != 0:
		return
	_buttons.log = LOG
	_buttons.light = Rect2(44,147,126,84)
	_buttons.cell = Rect2(182,147,112,84)
	if game.squad.get_child_count()>1:
		_buttons.drop = Rect2(306,147,108,84)
	if game.surge_state == 1:
		_buttons.surge = Rect2(44,245,150,82)
	_buttons.low = Rect2(378,663,150,94)
	_buttons.use = Rect2(1064,496,148,148)
	_buttons.fire = Rect2(1226,482,170,170)
	for slot in 4:
		_buttons["slot%d"%slot] = Rect2(540+slot*122,666,116,92)
	if not me.probing() and me.hand>=Operator.Slot.RIVETER:
		_buttons.flash = Rect2(1250,338,146,126)
	_buttons.relic = Rect2(1220,666,176,92)
	_buttons.scout = Rect2(1040,666,164,92)


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if not game.active or game.locked:
		return
	get_viewport().set_input_as_handled()
	_layout()
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			_release(event.index)
		else:
			_press(event.index,event.position)
	elif event is InputEventScreenDrag:
		var role: String = _roles.get(event.index,"")
		if role=="move":
			var v: Vector2 = event.position-_base
			me.touch_run = v.length() > 111.0
			me.touch_axis = v.normalized()*clampf((v.length()-9.0)/73.0,0.0,1.0)
		elif role=="aim" or (role in ["fire","use"] and not _roles.values().has("aim")):
			# relative is in the same 1440x810 canvas units on all displays.
			me.aim_delta(event.relative*2.35)

func _press(index: int, pos: Vector2) -> void:
	if log_open:
		reset()
		return
	for role: String in _buttons:
		if not _buttons[role].has_point(pos):
			continue
		if _roles.values().has(role):
			return
		# The weapon buttons are hidden while the cutter reads a locker door.
		if role in ["flash"] and me.hand==Operator.Slot.CUTTER and _at_locker():
			return
		_roles[index] = role
		match role:
			"pause": pause_requested.emit()
			"log":
				reset()
				log_open = true
				game.hud.touch_log = true
			"cycle": game._spectate(true)
			"previous": game._feed(game.feed-1)
			"next": game._feed(game.feed+1)
			"close": game.close_feed()
			"low": me.touch_low = not me.touch_low
			"use":
				me.touch_use = true
				me.command.emit("use")
			"fire": _fire(role)
			_: me.command.emit(role)
		return
	if _mode != 0:
		return
	if pos.x < 590 and pos.y > 255:
		if not _roles.values().has("move"):
			_base = pos
			_roles[index] = "move"
	elif not _roles.values().has("aim"):
		_roles[index] = "aim"

func _release(index: int) -> void:
	match _roles.get(index,""):
		"move":
			me.touch_axis = Vector2.ZERO
			me.touch_run = false
			_base = STICK
		"use": me.touch_use = false
	_roles.erase(index)

func _fire(role: String) -> void:
	me.command.emit(role)
	if me.hand==Operator.Slot.CUTTER and role=="fire" and _at_locker():
		_cooldown = .62
	elif not me.probing() and me.hand>=Operator.Slot.RIVETER:
		_cooldown = game.WEAPON_CD[2 if me.deep and me.weapon==0 else me.weapon]

func _at_locker() -> bool:
	return game.target>=0 and game.items[game.target].kind=="refuge"

func _process(dt: float) -> void:
	if not game.active or game.locked:
		return
	_layout()
	_cooldown -= dt
	_hint -= dt
	if _mode==0 and not me.probing() and me.hand>=Operator.Slot.RIVETER and _cooldown<=0 and not (me.hand==Operator.Slot.CUTTER and _at_locker()):
		if _roles.values().has("fire") and me.ammo>=game.WEAPON_COST[me.weapon]:
			_fire("fire")
	queue_redraw()

func _text(at: Vector2, caption: String, sz: int, color: Color) -> void:
	caption = K.t(caption)
	var p := at + Vector2(-150,sz*.35)
	draw_string_outline(K.HEAD,p,caption,HORIZONTAL_ALIGNMENT_CENTER,300,sz,4,Color("00000088"))
	draw_string(K.HEAD,p,caption,HORIZONTAL_ALIGNMENT_CENTER,300,sz,color)

func _key(id: String, title: String, sub: String="", tint: Color=K.WHITE, active: bool=false) -> void:
	var rect := _buttons[id]
	var point := rect.get_center()
	var pressed := active or _roles.values().has(id)
	var edge := tint if pressed or tint!=K.WHITE else RIM
	var fill := Color("4e9a84d0") if pressed else PANEL
	if id in ["use","fire","flash"]:
		var r := rect.size.y*.5
		draw_circle(point,r,fill,true,-1,true)
		draw_circle(point,r,edge,false,2.2,true)
		if id=="fire":
			draw_arc(point,r-9,.1,PI-.1,40,edge,3,true)
			draw_arc(point,r-9,PI+.1,TAU-.1,40,edge,3,true)
	else:
		draw_rect(rect,fill)
		draw_rect(rect,edge,false,1.5)
		draw_line(rect.position,rect.position+Vector2(20,0),tint,3)
	_text(point-Vector2(0,11 if sub else 0),title,34 if id=="fire" else 26,tint)
	if sub:
		_text(point+Vector2(0,19),sub,21,K.WHITE)

func _stick() -> void:
	var knob := _base + me.touch_axis*77
	var edge := GOLD if me.touch_run and not me.touch_low else RIM
	draw_circle(_base,108,Color("0b141956"),true,-1,true)
	draw_circle(_base,108,edge,false,2.5,true)
	draw_circle(knob,39,Color("e2f5eb4a"),true,-1,true)
	draw_circle(knob,39,Color("f0ffefe0"),false,2,true)
	for i in 2:
		var p := _base-Vector2(0,126+i*10)
		draw_polyline(PackedVector2Array([p+Vector2(-14,8),p,p+Vector2(14,8)]),edge,4,true)
	if _hint>0 and not _roles.values().has("move"):
		_text(_base+Vector2(0,142),"MOVE  /  PUSH TO RUN",23,K.WHITE)
	if me.stamina<99.8:
		draw_arc(_base,117,PI*.20,PI*.20+PI*.60*me.stamina*.01,44,GOLD,5,true)

func _draw() -> void:
	if not is_instance_valid(me) or not game.active or game.startle.face>=0 or log_open:
		return
	# Pickups and network updates can arrive between _process and redraw.
	_layout()
	_key("pause","")
	for x in [-8,8]:
		draw_rect(Rect2(PAUSE.get_center()+Vector2(x-4,-16),Vector2(8,32)),K.WHITE)
	if _mode==4:
		_key("use","LEAVE","",GOLD)
		return
	if _mode==3:
		_key("previous","‹  PREV")
		_key("next","NEXT  ›")
		_key("close","CLOSE FEED","",GOLD)
		return
	if _mode==2:
		_key("cycle","NEXT SURVIVOR","",GOLD)
	if _mode!=0:
		return
	_stick()
	draw_rect(LOG,RIM,false,1)
	_key("light","LAMP" if me.lit else "OFF","%d%%" % ceili(me.charge),GOLD if me.charge<17 else K.WHITE)
	_key("cell","CELL","× %d" % me.cells,ICE if me.cells>0 else K.FAINT)
	if _buttons.has("drop"):
		_key("drop","DROP")
	if _buttons.has("surge"):
		_key("surge","SURGE","14 SEC",GOLD)
	_key("low","STAND" if me.touch_low else "CROUCH","",K.WHITE,me.touch_low)
	var prompt: String = game.prompt()
	_key("use","USE","HOLD" if prompt.begins_with("HOLD") else "",GOLD if prompt.contains("E    /") else K.WHITE)
	var flash := "READY" if me.flash_cd<=0.0 else "%.1f s" % me.flash_cd
	if me.charge<2:
		flash = "LOW"
	if me.wound>0:
		_text(Vector2(720,553),"WOUNDED   /   EVADE FOR %d s" % ceili(me.wound),26,Color("ff7364"))
	if _hint>0 and not _roles.values().has("aim"):
		_text(Vector2(845,603),"DRAG TO LOOK",23,K.FAINT)
	for i in 4:
		_key("slot%d"%i,me.slot_name(i),str(i+1),GOLD if me.hand==i else K.FAINT,me.hand==i)
	_key("scout","SCOUT",str(ceili(game.spirit.next_scout)) if game.spirit.next_scout>0. else "X",ICE)
	_key("relic","RELIC",game.spirit.NAMES[me.relic] if me.relic>=0 else "—",GOLD)
	if me.probing() or (me.hand==Operator.Slot.CUTTER and _at_locker()):
		_key("fire","LISTEN","SHELTER" if me.has_cutter else "PROBE",GOLD)
		return
	if me.hand==Operator.Slot.WRENCH:
		_key("fire","SWING","WRENCH",GOLD)
		return
	if me.hand==Operator.Slot.LAMP or me.weapon<0:
		_key("fire","FLASH",flash,ICE)
		return
	_key("fire","FIRE","%02d" % me.ammo,GOLD)
	_key("flash","FLASH",flash,ICE)
