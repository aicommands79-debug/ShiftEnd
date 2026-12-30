extends RefCounted
## Combined Yankı world data. Parts 1-3 share one connected shelter cluster:
## Kıyı stays at the origin, Sarnıç sits east and Koro west. The surrounding
## maintenance sectors form a fixed maze with loops and emergency bypasses.
## Stage 4 adds the surface tunnel and stage 5 the infested hangar.
const L := preload("res://scripts/echo_layout.gd")
const WIDTH := 14
const SEED := 7717
const OFFSET := {1: Vector2i(0,0), 2: Vector2i(9,0), 3: Vector2i(-9,0)}
const HUMANS := ["derya","cem","glass","ali","memory","mirror"]
const SPAWNS := {1: Vector3(0,0,29.18), 2: Vector3(126,0,28), 3: Vector3(-126,0,40),
	4: Vector3(0,0,10), 5: Vector3(0,0,52)}
const ARENA := Vector2i(0,-3)
const DIRS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const SECTORS := {
	"b": {"name":"ARIZA","color":"e89973","floor":"57626b","props":["breaker_panel","cable_tray","crate","fuse_box","generator","rack"],
		"signs":["ARIZA","RÖLE 07","PANO 03","KABLO 12","NAKİL","ARIZA","TEST 04","PANO 09"]},
	"g": {"name":"HENDİK","color":"76b0d8","floor":"4e565e","props":["pressure_valve","water_mains","crate","drain_hatch","tank"],
		"signs":["HENDİK","POMPA HENDİĞİ","DRENAJ 03","SIZINTI","HENDİK","VANA 11"]},
	"c": {"name":"SARNIÇ","color":"69d8c9","floor":"46525a","props":["tank","crate","drain_hatch","pressure_valve"],
		"signs":["SARNIÇ","GALERİ 02","SAVAK","DİP TORTUSU","SARNIÇ","ÇÖKELTİ","GALERİ 05","SAVAK 08"]},
	"d": {"name":"SOĞUTMA","color":"8cd79e","floor":"4c5450","props":["tank","generator","rack","crate","research"],
		"signs":["SOĞUTMA","KULE 01","KULE 04","SOĞUTMA","BAKIR 09","KULE 07"]},
	"e": {"name":"HAFRİYAT","color":"c9b06b","floor":"554e42","props":["crate","rack","bunk","refuge"],
		"signs":["HAFRİYAT","DOLGU 06","HAFRİYAT","İSTİF 02","DOLGU 11","İSTİF 09"]},
	"f": {"name":"DEPO","color":"d8c27a","floor":"54503e","props":["rack","crate","refuge"],
		"signs":["DEPO","İSTİF 03","RAF 14","DEPO","KASA 08","RAF 02"]},
	"o": {"name":"YAKIT","color":"ff9a5e","floor":"57453a","props":["tank","generator","breaker_panel","crate"],
		"signs":["YAKIT","HÜCRE 05","YAKIT","POMPA 02","HÜCRE 11","HÜCRE 03"]},
	"p": {"name":"GÖLGE","color":"8a8f9c","floor":"42464e","props":["refuge","pod","crate"],
		"signs":["GÖLGE","MÜHÜR 05","GÖLGE","KARANTİNA"]},
	"n": {"name":"FABRİKA","color":"d98f6a","floor":"54473e","props":["generator","crate","breaker_panel","rack"],
		"signs":["FABRİKA","HAT 03","FABRİKA","PRES 07","HAT 09","PRES 02"]},
	"q": {"name":"KIRIK HALKA","color":"b7c3cf","floor":"484e54","props":["crate","breaker_panel","drain_hatch"],
		"signs":["KIRIK HALKA","HALKA 04","KIRIK HALKA","HALKA 09"]},
	"r": {"name":"ANTEN","color":"9fd8ef","floor":"464e58","props":["crate","rack","fuse_box"],
		"signs":["ANTEN","DİZE 05","ANTEN","AYAR 12","DİZE 08"]},
	"a": {"name":"HAVA KİLİDİ","color":"9fb7c4","floor":"4a5258","props":[],"signs":["HAVA KİLİDİ"]}
}

# Industrial districts, each containing 5-6 rooms along each axis.
# The map spans x -18..18 and z -10..10. Missing rooms form blind alleys.
const DISTRICTS := ["ooppfmm","ojpffcc","hggbbcc","hnndeeq","nnndrrq"]
const LANDMARKS := {
	Vector2i(4,1): "ANA TÜRBİN", Vector2i(-5,1): "ANA ŞAFT 01",
	Vector2i(13,0): "ÇÖKELTİ MERKEZİ", Vector2i(-3,5): "YÜKSELTİCİ 04",
	Vector2i(5,4): "VİNÇ HATTI 02", Vector2i(-12,-6): "KAZAN 02",
	Vector2i(6,8): "KIRIK ANTEN", Vector2i(-2,-6): "YÜK RAMPI 03",
	Vector2i(10,5): "SONDAJ 09", Vector2i(0,-4):"KUZEY OMURGA",
	Vector2i(0,6):"GÜNEY OMURGA"
}
static var _cache := {}


