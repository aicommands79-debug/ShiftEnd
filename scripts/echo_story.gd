extends RefCounted
## Echo 2.1 — the whole playable story. One physical world, five narrative
## layers: Kıyı, Sarnıç and Koro are the same station seen through memory,
## the tunnel is walked, the hangar is the end. The ghost stayed on USV-04;
## Derya and Cem are genuine survivors in bright safe rooms; the Sarnıç neural
## apparatus copied crew memories to guide the newcomer, Koro twisted the
## copies and Bükücü rearranges the corridors. Everything irreversible goes
## through mark(); the minigame tasks only land through solve(), so nothing
## can progress early.

const L := preload("res://scripts/echo_layout.gd")

## Tasks that only complete through a successful minigame.
const MINIGAMES := ["pump","filter","tissue","wave","code","core","breath","hangar_power","hangar_lure","hangar_trap"]

var flags: Dictionary = {}
var stage := 1
var nick := "Operatör"
var pressure := 1
var samples: Array[String] = []
var ending := ""
signal page(person: String, title: String, text: String, buttons: Dictionary)
signal changed(id: String)
signal effect(event: String)
signal travel(stage: int)
signal finished(key: String, title: String, epilogue: String)

func targets() -> Array:
	match stage:
		1:
			if not has("derya"): return ["derya"]
			if not has("pump") and not has("filter"): return ["pump","filter"]
			if not has("pump"): return ["pump"]
			if not has("filter"): return ["filter"]
			if not has("return"): return ["derya"]
			return ["shuttle"]
		2:
			if not has("cem"): return ["cem"]
			if not has("tissue") and not has("wave"): return ["tissue","wave"]
			if not has("tissue"): return ["tissue"]
			if not has("wave"): return ["wave"]
			if not has("code"): return ["code"]
			return ["lift"]
		3:
			if not has("mirror"): return ["mirror"]
			if not has("voice") and not has("breath"): return ["voice","breath"]
			if not has("voice"): return ["voice"]
			if not has("breath"): return ["breath"]
			if not has("core"): return ["core"]
			return ["escape"]
		4:
			if has("tunnel_exit"): return []
			return ["tunnel_exit"]
		_:
			if has("boarded"): return []
			if not has("hangar_power"): return ["hangar_power"]
			if not has("hangar_lure"): return ["hangar_lure"]
			if not has("hangar_trap"): return ["hangar_trap"]
			if not has("boss_dead"): return []
			return ["hangar_board"]

func goal() -> String:
	var ids := targets()
	if ids.is_empty():
		if stage==5 and has("boss_dead") and not has("boarded"):
			return "Zayıflık açık   /   Hangar beyine ateş et"
		if has("boarded"): return "Kalkış tamamlandı"
		if stage==4: return "Tünelin sonuna ulaştın"
		return "Devam et"
	if ids.size()==2:
		return ["","Pompa ve serada havayı geri getir","Patolojide ve nörolojide kayıtları oku","İki ses kaydını da sustur"][clampi(stage,1,3)]
	return {
		"derya":"Kabulde Derya ile konuş" if not has("derya") else "Derya’ya mekik anahtarı için dön",
		"shuttle":"Mekikten Sarnıç katmanına geç",
		"filter":"Seradaki filtreyi değiştir",
		"pump":"Pompanın basıncını altı bara getir",
		"cem":"Ayrıştırmada Cem’i bul",
		"tissue":"Patolojide dokuyu çözümle",
		"wave":"Nörolojide beyin dalgasını oku",
		"code":"Hafıza odasındaki kilidi çöz",
		"lift":"Transferden Koro katmanına geç",
		"mirror":"İkinci köprüde kendini bul",
		"voice":"Annenin ses kaydını sustur",
		"breath":"Son nefes kaydını sustur",
		"core":"Sarnıç’ın nöral çekirdeğini aç",
		"escape":"Tahliye kapısından yürüyerek tunele gir",
		"tunnel_exit":"Yürüyen tünelin sonuna ulaş",
		"hangar_power":"Hangarın gücünü geri ver",
		"hangar_lure":"Hangar beyini mekiğin altına çek",
		"hangar_trap":"Turağı kur ve zayıflığı aç",
		"hangar_board":"Son mekiğe bin"
	}[ids[0]]

