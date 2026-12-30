extends Node
## Server chooses fragments once. Only the portal is fixed in the required order.
const Stage := preload("res://scripts/memory_stage.gd")
const K := preload("res://ui/kit.gd")
const Sound := preload("res://scripts/sound.gd")
const TONES := [1,3,2,4]
const TRAP := 20
const PAST := 21
const KEYS := 22
const REVEAL := 23
const IDLE := -1
const CLIPS := {
	0:["01:14    /    DENEY EKİBİ","01:14    /    RESEARCH TEAM","On iki uzman. Otuz kat. Deneyin tek bir tanığı bile üsten ayrılmadı.","Twelve specialists. Thirty floors. Not one witness ever left the base."],
	1:["02:03    /    BİRLEŞME","02:03    /    FUSION","Her türden bir örnek aldık. Bu sabah hepsi aynı anda nefes aldı.","One specimen of each species. This morning they all breathed as one."],
	2:["02:48    /    EĞİTİM","02:48    /    CONDITIONING","Koruma komutunu yinele. İnsan nabzı duyduğunda önüne geç.","Repeat the protection command. When you hear a human heartbeat, stand in front of it."],
	3:["03:16    /    TECRİT","03:16    /    ISOLATION","Kraliçe zincirleri kopardı. Bütün bölmelerin kapısı aynı anda açıldı.","The Matriarch broke loose. Every containment door opened at once."],
	4:["00:18    /    SERA","00:18    /    GARDEN","Yapraklara dokunduğunda ışığı titredi. İlk defa güldüğünü duydum.","Its light flickered as it touched the leaves. I heard it laugh for the first time."],
	5:["01:35    /    KAYIT","01:35    /    RECORDING","Sözcükleri öğrenmedi. Bizi yine de anlıyor.","It never learned words. It understands us anyway."],
	6:["00:42    /    YATAKHANE","00:42    /    DORMITORY","Astronotlar uyurken kapıyı sabaha kadar bekledi.","It kept watch at the door while the astronauts slept."],
	7:["01:57    /    KAPSÜL","01:57    /    CAPSULE","Kapsülü boş bulduk. İçeriden hâlâ iki ayrı nabız duyuluyor.","The capsule is empty. We can still hear two pulses inside."],
	8:["02:29    /    ENERJİ","02:29    /    POWER","Bütün ışıkları söndürdük. Yolumuzu küçük bir mavi nokta aydınlattı.","We switched off every light. A tiny blue dot lit our way."],
	9:["03:11    /    AMELİYATHANE","03:11    /    OPERATING ROOM","İlk keside bağıran bendim. O, elimi tutmaya çalıştı.","I cried out at the first incision. It tried to hold my hand."],
	10:["03:13    /    GÖZLEM","03:13    /    OBSERVATION","Koridor boş. O hâlâ duvarın arkasındaki bir şeyi dinliyor.","The hall is empty. It keeps listening to something behind the wall."],
	20:["USV–04    /    ÇIKMAZ","USV–04    /    DEAD END","Saklanacak yer yok. Silahlar onu durduramıyor.","Nowhere to hide. Our weapons cannot stop it."],
	23:["03:17    /    SON TANIK","03:17    /    LAST WITNESS","Kraliçe tüm bilim insanlarını ve astronotları öldürdü. Dev silahı parçaladı.","The Matriarch killed the scientists and astronauts. She shattered the living weapon."]
}
var game
var busy := false
var complete := false
var required := [0,1,2,3]
var extras := [4,5,6,7,8,9,10]
var mandatory := 0
var optional := 0
var cooldown := 75.
var interval := 75.
var blocked_by := 0