static func edge(a: Vector2i, b: Vector2i) -> Vector2i:
	# Twice the midpoint uniquely identifies an axis-aligned unit edge.
	return a + b


static func _hash(cell: Vector2i) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663) ^ SEED)


static func spawn_for(stage: int) -> Vector3:
	return SPAWNS[stage]


static func spawn_cell(stage: int) -> Vector2i:
	var point: Vector3 = SPAWNS[stage]
	return Vector2i(roundi(point.x / WIDTH), roundi(point.z / WIDTH))


static func rows(stage: int) -> Array:
	return data(stage).rooms.values()


static func data(stage := 1) -> Dictionary:
	var key := maxi(3,stage)
	if not _cache.has(key):
		var result := {"rooms":{}, "links":{}, "decks":{}, "sectors":{}}
		match key:
			3: _compound(result)
			4: _tunnel(result)
			5: _hangar(result)
		_cache[key] = result
	return _cache[key]


static func _link(site: Dictionary, a: Vector2i, b: Vector2i) -> void:
	site.links[edge(a,b)] = true


static func _compound(site: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	# The deck rows keep their original cells, IDs and furniture; only their
	# region offset moves Sarnıç and Koro.
	for deck: int in OFFSET:
		for row: Array in L.DECKS[deck]:
			var cell: Vector2i = Vector2i(row[0],row[1]) + OFFSET[deck]
			site.decks[cell] = deck
			site.rooms[cell] = [cell.x,cell.y,row[2],row[3],row[4].duplicate(true),row[5].duplicate(true)]
	_fit_portals(site.rooms)
	for cell: Vector2i in site.decks:
		for d: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if site.decks.has(cell+d):
				_link(site,cell,cell+d)
	var outside := {}
	for z in range(-10,11):
		for x in range(-18,19):
			var cell := Vector2i(x,z)
			if site.decks.has(cell):
				continue
			var preserve := cell.y in [-4,6] or absi(z) <= 3 or LANDMARKS.has(cell)
			if not preserve and rng.randf() < .205:
				continue
			var sec: String = DISTRICTS[(z+10)*5/21][(x+18)*7/37]
			if sec == "j" or sec == "h":
				sec = "n" if sec == "h" else "o"
			elif sec == "m":
				sec = "p"
			var district: Dictionary = SECTORS[sec]
			var signs: Array = district.signs
			var title: String = LANDMARKS.get(cell,signs[_hash(cell) % signs.size()])
			if z in [-4,6] and not LANDMARKS.has(cell):
				title = ("KUZEY" if z < 0 else "GÜNEY") + "   /   %02d" % (x+19)
			outside[cell] = true
			site.sectors[cell] = sec
			site.rooms[cell] = [x,z,title,district.color,[],[]]
	# Grow a spanning tree before opening bypasses. Every floor tile, even
	# a service dead end, is attached to the same graph as the three hubs.
	var first := Vector2i(0,-4)
	var reached := {first:true}
	var stack: Array[Vector2i] = [first]
	while not stack.is_empty():
		var cur := stack[-1]
		var next: Array[Vector2i] = []
		for d: Vector2i in DIRS:
			if outside.has(cur+d) and not reached.has(cur+d):
				next.append(cur+d)
		if next.is_empty():
			stack.pop_back()
			continue
		var chosen := next[rng.randi_range(0,next.size()-1)]
		_link(site,cur,chosen)
		stack.append(chosen)
		reached[chosen] = true
	for cell: Vector2i in outside:
		if not reached.has(cell):
			site.rooms.erase(cell)
			site.sectors.erase(cell)
			continue
		for d: Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
			if reached.has(cell+d) and rng.randf() < .32:
				_link(site,cell,cell+d)
	# Marked spines, crosscuts and original hub exits. No new door behind
	# equipment, a transfer console, the Koro iris or the escape lock.
	for z in [-4,6]:
		for x in range(-18,18):
			_link(site,Vector2i(x,z),Vector2i(x+1,z))
	for pair: Array in [
		[Vector2i(1,-1),Vector2i.RIGHT], [Vector2i(-1,1),Vector2i.LEFT],
		[Vector2i(0,2),Vector2i.RIGHT], [Vector2i(9,2),Vector2i.LEFT],
		[Vector2i(9,2),Vector2i.RIGHT], [Vector2i(11,0),Vector2i.RIGHT],
		[Vector2i(-8,1),Vector2i.RIGHT], [Vector2i(-10,1),Vector2i.LEFT],
		[Vector2i(-9,3),Vector2i.RIGHT]]:
		_link(site,pair[0],pair[0]+pair[1])
	# Secondary routes between hubs remain useful when the Bükücü seals
	# a bulkhead. Turn twice at both the condensers and the pump gallery.
	for path: Array in [
		[Vector2i(2,-1),Vector2i(4,-1),Vector2i(4,1),Vector2i(7,1),Vector2i(7,2),Vector2i(8,2)],
		[Vector2i(8,2),Vector2i(8,3),Vector2i(1,3),Vector2i(1,2)],
		[Vector2i(1,2),Vector2i(4,2),Vector2i(4,1)],
		[Vector2i(-2,1),Vector2i(-4,1),Vector2i(-4,0),Vector2i(-7,0),Vector2i(-7,1)],
		[Vector2i(-8,3),Vector2i(-4,3),Vector2i(-4,1)]]:
		_path(site,path)


static func _fit_portals(rooms: Dictionary) -> void:
	# Adapt furniture on the six new exits. The original standalone rooms
	# used these exterior walls for bunks, crates or wide consoles.
	var radio: Array = rooms[Vector2i(1,-1)]
	radio[4].remove_at(1)
	radio[5][0] = ["call","terminal",1.8,-3.15,0]
	rooms[Vector2i(-1,1)][4].remove_at(1)
	var dock: Array = rooms[Vector2i(0,2)]
	dock[4].remove_at(2)
	dock[5][0] = ["manifest","tape_desk",3,-2.3,-1]
	rooms[Vector2i(11,0)][4][2] = ["tape_desk",1.12,-3.48,0]
	var voice: Array = rooms[Vector2i(-10,1)]
	voice[4] = [["garden",1.13,-3.42],["bunk",2.5,3.42,2]]
	voice[5][0] = ["voice","tape_desk",-1.58,3.28,2]
	rooms[Vector2i(-9,3)][4][1] = ["pod",3.22,2.02,-1]


static func _path(site: Dictionary, path: Array) -> void:
	var current: Vector2i = path[0]
	for index in range(1,path.size()):
		var step: Vector2i = (path[index]-current).sign()
		while current != path[index]:
			_link(site,current,current+step)
			current += step


static func _tunnel(site: Dictionary) -> void:
	for z in range(1,-12,-1):
		var cell := Vector2i(0,z)
		var name := "YÜZEY HATTI   /   %02d" % (2-z)
		if z == 1:
			name = "YÜZEY KİLİDİ"
		elif z in [0,-3,-6,-9]:
			name = "SEYİR GALERİSİ"
		elif z == -11:
			name = "HANGAR KİLİDİ"
		var stations := [["tunnel_exit","gate",0,-3.6]] if z == -11 else []
		site.rooms[cell] = [0,z,name,"e8a25c",[],stations]
		if z < 1:
			_link(site,cell,cell + Vector2i.DOWN)


static func _hangar(site: Dictionary) -> void:
	# Traversal order follows the freight rails. Only the marked links
	# have portals; adjacent containers may face one another across steel.
	var paths := [
		[Vector2i(0,4),Vector2i(0,3),Vector2i(2,3),Vector2i(2,4),Vector2i(5,4),Vector2i(5,2)],
		[Vector2i(3,4),Vector2i(3,5),Vector2i(6,5),Vector2i(6,4),Vector2i(5,4)],
		[Vector2i(0,3),Vector2i(-2,3),Vector2i(-2,4),Vector2i(-4,4)],
		[Vector2i(5,2),Vector2i(3,2),Vector2i(3,1),Vector2i(1,1),Vector2i(1,2),Vector2i(-1,2),Vector2i(-1,1),Vector2i(-3,1),Vector2i(-3,2),Vector2i(-5,2),Vector2i(-5,0),Vector2i(0,0),Vector2i(0,-2)],
		[Vector2i(3,1),Vector2i(3,0),Vector2i(5,0),Vector2i(5,1)],
		[Vector2i(-3,2),Vector2i(-3,3),Vector2i(-5,3),Vector2i(-5,2)],
		[Vector2i(-5,0),Vector2i(-6,0),Vector2i(-6,-1)],
		[Vector2i(-3,0),Vector2i(-3,-1),Vector2i(-2,-1)],
		[Vector2i(0,-2),ARENA,Vector2i(0,-4)]]
	for path: Array in paths:
		_path(site,path)
	for midpoint: Vector2i in site.links:
		var a := Vector2i(floori(midpoint.x*.5),floori(midpoint.y*.5))
		for cell: Vector2i in [a,midpoint-a]:
			if site.rooms.has(cell):
				continue
			var title := "YÜK HATTI   /   %02d" % (site.rooms.size()+1)
			var stations := []
			if cell == Vector2i(0,4):
				title = "KARGO KABUL"
			elif cell == Vector2i(5,2):
				title = "GÜÇ İSTASYONU"
				stations = [["hangar_power","breaker_panel",3.1,0,-1]]
			elif cell == Vector2i(0,-2):
				title = "SES VERİCİSİ"
				stations = [["hangar_lure","terminal",-3.2,0,1]]
			elif cell == ARENA:
				title = "KALKIŞ PLATFORMU"
				stations = [["hangar_trap","pressure_valve",6,5.5,-1],["hangar_board","terminal",2.42,7.65,-1]]
			elif cell.y == -4:
				title = "MEKİK BURNU"
			site.rooms[cell] = [cell.x,cell.y,title,"8ca6c1",[],stations]