func hint() -> String:
	match stage:
		1:
			if has("promise") and not has("band"): return "Derya’ya söz verdin. Ali’nin bilekliği koğuşta kaldı."
			if has("band"): return "Ali’nin bilekliğini sakla. İç yüzünde 06 yazıyor."
			return "Rehber yok: mavi hayalet USV-04’te kapıyı tutarken gemide kaldı. Derya ve Cem parlak odalarda; onlar göründüğü sürece hiçbir canavar yaklaşmaz."
		2:
			if not has("code"): return "Sarnıç’ın nöral cihazı mürettebatın anılarını kopyaladı — seni yönlendirmek için. Koro bu kopyaları büktü. Doku ve dalgayı karşılaştır."
			return "Hafıza kilidi üç kaydı sırayla çalar. Kalp, nefes, çığlık… Sonunda sessizlik."
		3:
			if has("core"): return "Derya ve Cem hangara gitti. Yürüyen tünel senin."
			return "Bükücü koridorları yeniden dizer. Koro her şeyi kaydediyor; hangi anının sana ait olduğuna sen karar ver."
		4:
			return "Tünel tek başına yürünür. Karanlıkta bir şey koridorları katlıyor."
		_:
			if not has("hangar_power"): return "Hangarı yeniden güçlendir. Sonra beyi mekiğin altına çek."
			if not has("hangar_lure"): return "Bey mekiğin altına çekilmeden turağın anlamı yok."
			if not has("hangar_trap"): return "Tuzak zayıflığı açar. O ana kadar hiçbir isabet etmez."
			if not has("boss_dead"): return "Zayıflık açık. Rivet ve arc boşalt; flaş yarım vurar."
			return "Mekik hazır. Dışarıda görüşürüz."

func has(key: String) -> bool:
	return flags.has(key)

func mark(key: String) -> void:
	if has(key): return
	flags[key] = true
	changed.emit(key)

## Minigame tasks. The controller calls this when the task UI reports a
## successful run (or when a dialog puzzle solves). Refuses early progress.
func is_task(id: String) -> bool:
	return id in MINIGAMES

func solve(id: String) -> bool:
	if not is_task(id) or has(id) or not _ready_for(id): return false
	mark(id)
	return true

## True when a minigame task may be opened right now (controller uses this
## so an out-of-order station shows the lock instead of a wasted minigame).
func task_ready(id: String) -> bool:
	return is_task(id) and not has(id) and _ready_for(id)

func _ready_for(id: String) -> bool:
	match id:
		"pump","filter":
			return has("derya")
		"tissue","wave":
			return has("cem")
		"code":
			return has("cem") and has("tissue") and has("wave")
		"breath":
			return has("mirror")
		"core":
			return has("mirror") and has("voice") and has("breath")
		"hangar_power":
			return has("tunnel_exit")
		"hangar_lure":
			return has("hangar_power")
		"hangar_trap":
			return has("hangar_lure")
	return false

## Boarding the shuttle is the only ending this campaign has.
func board() -> void:
	mark("boarded")
	_finish()

func _say(person: String,title: String,body: String,options: Dictionary = {"Kapat":"close"}) -> void:
	page.emit(person,title,body,options)

func _record(key: String,title: String,body: String) -> void:
	mark(key)
	_say("KAYIT   /   %02d" % stage,title,body)
	effect.emit("radio")

func _locked() -> void:
	_say("ERİŞİM REDDEDİLDİ","Bağlantı yok",goal()+".")
	effect.emit("error")

