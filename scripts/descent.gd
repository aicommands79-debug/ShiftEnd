extends Node3D
signal leave
const K := preload("res://ui/kit.gd")
const S := preload("res://scripts/sound.gd")
const Deck := preload("res://scripts/descent_deck.gd")
const Run := preload("res://scripts/descent_run.gd")
const SAVE := "user://descent_300.cfg"
const ICE := Color("85e7dc")
const GOLD := Color("ffbc75")
const RED := Color("ff7365")
const DARK := Color("06131bea")
const DIR := ["↑","→","↓","←"]
const CUTS := {
	"arrival":["01    /    BULUŞMA","Mekik, Dünya’ya dönen İmbat’a kenetlendi.","EKİN   /   Kurtarma ekibinden Ekin. Telsizini açık tutacağım.","EKİN   /   USV-04 kaydını dinledim. Mavi rehber kapıda kaldı, değil mi?","SEN   /   Kapıyı o tuttu. Ben çıktım.","KAPTAN   /   Dünya’ya bir saat. Dört iniş hattını sen yöneteceksin.","Önce beraber çalışalım. Paneldeki yönleri sırayla gir."],
	"split":["02    /    AYRILIK","EKİN   /   Revire geçiyorum. Her şey bitince seni burada bulacağım.","KAPTAN   /   Yakıt odasındayım. Kapıların enerjisini boşa harcama.","İMBAT   /   Sol yaklaşımda tanımsız hareket.","Işığa duyarlı. Sensör yanınca sol ışığı yak.","Kameralar az güç çeker. Kapıyı uzun süre kapatma."],
	"loss":["03    /    SON TEMAS","MAKİNİST   /   Reaktör kapağının dışında birisi var.","KAPTAN   /   Oradan uzaklaş. Görüntüde yüzün iki yerde birden.","MAKİNİST   /   Bana bakıyor. Aynı anda nefes alıyoruz.","İMBAT   /   Reaktör personeliyle bağlantı kesildi.","Sağ geçidi kapat. Yön değiştirirse diğer sensörleri izle."],
	"memory":["04    /    USV-04     •     BELLEK","Kapı kapanırken dönüp son defa baktım.","Mavi ışık kapının öbür tarafında kaldı.","Bir anlığına telsizde kendi sesimi duydum.","Bir şey bizimle gelmişti. Seslerimizi öğreniyordu.","EKİN   /   Tavanda bir gölge var. Üst ışığı kullan!"],
	"silence":["05    /    KARANTİNA","KAPTAN   /   Kargo gitti. Köprüye geri çekiliyoruz.","EKİN   /   Onların seslerine cevap verme.","KAPTAN   /   Ekin mi? Az önce onu revirde kaybettik.","İMBAT   /   Köprüde yaşam belirtisi yok.","Zemin ızgarası oynuyor. Alt kapağı kapat."],
	"duct":["06    /    İPTAL","İMBAT   /   İniş hesapları tamamlandı. Kumanda yüzeyleri yanıt vermiyor.","Otomatik pilot hâlâ inişe sayıyor. Köprü ele geçirildi.","Tek kişilik kapsülün üç parçası eksik.","Köprüden sigortayı, reaktörden pili, kargodan mandalı al.","Servis kanalını izle. Güvertede yem bırak, avcıyı basınç tuzağına çek."],
	"signal":["07    /    AÇIK KANAL","… cızırtı …   REVİR    /    01","EKİN   /   Beni duyuyor musun? Ben… buradayım.","Mavi hayaleti bu rokete getirmemeliydin…","… lütfen … beni bırakma …","KONUM ALINDI    /    REVİR"],
	"reveal":["08    /    YÜZ","EKİN   /   Kolu çek. Artık güvendeyiz.","İMBAT   /   Kabinde tek insan algılandı.","EKİN   /   Kapıyı o tuttu. Ben çıktım.","Bu cümleyi ona sen söylemiştin."],
	"end":["09    /    TEK KİŞİLİK","Kapsül ayrıldı. Kaskın içindeki tek ses nefesin.","İmbat bulutların arkasında dağılıyor.","Telsizde herkesin sesi bir an için üst üste biniyor.","Ardından paraşüt açılıyor.","Yerde seni bekleyen biri var mı, bilmiyorsun.","Dünya’ya döndün. Tek başına."]
}
var deck := Deck.new()
var run := Run.new()
var layer := CanvasLayer.new()
var page: Control
var labels := {}
var mobile := false
var sensitivity := .0024
var reduced := false
var panel := ""
var clip := ""
var age := 0.
var shot := -1
var toast := ""
var toast_left := 0.
var saved := {}
var target := 0
var stick := Vector2.ZERO
var finger := -1
var anchor := Vector2.ZERO
var chase := Vector3.ZERO
var lure := Vector3.ZERO
var trap_at := Vector3.ZERO
var foot := 0.
var vent_flash := 0.
var bed: AudioStreamPlayer
var guide_text := ""
var testing := false

