extends CanvasLayer

const K := preload("res://ui/kit.gd")
const S := preload("res://scripts/sound.gd")

signal action(command: String)
var page: String = ""
var nick: String = "Operator"
var host_ip: String = "127.0.0.1"
var port: int = 7777
var shade: int = 0
var sensitivity: float = 0.0024
var effects: bool = true
var mobile := OS.has_feature("android") or OS.has_feature("ios") or "--touch" in OS.get_cmdline_user_args()
var lang_tr := true
var performance: bool = mobile
var scares := 0
const SCARE_LEVELS := ["FULL","REDUCED","OFF"]
var volume: float = 0.8
var roster: Dictionary
var _screen: Control
var _error: Label
var _names: Array[Label] = []
var _status: Array[Label] = []
var _bars: Array[ColorRect] = []
var _paints: Array[Button] = []
var _ready_btn: Button
var _launch: Button
var _cfg := ConfigFile.new()
var _last_page: String = "home"

func _ready() -> void:
	layer = 20
	K.Lang.install()
	if _cfg.load("user://lobby.cfg") == OK:
		nick = str(_cfg.get_value("profile","name",nick)).left(16)
		host_ip = str(_cfg.get_value("network","ip",host_ip)).left(80)
		port = clampi(int(_cfg.get_value("network","port",port)),1,65535)
		shade = clampi(int(_cfg.get_value("profile","shade",0)),0,3)
		volume = clampf(float(_cfg.get_value("settings","volume",volume)),0.0,1.0)
		sensitivity = clampf(float(_cfg.get_value("settings","look",sensitivity)),.0005,.006)
		effects = bool(_cfg.get_value("settings","effects",true))
		scares = clampi(int(_cfg.get_value("settings","scares",0)),0,2)
		performance = bool(_cfg.get_value("settings","performance",mobile))
	if "--touch" in OS.get_cmdline_user_args():
		performance = true
	if "--performance" in OS.get_cmdline_user_args():
		performance = true
	K.objective_percent = clampi(int(_cfg.get_value("settings","objective_percent",100)),90,120)
	K.subtitle_percent = clampi(int(_cfg.get_value("settings","subtitle_percent",100)),90,120)
	lang_tr = bool(_cfg.get_value("settings","tr",true))
	K.S.ui_enabled = bool(_cfg.get_value("settings","ui_sound",true))
	TranslationServer.set_locale("tr" if lang_tr else "en")
	_audio()

func save() -> void:
	if "--touch" in OS.get_cmdline_user_args():
		return
	if OS.get_cmdline_user_args().has("--qa") or OS.get_cmdline_user_args().has("--reel") or DisplayServer.get_name()=="headless":
		return
	_cfg.set_value("profile","name",nick)
	_cfg.set_value("profile","shade",shade)
	_cfg.set_value("network","ip",host_ip)
	_cfg.set_value("network","port",port)
	_cfg.set_value("settings","objective_percent",K.objective_percent)
	_cfg.set_value("settings","subtitle_percent",K.subtitle_percent)
	_cfg.set_value("settings","tr",lang_tr)
	_cfg.set_value("settings","ui_sound",K.S.ui_enabled)
	_cfg.set_value("settings","volume",volume)
	_cfg.set_value("settings","look",sensitivity)
	_cfg.set_value("settings","effects",effects)
	_cfg.set_value("settings","performance",performance)
	_cfg.set_value("settings","scares",scares)
	_cfg.save("user://lobby.cfg")

func _audio() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume)))