func _pump() -> void:
	_say("POMPA  /  MANUEL","%02d BAR     /     HEDEF  06" % pressure,
		"Basınç 9’u geçerse emniyet vanası sayacı başa döndürür. Gösterge yalnızca son haneyi tutuyor. 6 bara gelince vanayı kilitle.",
		{"+3 bar":"plus","−2 bar":"minus","Kilitle":"lock","Çık":"close"})

func _code() -> void:
	var clues := "DOKU     İlk ses kalp. Çığlık, nefesten sonra gelir.\nBEYİN    Nefesten önce kalp var. Sessizlik en sonda."
	var buttons := {}
	for word in ["Nefes","Sessizlik","Kalp","Çığlık"]:
		if word not in samples: buttons[word] = "key_"+word
	buttons["İptal"] = "close"
	_say("HAFIZA   /   DOĞUMDAN ÖLÜME","  ·  ".join(samples) if samples.size()>0 else "İlk sesi seç",clues,buttons)

## Dialog minigame used when the task UI is not available. One correct
## operation per station; a wrong one resets the attempt, never the story.
const CALIBRATIONS := {
	"filter":{
		"title":"Serada filtre",
		"body":"Eski filtre saç telleriyle dolu. Motoru yeniden çalıştırmadan önce doğru parçayı değiştirmen gerek.",
		"right":"do_filter","right_text":"Eski filtreyi çıkar, yenisini tak",
		"wrong":"wrong_filter","wrong_text":"Havalandırmayı açık bırak"
	},
	"tissue":{
		"title":"Doku belleği",
		"body":"Numune ışıkta ilk sesi taşır. Isıtma dokuyu kapatır, soğutma onu yalnızca eğir.",
		"right":"do_tissue","right_text":"Dokuyu ışığa tutarak sırala",
		"wrong":"wrong_tissue","wrong_text":"Numuneyi ısıt"
	},
	"wave":{
		"title":"Beyin dalgası",
		"body":"Dalga fazı nefesten önce kalbe kilitleniyor. Faz kaçarsa kayıt bozulur.",
		"right":"do_wave","right_text":"Dalga fazını kilitle",
		"wrong":"wrong_wave","wrong_text":"Kaydı baştan al"
	},
	"breath":{
		"title":"Son nefes",
		"body":"Solunum cihazı senin nefesine eşit çalışıyor. Cihazı çekersen oda seni susturur.",
		"right":"do_breath","right_text":"Monitörü nefesine eşitle",
		"wrong":"wrong_breath","wrong_text":"Cihazı fişten çek"
	},
	"core":{
		"title":"Nöral çekirdek",
		"body":"Sarnıç’ın cihazı mürettebatın anılarını kopyalamıştı — yeni geleni yönlendirmek için. Koro kopyaları bükerek içine saklandı. Doğrula, silme.",
		"right":"do_core","right_text":"Kopyayı doğrula, çekirdeği aç",
		"wrong":"wrong_core","wrong_text":"Kopyayı sil"
	},
	"hangar_power":{
		"title":"Hangar gücü",
		"body":"Şasi soğuk. Jeneratör elle çevrilir; kısa devre hangarı bir kez daha karartır.",
		"right":"do_hangar_power","right_text":"Jeneratörü elle çevir",
		"wrong":"wrong_hangar_power","wrong_text":"Kabloları kısa devre yap"
	},
	"hangar_lure":{
		"title":"Beyi çek",
		"body":"Hangar beyi Koro’nun kalın kopyası. Işık söndürmek onu durdurur; sesi mekiğin altına at.",
		"right":"do_hangar_lure","right_text":"Sesini mekiğin altına at",
		"wrong":"wrong_hangar_lure","wrong_text":"Işıkları söndür"
	},
	"hangar_trap":{
		"title":"Tuzak",
		"body":"Tuzak yalnızca mekiğin altında çalışır: bey oraya çekilmeden zayıflık açılmaz.",
		"right":"do_hangar_trap","right_text":"Turağı mekiğin altına kur",
		"wrong":"wrong_hangar_trap","wrong_text":"Turağı kapıya kur"
	}
}