func signal_status() -> String:
	var tr_ui := TranslationServer.get_locale().begins_with("tr")
	if blocked_by == 1:
		return "Sinyal bekliyor · Saklanan oyuncu çıkmalı" if tr_ui else "Signal paused · Leave hiding"
	if blocked_by == 2:
		return "Sinyal bekliyor · Ekibi güvene al" if tr_ui else "Signal paused · Get the team to safety"
	if blocked_by == 3:
		return "Sinyal bekliyor · Kamerayı kapat" if tr_ui else "Signal paused · Close camera feed"
	if blocked_by == 4:
		return "Sinyal bekliyor" if tr_ui else "Signal paused"
	return ("Sinyal otomatik çözülüyor · %d sn" if tr_ui else "Decoding automatically · %d s") % ceili(maxf(0.,cooldown)/3.)

var scene := IDLE
var age := 0.
var english := false
var layer := CanvasLayer.new()
var stage: Stage
var viewport: SubViewport
var image: TextureRect
var slate: Label
var caption: Label
var face: TextureRect
var veil: ColorRect
var pads: Array[Label] = []
var move_pad: Label
var action_pad: Label
var last_sound := -1
var discovered := 0
var fingers := {}
var stick := Vector2.ZERO
var pos := Stage.WALK_START
var angles := Vector2.ZERO
var positions := {}
var transmit := 0.
var refuse := 0.
var preview := -1.
var next_note := 0
var progress := 0
var errors := 0
var escape := -1.
var safe_input := 0.
var hit := 0.
var sound_t := 0.
var game_hud := false
var held_nodes: Array[Node] = []
var tripped := false

func _l(tr_line: String, en_line: String) -> String:
	return en_line if english else tr_line