func setup(menu,auto_start: bool) -> void:
	mobile=menu.mobile
	sensitivity=menu.sensitivity
	reduced=menu.scares!=0
	testing=DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--qa-descent")
	add_child(deck)
	deck.build(mobile)
	add_child(layer)
	layer.layer=20
	bed=S.flat(self,"p2_bed1_loop",-18)
	run.cut.connect(movie)
	run.notice.connect(message)
	run.changed.connect(refresh)
	run.fail.connect(failure)
	run.checkpoint.connect(save_game)
	var cfg := ConfigFile.new()
	if not testing and cfg.load(SAVE)==OK: saved=cfg.get_value("flight","state",{})
	if auto_start: fresh()
	else: screen("title")

func fresh() -> void:
	run.restore(Run.new().snapshot())
	deck.reset_view()
	reset_hunt()
	panel=""
	save_game()
	movie("arrival")

func reset_hunt() -> void:
	chase=deck.point(Deck.PORTS[2])
	lure=Vector3.ZERO
	trap_at=Vector3.ZERO
	target=0
	for m in deck.enemies: m.hide()

func save_game() -> void:
	if run.lost or run.phase in ["won","struggle"] or run.friend: return
	saved={"run":run.snapshot(),"hero":deck.hero,"yaw":deck.yaw,"chase":chase,"lure":lure,"trap":trap_at,"target":target}
	if testing: return
	var cfg := ConfigFile.new()
	cfg.set_value("flight","state",saved)
	if cfg.save(SAVE)!=OK: message("Kayıt yazılamadı")

func resume_save() -> void:
	if saved.is_empty(): return
	reset_hunt()
	run.restore(saved.run.duplicate(true))
	deck.hero=saved.hero
	deck.yaw=saved.yaw
	deck.pitch=0.
	chase=saved.chase
	lure=saved.lure
	trap_at=saved.trap
	target=saved.target
	clip=""
	panel=""
	toast_left=0.
	refresh()
	if run.committed: message("EKİN   /   Mavi hayaleti bu rokete getirmemeliydin…  •  REVİR")

func message(t: String) -> void:
	toast=t
	toast_left=4.
	S.flat(self,"radio_beep",-16)

func failure(t: String) -> void:
	clip=""
	toast=t
	S.flat(self,"mimic_lunge" if not reduced else "p2_error",-9.)
	screen("lost")

func back() -> void:
	if panel=="pause": screen("")
	elif panel!="": leave.emit()
	elif clip!="": skip()
	else: screen("pause")

func pause() -> void:
	if panel=="": screen("pause")

func skip() -> void:
	if clip=="": return
	var old := clip
	clip=""
	age=0.
	deck.space.hide()
	deck.escape_pod.hide()
	deck.shuttle.show()
	deck.glow.visible=true
	if old=="end":
		run.phase="won"
		screen("won")
		return
	if old=="reveal":
		run.phase="struggle"
		run.struggle=9.
		deck.yaw=0.
		deck.hero=deck.point(Deck.PORTS[3])
		chase=deck.hero+Vector3(0,0,2.4)
		S.flat(self,"breacher_roar",-8)
	if old=="signal" and run.phase=="field":
		target=3 if run.loot==7 else target
		message("EKİN   /   Revirden yardım çağrısı alındı")
	refresh()

