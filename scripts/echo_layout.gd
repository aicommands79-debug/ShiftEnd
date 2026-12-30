extends RefCounted
## Each module has a unique floor plan, set dressing and interaction list.
## [grid x, grid z, sign, light color, props, stations]. Yaw in quarter turns.
const DECKS := {
	1: [
		[0,2,"KENETLENME","8faeca",[
			["pod",-2.85,-2,1],["pod",-2.85,0,1],["crate",3,2],["crate",2.92,3.55],["generator",0,3.34,2]],
			[["manifest","tape_desk",3,-1.8,-1]]],
		[0,1,"KABUL","f4c18b",[
			["surgery",2.55,-2.7,1],["lamp",2.55,-2.7,1],["garden",-2.88,2.92],["refuge",-3.68,-2.9,1]],
			[["derya","derya",1.65,-.35,-1],["firstaid","kit",-2.31,-2.95]]],
		[-1,1,"KOĞUŞ","e89973",[
			["bunk",-3.53,2.45,1],["bunk",-3.53,-.12,1],["bunk",-3.53,-2.8,1],["bunk",.48,3.56,2],["crate",2.85,-2.86]],
			[["band","cache",-1.93,-2.68],["sleep","tape_desk",.05,1.66,2]]],
		[1,1,"SERA","8cd79e",[
			["garden",3.5,-2.45,-1],["garden",3.5,.05,-1],["garden",3.5,2.6,-1],["garden",-2.87,3.55,2],["tank",1.94,-2.54]],
			[["filter","research",.42,3.43,2]]],
		[-1,0,"POMPA","ff805e",[
			["generator",-3.2,2.1,1],["generator",-3.2,-1.62,1],["water_mains",0,-3.97],["crate",2.85,2.9]],
			[["pump","pressure_valve",1.63,-3.08]]],
		[0,0,"DAĞITIM","a1ccee",[
			["pod",2.76,2.77,2],["crate",-2.72,2.58],["tank",2.95,-2.93],["generator",-3.03,-2.79,1]],[]],
		[1,0,"DEPO","67aebd",[
			["rack",3.28,.25,-1],["crate",-2.73,-2.96],["crate",-1.27,-2.96],["refuge",-3.6,2.88,1]],
			[["tape1","research",1.22,1.52,-1]]],
		[0,-1,"AKTARMA","8ce4e1",[
			["pod",-3.26,2.59,1],["pod",-3.26,.8,1],["crate",2.72,2.52],["crate",2.72,-2.41]],
			[["shuttle","gate",0,-3.65]]],
		[1,-1,"TELSİZ","f6986e",[
			["refuge",3.55,2.92,-1],["crate",1.95,.82],["generator",-2.53,-3.12]],
			[["call","terminal",2.91,-1.94,-1]]]
	],
	2: [
		[0,2,"KARANTİNA","68c7c9",[
			["pod",-3,2.53,1],["pod",3,2.53,-1],["tank",-2.87,-2.46],["tank",2.87,-2.46]],[]],
		[0,1,"AYRIŞTIRMA","a6dbe6",[
			["surgery",-2.67,-2.54],["lamp",-2.67,-2.54],["pod",2.61,-2.97],["garden",3.26,2.61,-1]],
			[["cem","cem",-1.63,.26,1],["firstaid2","kit",-3.1,2.75]]],
		[-1,1,"PATOLOJİ","b3d77d",[
			["surgery",-2.33,.52,1],["lamp",-2.32,.52,1],["tank",-2.85,-2.85],["tank",2.66,2.79]],
			[["tissue","research",-.76,3.58,2]]],
		[-1,0,"KÜLTÜR","4ef0cc",[
			["tank",-2.55,-2.66],["tank",.04,-2.66],["tank",2.66,-2.66],["tank",2.66,2.62],["tank",-2.55,2.62]],
			[["tape2","breaker_panel",-3.55,.35,1]]],
		[0,0,"HAFIZA","e79568",[
			["research",2.88,-3.12],["pod",-3.2,2.62,1],["crate",2.63,2.68]],
			[["code","terminal",-2.67,-3.17]]],
		[1,1,"UYKU","657fbb",[
			["pod",-2.55,-3.35],["pod",2.55,-3.35],["pod",-2.55,3.35,2],["pod",2.55,3.35,2]],
			[["ali","pod",1.74,.05,-1]]],
		[2,1,"NÖROLOJİ","c59ac0",[
			["surgery",2.37,.64,1],["lamp",2.37,.64,1],["research",.21,3.46,2],["tank",2.84,-2.73]],
			[["wave","research",-2.58,-3.42]]],
		[2,0,"GÖZLEM","a6c8d4",[
			["tank",2.66,2.45],["tank",-2.73,2.47],["tape_desk",3.12,-1.4,-1]],
			[["glass","derya",-.67,-1.02]]],
		[1,0,"İZOLASYON","679cba",[
			["surgery",-2.68,2.75],["surgery",2.75,-2.83],["lamp",2.75,-2.83],["crate",2.86,2.67]],[]],
		[0,-1,"TRANSFER","f5a18d",[
			["generator",3.06,-.13,-1],["pod",-3.13,-2.64,1],["pod",-3.13,-.74,1]],
			[["lift","gate",0,-3.6]]]
	],
	3: [
		[0,3,"TAHLİYE","f9a55f",[
			["pod",-3.22,.03,1],["pod",3.22,.03,-1],["tank",2.83,-2.65],["tank",-2.83,-2.65]],
			[["escape","gate",0,3.62,2]]],
		[0,2,"KÖPRÜ 04","b2cdda",[
			["tape_desk",-3.18,-2.03,1],["tape_desk",3.18,-2.03,-1],["crate",2.84,2.7],["crate",-2.84,2.7]],
			[["memory","player_unit",-1.76,-1.14]]],
		[0,1,"KÖPRÜ 04","b2cdda",[
			["tape_desk",-3.18,-2.03,1],["tape_desk",3.18,-2.03,-1],["crate",2.84,2.7],["crate",-2.84,2.7]],
			[["mirror","player_unit",-1.76,-1.14]]],
		[-1,1,"ANNENİN SESİ","e2a46d",[
			["bunk",.92,3.42,2],["bunk",-3.25,-.8,1],["garden",1.13,-3.42]],
			[["voice","tape_desk",-1.58,1.85,1]]],
		[1,1,"SON NEFES","8d9fbc",[
			["surgery",2.37,.1,1],["lamp",2.37,.1,1],["pod",2.57,-2.75]],
			[["breath","tape_desk",.53,3.25,2]]],
		[-1,0,"KAYIT 01","b85d51",[
			["tank",-2.58,-2.65],["tank",2.51,-2.64],["research",-3.4,.36,1]],
			[["tape3","research",2.46,3.46,2]]],
		[1,0,"KAYIT 02","f49979",[
			["tank",2.58,-2.65],["tank",-2.51,-2.64],["research",3.4,.36,-1]],
			[["lastaid","kit",-2.85,2.74]]],
		[0,0,"SİNAPS","f58062",[
			["tank",2.66,2.65],["tank",-2.73,2.68],["tank",2.66,-2.65],["tank",-2.73,-2.68]],[]],
		[0,-1,"KORO","f03538",[
			["pod",-3.19,2.61,1],["pod",3.19,2.61,-1],["pod",-3.19,.51,1],["pod",3.19,.51,-1]],
			[["core","core",0,-2.32]]]
	]
}
const TITLES := ["","KIYI","SARNIÇ","KORO"]
const ZONES := ["","SIĞINAK 09","DENEY LABORATUVARI 12","SIĞINAK 13"]
const ACTIONS := {
	"manifest":"Uçuş kaydını dinle","derya":"Derya ile konuş","firstaid":"İlk yardım",
	"band":"Bilekliği incele","sleep":"Vardiya günlüğü","filter":"Filtreyi değiştir","pump":"Basıncı ayarla",
	"tape1":"Tanık kaydı 01","shuttle":"Doğu hattını aç","call":"Sinyali yanıtla",
	"cem":"Cem ile konuş","firstaid2":"İlk yardım","tissue":"Dokuyu çözümle","wave":"Beyin dalgasını oku",
	"tape2":"Tanık kaydı 02","code":"Hafıza kilidini aç","ali":"06 numaralı kapsülü incele",
	"glass":"Derya ile konuş","lift":"Batı hattını aç","escape":"Yüzey tüneline gir",
	"memory":"Telsizini dinle","mirror":"Vizöre dokun","voice":"Kaydı sustur","breath":"Solunumu kes",
	"tape3":"Tanık kaydı 03","lastaid":"İlk yardım","core":"Sinir ağını ayır",
	"tunnel_exit":"Hangar kilidini aç","hangar_power":"Gücü bağla","hangar_lure":"Ses yemini ayarla",
	"hangar_trap":"Kıskaçları kilitle","hangar_board":"Mekiğe bin"
}