func _reset(which: String, backdrop: bool = true) -> void:
	page = which
	if is_instance_valid(_screen):
		_screen.visible = false
		_screen.queue_free()
	_screen = Control.new()
	_screen.size = Vector2(1440,810)
	add_child(_screen)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if backdrop:
		var art := TextureRect.new()
		art.texture = preload("res://ui/title.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.size = _screen.size
		var fx := ShaderMaterial.new()
		fx.shader = preload("res://shaders/title.gdshader")
		fx.set_shader_parameter("dim",0.0 if page == "home" else .44)
		art.material = fx
		_screen.add_child(art)
		art.pivot_offset = art.size*.5
		art.create_tween().set_loops().set_trans(Tween.TRANS_SINE).tween_method(func(x:float): art.scale = Vector2.ONE*(1.012-.012*cos(x)),0.,TAU,19.)
		var mist := CPUParticles2D.new()
		mist.position = Vector2(720,840)
		mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		mist.emission_rect_extents = Vector2(730,40)
		mist.gravity = Vector2(2,-6)
		mist.direction = Vector2.UP
		mist.lifetime = 14.
		mist.preprocess = 12.
		mist.amount = 80
		mist.initial_velocity_min = 14.
		mist.initial_velocity_max = 48.
		mist.color = Color("b8dec357")
		mist.scale_amount_max = 3.
		_screen.add_child(mist)
	else:
		K.box(_screen,Rect2(0,0,1440,810),Color("080d0fd9"))
	K.glass(_screen)
	_error = K.label(_screen,Rect2(101,749,1220,35),"",K.MONO,18,K.AMBER)

func clear() -> void:
	page = ""
	_screen.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if mobile else Input.MOUSE_MODE_CAPTURED

func _process(_dt: float) -> void:
	if not mobile or page not in ["address","lobby"]:
		return
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	if field and DisplayServer.virtual_keyboard_get_height()>0:
		_screen.position.y = minf(0,105-field.position.y)
	else:
		_screen.position.y = 0

func _choose(id: String) -> void:
	S.flat(self,"flashlight_click",-14)
	match id:
		"solo","host","join": briefing(id,lang_tr)
		"howto": howto_view()
		"settings": settings()
		"licenses": licenses()
		"return_settings": settings()
		"back":
			save()
			if _last_page == "echo_pause":
				action.emit("echo_pause")
			elif _last_page == "pause":
				pause_view()
			else:
				home()
		_: action.emit(id)

func _button(x: int, y: int, width: int, caption: String, id: String, primary: bool = false, height: int = 54) -> Button:
	if mobile:
		height = maxi(height,64)
	return K.button(_screen,Rect2(x,y,width,height),caption,_choose.bind(id),primary)

func _section(caption: String, detail: String) -> void:
	K.stripes(_screen,102,81)
	K.label(_screen,Rect2(157,72,650,32),detail,K.MONO,18,K.AMBER)
	K.label(_screen,Rect2(101,104,900,106),caption,K.DISPLAY,72)

func home(message: String = "") -> void:
	_reset("home")
	_error.text = message
	var title := K.label(_screen,Rect2(95,105,640,188),"SHIFT END",K.DISPLAY,144)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/ink.gdshader")
	title.material = ink
	K.stripes(_screen,104,297)
	K.label(_screen,Rect2(157,279,188,49),"S E C T O R   0 4",K.HEAD,26,K.AMBER)
	K.box(_screen,Rect2(337,294,2,21),Color("995636"))
	K.label(_screen,Rect2(359,279,360,49),"A S H F A L L",K.HEAD,26,K.AMBER)
	_button(527,351,407,"PART 3     /     SON YÖRÜNGE","descent",true,68)
	var echo := _button(103,351,407,"PART 2     /     YANKI","echo",true,68)
	echo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	K.stripes(echo,21,27,3,K.AMBER)
	K.label(echo,Rect2(358,8,38,48),"›",K.HEAD,35,K.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 3:
		var b := _button(103,430+i*69,407,["PART 1   /   SOLO SHIFT","HOST COOP SESSION","JOIN COOP SESSION"][i],["solo","host","join"][i],false,58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "        "+b.text
		var icon := TextureRect.new()
		icon.texture = load("res://ui/%s.svg" % ["solo","host","join"][i])
		icon.position = Vector2(19,16)
		icon.modulate = K.WHITE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		K.label(b,Rect2(358,3,38,48),"›",K.HEAD,35,K.FAINT,HORIZONTAL_ALIGNMENT_CENTER)
	_button(103,643,197,"AYARLAR" if lang_tr else "SETTINGS","settings",false,46)
	_button(313,643,197,"ÇIKIŞ" if lang_tr else "QUIT","quit",false,46)
	_button(523,643,197,"NASIL OYNANIR" if lang_tr else "HOW TO PLAY","howto",false,46)
	_button(1000,643,338,"GÜNCELLEMEYİ KONTROL ET" if lang_tr else "CHECK FOR UPDATES","updates",false,46)
	K.box(_screen,Rect2(104,750,8,8),K.AMBER)
	K.label(_screen,Rect2(126,735,760,38),"PART 1   /   1–4 PLAYERS        PART 2 + 3   /   SOLO",K.MONO,16,K.FAINT)
	_error.position = Vector2(101,710 if mobile else 697)

func address(message: String = "") -> void:
	_reset("address")
	_section("OTURUMA KATIL" if lang_tr else "JOIN SESSION","SECTOR 04   /   NETWORK")
	_error.text = message
	K.label(_screen,Rect2(102,246,430,28),"OYUNCU ADI" if lang_tr else "PLAYER NAME",K.MONO,17,K.FAINT)
	var n := K.input(_screen,Rect2(102,284,505,52),nick)
	n.text_changed.connect(func(v: String) -> void: nick = v)
	K.label(_screen,Rect2(102,364,500,28),"HOST IP VEYA ALAN ADI                  UDP PORT" if lang_tr else "HOST IP OR DOMAIN                      UDP PORT",K.MONO,17,K.FAINT)
	var ip := K.input(_screen,Rect2(102,402,370,52),host_ip,80)
	var entry := K.input(_screen,Rect2(485,402,122,52),str(port),5)
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	if mobile:
		n.size.y = 64
		ip.size.y = 64
		entry.size.y = 64
	K.label(_screen,Rect2(102,467,590,36),"LAN, VPN veya UDP tüneli üzerinden doğrudan bağlantı." if lang_tr else "Direct connection over LAN, VPN or UDP tunnel.",K.MONO,18)
	var connect_now := func() -> void:
		var addr := ip.text.strip_edges()
		if addr.count(":") == 1:
			entry.text = addr.get_slice(":",1)
			addr = addr.get_slice(":",0)
		if addr.is_empty() or not entry.text.is_valid_int() or int(entry.text)<1 or int(entry.text)>65535:
			_error.text = "1–65535 arası bir UDP portu ile adres gir." if lang_tr else "Enter an address and a UDP port from 1 to 65535."
			return
		host_ip = addr
		port = int(entry.text)
		save()
		_choose("connect")
	K.button(_screen,Rect2(102,554,322,64 if mobile else 54),"BAĞLAN" if lang_tr else "CONNECT",connect_now,true)
	_button(438,554,169,"GERİ" if lang_tr else "BACK","leave")
	entry.text_submitted.connect(func(_s: String) -> void: connect_now.call())
	ip.text_submitted.connect(func(_s: String) -> void: connect_now.call())

func briefing(mode: String, tr_text: bool) -> void:
	lang_tr = tr_text
	_reset("briefing")
	K.box(_screen,Rect2(0,0,1440,810),Color("06101586"))
	_section("GEMİDEN KAÇ" if tr_text else "ESCAPE THE SHIP","USV-04    /    03:17    /    "+("ACİL TAHLİYE" if tr_text else "EMERGENCY EVACUATION"))
	var orders := [
		["RECOVER THE LOG","Play the bridge recorder. Restart the pump relay. Take the riveter from locker 07."],
		["RESTORE POWER","Collect 6 fuses. Open V1, close B1 and start all 4 generators."],
		["OPEN QUARANTINE","Hunt skitters for 3 seals. Assemble the key at the nest door."],
		["GET OUT ALIVE","Lure the Matriarch to the pump. Defend the transmitter, kill her and hold the airlock for 8 s."]
	]
	if tr_text:
		orders = [
			["KAYDI BUL","Köprüdeki kaydı dinle. Pompa rölesini çalıştır. 07 numaralı dolaptan silahı al."],
			["GÜCÜ GERİ GETİR","6 sigorta topla. V1 vanasını aç, B1 devresini bağla ve 4 jeneratörü çalıştır."],
			["KARANTİNAYI AÇ","Örümcekleri avlayıp 3 mühür parçası topla. Yuvanın kapısında anahtarı birleştir."],
			["SAĞ ÇIK","Kraliçeyi pompaya çek. Vericiyi koru, kraliçeyi öldür ve çıkışta 8 saniye bekle."]
		]
	for i in orders.size():
		var y := 229+i*80
		K.box(_screen,Rect2(103,y,1235,1),Color("4e9a8488"))
		K.label(_screen,Rect2(123,y,62,72),"%02d" % (i+1),K.DISPLAY,31,K.AMBER)
		K.label(_screen,Rect2(191,y,260,72),orders[i][0],K.HEAD,26)
		var line := K.label(_screen,Rect2(465,y,850,72),orders[i][1],K.HEAD,24,Color("d1dcdf"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var stripe := K.box(_screen,Rect2(103,y,4,73),K.AMBER)
		stripe.scale.y = 0.
		stripe.create_tween().tween_property(stripe,"scale:y",1.,.3).set_delay(.15*i)
	var hints := ["ROUTE","BEHIND YOU","VERY CLOSE","HIDE UNTIL QUIET"] if not tr_text else ["ROTAYI İZLE","ARKANDA","ÇOK YAKIN","SESSİZLEŞENE DEK SAKLAN"]
	for i in 4:
		var x := 105+i*292
		for bar in 7:
			var h := 6.+absf(sin(bar*1.32+i))*26.
			K.box(_screen,Rect2(x+bar*6,608-h*.5,3,h),K.AMBER)
		K.label(_screen,Rect2(x+52,574,309,68),hints[i],K.HEAD,23,K.WHITE)
	var hint := "CCTV odalarında kameraları izle. Tek POWER odasında 4 yedek pil harcayarak bir bölgeyi aydınlat ve temizle." if tr_text else "Check cameras in CCTV rooms. Spend 4 spare cells in the only POWER room to light and clear a sector."
	K.label(_screen,Rect2(105,637,1230,37),hint,K.HEAD,22,K.WHITE)
	var advance := func() -> void:
		if mode=="join":
			address()
		else:
			action.emit(mode)
	K.button(_screen,Rect2(103,682,316,66),"DEVAM ET" if tr_text else "CONTINUE",advance,true)
	K.button(_screen,Rect2(432,682,194,66),"GERİ" if tr_text else "BACK",func(): home())

func loading() -> void:
	_reset("loading")
	_section("WAKING CREW","USV-04   /   LOADING SECTOR 04")
	K.box(_screen,Rect2(104,275,72,4),K.AMBER)
	K.label(_screen,Rect2(104,315,810,54),"Follow the blue ghost to the bridge recorder.",K.HEAD,32)
	var tip := "Left stick to move. Swipe on the right to look." if mobile else "Use WASD to move. Press E to interact."
	K.label(_screen,Rect2(104,378,820,45),tip,K.MONO,22,K.FAINT)

func waiting() -> void:
	_reset("waiting")
	_section("BAĞLANILIYOR" if lang_tr else "CONNECTING","DOĞRUDAN BAĞLANTI   /   UDP" if lang_tr else "DIRECT LINK   /   UDP")
	K.label(_screen,Rect2(102,256,780,45),"%s:%d" % [host_ip,port],K.MONO,23)
	_button(102,380,240,"İPTAL" if lang_tr else "CANCEL","leave")

func lobby() -> void:
	_reset("lobby")
	var leader := multiplayer.is_server()
	_section("EKİP LOBİSİ" if lang_tr else "SQUAD LOBBY","HOST   /   UDP 7777" if leader else ("BAĞLANDI   /   %s:%d" % [host_ip,port] if lang_tr else "JOINED   /   %s:%d" % [host_ip,port]))
	_names.clear()
	_status.clear()
	_bars.clear()
	_paints.clear()
	for i: int in 4:
		var y := 231+i*55
		K.box(_screen,Rect2(102,y,571,1),Color("4e9a8466"))
		_bars.append(K.box(_screen,Rect2(102,y,5,48),K.FAINT))
		_names.append(K.label(_screen,Rect2(125,y,385,48),"",K.MONO,20))
		_status.append(K.label(_screen,Rect2(499,y,154,48),"",K.MONO,18,K.FAINT,HORIZONTAL_ALIGNMENT_RIGHT))
	K.label(_screen,Rect2(102,463,300,30),"OYUNCU ADI" if lang_tr else "PLAYER NAME",K.MONO,17,K.FAINT)
	var n := K.input(_screen,Rect2(102,497,571,55 if mobile else 46),nick)
	n.text_changed.connect(func(v: String) -> void:
		nick = v
		action.emit("profile"))
	for i: int in 4:
		var b := K.button(_screen,Rect2(102+i*145,557,136,58 if mobile else 39),K.TAGS[i],_paint.bind(i),false,18)
		_paints.append(b)
	_ready_btn = _button(102,631,171,"HAZIR" if lang_tr else "READY","ready")
	if leader:
		_launch = _button(285,631,210,"VARDİYAYI BAŞLAT" if lang_tr else "START SHIFT","start",true)
	else:
		K.label(_screen,Rect2(283,631,219,54),"KURUCU BEKLENİYOR" if lang_tr else "AWAITING HOST",K.MONO,17,K.FAINT,HORIZONTAL_ALIGNMENT_CENTER)
	_button(507,631,166,"AYRIL" if lang_tr else "LEAVE","leave")
	refresh(roster)

func _paint(i: int) -> void:
	shade = i
	action.emit("profile")
	refresh(roster)

func refresh(data: Dictionary) -> void:
	roster = data
	if page != "lobby":
		return
	var ids: Array = roster.keys()
	ids.sort()
	var all_ready: bool = not ids.is_empty()
	for i: int in 4:
		if i >= ids.size():
			_bars[i].color = Color("344042")
			_names[i].text = "%02d   BOŞ YER" % (i+1) if lang_tr else "%02d   OPEN SLOT" % (i+1)
			_names[i].modulate = Color("738081")
			_status[i].text = ""
			continue
		var info: Dictionary = roster[ids[i]]
		_bars[i].color = K.COLORS[info.shade]
		_names[i].modulate = K.WHITE
		_names[i].text = "%02d   %s%s%s" % [i+1,info.nick,("  / KURUCU" if lang_tr else "  / HOST") if ids[i]==1 else "","  / SEN" if lang_tr and ids[i]==multiplayer.get_unique_id() else ("  / YOU" if ids[i]==multiplayer.get_unique_id() else "")]
		_status[i].text = ("HAZIR" if info.ready else "BEKLİYOR") if lang_tr else ("READY" if info.ready else "STANDBY")
		_status[i].modulate = Color("81bda8") if info.ready else K.FAINT
		all_ready = all_ready and info.ready
	var me: Dictionary = roster.get(multiplayer.get_unique_id(),{})
	_ready_btn.text = ("HAZIR DEĞİL" if me.get("ready",false) else "HAZIR") if lang_tr else ("UNREADY" if me.get("ready",false) else "READY")
	if multiplayer.is_server():
		_launch.disabled = not all_ready
		_error.text = "" if all_ready else ("Tüm operatörler (kurucu dahil) hazır olmalı." if lang_tr else "All operators, including the host, must ready up.")
	for i: int in 4:
		var strip := K.panel(Color.TRANSPARENT,K.COLORS[i],0)
		strip.border_width_left = 9 if shade==i else 3
		_paints[i].add_theme_stylebox_override("normal",strip)
		_paints[i].add_theme_color_override("font_color",K.WHITE if shade==i else K.FAINT)

func howto_view() -> void:
	_reset("howto")
	_section("NASIL OYNANIR" if lang_tr else "HOW TO PLAY","SECTOR 04   /   KONTROLLER" if lang_tr else "SECTOR 04   /   CONTROLS")
	K.label(_screen,Rect2(102,232,590,36),"PART 1   /   SOLO VARDİYA" if lang_tr else "PART 1   /   SOLO SHIFT",K.HEAD,26,K.AMBER)
	var part1_text := "WASD    Yürü    /    SHIFT    Koş    /    CTRL    Çömel\nE    Etkileşim    /    E Basılı    Krank / canlandır\nTAB    Gemi kaydı    /    E    Sığınağa gir/çık\nF    Fener    /    R    Yedek pil tak    /    Q    Pil bırak\nSPACE    Flaşla sersemlet    /    V    Işık dalgası\nLMB/G    Aracı kullan    /    Anahtar krankı hızlandırır\n1–4    Kemer slotları    /    C    Gizli eşyayı kullan\nX    Hayaletle keşfet    /    ESC    Menüyü kapat\n\nKöprü kaydını bul, pompayı çalıştır, 07 dolabını aç.\nGücü geri getir, karantinayı aç, Kraliçeyi öldür\nve çıkışta toplanarak kaç." if lang_tr else "WASD    Move    /    SHIFT    Run    /    CTRL    Crouch\nE    Interact    /    Hold E    Crank or revive\nTAB    Ship log    /    E    Enter or leave a shelter\nF    Lamp    /    R    Load cell    /    Q    Drop cell\nSPACE    Flash to stun skitters    /    V    Light surge\nLMB or G    Use tool    /    Wrench speeds cranking\n1–4    Belt slots    /    C    Use relic\nX    Scout    /    ESC    Close feed or menu\n\nRecover the bridge log, restart the pump and find\nlocker 07. Restore power, open quarantine, kill\nthe Matriarch and regroup at the airlock."
	K.label(_screen,Rect2(102,276,590,330),part1_text,K.MONO,19)
	K.label(_screen,Rect2(750,232,590,36),"PART 2   /   YANKI",K.HEAD,26,K.AMBER)
	var part2_text := "WASD    Yürü    /    SHIFT    Koş    /    CTRL    Çömel\nE    Etkileşim    /    F    Fener aç/kapat\nQ    Ses yemi    /    SPACE    Flaş\nLMB    Ateş / kullan    /    RMB    İkincil\n1–4 / Tekerlek    Ekipman    /    R    Doldur\nTAB    Harita    /    ESC    Duraklat\n\nKABUL salonunda Derya ile konuş. TAB ile haritayı\nve görev günlüğünü aç. Seçimler otomatik kaydedilir." if lang_tr else "WASD    Move    /    SHIFT    Run    /    CTRL    Crouch\nE    Interact    /    F    Lamp on/off\nQ    Sound decoy    /    SPACE    Flash\nLMB    Fire / use    /    RMB    Secondary\n1–4 / Wheel    Equipment    /    R    Reload\nTAB    Map    /    ESC    Pause\n\nTalk to Derya in the KABUL room. Press TAB to open\nthe map and journal. Story choices save automatically."
	K.label(_screen,Rect2(750,276,590,330),part2_text,K.MONO,19)
	K.button(_screen,Rect2(102,640,240,54),"GERİ" if lang_tr else "BACK",func(): home(),true)

func pause_view() -> void:
	_reset("pause",false)
	_section("VARDİYA MENÜSÜ" if lang_tr else "SHIFT MENU",("TEK OYUNCU   /   DURAKLATILDI" if multiplayer.multiplayer_peer is OfflineMultiplayerPeer else "CO-OP   /   VARDİYA SÜRÜYOR") if lang_tr else ("SOLO   /   PAUSED" if multiplayer.multiplayer_peer is OfflineMultiplayerPeer else "CO-OP   /   SHIFT STILL ACTIVE"))
	_button(102,272,348,"DEVAM ET" if lang_tr else "RESUME","resume",true)
	_button(102,340,348,"AYARLAR" if lang_tr else "SETTINGS","settings")
	_button(102,408,348,("OTURUMU BİTİR" if multiplayer.is_server() else "BAĞLANTIYI KES") if lang_tr else ("END SESSION" if multiplayer.is_server() else "DISCONNECT"),"leave")
	K.label(_screen,Rect2(600,189,580,59),"SAHA REHBERİ" if lang_tr else "FIELD GUIDE",K.HEAD,33,K.AMBER)
	if mobile:
		K.label(_screen,Rect2(600,252,770,445),"Sola sürükle: yürü. Çemberi geç: koş.\nSağa kaydır: nişan al. ÇÖMEL: sessiz hareket.\nETKİLEŞ'e basılı tut: jeneratör krankla, arkadaş canlandır.\nGöreve dokun: gemi kaydı aç.\nFENER ışığı açar. HÜCRE doldurur. BIRAK hücre paylaşır.\nFLAŞ örümcekleri sersemletir. DALGA tüm güverteleri aydınlatır.\nKemer slotuna dokun. Tek araç taşınır.\nKEŞİF ile ileriyi gör. D-21 için tüp topla.\n\nKöprü kaydını, pompa rölesini ve 07 dolabını bul.\nBeyaz hayaleti izle. Yasçı gidene dek saklan.\nV1 vanasını aç, B1 şalterini kapat, 4 jeneratörü çalıştır.\nKarantinayı kır, Kraliçeyi öldür.\nÇıkışta 8 saniye toplanarak kaç." if lang_tr else "Drag left to walk. Push past the ring to sprint.\nDrag right to aim. Tap CROUCH for quiet movement.\nHold USE to crank generators and revive allies.\nTap the objective to open the ship log.\nLAMP toggles light. CELL refills it. DROP shares a cell.\nFLASH stuns skitters. SURGE lights all decks once.\nTap a belt slot. Only one tool can be held.\nSCOUT looks ahead. Gather tubes for the D-21.\n\nFind the bridge recorder, pump relay and locker 07.\nFollow the white ghost. Hide until the Mourner leaves.\nTurn valve V1, close breaker B1 and run four generators.\nBreak quarantine and kill the Matriarch.\nRegroup at the airlock for eight seconds to escape.",K.MONO,21)
		return
	K.label(_screen,Rect2(600,261,790,420),"WASD    Yürü    /    SHIFT    Koş    /    CTRL    Çömel\nE    Etkileşim    /    E Basılı    Krank / canlandır\nTAB    Gemi kaydı    /    E    Sığınağa gir/çık\nF    Fener    /    R    Yedek pil tak    /    Q    Pil bırak\nSPACE    Flaşla sersemlet    /    V    Işık dalgası\nLMB/G    Aracı kullan    /    Anahtar krankı hızlandırır\n1–4    Kemer slotları    /    C    Gizli eşyayı kullan\nX    Hayaletle keşfet    /    ESC    Kaydı/menüyü kapat\n\nKöprü kaydını bul, pompayı çalıştır, 07 dolabını bul.\nYasçısından sessizleşene dek saklan. Gücü geri getir:\n6 sigorta, V1, B1 ve dört jeneratör. Üç mührü bul.\nKarantinayı aç, Kraliçeyi öldür, çıkış kapısını aç.\n8 saniye toplanarak kaç." if lang_tr else "WASD    Move    /    SHIFT    Run    /    CTRL    Crouch\nE    Interact    /    Hold E    Crank or revive\nTAB    Ship log    /    E    Enter or leave a shelter\nF    Lamp    /    R    Load cell    /    Q    Drop cell\nSPACE    Flash to stun skitters    /    V    Light surge\nLMB or G    Use tool    /    Wrench speeds cranking\n1–4    Belt slots    /    C    Use relic\nX    Scout    /    ESC    Close feed or menu\n\nRecover the bridge log, restart the pump and find locker 07.\nHide from the Mourner until quiet. Restore power with\nsix fuses, V1, B1 and four generators. Find three seals.\nOpen quarantine and kill the Matriarch to unlock the airlock.\nRegroup for eight seconds to escape.",K.MONO,19)

func _cycle_size(objective: bool) -> void:
	var value := K.objective_percent if objective else K.subtitle_percent
	value = 90 if value>=120 else value+10
	if objective: K.objective_percent = value
	else: K.subtitle_percent = value
	save()
	var previous := _last_page
	settings()
	_last_page = previous

func settings() -> void:
	if page!="licenses":
		_last_page = page
	_reset("settings",_last_page=="home")
	_section("AYARLAR" if lang_tr else "SETTINGS","SECTOR 04   /   PREFERENCES")
	K.label(_screen,Rect2(894,587,444,37),"ASHFALL   /   " + str(ProjectSettings.get_setting("application/config/version")),K.MONO,18,K.FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(1038,636,300,"LİSANSLAR" if lang_tr else "LICENSES","licenses")
	K.button(_screen,Rect2(730,290,550,56),("ASHFALL   /   HEDEF" if lang_tr else "ASHFALL   /   OBJECTIVE")+"   %d%%"%K.objective_percent,_cycle_size.bind(true))
	K.button(_screen,Rect2(730,362,550,56),("ASHFALL   /   ALTYAZI" if lang_tr else "ASHFALL   /   SUBTITLES")+"   %d%%"%K.subtitle_percent,_cycle_size.bind(false))
	K.button(_screen,Rect2(730,436,550,48),"DİL    /    TÜRKÇE" if lang_tr else "LANGUAGE    /    ENGLISH",func():
		lang_tr = not lang_tr
		TranslationServer.set_locale("tr" if lang_tr else "en")
		save()
		var previous := _last_page
		settings()
		_last_page = previous)
	K.button(_screen,Rect2(730,496,550,48),("ARAYÜZ SESİ    /    " if lang_tr else "UI SOUND    /    ")+(("AÇIK" if lang_tr else "ON") if K.S.ui_enabled else ("KAPALI" if lang_tr else "OFF")),func():
		K.S.ui_enabled = not K.S.ui_enabled
		save()
		var previous := _last_page
		settings()
		_last_page = previous)
	var slider_names := ["ANA SES","DOKUNMA HASSASİYETİ" if mobile else "FARE HASSASİYETİ"] if lang_tr else ["MASTER VOLUME","TOUCH SENSITIVITY" if mobile else "MOUSE SENSITIVITY"]
	for i: int in 2:
		var y := 248 + i*90
		K.label(_screen,Rect2(102,y,425,32),slider_names[i],K.MONO,19)
		var s := HSlider.new()
		s.position = Vector2(102,y+40)
		s.size = Vector2(435,48 if mobile else 24)
		s.min_value = 0 if i==0 else 5
		s.max_value = 100 if i==0 else 60
		s.value = round(volume*100.0 if i==0 else sensitivity*10000.0)
		_screen.add_child(s)
		var value := K.label(_screen,Rect2(555,y+35,120,30),str(int(s.value)),K.MONO,18,K.AMBER)
		s.value_changed.connect(func(v: float) -> void:
			value.text = str(int(v))
			if i==0:
				volume = v/100.0
				_audio()
			else:
				sensitivity = v/10000.0
			action.emit("preferences"))
	var fx := K.button(_screen,Rect2(102,436,475,48),_fx_caption(),_toggle_fx)
	fx.name = "Film"
	var speed := K.button(_screen,Rect2(102,496,475,48),_gfx_caption(),_toggle_performance)
	speed.name = "Graphics"
	var fear := K.button(_screen,Rect2(102,556,475,48),_scare_caption(),_toggle_scares)
	fear.name = "Scares"
	fear.tooltip_text = "Azaltılmış sesi düşürür ve çevreni görünür tutar. Kapalı halüsinasyonları kapatır." if lang_tr else "Reduced lowers sound and keeps your surroundings visible. Off disables hallucinations."
	if mobile:
		for button in [fx,speed,fear]:
			button.size.y = 56
		_button(102,636,475,"UYGULA VE DÖN" if lang_tr else "APPLY & RETURN","back",true)
		return
	var fs := K.button(_screen,Rect2(102,616,475,48),"TAM EKRAN AÇ/KAPAT   /   F11" if lang_tr else "TOGGLE FULLSCREEN   /   F11",_choose.bind("fullscreen"))
	fs.tooltip_text = "Tam ekran ve pencereli mod arasında geçiş yap" if lang_tr else "Switch between fullscreen and windowed mode"
	_button(102,682,475,"UYGULA VE DÖN" if lang_tr else "APPLY & RETURN","back",true)

func licenses() -> void:
	_reset("licenses",false)
	_section("LİSANSLAR" if lang_tr else "LICENSES","ASHFALL   /   " + str(ProjectSettings.get_setting("application/config/version")))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(102,219)
	scroll.size = Vector2(1236,425)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_screen.add_child(scroll)
	var body := Label.new()
	body.custom_minimum_size.x = 1180
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font",K.MONO)
	body.add_theme_font_size_override("font_size",20)
	var sections := PackedStringArray()
	for path: String in ["res://ui/fonts/anton-OFL.txt","res://ui/fonts/barlowcondensed-OFL.txt","res://ui/fonts/sharetechmono-OFL.txt","res://assets/Godot-LICENSE.txt"]:
		sections.append(path.get_file()+"\n\n"+FileAccess.get_file_as_string(path))
	body.text = "\n\n".join(sections)
	scroll.add_child(body)
	_button(102,676,300,"GERİ" if lang_tr else "BACK","return_settings",true)

func _fx_caption() -> String:
	return ("FİLM EFEKTLERİ    /    "+("AÇIK" if effects else "KAPALI")) if lang_tr else "FILM EFFECTS    /    "+("ON" if effects else "OFF")

func _gfx_caption() -> String:
	return ("GRAFİK    /    "+("PERFORMANS" if performance else "KALİTE")) if lang_tr else "GRAPHICS    /    "+("PERFORMANCE" if performance else "QUALITY")

func _scare_caption() -> String:
	var levels := ["TAM","AZALTILMIŞ","KAPALI"] if lang_tr else SCARE_LEVELS
	return (("JUMPSCARE'LER    /    "+levels[scares]) if lang_tr else ("JUMPSCARES    /    "+levels[scares]))

func _toggle_scares() -> void:
	scares = (scares+1)%SCARE_LEVELS.size()
	(_screen.get_node("Scares") as Button).text = _scare_caption()
	action.emit("preferences")

func _toggle_fx() -> void:
	effects = not effects
	(_screen.get_node("Film") as Button).text = _fx_caption()
	action.emit("preferences")

func _toggle_performance() -> void:
	performance = not performance
	(_screen.get_node("Graphics") as Button).text = _gfx_caption()
	action.emit("preferences")

func result(won: bool, report: String) -> void:
	_reset("result",false)
	_section("SHIFT COMPLETE" if won else "SHIFT TERMINATED","EXTRACTION CONFIRMED" if won else "SQUAD SIGNAL LOST")
	K.label(_screen,Rect2(102,253,1000,55),report,K.MONO,24)
	if multiplayer.is_server():
		_button(102,365,316,"NEXT SHIFT" if won else "RETRY SHIFT","retry",true)
	else:
		K.label(_screen,Rect2(102,365,500,52),"WAITING FOR HOST",K.MONO,20,K.FAINT)
	_button(102,434,316,"MAIN MENU","leave")
	if won and multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_button(434,365,348,"PART 2    /    YANKI","echo",true)