func movie(id: String) -> void:
	clip=id
	age=0
	shot=-1
	toast_left=0.
	S.flat(self,"radio_static",-18)
	refresh()
	film(0.)

func film(dt: float) -> void:
	age+=dt
	var lines: Array=CUTS[clip]
	var span := 5. if clip in ["signal","reveal"] else 10.
	var frame := int(age/span)
	if frame>=lines.size()-1:
		skip()
		return
	if shot!=frame:
		shot=frame
		S.flat(self,"p2_radio" if clip!="memory" else "guide_0",-16.)
		labels.body.text=lines[frame+1]
	var t := fmod(age,span)/span
	labels.fade.color.a=1.-smoothstep(0.,.07,minf(t,1.-t))
	var orbit := clip=="end" or (clip in ["arrival","duct","split"] and frame==0)
	deck.space.visible=orbit
	deck.glow.visible=not orbit
	var eye := Vector3.ZERO
	var aim := Vector3.ZERO
	var actor = deck.crew[0]
	for p in deck.crew: p.visible=false
	for m in deck.enemies: m.hide()
	if orbit:
		var center := deck.space.position
		deck.shuttle.position=Vector3(0,0,-age*.16)
		deck.shuttle.rotation.y=.02*age
		eye=center+Vector3(-11.+t*6.,6.+t,12.)
		aim=center+Vector3(0,2,-2.)
		if clip=="end":
			deck.escape_pod.visible=true
			deck.escape_pod.position=Vector3(0,-age*.37,13.)
			deck.shuttle.visible=frame<2
			aim=center+deck.escape_pod.position+Vector3.UP*1.8
			eye=aim+Vector3(6.-t*5.,4.-frame,13.)
	elif clip=="memory":
		eye=Vector3(0,1.6,2.-t)
		aim=Vector3(0,1.35,-2.)
		labels.ghost.visible=true
		labels.ghost.modulate.a=.5+.35*sin(age*2.)
	else:
		var idx := frame%3
		if clip=="reveal" or clip=="signal": idx=0
		actor=deck.crew[idx]
		actor.visible=clip!="signal" and not (clip=="reveal" and frame>=2)
		actor.talking=true
		actor.position=Vector3(0,0,-.8)
		actor.rotation.y=0.
		eye=Vector3(-.65+t,1.57,1.8 if frame%2 else 1.05)
		aim=Vector3(0,1.4,-.8)
		if clip=="signal":
			eye=deck.point(Deck.PORTS[4])+Vector3(-1.,1.35,1.5)
			aim=eye+Vector3(2.,.1,-1.4+t)
		if (clip in ["loss","silence"] and frame==2) or (clip=="reveal" and frame>=2):
			var monster = deck.enemies[0]
			monster.show()
			monster.position=Vector3(.3,0,-2.+t*1.7)
			monster.rotation.y=PI
	deck.cam.position=eye
	deck.cam.look_at(aim)

func screen(id: String) -> void:
	panel=id
	refresh()

func clear_page() -> void:
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
	page=Control.new()
	page.size=Vector2(1440,810)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)
	labels.clear()
	stick=Vector2.ZERO
	finger=-1

func txt(id: String,r: Rect2,line: String,sz:=22,col:=Color.WHITE,font: Font=K.HEAD,center:=false) -> Label:
	var l := K.label(page,r,line,font,sz,col,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT)
	labels[id]=l
	return l

func btn(id: String,r: Rect2,line: String,action: Callable) -> Button:
	K.box(page,r,DARK)
	var b := K.button(page,r,line,action,true,23)
	b.focus_mode=Control.FOCUS_NONE
	labels[id]=b
	return b

