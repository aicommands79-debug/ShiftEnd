extends CanvasLayer
const K := preload("res://ui/kit.gd")
const L := preload("res://scripts/echo_layout.gd")
const MINT := Color("4e9a84")
const PEACH := Color("dca458")
const RED := Color("a63a3a")
const INK := Color("081018ef")
const MILK := Color("d8ddd6")
const SHADOW := Color("04090cb3")
const FAINT := Color("a7b2b3")
## Katman adları denetleyicideki TITLES5 / ZONES5 ile aynı; 4 ve 5 için
## echo_layout tabloları kısa kaldığından burada tutulur.
const STAGE_ZONES := ["","SIĞINAK 09","DENEY LABORATUVARI 12","SIĞINAK 13","BAĞLANTI TÜNELİ","TAHLİYE HANGARI"]
const STAGE_TITLES := ["","KIYI","SARNIÇ","KORO","TÜNEL","HANGAR"]
const DIRS := ["K","KD","D","GD","G","GB","B","KB"]
const SLOT_KEYS := ["lamp_battery","wrench","rivet_gun","probe_arc"]
const SLOT_NAMES := ["FENER","ANAHTAR","PERÇİN","PROB"]
const CELL := 14.
const PAD := {
	"pause":Rect2(1302,32,99,81),"map":Rect2(1125,32,158,81),"low":Rect2(363,678,139,92),
	"lamp":Rect2(37,144,123,78),"decoy":Rect2(1004,662,153,95),
	"flash":Rect2(1173,662,218,95),"use":Rect2(1180,512,199,130)
}
signal action(id: String)
var mobile := false
var field := Control.new()
var touch := Control.new()
var overlay := Control.new()
var film := ShaderMaterial.new()
var fx: ColorRect
var stage_label: Label
var room_label: Label
var task: Label
var state: Label
var hp: ColorRect
var sprint: ColorRect
var warning: Label
var toast: Label
var prompt: Label
var aim: ColorRect
var panel := ""
var choices: Array = []
var _toast_t := 0.
var _buttons: Dictionary = {}
var _meter: Array[ColorRect] = []
var marker: Label
var stick: ColorRect
var knob: ColorRect
var stage := 1
var inventory_panel: Control
var inventory_state: Dictionary = {}:
	set(value):
		inventory_state = value
		_paint_inventory()
		if _inv_built and is_instance_valid(inventory_panel): inventory_panel.show()
var _inv_built := false
var _slot_ui: Array[Dictionary] = []
var _spare_label: Label
var _extra_label: Label

func setup(is_touch: bool) -> void:
	layer = 10
	mobile = is_touch
	fx = K.box(self,Rect2(0,0,1440,810),Color.WHITE)
	film.shader = preload("res://shaders/echo_film.gdshader")
	fx.material = film
	for node: Control in [field,touch,overlay]:
		node.size = Vector2(1440,810)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)
	overlay.hide()
	touch.visible = mobile
	K.glass(field)
	stage_label = K.label(field,Rect2(62,41,418,29),"",K.HEAD,20,MINT)
	task = K.label(field,Rect2(62,68,427,45),"",K.HEAD,26)
	stage_label.hide()
	task.hide()
	room_label = _label(field,Rect2(504,36,432,38),"",21,MILK)
	warning = _label(field,Rect2(408,106,624,48),"",25,PEACH)
	toast = _label(field,Rect2(223,576,994,75),"",26,MILK)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt = _label(field,Rect2(420,461,600,52),"",27,MINT)
	aim = K.box(field,Rect2(718,403,4,4),MILK)
	aim.rotation = PI*.25
	aim.pivot_offset = Vector2(2,2)
	marker = _label(field,Rect2(0,0,310,38),"",21,MINT)
	var y := 700 if not mobile else 245
	state = K.label(field,Rect2(56,y+3,228,33),"",K.HEAD,21)
	K.box(field,Rect2(56,y+40,225,5),Color("384749"))
	hp = K.box(field,Rect2(56,y+40,225,5),MINT)
	K.box(field,Rect2(56,y+53,225,3),Color("384749"))
	sprint = K.box(field,Rect2(56,y+53,225,3),MILK)
	if not mobile:
		var guide := _label(field,Rect2(250,779,940,24),"WASD Yürü   SHIFT Koş   CTRL Çömel   F Fener   G/Sol Tık Ateş   Sağ Tık İkincil   1-4 Ekipman   R Doldur   C Üret   TAB Harita",14,K.FAINT)
		guide.hide()
	for i in 2:
		var x := (1010+i*201) if not mobile else (1014+i*169)
		var w := 188 if not mobile else (135 if i==0 else 196)
		if not mobile:
			
			_label(field,Rect2(x,716,w,47),["Q/X    SES YEMİ","SPACE    FLAŞ"][i],20,MILK)
		_meter.append(K.box(touch if mobile else field,Rect2(x,750 if mobile else 766,w,3),MINT))
	if mobile:
		# Invisible input regions are owned by the controller for multi-touch.
		for key: String in PAD:
			var r: Rect2 = PAD[key]
			_buttons[key] = K.box(touch,r,Color("0a1821ad"))
			K.box(touch,Rect2(r.position,Vector2(r.size.x,2)),Color("a0dcd592"))
			_label(touch,r,{"pause":"II","map":"HARİTA","use":"ETKİLEŞ","low":"ÇÖMEL","decoy":"SES YEMİ","flash":"FLAŞ","lamp":"FENER"}[key],25,MILK)
		stick = K.box(touch,Rect2(90,471,221,221),Color("111b2658"))
		stick.pivot_offset = stick.size*.5
		stick.rotation = PI*.25
		knob = K.box(touch,Rect2(171,553,58,58),Color("cceee485"))
		knob.pivot_offset = knob.size*.5
		knob.rotation = PI*.25
	_build_inventory()

