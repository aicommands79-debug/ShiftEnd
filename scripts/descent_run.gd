extends RefCounted
## Mission clock uses seconds of live control. Only the controller advances it.
signal cut(id: String)
signal notice(line: String)
signal checkpoint
signal changed
signal fail(reason: String)

const TRACKS := ["SOL KAPI","SAĞ KAPI","TAVAN","ZEMİN"]
const ANSWERS := ["SOL IŞIK","SAĞ KAPI","ÜST IŞIK","IZGARA"]
const SYSTEMS := ["YÖRÜNGE","ISI KALKANI","FRENLEME","İNİŞ TAKIMI"]
const START := [360.,840.,1320.,1800.,2400.]
const PARTS := ["Seyir sigortası","Ateşleme pili","Paraşüt mandalı"]
const FIELDS := ["fault_type","time","phase","power","channel","steps","next_fault","fault","code","index","spawn","threat","guard","redirect","blackout","seen","loot","mounted","committed","friend","duct","last_turn","locks","lives","trap","decoy","hunt","struggle","ready","warning"]
var time := 0.
var phase := "crew"
var power := 100.
var channel := -1
var steps := 0
var next_fault := 12.
var fault_type := 0
var fault := 0.
var code := []
var index := 0
var spawn := [375.,870.,1350.,1830.]
var threat := [0.,0.,0.,0.]
var guard := [0.,0.,0.,0.]
var redirect := -1
var blackout := -1.
var seen := 0
var loot := 0
var mounted := 0
var committed := false
var friend := false
var duct := 0.
var last_turn := 0
var locks := 0
var lives := 0
var trap := 0.
var decoy := 0.
var hunt := 0.
var struggle := 0.
var ready := false
var warning := 0.
var lost := false

func snapshot() -> Dictionary:
	var data := {}
	for field in FIELDS: data[field]=get(field)
	return data.duplicate(true)

func restore(data: Dictionary) -> void:
	for field in FIELDS: set(field,data[field])
	lost=false

func die(reason: String) -> void:
	if lost: return
	lost=true
	fail.emit(reason)

func system_id() -> int:
	return clampi(int((time-360.)/480.),0,3)

func alarm() -> void:
	fault_type=system_id() if phase=="watch" else 0
	fault=48. if phase=="crew" else 32.
	code.clear()
	index=0
	for i in (3 if phase=="crew" else 4+system_id()):
		code.append(randi_range(0,3))
	notice.emit(["Faz kayması  /  Soldan sağa gir","Kalkan ters bağlandı  /  Sağdan sola gir","Her sayıya 1 ekle  /  4 yerine 1 gir","Okları paneldeki yönlerle eşleştir"][fault_type])
	changed.emit()

func keypad(n: int) -> void:
	if fault<=0 or blackout>=0: return
	if n!=code[index]:
		index=0
		fault=maxf(.1,fault-3.)
		notice.emit("Sıra hatası  /  Baştan gir")
		return
	index+=1
	if index==code.size():
		steps+=1
		fault=0
		next_fault=time+randf_range(32.,52.)
		notice.emit("Faz eşlendi  /  Hat kararlı")
		changed.emit()

func camera(i: int) -> void:
	if phase!="watch" or blackout>=0: return
	channel=-1 if i==channel else i
	changed.emit()

func drive(i: int) -> void:
	if phase!="watch" or blackout>=0: return
	if guard[i]>0:
		guard[i]=0.
		return
	guard[i]=[1.6,5.,1.6,5.][i]
	power=maxf(0.,power-[.28,.38,.28,.32][i])
	if threat[i]>0: repel(i)

func repel(i: int) -> void:
	threat[i]=0.
	var cooldown := lerpf(104.,45.,clampf((time-360.)/2040.,0.,1.))
	spawn[i]=time+cooldown*randf_range(.85,1.23)
	if i==1:
		redirect=0 if time<1320. else (2 if randf()>.5 else 0)
		spawn[redirect]=minf(float(spawn[redirect]),time+8.)
		notice.emit("Yön değiştirdi  /  "+TRACKS[redirect])
	else:
		notice.emit(TRACKS[i]+"  /  Hareket kesildi")

func enter_duct() -> void:
	phase="duct"
	channel=-1
	fault=0.
	for i in 4: threat[i]=0.
	checkpoint.emit()
	cut.emit("duct")
	changed.emit()

func advance(dt: float) -> void:
	if lost or phase=="won": return
	time+=dt
	if phase=="struggle":
		struggle-=dt
		if struggle<=0: die("Kopya kapsülü içeriden kilitledi.")
		return
	if time>=3600.:
		die("Kabin basıncı kayboldu. İniş tamamlanamadı.")
		return
	if time>=3000. and not committed:
		committed=true
		checkpoint.emit()
		cut.emit("signal")
		return
	if time>=3300. and warning==0.:
		warning=1.
		notice.emit("Gövde yarıldı  /  Son tahliye penceresi · 90 sn")
	if time>=3390.:
		die("Güverte parçalandı. Tahliye penceresini kaçırdın.")
		return
	if phase not in ["crew","watch"]: return
	if blackout>=0:
		blackout-=dt
		if blackout<=0: die("Ana oda karanlıkta kaldı. Acil kapağa yetişemedin.")
		return
	if phase=="crew" and time>=360.:
		phase="watch"
		checkpoint.emit()
		cut.emit("split")
		changed.emit()
		return
	if time>=2400.:
		enter_duct()
		return
	if phase=="watch" and system_id()>seen:
		seen=system_id()
		checkpoint.emit()
		cut.emit(["","loss","memory","silence"][seen])
		changed.emit()
		return
	if fault>0:
		fault-=dt
		if fault<=0:
			if phase=="crew":
				next_fault=time+8.
				notice.emit("Eğitim tekrarı  /  Yanan sırayı izle")
			else:
				die("İniş sistemi devre dışı kaldı. Faz dizisini zamanında gir.")
				return
	elif time>=next_fault: alarm()
	if phase=="crew": return
	var cost := .019 if channel>=0 else 0.
	for i in 4:
		if guard[i]>0:
			guard[i]=maxf(0.,guard[i]-dt)
			cost+=[.035,.19,.035,.115][i]
		if threat[i]>0:
			threat[i]-=dt
			if guard[i]>0: repel(i)
			elif threat[i]<=0:
				die(TRACKS[i]+" ihlal edildi. Karşı hamle  /  "+ANSWERS[i])
				return
		elif time>=spawn[i]:
			threat[i]=lerpf(17.,8.,time/2400.)
			notice.emit("Hareket algılandı  /  "+TRACKS[i])
	power=maxf(0.,power-cost*dt)
	if power<=0:
		channel=-1
		blackout=9.
		notice.emit("Enerji bitti  /  Acil tahliye kolunu çek!")
		changed.emit()

func escape_blackout() -> void:
	if blackout<=0: return
	# The sealed service shaft bypasses the failed console, with the same live clock.
	phase="backup"
	blackout=-1.
	fault=0.
	channel=-1
	next_fault=time+4.
	for i in 4: threat[i]=0.
	changed.emit()

func backup(dt: float) -> void:
	if time>=2400.:
		enter_duct()
		return
	if fault>0:
		fault-=dt
		if fault<=0: die("Yedek hatta basınç düştü.")
	elif time>=next_fault: alarm()