func refresh() -> void:
	clear_page()
	deck.reset_devices()
	var field := run.phase in ["field","duct","struggle"]
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if field and panel=="" and clip=="" and not mobile else Input.MOUSE_MODE_VISIBLE
	if panel!="":
		K.box(page,Rect2(0,0,1440,810),Color("021019ca"))
		K.box(page,Rect2(110,144,6,445),ICE)
		txt("tag",Rect2(154,145,800,44),"İ M B A T      /      0 3       •       D Ü N Y A",24,ICE,K.MONO)
		var head: String={"title":"SON YÖRÜNGE","pause":"BEKLEMEDE","lost":"GÖREV BAŞARISIZ","won":"DÜNYA"}[panel]
		txt("heading",Rect2(147,190,1200,132),head,90,Color.WHITE,K.DISPLAY)
		var line: String={"title":"Dünya’ya 60 dakika. İniş sistemlerini açık tut. Ekibin sana güveniyor.","pause":"Yolculuk duraklatıldı. Son kontrol noktasından devam edebilirsin.","lost":toast,"won":"Tahliye başarılı.   /   1 sağ kalan.   İmbat ile bağlantı kesildi."}[panel]
		txt("desc",Rect2(156,339,1180,70),line,29,GOLD)
		var x := 155
		if panel=="pause":
			btn("resume",Rect2(x,484,305,74),"DEVAM ET",screen.bind(""))
			x+=326
		if panel in ["title","lost"] and not saved.is_empty():
			btn("load",Rect2(x,484,305,74),"KAYITTAN DEVAM",resume_save)
			x+=326
		if panel in ["title","won"]:
			btn("new",Rect2(x,484,305,74),"YENİ YOLCULUK",fresh)
			x+=326
		btn("home",Rect2(x,484,305,74),"ANA MENÜ",leave.emit)
		return
	if clip!="":
		labels.fade=K.box(page,Rect2(0,0,1440,810),Color.BLACK)
		labels.ghost=TextureRect.new()
		labels.ghost.texture=preload("res://ui/guide_ghost.svg")
		labels.ghost.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		labels.ghost.position=Vector2(655,290)
		labels.ghost.size=Vector2(130,195)
		page.add_child(labels.ghost)
		labels.ghost.hide()
		shot=-1
		K.box(page,Rect2(0,0,1440,85),Color.BLACK)
		K.box(page,Rect2(0,670,1440,140),Color.BLACK)
		txt("heading",Rect2(60,0,960,85),CUTS[clip][0],23,ICE,K.MONO)
		txt("body",Rect2(30,676,1380,97),"",31,Color.WHITE,K.HEAD,true)
		btn("skip",Rect2(1190,13,200,58),"ATLA    ›",skip)
		return
	deck.space.hide()
	deck.reset_devices()
	deck.glow.show()
	for i in 3:
		var p=deck.crew[i]
		p.position=Vector3((i-1)*1.13,0,-.94)
		p.visible=run.phase=="crew"
		p.talking=false
		p.moving=false
		deck.parts[i].visible=(run.loot & (1<<i))==0
	for m in deck.enemies: m.hide()
	K.box(page,Rect2(0,0,1440,96),DARK)
	txt("tag",Rect2(38,8,900,28),"03    /    SON YÖRÜNGE       •       İMBAT",17,ICE,K.MONO)
	txt("goal",Rect2(38,36,975,53),"",30)
	txt("clock",Rect2(1055,11,212,74),"60:00",49,GOLD,K.MONO,true)
	btn("pause",Rect2(1290,16,115,64),"II",pause)
	txt("toast",Rect2(40,103,1360,50),"",26,GOLD,K.HEAD,true)
	if field: field_ui()
	else: console_ui()