func _calibrate(id: String) -> void:
	var c: Dictionary = CALIBRATIONS[id]
	_say("AYAR   /   "+String(c.title),String(c.title).to_upper(),String(c.body),
		{String(c.right_text):String(c.right),String(c.wrong_text):"wrong_"+id,"Çık":"close"})

func _calibrate_done(id: String) -> void:
	if solve(id):
		effect.emit("machine")
		_say("AYAR   /   TAMAM","Doğru işlem",
			{"filter":"Motor bir tur dönüyor. Saç telleri filterin içinde kıpırdamıyor bile. Derya’ın sözünü tutuyorsun.",
			"tissue":"Işık dokunun içinden geçiyor: ilk ses kalp. Çığlık, nefesten sonra.",
			"wave":"Faz kilitlendi. Nefesten önce kalp var. Sessizlik en sonda.",
			"breath":"Monitör nefesine eşitlendi. Makara durduktan sonra ses hâlâ bir süre konuşuyor.",
			"core":"Kopya doğrulandı. Çekirdek açılıyor: mürettebatın anıları sana yolu göstermek için kopyalanmıştı. Koro hepsini büküp saklanmış. Şimdi kapıyı sen seçiyorsun.",
			"hangar_power":"Jeneratör öfkeleniyor, sonra hangarın tüm ışıkları tek tek yanıyor. Son mekik uyanıyor.",
			"hangar_lure":"Ses mekiğin altına düşüyor. Metalin altından ağır bir gölge kayıyor: bey yemini yuttu.",
			"hangar_trap":"Tuzak kuruluyor. Mekiğin altındaki zayıflık kilidi açılıyor — artık vurabilirsin."}[id],
			{"Devam":"close"})
	else:
		_locked()

func _wrong(id: String) -> void:
	effect.emit("wrong")
	_say("UYUMSUZ ANILAR","Yanlış işlem","Koro doğru olanı biliyor. Sen bilmiyorsun. Baştan dene.",
		{"Tekrar dene":"cal_"+id,"Çık":"close"})