func _label(parent: Node,r: Rect2,t: String,px: int,c: Color) -> Label:
	var l := K.label(parent,r,t,K.HEAD,px,c,HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_shadow_color",Color.BLACK)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_color_override("font_outline_color",Color("030508c8"))
	l.add_theme_constant_override("outline_size",5)
	return l

func message(line: String, hold := 4.) -> void:
	toast.text = K.t(line)
	_toast_t = hold
	toast.modulate.a = 1.

var _idle := 0.
var _held := -1
var _notice := 0.
var _last_goal := ""

func readout(dt: float,health: float,energy: float,low: bool,run: bool,flash: float,decoy: float,danger: float,shock: float,hurt: float) -> void:
	_sync_inventory()
	_toast_t = maxf(0,_toast_t-dt)
	toast.modulate.a = minf(1,_toast_t*2.)
	hp.scale.x = health*.01
	hp.color = RED if health<=40 else MINT
	sprint.scale.x = energy*.01
	_idle += dt
	if is_instance_valid(inventory_panel):
		inventory_panel.modulate.a = move_toward(inventory_panel.modulate.a,.48 if _idle>4. else 1.,dt*2.)
	if _last_goal != task.text:
		_last_goal = task.text
		_notice = 2.5
		K.S.ui(self,true)
	_notice = maxf(0.,_notice-dt)
	stage_label.visible = _notice>0.
	stage_label.text = ("["+K.t("HARİTA")+"] " if mobile else "[TAB] ")+K.t("GÖREV GÜNCELLENDİ")
	stage_label.modulate.a = minf(.86,_notice*2.)
	state.text = K.t("NABIZ   %03d      /      %s" % [int(68+maxf(danger*88,(100-energy)*.55)),("SESSİZ" if low else "KOŞU" if run else "NORMAL")])
	_meter[0].scale.x = 1.-decoy/8.
	_meter[1].scale.x = 1.-flash/10.
	if mobile:
		_buttons.low.color = Color("225e68da" if low else "0a1821ad")
		_buttons.use.color = Color("256570d9" if not prompt.text.is_empty() else "0a1821ad")
	film.set_shader_parameter("danger",danger)
	film.set_shader_parameter("shock",shock)
	film.set_shader_parameter("hurt",hurt)

# ============ DÖRT GÖZLÜ ENVANTER ============
## Denetleyici hud.inventory(walker.inventory_state()) ile besler; anahtar
## eksikse satır sessizce boş kalır. F tuşu gibi envanteri yenilemeyen
## yollar için readout her karede yürüyücüden taze durumu çeker.

func _build_inventory() -> void:
	if _inv_built: return
	_inv_built = true
	inventory_panel = Control.new()
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var y := 664. if mobile else 650.
	var h := 58. if mobile else 64.
	var sw := 92. if mobile else 118.
	var gap := 5. if mobile else 6.
	var total := sw*5+gap*4
	var x0 := 515. if mobile else (1440.-total)*.5
	inventory_panel.position = Vector2(x0-6,y-5)
	inventory_panel.size = Vector2(total+12,h+10)
	inventory_panel.pivot_offset = inventory_panel.size*.5
	inventory_panel.scale = Vector2.ONE*.75
	field.add_child(inventory_panel)
	K.box(inventory_panel,Rect2(0,0,3,h+10),MINT)
	# Yedek kutusu: mermi, yedek pil ve kitin sayaçları.
	K.box(inventory_panel,Rect2(6,5,sw,2),Color("587071"))
	_spare_label = _label(inventory_panel,Rect2(6,10,sw,26),"YEDEK",17 if mobile else 19,FAINT)
	_extra_label = _label(inventory_panel,Rect2(6,37,sw,20),"",12 if mobile else 14,FAINT)
	for i in 4:
		var x := 6.+sw+gap+float(i)*(sw+gap)
		_slot_ui.append({
			"w":sw,
			"bg":K.box(inventory_panel,Rect2(x,5,sw,h),Color("0a1821ad")),
			"border":K.box(inventory_panel,Rect2(x,5,sw,2),Color("587071")),
			"name":_label(inventory_panel,Rect2(x,8,sw,26),"",18 if mobile else 20,FAINT),
			"sub":_label(inventory_panel,Rect2(x,36,sw,22),"",14 if mobile else 16,FAINT)
		})
	_paint_inventory()

func inventory(state: Dictionary) -> void:
	inventory_state = state

func close_inventory() -> void:
	if _inv_built and is_instance_valid(inventory_panel): inventory_panel.hide()

func _pool(state: Dictionary,key: String) -> Dictionary:
	var raw: Variant = state.get(key,{})
	return raw if raw is Dictionary else {}

func _ammo_color(ammo: float,cap: float) -> Color:
	if ammo<=0: return RED
	if ammo<=cap*.25: return PEACH
	return MILK

func _paint_inventory() -> void:
	if not _inv_built: return
	var st := inventory_state
	var held := clampi(int(st.get("held_tool",0)),0,3)
	if held != _held:
		_held = held
		_idle = 0.
	var lamp_on := bool(st.get("lamp_on",true))
	var rounds: Dictionary = _pool(st,"reload_spare")
	_spare_label.text = K.t("YEDEK")+(" ×%d" % int(rounds.get("ammo",0)) if st.has("reload_spare") else "")
	_spare_label.add_theme_color_override("font_color",RED if st.has("reload_spare") and int(rounds.get("ammo",0))<=0 else FAINT)
	var bits: Array[String] = []
	if st.has("battery_spare"):
		bits.append(K.t("PİL")+" ×%d" % int(_pool(st,"battery_spare").get("ammo",0)))
	var chitin: Variant = st.get("chitin",st.get("chitin_count",null))
	if chitin is Dictionary:
		bits.append(K.t("KİTİN")+" %d" % int(chitin.get("ammo",0)))
	elif chitin != null:
		bits.append(K.t("KİTİN")+" %d" % int(chitin))
	_extra_label.text = "  ".join(bits)
	for i in 4:
		var slot: Dictionary = _slot_ui[i]
		slot["bg"].hide()
		var active := i==held
		var item: Dictionary = _pool(st,SLOT_KEYS[i])
		var ammo := int(item.get("ammo",0))
		var cap := maxf(float(item.get("max",1)),1.)
		var sub := ""
		var sub_color := FAINT
		match i:
			0:
				var charge := ("%d%%" % ammo) if cap>10. else ("×%d" % ammo)
				sub = "%s%s%s" % [charge,"   " if not mobile else " ",K.t("AÇIK" if lamp_on else "KAPALI")]
				if ammo<=0: sub_color = RED
				elif lamp_on: sub_color = MINT
			1:
				sub = "YAKIN DÖVÜŞ" if bool(item.get("melee",false)) else "HAZIR"
			2,3:
				sub = "%d/%d" % [ammo,int(cap)]
				sub_color = _ammo_color(float(ammo),cap)
		var sw: float = slot["w"]
		var title := slot["name"] as Label
		title.text = "%d  %s" % [i+1,K.t(SLOT_NAMES[i])]
		title.add_theme_color_override("font_color",MINT if active else FAINT)
		var count := slot["sub"] as Label
		count.text = K.t(sub)
		count.add_theme_color_override("font_color",sub_color)
		(slot["bg"] as ColorRect).color = Color("163038") if active else Color("0a1821ad")
		var border := slot["border"] as ColorRect
		border.size = Vector2(sw,3. if active else 2.)
		border.color = MINT if active else Color("587071")

func _sync_inventory() -> void:
	if not _inv_built: return
	var parent := get_parent()
	var walker: Variant = parent.get("me") if parent!=null else null
	if walker is Node and is_instance_valid(walker) and walker.has_method("inventory_state"):
		var live: Variant = walker.call("inventory_state")
		if live is Dictionary and live != inventory_state:
			inventory_state = live

func _open(kind: String) -> void:
	panel = kind
	overlay.position = Vector2.ZERO
	field.hide()
	touch.hide()
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	choices.clear()
	K.glass(overlay)
	overlay.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	if _slide: _slide.kill()
	overlay.position = Vector2.ZERO
	overlay.hide()
	panel = ""
	choices.clear()
	field.show()
	touch.visible = mobile
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mobile else Input.MOUSE_MODE_CAPTURED

func _options(opts: Dictionary, x: float, y: float, width: float) -> void:
	var w := (width-(opts.size()-1)*12.)/opts.size()
	for caption: String in opts:
		var i := choices.size()
		var id: String = opts[caption]
		choices.append(id)
		var prefix := "" if mobile else "%d   " % (i+1)
		var r := Rect2(x+i*(w+12.),y,w,67)
		var b := K.button(overlay,r,prefix+K.t(caption),action.emit.bind(id),false,23)
		b.add_theme_color_override("font_color",MINT if i==0 else MILK)
		b.add_theme_color_override("font_hover_color",Color.WHITE)
		if i==0: b.grab_focus()

func dialogue(speaker: String,title: String,body: String,opts: Dictionary) -> void:
	_open("dialogue")
	K.box(overlay,Rect2(0,0,1440,810),Color("050a1014"))
	K.box(overlay,Rect2(137,432,1166,338),Color("0d100fe0"))
	K.box(overlay,Rect2(137,432,1166,3),MINT)
	K.stripes(overlay,171,459,3,MINT)
	K.label(overlay,Rect2(224,447,905,37),speaker,K.HEAD,23,MINT)
	K.label(overlay,Rect2(170,484,1098,52),title,K.HEAD,37)
	var line := K.label(overlay,Rect2(172,536,1094,136),body,K.HEAD,25,Color("cddad9"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_options(opts,172,680,1096)

func card(kind: String,kicker: String,title: String,body: String,opts: Dictionary) -> void:
	_open(kind)
	K.box(overlay,Rect2(0,0,1440,810),Color("0d100fe0"))
	K.box(overlay,Rect2(83,89,5,603),MINT)
	K.stripes(overlay,125,122,4,MINT)
	K.label(overlay,Rect2(188,108,1120,44),kicker,K.HEAD,26,MINT)
	var heading := K.label(overlay,Rect2(119,151,1240,164),title,K.DISPLAY,106,MILK)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/ink.gdshader")
	heading.material = ink
	var line := K.label(overlay,Rect2(126,336,874,235),body,K.HEAD,31,MILK)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_options(opts,126,616,clampf(306.*opts.size(),336,1180))

# ============ HARİTA (KROKİ) ============
## Yalnızca gezilen odalar, bunlara bağlanan komşular ve güncel görev
## odaları gösterilir; pusula şeridi gerçek yönü verir. Katman adı ve
## oda dizinleri her katman için güvenli tutulur.

var _slide: Tween
var journal_open := false

func chart(story: RefCounted,world: Node3D,pos: Vector3,yaw: float,journal := false) -> void:
	var entering := panel != "chart"
	journal_open = journal
	_open("chart")
	K.box(overlay,Rect2(0,0,1440,810),Color("0d100fe0"))
	for shell in [[32,"111410"],[36,"586159"],[39,"262b26"],[52,"080b09"],[55,"101713"]]:
		K.box(overlay,Rect2(0,0,1440,810).grow(-float(shell[0])),Color(shell[1]))
	for x in [44,1396]:
		for y in [47,762]:
			K.box(overlay,Rect2(x-4,y-4,8,8),Color("596059"))
			K.box(overlay,Rect2(x-3,y,6,2),Color("161916"))
		for j in 17:
			K.box(overlay,Rect2(x-5,320+j*10,10,4),Color("0c0f0b"))
	for i in 3:
		K.box(overlay,Rect2(1260+i*19,100,12,5),MINT if i<2 else K.FAINT)
	K.box(overlay,Rect2(90,139,1260,1),MINT)
	if _slide: _slide.kill()
	if entering:
		overlay.position.y = 135.
		_slide = overlay.create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_slide.tween_property(overlay,"position:y",0.,.23)
	for i in 2:
		var tab := K.button(overlay,Rect2(90+i*245,76,220,52),["HARİTA","GÖREVLER"][i],chart.bind(story,world,pos,yaw,i==1),journal==(i==1))
		tab.disabled = journal==(i==1)
		tab.add_theme_color_override("font_disabled_color",MINT.lightened(.34))
	var title := str(STAGE_TITLES[clampi(stage,1,5)])
	K.label(overlay,Rect2(90,180,460,74),title,K.DISPLAY,54)
	var goal := K.label(overlay,Rect2(90,260,450,130),story.goal(),K.HEAD,30)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := K.label(overlay,Rect2(90,397,450,215),story.hint(),K.HEAD,22,K.FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if journal:
		K.label(overlay,Rect2(593,90,690,36),"TAMAMLANAN ADIMLAR",K.MONO,22,MINT)
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(590,149)
		scroll.size = Vector2(745,515)
		overlay.add_child(scroll)
		var rows := VBoxContainer.new()
		scroll.add_child(rows)
		for id in story.flags:
			if not story.has(id) or not L.ACTIONS.has(id): continue
			var row := K.label(rows,Rect2(),"+   "+K.t(L.ACTIONS[id]),K.HEAD,22,K.FAINT)
			row.custom_minimum_size = Vector2(705,42)
	else:
		var goals: Array[Dictionary] = []
		for id in story.targets():
			if world.stations.has(id):
				var item: Dictionary = world.stations[id]
				if item.get("cell") is Vector2i: goals.append(item)
		_draw_map(world,pos,yaw,_known_cells(world,story,pos),goals,title)
		K.label(overlay,Rect2(590,87,690,40),"USV-04    /    "+K.t("HARİTA"),K.MONO,21,MINT)
	_options({"KAPAT":"close"},90,675,320)

func _draw_map(world: Node3D,pos: Vector3,yaw: float,known: Dictionary,goals: Array[Dictionary],title_caption: String) -> void:
	var map_rect := Rect2(588,157,760,470)
	K.box(overlay,map_rect,Color("0d100fe0"))
	var current := _nearest_room(world,pos)
	var cells := _visible_rooms(world,known,goals)
	var here_caption := title_caption
	if world.rooms.has(current): here_caption = str(world.rooms[current][2])
	_label(overlay,Rect2(588,636,786,22),K.t("KONUM")+"   /   "+K.t(here_caption),17,MINT)
	if cells.is_empty(): return
	var min_x := cells[0].x
	var max_x := cells[0].x
	var min_y := cells[0].y
	var max_y := cells[0].y
	for c: Vector2i in cells:
		min_x = mini(min_x,c.x)
		max_x = maxi(max_x,c.x)
		min_y = mini(min_y,c.y)
		max_y = maxi(max_y,c.y)
	var columns := maxi(1,max_x-min_x+1)
	var rows := maxi(1,max_y-min_y+1)
	var drawn := {}
	for c: Vector2i in cells: drawn[c]=true
	var target := _remote_goal(pos,drawn,goals)
	var layout := map_rect.grow_individual(-104,-42,-104,-42) if target.is_finite() else map_rect
	var pitch := minf(186.,minf(layout.size.x/float(columns),layout.size.y/float(rows)))
	var room_size := Vector2(pitch*.82,pitch*.64)
	var used := Vector2(float(columns-1)*pitch+room_size.x,float(rows-1)*pitch+room_size.y)
	var origin := map_rect.position+(map_rect.size-used)*.5+room_size*.5
	for c: Vector2i in drawn:
		var edge := origin+Vector2(c.x-min_x,c.y-min_y)*pitch
		for delta: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var n: Vector2i = c+delta
			if not drawn.has(n) or not _linked(world,c,n): continue
			var connector := Rect2(edge.x,edge.y-3.,pitch,6.)
			if delta==Vector2i.DOWN: connector = Rect2(edge.x-3.,edge.y,6.,pitch)
			K.box(overlay,connector,Color("2b4147"))
	for c: Vector2i in drawn:
		var p := origin+Vector2(c.x-min_x,c.y-min_y)*pitch
		var goal_room := false
		for g: Dictionary in goals: goal_room = goal_room or g["cell"]==c
		var r := Rect2(p-room_size*.5,room_size)
		var row: Variant = world.rooms.get(c)
		var room_name := str(row[2]) if row is Array and (row as Array).size()>2 else "?"
		if goal_room:
			K.box(overlay,r,PEACH)
			K.box(overlay,r.grow(-2),Color("43251b"))
			_label(overlay,Rect2(r.position+Vector2(1,2),room_size-Vector2(2,4)),room_name,clampi(int(pitch*.13),11,20),PEACH)
		elif known.has(c):
			K.box(overlay,r,Color("4e9a84"))
			K.box(overlay,r.grow(-2),Color("17271f"))
			_label(overlay,Rect2(r.position+Vector2(1,2),room_size-Vector2(2,4)),room_name,clampi(int(pitch*.13),11,20),MILK)
		else:
			K.box(overlay,r,Color("22343b"))
			K.box(overlay,r.grow(-2),Color("0a151c"))
			K.box(overlay,Rect2(p-Vector2(3,3),Vector2(6,6)),Color("31505a"))
	var here := Vector3(float(current.x)*CELL,0.,float(current.y)*CELL)
	var dot := origin+Vector2(current.x-min_x,current.y-min_y)*pitch+Vector2(pos.x-here.x,pos.z-here.z)/CELL*pitch
	dot = dot.clamp(map_rect.grow(-8.).position,map_rect.grow(-8.).end)
	var you := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 24: points.append(Vector2.from_angle(TAU*i/24.)*7.)
	you.polygon = points
	K.box(you,Rect2(-1.5,-13,3,9),MILK)
	you.color = MINT.lightened(.48)
	you.position = dot
	you.rotation = -yaw
	overlay.add_child(you)
	if target.is_finite():
		var delta := Vector2(target.x-pos.x,target.z-pos.z)
		var bounds := map_rect.grow_individual(-52,-22,-52,-22)
		var start := dot.clamp(bounds.position,bounds.end)
		var edge := Vector2(bounds.end.x if delta.x>0 else bounds.position.x,bounds.end.y if delta.y>0 else bounds.position.y)
		var tx := (edge.x-start.x)/delta.x if absf(delta.x)>.001 else INF
		var ty := (edge.y-start.y)/delta.y if absf(delta.y)>.001 else INF
		var center := start+delta*minf(tx,ty)
		var badge := K.box(overlay,Rect2(center-Vector2(49,18),Vector2(98,36)),Color("101820"))
		badge.name = "RemoteGoal"
		var arrow := Polygon2D.new()
		arrow.polygon = PackedVector2Array([Vector2(11,0),Vector2(-9,-9),Vector2(-5,0),Vector2(-9,9)])
		arrow.rotation = delta.angle()
		arrow.position = Vector2(17,18)
		arrow.color = Color("ffab3f")
		badge.add_child(arrow)
		_label(badge,Rect2(34,0,64,36),"%d m"%ceili(pos.distance_to(target)),18,arrow.color)

func _remote_goal(pos: Vector3,drawn: Dictionary,goals: Array[Dictionary]) -> Vector3:
	var best := Vector3.INF
	for goal in goals:
		var c: Vector2i = goal.cell
		if drawn.has(c): continue
		var point: Vector3 = goal.get("pos",Vector3(c.x*CELL,0,c.y*CELL))
		if Vector2(point.x-pos.x,point.z-pos.z).length_squared()<.01: continue
		if pos.distance_squared_to(point)<pos.distance_squared_to(best): best = point
	return best

func _known_cells(world: Node3D,story: RefCounted,pos: Vector3) -> Dictionary:
	var known := {}
	var parent := get_parent()
	var visits: Variant = parent.get("_visits") if parent!=null else null
	if visits is Dictionary:
		for c: Variant in visits:
			if c is Vector2i and world.rooms.has(c): known[c]=true
	for id: String in world.stations:
		var item: Variant = world.stations[id]
		if item is Dictionary and story.has(id):
			var c: Variant = item.get("cell")
			if c is Vector2i and world.rooms.has(c): known[c]=true
	var here := _nearest_room(world,pos)
	if world.rooms.has(here): known[here]=true
	return known

func _visible_rooms(world: Node3D,known: Dictionary,_goals: Array[Dictionary]) -> Array[Vector2i]:
	var chosen := {}
	for c: Vector2i in known: chosen[c]=true
	
	var near := {}
	for c: Vector2i in chosen:
		for delta: Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var n: Vector2i = c+delta
			if not chosen.has(n) and world.rooms.has(n) and _linked(world,c,n): near[n]=true
	chosen.merge(near)
	var out: Array[Vector2i] = []
	for c: Vector2i in chosen: out.append(c)
	return out

func _linked(world: Node3D,a: Vector2i,b: Vector2i) -> bool:
	# Komşu odalar arasındaki geçidi dünya yol ağından doğrula; ağ yoksa
	# komşuluk yeterli sayılır.
	var grid: Variant = world.get("grid")
	if not (grid is AStarGrid2D): return true
	var mid := Vector2(float(a.x+b.x)*CELL*.5,float(a.y+b.y)*CELL*.5)
	var node := Vector2i(roundi(mid.x*2.),roundi(mid.y*2.))
	if not (grid as AStarGrid2D).is_in_boundsv(node): return true
	return not (grid as AStarGrid2D).is_point_solid(node)

func _nearest_room(world: Node3D,pos: Vector3) -> Vector2i:
	var direct := Vector2i(roundi(pos.x/CELL),roundi(pos.z/CELL))
	if world.rooms.has(direct): return direct
	var best := direct
	var best_distance := INF
	for cell: Vector2i in world.rooms:
		var room_center := Vector3(float(cell.x)*CELL,0.,float(cell.y)*CELL)
		var distance := room_center.distance_squared_to(pos)
		if distance<best_distance:
			best_distance = distance
			best = cell
	return best

func _bearing(from: Vector3,to: Vector3) -> float:
	# 0 = kuzey (dünya -Z), saat yönünde 90 = doğu (+X).
	return wrapf(atan2(to.x-from.x,-(to.z-from.z)),0.,TAU)

func _cardinal(bearing: float) -> String:
	return DIRS[wrapi(roundi(bearing/(PI*.25)),0,8)]

func _compass_tape(cx: float,cy: float,half: float,facing: float,goal: float) -> void:
	K.box(overlay,Rect2(cx-half,cy-17,half*2,34),SHADOW)
	K.box(overlay,Rect2(cx-half,cy-17,3,34),MINT)
	K.box(overlay,Rect2(cx+half-3,cy-17,3,34),MINT)
	for i in 8:
		var rel := wrapf(i*PI*.25-facing,-PI,PI)
		if absf(rel)>1.12: continue
		var x := cx+rel/1.12*(half-14.)
		var major := i%2==0
		K.box(overlay,Rect2(x-1,cy-(11 if major else 5),2,11 if major else 5),Color("8fb5ae") if major else Color("557070"))
		if major: _label(overlay,Rect2(x-26,cy+2,52,26),DIRS[i],17,Color("cfe3dd"))
	if goal>=0.:
		var relg := wrapf(goal-facing,-PI,PI)
		var gx := cx+clampf(relg,-1.12,1.12)/1.12*(half-14.)
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([Vector2(0,7),Vector2(6,-4),Vector2(-6,-4)])
		tri.color = PEACH
		tri.position = Vector2(gx,cy-20)
		if absf(relg)>1.12: tri.rotation = PI
		overlay.add_child(tri)
	K.box(overlay,Rect2(cx-1,cy-17,2,8),MILK)