func console_ui() -> void:
	deck.watch(run.channel)
	if run.phase=="backup":
		deck.cam.position=deck.vent+Vector3.UP
		deck.cam.rotation=Vector3.ZERO
	K.box(page,Rect2(36,165,312,353),DARK)
	txt("power",Rect2(53,177,280,48),"",26,ICE,K.MONO)
	for i in 4:
		var y := 240+i*65
		txt("sys"+str(i),Rect2(54,y,285,44),"",23)
	K.box(page,Rect2(1080,165,324,353),DARK)
	txt("freq",Rect2(1099,173,288,45),"FAZ KONTROLÜ",24,ICE,K.MONO)
	txt("sequence",Rect2(1099,223,290,60),"",30,GOLD,K.HEAD,true)
	for i in 4:
		btn("key"+str(i),Rect2(1097+i%2*148,294+floori(i/2.)*74,138,65),str(i+1)+"    "+DIR[i],run.keypad.bind(i))
	txt("status",Rect2(1098,444,295,68),"",20,ICE)
	if run.blackout>=0:
		btn("escape",Rect2(390,531,660,120),"ACİL KOLU ÇEK    /    E",run.escape_blackout)
	elif run.phase=="watch":
		for i in 4:
			var x := 36+i*345
			K.box(page,Rect2(x,573,330,199),DARK)
			txt("track"+str(i),Rect2(x+12,579,304,46),"",21,ICE,K.MONO)
			btn("cam"+str(i),Rect2(x+9,626,312,59),"KAMERA   0"+str(i+1),run.camera.bind(i))
			btn("act"+str(i),Rect2(x+9,692,312,70),Run.ANSWERS[i],run.drive.bind(i))
		txt("image",Rect2(372,477,700,65),"",23,ICE,K.MONO,true)
	else:
		K.box(page,Rect2(85,603,1270,138),DARK)
		txt("brief",Rect2(105,606,1230,130),"",28,ICE,K.HEAD,true)
	draw_console()

func draw_console() -> void:
	var active := run.system_id()
	labels.goal.text=["Ekip eğitimi   /   Faz sırasını gir","İniş hattını koru   /   "+Run.SYSTEMS[active],"Servis kanalı   /   Yedek hattı yönet"][["crew","watch","backup"].find(run.phase)]
	deck.shutter.visible=run.phase=="watch" and run.guard[1]>0
	deck.grille.visible=run.phase=="watch" and run.guard[3]>0
	deck.flash[0].visible=run.phase=="watch" and run.guard[0]>0
	deck.flash[1].visible=run.phase=="watch" and run.guard[2]>0
	labels.power.text="GÜÇ    %05.1f %%"%run.power
	labels.power.modulate=RED if run.power<20 else ICE
	for i in 4:
		var l=labels["sys"+str(i)]
		l.text="0%d    %s"%( [i+1,Run.SYSTEMS[i]] )
		l.modulate=ICE if i==active else (Color.WHITE if i<active else K.FAINT)
	var seq := ""
	if run.fault>0:
		for j in run.code.size():
			var at := run.code.size()-1-j if run.fault_type==1 else j
			var shown: int=run.code[at]
			if run.fault_type==2: shown=posmod(shown-1,4)
			seq+=("·" if at<run.index else (DIR[shown] if run.fault_type==3 else str(shown+1)))+"  "
	if run.phase=="watch" and run.fault>0:
		labels.freq.text=["01  /  DÜZ SIRA","02  /  TERSTEN","03  /  +1   (4→1)","04  /  EŞLEŞTİR"][run.fault_type]
	else: labels.freq.text="FAZ KONTROLÜ"
	labels.sequence.text=seq if run.fault>0 else "HAT KARARLI"
	labels.status.text="GİRİŞ   /   %02d sn"%ceili(run.fault) if run.fault>0 else "SONRAKİ KONTROL   /   %02d sn"%ceili(maxf(0,run.next_fault-run.time))
	if run.blackout>=0:
		labels.escape.text="ACİL KOLU ÇEK    /    E    •    %d"%ceili(run.blackout)
		return
	if run.phase!="watch":
		var lessons := ["EKİN   /   Sağda görünen rakamları aynı sırayla gir. 1–4 tuşlarını da kullanabilirsin.","KAPTAN   /   Sensörler ücretsiz. Kamerayı kapatmak için aynı düğmeye tekrar bas.","EKİN   /   Soldaki hareketi ışıkla durdur. Sağdaki için kapıyı kapat.","MAKİNİST   /   Tavana ışık tut. Zemini kapat. Açık bıraktığın her sistem güç çeker.","EKİN   /   O mavi ışığın USV-04’te kaldığını unutma.","KAPTAN   /   Hazır ol. Birazdan hepimiz görev yerlerimize gidiyoruz."]
		labels.brief.text=lessons[mini(5,int(run.time/60.))] if run.phase=="crew" else "İniş hesapları sürüyor. Basıncı korumak için fazları sırayla gir."
		return
	labels.image.text="ANA ODA    /    SENSÖRLER AÇIK" if run.channel<0 else "CANLI     •     "+Run.TRACKS[run.channel]+"    /    KAPATMAK İÇİN TEKRAR BAS"
	for i in 4:
		var time_left: float=run.threat[i]
		var track=labels["track"+str(i)]
		track.text=Run.TRACKS[i]+("  /  %02d sn"%ceili(time_left) if time_left>0 else "  /  —")
		track.modulate=RED if time_left>0 else ICE
		labels["act"+str(i)].modulate=GOLD if run.guard[i]>0 else Color.WHITE
		labels["cam"+str(i)].text="GÖRÜNTÜYÜ KAPAT" if run.channel==i else "KAMERA   0"+str(i+1)
		var actor=deck.enemies[i]
		actor.visible=time_left>0 and run.channel==i
		if actor.visible:
			var dir: Vector3=[Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i]
			actor.position=dir*(3.6+minf(time_left,12.)*.34)+Vector3.UP*(1.92 if i==2 else 0.)
			actor.rotation.y=atan2(dir.x,dir.z)
			actor.position.y+=.055*sin(run.time*6.)