func setup(owner_game: Node) -> void:
	game = owner_game
	required.shuffle()
	extras.shuffle()
	layer.layer = 14
	add_child(layer)
	layer.hide()
	var panel := Control.new()
	layer.add_child(panel)
	panel.size = Vector2(1440,810)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image = TextureRect.new()
	image.size = panel.size
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(image)
	K.box(panel,Rect2(0,0,1440,61),Color("09100ff1"))
	K.box(panel,Rect2(0,741,1440,69),Color("09100ff1"))
	slate = K.label(panel,Rect2(51,3,1344,54),"",K.MONO,22,Color("90dcca"))
	caption = K.label(panel,Rect2(36,744,1368,62),"",K.HEAD,26,K.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 4:
		var pad := K.label(panel,Rect2(347+i*194,600,164,105),str(i+1),K.DISPLAY,40,K.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		pads.append(pad)
	move_pad = K.label(panel,Rect2(45,548,270,139),"",K.HEAD,26,Color("92cfd5"),HORIZONTAL_ALIGNMENT_CENTER)
	action_pad = K.label(panel,Rect2(1125,563,255,113),"",K.HEAD,26,K.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	for pad in pads+[move_pad,action_pad]:
		pad.add_theme_stylebox_override("normal",K.panel(Color("0d1618cd"),Color("508777"),2))
	face = TextureRect.new()
	face.texture = Stage.GUIDE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.modulate = Color("79d7ff")
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(face)
	veil = K.box(panel,Rect2(0,0,1440,810),Color.BLACK)
	K.glass(panel)
	set_process(false)

func tick(dt: float) -> void:
	if complete and optional>=3: return
	blocked_by = 0
	if busy or game.locked or game.feed>=0 or game.startle.face>=0:
		blocked_by = 3 if game.feed>=0 else 4
		return
	if game.power!=4:
		cooldown -= dt
		if cooldown>0.: return
	var alive := false
	for p in game.squad.get_children():
		if p.hp_state==1 or p.marked>=0 or p.doomed>0. or p.carried or p.scouting:
			blocked_by = 2
			return
		if p.hp_state==0:
			if p.shelter>=0:
				blocked_by = 1
				return
			alive = true
	if not alive: return
	if game.power==4:
		cooldown -= dt*(1. if complete else 3.)
		if cooldown>0.: return
	var phase: int = game.brood.phase
	var hunt := phase==3
	var milestones := [phase>=2,hunt and game.fuses>=3,hunt and game.power>=1,hunt and game.power>=3]
	if mandatory<4 and milestones[mandatory]:
		_open.rpc(required[mandatory])
		mandatory += 1
	elif mandatory==4 and not complete and game.power==4:
		_open.rpc(TRAP)
	elif optional<3 and hunt:
		var cues := [game.fuses>=1,game.fuses>=6,game.power>=2]
		if cues[optional] and game.hunters.danger(game.me.position)<.45:
			_open.rpc(extras[optional])
			optional += 1

func _hold(n: Node) -> void:
	if n.is_physics_processing():
		held_nodes.append(n)
		n.set_physics_process(false)

func _clean_set() -> void:
	image.texture = null
	if is_instance_valid(viewport): viewport.queue_free()
	stage = null
	viewport = null

@rpc("authority","call_local","reliable")
func _open(id: int) -> void:
	if not busy:
		game_hud = game.hud.visible
		game.hud.hide()
		for child in game.hud.get_children():
			if child.has_method("reset"):
				child.reset()
				child.set_process_input(false)
		for player in game.squad.get_children(): _hold(player)
		if id<4 or id>=TRAP: _hold(game.hunters)
		game.startle.cancel()
		game._heart.volume_db = -70.
		game._score.volume_db = -70.
		busy = true
		set_process(true)
		layer.show()
	english = not TranslationServer.get_locale().begins_with("tr")
	scene = id
	age = 0.
	fingers.clear()
	stick = Vector2.ZERO
	positions.clear()
	angles = Vector2.ZERO
	pos = Stage.WALK_START
	preview = -1.
	last_sound = -1
	escape = -1.
	for pad in pads: pad.visible = id==KEYS
	action_pad.visible = id in [PAST,KEYS]
	move_pad.visible = id==PAST and game.me.touch_enabled
	move_pad.text = _l("SÜRÜKLE   /   YÜRÜ","DRAG   /   MOVE")
	face.hide()
	veil.color = Color.BLACK
	if CLIPS.has(id):
		slate.text = CLIPS[id][int(english)]
		caption.text = CLIPS[id][2+int(english)]
	if id==TRAP:
		Sound.flat(self,"brute_bellow",-5.)
	elif id==PAST:
		Sound.flat(self,"surge_on",-9.)
	elif id==KEYS:
		safe_input = .25
		_play()
		Sound.flat(self,"hull_scrape",-9.)
	elif id==REVEAL:
		Sound.flat(self,"breacher_roar",-5.)
	else:
		Sound.guide(self)
	_clean_set()
	if DisplayServer.get_name()=="headless": return
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(896,504) if game.me.touch_enabled else Vector2i(1280,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	stage = Stage.new()
	viewport.add_child(stage)
	stage.create(id,english,game.world)
	image.texture = viewport.get_texture()

@rpc("authority","call_local","reliable")
func _finish(interrupted: bool) -> void:
	if not busy: return
	if scene==REVEAL: complete = true
	_clean_set()
	for n in held_nodes:
		if is_instance_valid(n): n.set_physics_process(true)
	held_nodes.clear()
	for child in game.hud.get_children():
		if child.has_method("reset"): child.set_process_input(true)
	game.hud.visible = not game.locked and game_hud
	if interrupted: Sound.flat(self,"lens_snap",-8.)
	if multiplayer.is_server():
		for p in game.squad.get_children(): p.grace = maxf(p.grace,2.)
	busy = false
	layer.hide()
	scene = IDLE
	cooldown = 52. if interrupted else 65.
	interval = cooldown
	set_process(false)

func _process(dt: float) -> void:
	if not busy: return
	age += dt
	hit = maxf(0.,hit-dt)
	safe_input -= dt
	if scene==PAST:
		_walk(dt)
		return
	if scene==KEYS:
		_keyboard(dt)
		return
	var length := 5. if scene==TRAP else (11. if scene==REVEAL else 6.)
	var t := age/length
	if is_instance_valid(stage): stage.shot(age,length,errors,-1.)
	if scene<TRAP:
		var growth := smoothstep(.03,.72,age)
		var h := 130.+3300.*growth*growth
		face.visible = age<.92
		face.size = Vector2(h*.667,h)
		face.position = Vector2(720.,405.+h*.16)-face.size*.5
		image.modulate.a = smoothstep(.62,.9,age)
		veil.color = Color(0,0,0,maxf(smoothstep(.39,.66,age)*(1.-smoothstep(.7,1.12,age)),smoothstep(.92,1.,t)))
		if age>.61 and last_sound<0:
			last_sound = 0
			Sound.flat(self,"intake",-10.)
	else:
		image.modulate.a = 1.
		veil.color = Color(0,0,0,maxf(1.-smoothstep(.0,.35,age),smoothstep(.94,1.,t)))
		if scene==TRAP and age>=2. and last_sound<0:
			last_sound = 0
			Sound.flat(self,"surge_on",-5.)
		if scene==REVEAL:
			if age>3.6:
				caption.text = _l("İçindeki yaratıklar kaçtı. Yalnızca silahın ana beyni kaldı. Mavi rehberimiz.","The creatures escaped. Only the weapon’s central brain survived. Our blue guide.")
				if last_sound<0:
					last_sound = 0
					Sound.guide(self)
			if age>7.1:
				caption.text = _l("Bizi koruması için eğitilmişti. Beslendikçe güçleniyor ama eski gövdesini geri alamıyor.","Trained to protect us, it grows stronger as it feeds. Its giant body is gone for good.")
	if multiplayer.is_server():
		if scene>=4 and scene<TRAP:
			for p in game.squad.get_children():
				if p.hp_state==0 and game.hunters.danger(p.position)>.58:
					_finish.rpc(true)
					return
		if age>=length:
			if scene==TRAP: _open.rpc(PAST)
			else: _finish.rpc(false)


func _input(e: InputEvent) -> void:
	if not busy: return
	if scene==PAST:
		var drag := Vector2.ZERO
		if e is InputEventScreenTouch:
			if e.pressed:
				if action_pad.get_rect().has_point(e.position): _use()
				elif e.position.x<540: fingers[e.index] = e.position
			elif fingers.has(e.index):
				fingers.erase(e.index)
				stick = Vector2.ZERO
		if e is InputEventScreenDrag:
			if fingers.has(e.index): stick = ((e.position-fingers[e.index])/96.).limit_length()
			else: drag = e.relative
		if e is InputEventMouseMotion and not game.me.touch_enabled: drag = e.relative
		angles.x -= drag.x*.004
		angles.y = clampf(angles.y-drag.y*.004,-1.25,1.25)
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_E: _use()
	elif scene==KEYS and safe_input<=0. and escape<0.:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_E: _play()
			elif e.keycode>=KEY_1 and e.keycode<=KEY_4: _press.rpc_id(1,e.keycode-KEY_1+1)
		if e is InputEventScreenTouch and e.pressed:
			if action_pad.get_rect().has_point(e.position): _play()
			for i in 4:
				if pads[i].get_rect().has_point(e.position): _press.rpc_id(1,i+1)
	get_viewport().set_input_as_handled()

func _dest() -> Vector2:
	return [Stage.ARCHIVE,Stage.MUSIC,Stage.RETURN][discovered]

func _use() -> void:
	if stage and stage.archive.level==0 and pos.distance_to(_dest())<2.3: _investigate.rpc_id(1,pos,discovered)

@rpc("any_peer","call_local","reliable")
func _investigate(at: Vector2,index: int) -> void:
	if not multiplayer.is_server() or scene!=PAST or index!=discovered or at.distance_to(_dest())>=2.3: return
	if discovered==2: _open.rpc(KEYS)
	else: _found.rpc(discovered+1)

@rpc("authority","call_local","reliable")
func _found(step: int) -> void:
	discovered = step
	Sound.guide(self)
	if step==2: _play()

@rpc("any_peer","call_remote","unreliable")
func _avatar(at: Vector2,height: float) -> void:
	if scene==PAST and is_instance_valid(stage) and at.is_finite():
		stage.peer_at(multiplayer.get_remote_sender_id(),at,height)

func _walk(dt: float) -> void:
	veil.color.a = maxf(0.,1.-age*2.)
	refuse -= dt
	var axis := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if not stage: return
	var motion := (axis+stick).limit_length().rotated(-angles.x)*minf(dt,.08)*7.6
	pos = stage.archive.travel(pos,motion,discovered>0)
	if stage.archive.blocked:
		if refuse<=0.: Sound.guide(self)
		refuse = .65
	stage.explore(pos,angles,age,discovered>0,refuse>0.)
	transmit -= dt
	if transmit<=0. and not multiplayer.get_peers().is_empty():
		transmit = .1
		_avatar.rpc(pos,stage.archive.y)
	var dist := Vector2(pos.distance_to(_dest()),stage.archive.y).length()
	slate.text = [_l("ARŞİV   /   SOL","ARCHIVE   /   LEFT"),_l("AKUSTİK   /   SAĞ","ACOUSTICS   /   RIGHT"),_l("PORTALA DÖN","RETURN TO PORTAL")][discovered]+"    %02d m"%ceili(dist)
	var bearing := (_dest()-pos).rotated(angles.x)
	var arrow: String = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(bearing.x,-bearing.y)*4./PI),8)]
	slate.text += "     "+arrow+"     %+d"%stage.archive.level
	action_pad.text = "E   "+_l("İNCELE","USE") if dist<2.3 else "◇"
	caption.text = [_l("Geçmişteyiz. Arşivdeki kayda ulaş.","In the past. Reach the archive."),_l("A–01 silahlara dayanıklı. Frekans kaydını akustik odasında bul.","A–01 resists weapons. Find the frequency in Acoustics."),_l("Ses onu duvarlara sürüyor.  1 · 3 · 2 · 4","Sound drives it into the walls.  1 · 3 · 2 · 4")][discovered]
	if refuse>0.: caption.text = _l("Rehber geçmene izin vermiyor.","Your guide blocks the way.")
	_preview(dt)

func _play() -> void:
	preview = 0.
	next_note = 0

func _preview(dt: float) -> void:
	if preview<0.: return
	preview += dt
	if preview>=next_note*.48:
		Sound.flat(self,"shift_tone%d"%TONES[next_note],-4.)
		next_note += 1
		if next_note==4: preview = -1.

@rpc("any_peer","call_local","reliable")
func _press(note: int) -> void:
	if not multiplayer.is_server() or scene!=KEYS or escape>=0. or note<1 or note>4: return
	_note.rpc(note,progress+1 if TONES[progress]==note else 0)

@rpc("authority","call_local","reliable")
func _note(note: int,step: int) -> void:
	preview = -1.
	Sound.flat(self,"shift_tone%d"%note,-2.)
	progress = step
	hit = .36
	last_sound = note
	if progress==0:
		errors += 1
		Sound.flat(self,"brute_bellow",-4.)
	elif progress==4:
		escape = 0.
		Sound.flat(self,"breacher_roar",-1.)

func _keyboard(dt: float) -> void:
	_preview(dt)
	veil.color = Color(.48,.03,.02,hit if progress==0 else 0.)
	slate.text = "A–01    /    %d  ·  4"%progress
	action_pad.text = "E   "+_l("DİNLE","LISTEN")
	caption.text = _l("Tuşlara sırayla bas.    1 · 3 · 2 · 4","Repeat the sequence.    1 · 3 · 2 · 4")
	for i in 4: pads[i].modulate = Color("4e9a84") if (hit>0. and last_sound==i+1) or (preview>=0 and next_note>0 and TONES[next_note-1]==i+1) else Color.WHITE
	if stage: stage.shot(age,5.,errors,escape)
	if escape>=0.:
		escape += dt
		caption.text = _l("Duvarların içine kaçıyor.","It is retreating into the walls.")
		if escape>2.1 and multiplayer.is_server(): _open.rpc(REVEAL)