func interact(id: String) -> void:
	if id.begins_with("key_"):
		samples.append(id.trim_prefix("key_"))
		if samples.size()<4:
			_code()
		elif samples == ["Kalp","Nefes","Çığlık","Sessizlik"]:
			if solve("code"):
				effect.emit("machine")
				_say("AKTARIM 13","Kilit çözüldü","Üçüncü ses senin. Cem’in kaydıysa on bir yıl önce bitmiş. Birisinin onu uyardığı duyuluyor.\n\n“Cem, kaskını çıkarma. Dışarıda hâlâ ben varım.”")
		else:
			effect.emit("wrong")
			_say("UYUMSUZ ANILAR","Yanlış sıra","Kilidi sıfırladın. Suyun içinde bir şey kıpırdadı.",{"Tekrar dene":"code","Çık":"close"})
		return
	if id.begins_with("cal_"):
		_calibrate(id.trim_prefix("cal_"))
		return
	if id.begins_with("do_"):
		_calibrate_done(id.trim_prefix("do_"))
		return
	if id.begins_with("wrong_"):
		_wrong(id.trim_prefix("wrong_"))
		return
	match id:
		"manifest":
			_record(id,"Kapsül 04   /   Uçuş kaydı","03.17   USV-04 tahliye edildi. Tek yolcu.\n03.17   Mavi rehber, airlock kapısını içeriden tutarak gemide kaldı.\n03.18   İkinci kalp atışı algılandı. Kapsül boştu.")
		"derya":
			if not has(id):
				_say("DERYA   /   ACİL TIP","Kaskını çıkarma.","“Kıyı’ya hoş geldin. Gemiden kaçan helal olsun — rehber kapıyı içeriden tutarken siz çıktınız. Ama o artık burada değil.\n\nBen ve Cem gerçeküz, canlıyız. Bu odalar aydınlık; buraya hiçbir şey giremez. Oksijen bitiyor: pompayı altı bara al, seradaki filtreyi değiştir. Sonra buraya dön.\n\nKardeşim Ali’yi Sarnıç’a götürdüler. Koğuşta mavi bir bileklik bıraktı. Bulursan götürür müsün?”",{"Söz veriyorum.":"promise","Önce havayı düzeltelim.":"decline"})
			elif has("pump") and has("filter") and not has("return"):
				_say("DERYA   /   ACİL TIP","Senden önce gelen",("“Bileklik sende. Altı numarayı onunla uyandır.”" if has("band") else "“Bilekliği almadan gidersen Ali’yi uyandıramazsın.”")+"\n\n“Biraz önce de böyle karşımda duruyordun. Sonra başını iki elinle çıkarıp masaya koydun. Mekik hazır. Sarnıç’ın nöral cihazı seni kopya anılarıyla yönlendirecek — Koro’yu tanıdın mı? Kopyaları büküyor. Git.”",{"Mekik anahtarını al":"return"})
			else:
				_say("DERYA   /   ACİL TIP","Burada kalacağım.","“Dinleyici kör. Ayaklarını sürüme. Ses yemini uzağa at, peşine düşer. Bana benzeyen birini görürsen ona nereden geldiğini sor — gerçekler soru sormaz.”")
		"promise","decline":
			flags[id] = true
			mark("derya")
			_say("DERYA   /   ACİL TIP","Bir şey daha…","“Havayı verdiğin anda borulardan geçebilirsin. Dinleyici’nin gözleri yok. Çömelirsen seni duymaz. Ses yemiyle onu başka odaya çekebilirsin.”")
		"return":
			mark(id)
			effect.emit("pickup")
		"band":
			_record(id,"Hasta 06  /   Ali","Silikon bilekliğin içine çakıyla kazınmış üç kelime var.\n\n“Abla, üç kere.”\n\nAltındaki hoparlörden üç tıkırtı geliyor.")
			effect.emit("thud")
		"sleep":
			_record(id,"İsimsiz vardiya","Yatağın altını kontrol ediyoruz. Duvarları dinliyoruz. Dolapları kilitliyoruz. Dün gece anladım. O şey uyuyunca bizim rüyalarımıza giriyor.\n\nBu gece hepimiz aynı çocukluğa döndük.")
		"pump","filter":
			if not has("derya"): _locked()
			elif has(id): _say("BAKIM","Devrede","Hava akışı normal. Dönüş kanalından birinin nefesi geliyor.")
			elif id not in targets(): _locked()
			elif id=="pump":
				pressure = 1
				_pump()
			else:
				_calibrate("filter")
		"plus","minus":
			pressure = posmod(pressure+(3 if id=="plus" else -2),10)
			effect.emit("pickup")
			_pump()
		"lock":
			if pressure!=6:
				effect.emit("error")
				_say("VANA   /   %02d BAR" % pressure,"Basınç tutmadı","Hedef 06 bar. Artırmak da azaltmak da mümkün.",{"Devam":"adjust","Çık":"close"})
			else:
				if solve("pump"):
					effect.emit("machine")
					_say("YAŞAM DESTEĞİ","Basınç sabit","Boru hattı altı barda. Bir şey metalin içinden tırnaklarını geçiriyor.\n\nDinleyici sesin peşine düşer. Çömel ve ses yemini uzağa at.")
		"adjust": _pump()
		"call":
			_record(id,"Gelen arama   /   %s" % nick,"“Açma. Beni dinle, bu çağrıyı açarsan seni bulur. Açma.”\n\nEkranda kendi eldivenini görüyorsun. Birkaç saniye sonra elin aynı hareketi yapıyor.")
			effect.emit("wrong")
		"shuttle","lift","escape":
			if id not in targets(): _locked()
			else:
				var warning := ""
				if stage==1 and not has("band"): warning = "Ali’nin bilekliği hâlâ koğuşta."
				if stage==2: warning = "Koro katmanı seni bekliyor. Aynı koridorlar, çürümüş anlam."
				if stage==3: warning = "Derya ve Cem hangara gidiyor. Tüneli tek başına yürüyeceksin."
				_say("TEK YÖN   /   AKTARIM",_layer_name(stage+1),"Geri dönemeyeceksin. "+warning,{"Yola çık":"depart","Biraz daha kal":"close"})
		"depart":
			if stage==4: mark("tunnel_exit")
			travel.emit(stage+1)
		"cem":
			if not has(id):
				_say("CEM   /   BAKIM","Suyu dinle.","“Derya seni göndermiş olmalı. Ben de gerçekyim — camın bu yanı canlı. Koro, kaçış anını senden kesip aldı.\n\nSarnıç’ın nöral cihazı mürettebatın anılarını kopyaladı: yeni geleni yönlendirmek için. Ama kopyalarda bir çürüme var. Hafıza kilidi için patoloji ve nöroloji kayıtlarını oku.\n\nSuda yüzüne benzeyen bir şey var. Ona bakarken kıpırdayamaz. Gözünü ayırmadan geri yürü.”",{"Kayıtları bulacağım.":"meet","Derya burada mı?":"ask"})
			else:
				_say("CEM   /   BAKIM","Bir kuralı var.","“Hafıza kilidinde bir hayatı baştan sona çal. Kalp, nefes, çığlık… Sonunda hep sessizlik.”")
		"ask":
			_say("CEM   /   BAKIM","O burada olamaz.","“Kıyı’dan kalkan son mekikte sen vardın. Yalnızdın. Kontrol ettim. Rehber gemide kaldı — bana benzeyen bir şey gördüysen, o Koro’nun kopyasıdır.”",{"Kayıtları bulacağım.":"meet"})
		"meet": mark("cem")
		"wave","tissue":
			if not has("cem"): _locked()
			elif has(id): _say("KAYIT","Devrede","Numune ışığa doymuş durumda.")
			elif id not in targets(): _locked()
			else: _calibrate(id)
		"code":
			if has(id): _say("HAFIZA","Kilit açık","Koro bağlantı bekliyor.")
			elif id not in targets(): _locked()
			else:
				samples.clear()
				_code()
		"ali":
			if has(id): _say("06   /   ALİ","Bağlantı canlı","Üç tık. Duruyor. Sonra üç tık daha.")
			elif has("band"):
				_say("06   /   ALİ","Camın öteki yanı","Bilekliği tarayıcıya yaklaştırıyorsun. Ali’nin nefesi camı buğulandırıyor. Monitör, iki kalp atışı arasındaki aralığı kopyalıyor.\n\nNasıl karşılık vereceksin?",{"Bir kere vur":"wrong","Üç kere vur":"knock","Uzaklaş":"close"})
			else: _say("06   /   ALİ","Kimlik eksik","Tarayıcı, hasta bilekliği istiyor. Derya’nın sesini duyar gibi oluyorsun.")
		"knock":
			mark("ali")
			effect.emit("thud")
			_say("06   /   ALİ","“Abla?”","Çocuk gözlerini açıyor. Kapsülü tahliye rayına bağlıyorsun. Koro sustuğunda kapak açılacak.")
		"wrong":
			effect.emit("wrong")
			_say("HATALI YANIT","Fazladan bir el","Cama vuran elin yanında bir el daha var. İçeriden senin gibi vuruyor.")
		"glass":
			if has(id): return
			_say("DERYA   /   ACİL TIP","“Sana yetiştim.”","“Kardeşimi buldum. Şimdi kaskını çıkar. Sadece bir dakika. Yüzünü hatırlamaya ihtiyacım var.”",{"Buraya nasıl geldin?":"expose","Kaskı arala.":"expose_hurt"})
		"expose","expose_hurt":
			mark("glass")
			effect.emit(id)
		"memory":
			_record(id,"03.17   /   Birinci köprü","“Sonunda çıktım. Kapsül kapandı. Hava var. Hava var.”\n\nKendi sesin. Ama son nefesin yarıda kesiliyor.")
		"mirror":
			mark(id)
			effect.emit("mirror")
			_say("03.17   /   İKİNCİ KÖPRÜ","Vizörün ardında","Kendi gözlerini görüyorsun. Kaçış anındaki yüz ifaden hâlâ orada.\n\n“%s, her denemede buraya kadar geliyorsun. Koro beni kopyaladı, sonra büktü. İki kaydı da sustur. Bu kez ikimizden biri dışarı çıksın.”" % nick)
		"voice","breath":
			if not has("mirror"): _locked()
			elif has(id): _say("KESİLDİ","Sessizlik","Makara dönmüyor.")
			elif id=="voice":
				mark(id)
				effect.emit("wrong")
				_say("KESİLDİ   /   01","“Eve ne zaman geleceksin?”","Annen yıllar önce öldü. Bant sona eriyor. Makara durduktan sonra ses hâlâ bir süre konuşuyor.")
			else:
				_calibrate("breath")
		"tape1": _record(id,"Tanık 01   /   Kıyı","Gemiden gelen kapsül boştu. Otomatik sayımda bir kişi görünüyordu. Biz de hatayı rapor edip onu içeri aldık.")
		"tape2": _record(id,"Tanık 02   /   Sarnıç","Koro bir insanın en güçlü anısını ete dönüştürüyor. En güçlü anı hep aynı. Ölmek üzereyken, kurtulduğuna inandığın o son saniye.")
		"tape3": _record(id,"Tanık 03   /   Koro","Ben birinci kopyaydım. Her yinelemede kurtulduğumu sandım. Bir çocuğu uyandır, teknisyene gerçeği söyle. Ayrıştırmayı ancak ikisi birlikte başlatabilir.")
		"core":
			if has(id): _say("ÇEKİRDEK","Açık","Kopya doğrulandı. Çekirdek seni hangara yönlendiriyor.")
			elif id not in targets(): _locked()
			else: _calibrate("core")
		"tunnel_exit":
			if stage!=4: _locked()
			elif has("tunnel_exit"): _say("TÜNEL","Bitti","Hava değişti. Hangar havası yüzünde.")
			else:
				# Reaching the exit opens the hangar; the controller plays the
				# reveal clip and moves to stage 5 without touching the world.
				mark("tunnel_exit")
				travel.emit(5)
		"hangar_power","hangar_lure","hangar_trap":
			if has(id): _say("HANGAR","Devrede","Tarama normal.")
			elif id not in targets(): _locked()
			else: _calibrate(id)
		"hangar_board":
			if not has("boss_dead"): _locked()
			else:
				_say("MEKİK   /   SON YOLCU","Dışarıda görüşürüz","Kokpitte Derya ve Cem’in adı var — yerlerini hiç bırakmadılar. Telsiz son bir kez çıtırdıyor:\n\n“Dışarıda görüşürüz. Kapıyı sen tut.”",{"Mekiğe bin":"board","Biraz daha kal":"close"})
		"board":
			# The controller intercepts this to play the takeoff before the end.
			pass
		_:
			_say("SAHNE","Boş","Bu odada yapılacak bir şey kalmadı.")

static func _layer_name(number: int) -> String:
	return ["","KIYI","SARNIÇ","KORO","TÜNEL","HANGAR"][clampi(number,1,5)]

func _finish() -> void:
	ending = "launch"
	finished.emit(ending,"KALKIŞ","Mekik hangarın çatısını yardı. Arkanda sığınaklar, yürüyen tünel ve Koro’nun bükülmüş koridorları — ve USV-04’te kapıyı tutan mavi rehber kalır.\n\nTelsiz son bir kez çıtırdıyor: “Dışarıda görüşürüz.”\n\nÇatlak camdan geçen ışıkta yüzün var. İlk defa yansıman göz kırpmıyor. Tekne yalnız, kalp atışı tek.\n\nSHIFT END   /   PART 2 biter.")