func field_ui() -> void:
	txt("guide",Rect2(130,164,1180,60),"",25,ICE,K.MONO,true)
	txt("reticle",Rect2(680,372,80,66),"+",25,Color.WHITE,K.MONO,true)
	txt("risk",Rect2(380,513,680,62),"",26,RED,K.HEAD,true)
	btn("use",Rect2(992,656,402,106),"E   /   KULLAN",use)
	if run.phase=="field":
		btn("select",Rect2(992,565,402,75),"TAB   /   HEDEF DEĞİŞTİR",cycle)
		btn("bait",Rect2(42,660,245,83),"Q   /   YEM",decoy)
		btn("trap",Rect2(304,660,268,83),"F   /   TUZAK",arm)
	if mobile:
		txt("pad",Rect2(30,418,348,118),"☉    SÜRÜKLE",27,ICE,K.HEAD,true)
		labels.pad.mouse_filter=Control.MOUSE_FILTER_IGNORE

func cycle() -> void:
	if run.phase!="field" or run.friend: return
	for i in 5:
		target=(target+1)%5
		if target<3 and (run.loot & (1<<target))==0: break
		if target==3 or (target==4 and run.committed): break

func decoy() -> void:
	if run.phase!="field" or run.decoy>0: return
	run.decoy=16.
	lure=deck.hero
	message("Yem ötüyor  /  Uzaklaş")
	S.flat(self,"watcher_ping",-5)

func arm() -> void:
	if run.phase!="field" or run.trap>0: return
	run.trap=30.
	trap_at=deck.hero
	message("Basınç tuzağı kuruldu  /  Avcıyı buraya çek")
	S.flat(self,"crank",-6)

func nearest() -> int:
	for i in 5:
		if deck.hero.distance_to(deck.point(Deck.PORTS[i]))<3.05: return i
	return -1

func use() -> void:
	if panel!="" or clip!="": return
	if run.blackout>=0:
		run.escape_blackout()
		return
	if run.phase=="duct":
		if run.duct>=(run.last_turn+1)*11.-.01:
			run.last_turn+=1
			S.flat(self,"crank",-5)
		return
	if run.phase=="struggle":
		deck.hero.z=maxf(21.,deck.hero.z-.35)
		S.flat(self,"iron_bite",-9)
		return
	if run.phase!="field": return
	var i := nearest()
	if i<0: return
	if i<3:
		if (run.loot & (1<<i))!=0: return
		if run.locks<2:
			run.locks+=1
			message("Emniyet mandalı   %d / 2   •   Tekrar bas"%run.locks)
			S.flat(self,"crank",-6)
			return
		run.loot|=1<<i
		run.locks=0
		deck.parts[i].hide()
		message(Run.PARTS[i]+" alındı")
		S.flat(self,"p2_pickup",-6)
		target=i
		cycle()
		if run.loot==7: target=3
		if not run.friend: save_game()
	elif i==4 and run.committed and not run.friend:
		run.friend=true
		deck.crew[0].position=deck.hero+Vector3.RIGHT*1.5
		target=3
		message("EKİN   /   Kapsüle götür beni.")
		S.flat(self,"radio_static",-10)
	elif i==3:
		if run.loot!=7:
			message("Üç parçayı da bul. TAB ile hedef değiştir.")
		elif run.mounted<3:
			message(Run.PARTS[run.mounted]+" takıldı")
			run.mounted+=1
			S.flat(self,"fuse_insert",-5)
			if run.mounted==3: save_game()
		elif not run.committed:
			message("Atmosfer dışında  /  10:00 kalınca tahliye penceresi açılır")
		else:
			movie("reveal" if run.friend else "end")

func look(delta: Vector2) -> void:
	deck.yaw-=delta.x*sensitivity
	deck.pitch=clampf(deck.pitch-delta.y*sensitivity,-1.1,1.1)

func _input(e: InputEvent) -> void:
	if panel!="" or clip!="": return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E: use()
			KEY_F: arm()
			KEY_Q: decoy()
			KEY_TAB: cycle()
			KEY_1,KEY_2,KEY_3,KEY_4: run.keypad(e.physical_keycode-KEY_1)
	if run.phase not in ["field","duct","struggle"]: return
	if e is InputEventMouseMotion and not mobile: look(e.relative)
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x<550 and e.position.y<650:
			finger=e.index
			anchor=e.position
		elif not e.pressed and finger==e.index:
			stick=Vector2.ZERO
			finger=-1
	if e is InputEventScreenDrag:
		if e.index==finger: stick=((e.position-anchor)/85.).limit_length()
		else: look(e.relative)

func _process(dt: float) -> void:
	if panel!="": return
	if clip!="":
		film(dt)
		return
	run.advance(dt)
	if clip!="" or panel!="": return
	if run.phase=="backup": run.backup(dt)
	if clip!="" or panel!="": return
	var left := maxi(0,ceili(3600.-run.time))
	labels.clock.text="%02d:%02d"%[left/60,left%60]
	toast_left-=dt
	labels.toast.text=toast if toast_left>0 else ""
	if run.phase in ["crew","watch","backup"]:
		draw_console()
		return
	var axis := (stick+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))).limit_length()
	if run.phase=="duct":
		run.duct=minf(minf(44.,(run.last_turn+1)*11.),run.duct+maxf(0.,-axis.y)*dt*1.2)
		deck.cam.position=deck.vent+Vector3(0,1,-run.duct)
		deck.cam.rotation=Vector3(0,0,.025*sin(run.duct*2.))
		labels.goal.text="Servis kanalından çık   /   %d m"%ceili(44.-run.duct)
		labels.guide.text="W   /   İlerle" if not mobile else "Sol tarafta yukarı sürükle"
		labels.use.text="E   /   IZGARAYI AÇ" if run.duct>=(run.last_turn+1)*11.-.01 else "İLERLE"
		if run.last_turn>=4:
			run.phase="field"
			deck.reset_view()
			refresh()
			save_game()
		return
	deck.walk(axis,minf(.08,dt))
	if axis.length()>.1:
		foot-=dt
		if foot<=0:
			foot=.43
			S.flat(self,"p2_step0",-14)
	if run.phase=="struggle":
		labels.goal.text="Kilit sıkıştı!   /   Geri çekil"
		labels.use.text="E   /   KURTUL"
		labels.risk.text="KABİN MÜHÜRLENDİ"
		chase=chase.move_toward(deck.hero,dt*2.)
		var beast=deck.enemies[0]
		beast.show()
		beast.position=chase
		var face := chase+Vector3.UP*1.25
		if face.distance_to(deck.cam.position)>.55: deck.cam.look_at(face)
		return
	field_tick(dt)

func field_tick(dt: float) -> void:
	var route := deck.path(deck.cell(deck.hero),Deck.PORTS[target])
	var dest := deck.point(Deck.PORTS[target])
	var next := dest if route.is_empty() else deck.point(route[0])
	var offset := (next-deck.hero).rotated(Vector3.UP,-deck.yaw)
	var arrow: String=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(offset.x,-offset.z)*4./PI),8)]
	labels.guide.text="%s    %s    •    %d m"%[arrow,Deck.NAMES[target],ceili(dest.distance_to(deck.hero))]
	var count := int(run.loot&1)+int((run.loot>>1)&1)+int((run.loot>>2)&1)
	labels.goal.text="Kapsül parçaları   %d / 3    •    %s"%[count,Run.PARTS[target] if target<3 else Deck.NAMES[target]]
	if run.committed: labels.goal.text="Ekin yanında   /   Kapsüle dön" if run.friend else "Revirde Ekin’i ara veya kapsüle tek başına git"
	elif run.mounted==3: labels.goal.text="Tahliye için 10:00’a kadar dayan   /   Avcıları tuzağa çek"
	if run.warning>0: labels.goal.text="SON TAHLİYE   /   %d sn"%ceili(3390.-run.time)
	var n := nearest()
	var prompt := "YAKLAŞ"
	if n>=0 and n<3:
		prompt="ALINDI" if run.loot&(1<<n) else ("PARÇAYI AL" if run.locks==2 else "MANDALI AÇ")
	elif n==3: prompt="PARÇA TAK" if run.mounted<3 else "FIRLATMA KOLU"
	elif n==4 and run.committed and not run.friend: prompt="EKİN’İ AL"
	else: run.locks=0
	labels.use.text="E   /   "+prompt
	run.decoy=maxf(0.,run.decoy-dt)
	run.trap=maxf(0.,run.trap-dt)
	labels.bait.text="Q   /   YEM   "+(str(ceili(run.decoy)) if run.decoy>0 else "")
	labels.trap.text="F   /   TUZAK   "+(str(ceili(run.trap)) if run.trap>0 else "")
	deck.markers[0].visible=run.decoy>7.
	deck.markers[1].visible=run.trap>16.
	deck.markers[0].position=lure+Vector3.UP*.14
	deck.markers[1].position=trap_at+Vector3.UP*.08
	var buddy=deck.crew[0]
	buddy.visible=run.friend
	if run.friend:
		buddy.position=buddy.position.move_toward(deck.hero,dt*3.9) if buddy.position.distance_to(deck.hero)>1.8 else buddy.position
		buddy.moving=buddy.position.distance_to(deck.hero)>1.82
		if buddy.position.distance_to(deck.hero)>.05: buddy.look_at(deck.hero,Vector3.UP,true)
	var hunter=deck.enemies[1]
	run.hunt=maxf(0.,run.hunt-dt)
	hunter.visible=run.hunt<=0
	if run.hunt>0:
		labels.risk.text="Yeni hareket   /   %d sn"%ceili(run.hunt)
		return
	var prey := lure if run.decoy>7. else deck.hero
	var pursuit := deck.path(deck.cell(chase),deck.cell(prey))
	var seek := prey if pursuit.is_empty() else deck.point(pursuit[0])
	var speed := 1.35+clampf((run.time-2400.)/850.,0.,1.)*1.95
	chase=chase.move_toward(seek,speed*dt)
	hunter.position=chase
	if chase.distance_to(seek)>.01: hunter.look_at(seek)
	var distance := chase.distance_to(deck.hero)
	labels.risk.text="AVCI   /   %d m"%ceili(distance) if distance<16. else ""
	if run.trap>16. and chase.distance_to(trap_at)<2.2:
		run.lives+=1
		run.hunt=18.
		chase=deck.point(Deck.PORTS[0 if deck.hero.z>0 else 3])
		hunter.hide()
		S.flat(self,"rupture",-7.)
		message("Basınç kilidi kapandı. Avcı öldü.")
	elif distance<1.18:
		run.die("Avcı seni yakaladı. Yemle uzaklaştır veya tuzağa çek.")
