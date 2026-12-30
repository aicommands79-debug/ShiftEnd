extends Node3D
## Echo 2.1 — campaign controller. One physical world carries five narrative
## layers: Kıyı, Sarnıç and Koro are the same station seen through the copied
## crew memories, the tunnel is walked on foot and the hangar ends the story
## with a single shuttle takeoff. Moving between layers never unloads the
## world and never teleports the player. Every worker-owned system (world,
## hunter, walker, HUD, task minigames, cinematics) is loaded through
## load() and probed with has_method/has_signal so a missing or mid-edit
## dependency degrades instead of breaking the campaign.

signal launch_complete
const L := preload("res://scripts/echo_layout.gd")
const Story := preload("res://scripts/echo_story.gd")
const Cast := preload("res://scripts/echo_cast.gd")
const Audio := preload("res://scripts/echo_audio.gd")
const SAVE := "user://yanki.cfg"
const SAVE_VERSION := 21
const WORLD_PATH := "res://scripts/echo_world.gd"
const HuntRules := preload("res://scripts/echo_hunt.gd")
const HUNTER_PATH := "res://scripts/echo_hunt.gd"
const WALKER_PATH := "res://scripts/echo_walker.gd"
const HUD_PATH := "res://ui/echo_hud.gd"
const K := preload("res://ui/kit.gd")
const TASKS_PATH := "res://ui/echo21_tasks.gd"
const CINE_PATH := "res://ui/echo21_cinematics.gd"
const TITLES5 := ["","KIYI","SARNIÇ","KORO","TÜNEL","HANGAR"]
const ZONES5 := ["","SIĞINAK 09","DENEY LABORATUVARI 12","SIĞINAK 13","BAĞLANTI TÜNELİ","TAHLİYE HANGARI"]
const MINT := Color("8de5d8")
const MILK := Color("e7ece5")
const TOUCH_PAD := {
	"pause":Rect2(1302,32,99,81),"map":Rect2(1125,32,158,81),"low":Rect2(363,678,139,92),
	"lamp":Rect2(37,144,123,78),"decoy":Rect2(1004,662,153,95),
	"flash":Rect2(1173,662,218,95),"use":Rect2(1180,512,199,130)
}
signal leave
signal preferences
var world          # echo_world.gd instance (lazy; may stay null while workers edit)
var me             # echo_walker.gd instance (lazy)
var hud            # echo_hud.gd instance (lazy)
var audio: Audio
var story := Story.new()
var hunter         # echo_hunt.gd instance or a compatible stub (lazy)
var target := ""
var mobile := false
var scares := 1
var quality := true
var _tasks         # echo21_tasks.gd instance or null
var _cine          # echo21_cinematics.gd instance or null
var _roles := {}
var _stick_base := Vector2.ZERO
var _savepoint := {}
var _cfg := ConfigFile.new()
var _save_path := SAVE
var _scare := 0.
var _phantom: Cast
var _phantom_t := 0.
var _pending := ""
var _time := 0.
var _silence := 14.
var _bridge_loops := 0
var _reveal := 0.
var _last_z := 0.
var _active := false
var _test := false
var _wired := false
var _visits := {}
var _focus := ""
var _exiting := false
var _clip := ""
var _clip_t := 0.
var _task_open := ""
var _boss_hp := 0.
var _world_script: Script
var _hunter_script: Script
var _hunter_failed := false


func setup(menu: CanvasLayer) -> void:
	mobile = menu.mobile
	story.nick = menu.nick if menu.nick!="Operator" else "Operatör"
	if not _wire(): return
	refresh(menu)
	_load_world(1)
	_title()

## Idempotent wiring. The session may call start_campaign() before adding the
## node to the tree and without setup(); everything the campaign needs is
## created here with safe defaults when no menu was provided.
func _wire() -> bool:
	if _wired: return true
	_test = DisplayServer.get_name()=="headless" or "--echo-test" in OS.get_cmdline_user_args()
	var walker_script: Script = load(WALKER_PATH)
	var hud_script: Script = load(HUD_PATH)
	var world_script: Script = load(WORLD_PATH)
	if walker_script==null or hud_script==null or world_script==null:
		push_error("Echo 2.1: walker/hud/world scripts unavailable; campaign cannot start.")
		return false
	_wired = true
	_world_script = world_script
	me = walker_script.new()
	hud = hud_script.new()
	add_child(me)
	audio = Audio.new()
	add_child(audio)
	add_child(hud)
	hud.setup(mobile)
	_tasks = _load_helper(TASKS_PATH)
	if _tasks != null:
		if _tasks.has_method("setup"): _tasks.setup(self)
		add_child(_tasks)
		_tasks.completed.connect(_task_completed)
		_tasks.cancelled.connect(_task_cancelled)
	_cine = _load_helper(CINE_PATH)
	if _cine != null:
		add_child(_cine)
		_cine.finished.connect(_on_clip)
	me.foot.connect(_walk)
	hud.action.connect(choose)
	story.page.connect(_dialogue)
	story.effect.connect(_event)
	story.changed.connect(_progress)
	story.travel.connect(_travel)
	story.finished.connect(_end)
	if not _test: _load_savepoint()
	return true

func _load_helper(path: String):
	# load() returns null for scripts that do not parse; the campaign keeps
	# running on its built-in fallbacks (dialog puzzles, timed clips).
	var script: Script = load(path)
	if script == null: return null
	return script.new()

func refresh(menu: CanvasLayer) -> void:
	scares = menu.scares
	quality = not menu.performance
	me.sensitivity = menu.sensitivity
	me.beam.shadow_enabled = quality
	hud.film.set_shader_parameter("noise_gain",1. if menu.effects else 0.)
	get_viewport().scaling_3d_scale = 1. if quality else .6
	if world:
		world.env.glow_enabled = quality

func _title() -> void:
	var opts := {}
	if not _savepoint.is_empty():
		opts["Devam et   /   "+_title_for(_savepoint.stage)] = "continue"
	opts["Yeni hikâye"] = "new"
	opts["Ana menü"] = "home"
	hud.card("title","SHIFT END    /    PART 2       +       TEK OYUNCULU","YANKI",
		"USV-04’ten kaçalı on yedi dakika oldu. Mavi rehber kapıyı içeriden tutarken gemide kaldı; kapsül seni en yakın sığınağa getirdi.\n\nKapıda bir mesaj var.\n“Bu sefer tek başına geldiğinden emin misin?”",opts)

## Public entry point. The session calls this after the solo ghost sacrifice
## (and the standalone game uses it for a fresh story); it bypasses the title.
func start_campaign() -> void:
	if not _wire(): return
	_begin_fresh()

func _begin_fresh() -> void:
	_exiting = false
	if _tasks != null: _tasks.clear_saved()
	story.flags.clear()
	story.samples.clear()
	story.ending = ""
	story.pressure = 1
	_savepoint = {}
	_task_open = ""
	_boss_hp = 0.
	_load_world(1)
	_active = true
	hud.close()
	_save()
	audio.cue("door")
	_play_clip("arrival")

func _load_world(stage: int) -> void:
	_reset_touch()
	_visits.clear()
	_pending = ""
	_time = 0.
	_silence = 14.
	_scare = 0.
	_bridge_loops = 0
	_reveal = 0.
	_clip = ""
	_clip_t = 0.
	_task_open = ""
	_boss_hp = 0.
	me.camera.fov = 74.
	story.ending = ""
	story.samples.clear()
	story.pressure = 1
	_focus = ""
	target = ""
	_clear_ghost()
	_clear_hunt()
	if world:
		remove_child(world)
		world.cleanup()
	world = _world_script.new()
	add_child(world)
	story.stage = stage
	world.build(stage)
	world.env.glow_enabled = quality
	audio.setup(stage)
	hud.stage = stage
	hud.stage_label.text = "0%d   /   %s    +    %s" % [stage,_zone_for(stage),_title_for(stage)]
	hud.task.text = story.goal()
	hud.marker.hide()
	hud.warning.text = ""
	hud.prompt.text = ""
	hud.message("",0.)
	hud.readout(0,100.,100.,false,false,0.,0.,0.,0.,0.)
	if hud.has_method("close_inventory"): hud.close_inventory()
	_sync_inventory()
	var spawn := Vector3(0,0,42.5 if stage==3 else 29.18)
	if world.has_method("walkable") and not world.walkable(spawn):
		spawn = Vector3.ZERO
	me.reset(spawn,0.)
	_last_z = me.position.z
	_apply_human_presence()
	_set_threat_dark(false)
	_restore_props()

## Layer changes 1→2→3→4→5 stay inside one physical world: no rebuild, no
## teleport. Only the narrative state, the HUD and the threats change.
func _travel(number: int) -> void:
	_clear_hunt()
	story.stage = number
	_shift_ui(number)
	_save()
	audio.cue("door")
	match number:
		2: _play_clip("lab_reveal")
		3: _play_clip("warp")
		4: _play_clip("tunnel")
		5: _play_clip("hangar_reveal")
	hud.message(_arrival_text(number),5.)

func _shift_ui(number: int) -> void:
	_visits.clear()
	_silence = 14.
	_bridge_loops = 0
	_pending = ""
	_scare = 0.
	hud.stage = number
	hud.stage_label.text = "0%d   /   %s    +    %s" % [number,_zone_for(number),_title_for(number)]
	hud.task.text = story.goal()
	hud.warning.text = ""
	hud.prompt.text = ""
	hud.marker.hide()

func _arrival_text(number: int) -> String:
	match number:
		2: return "Sarnıç’ın nöral cihazı mürettebatın anılarını kopyalamıştı — yeni geleni yönlendirmek için. Koro bu kopyaları büktü. Aynı koridorlar, başka anlam."
		3: return "Koro katmanı. Kapının ötesi, kaçtığın geminin köprüsü. Hatta kırdığın ekran bile yerinde.\n\nRehber yok. Bükücü koridorları yeniden dizer; flaş onu sersemletir."
		4: return "Tahliye kapisi yürüyen tunele açılıyor. Derya ve Cem hangara gitti; tünel senin. Karanlıkta bir şey kapıları katlıyor olabilir."
		5: return "Son mekik hangarda bekliyor. Önce gücünü ver, sonra beyi mekiğin altına çek, turağı kur — zayıflık o zaman açılır."
	return "Yerçekimi kesilince su bir süre tavanda kaldı. Şimdi ayak bileklerinde.\n\nTelsizden bir adam sesleniyor. “Gözlerini açık tut. Kendini görürsen sakın arkanı dönme.”"

func _restore_props() -> void:
	for id: String in world.stations:
		var item: Dictionary = world.stations[id]
		if story.has(id) and id!="derya" and id!="cem":
			var led = item.get("led")
			if led != null: led.hide()
		if id=="glass" and story.has(id):
			var model = item.get("model")
			if model != null: model.hide()
			var collider = item.get("collider")
			if collider != null: collider.disabled = true

func _persist() -> void:
	if _test: return
	_cfg.set_value("story","checkpoint",_savepoint)
	_cfg.set_value("story","version",SAVE_VERSION)
	if _cfg.save(_save_path)!=OK:
		hud.message("Kayıt yazılamadı. Bu oturumda devam edebilirsin.")

func _save() -> void:
	if not _active: return
	var p := Vector3(me.position.x,0,me.position.z)
	var data := {"version":SAVE_VERSION,"stage":story.stage,"flags":story.flags.duplicate(),"visits":_visits.duplicate(),"spawn":p,"yaw":me.rotation.y}
	if me.has_method("inventory_state"): data["inventory"] = me.inventory_state()
	_savepoint = data
	_persist()

## Versioned checkpoint load. Older saves are ignored instead of migrated.
func _load_savepoint() -> void:
	_savepoint = {}
	if _cfg.load(_save_path)!=OK: return
	var data: Variant = _cfg.get_value("story","checkpoint",{})
	if data is Dictionary and data.get("version",0)==SAVE_VERSION and data.get("stage",0) in [1,2,3,4,5] \
			and data.get("flags") is Dictionary and data.get("spawn") is Vector3 and data.get("yaw") is float:
		_savepoint = data

func _resume() -> void:
	if _savepoint.is_empty(): return
	story.flags = _savepoint.flags.duplicate()
	story.samples.clear()
	_load_world(_savepoint.stage)
	if _savepoint.get("visits") is Dictionary: _visits = _savepoint.visits.duplicate()
	var pos: Vector3 = _savepoint.spawn
	if world.has_method("walkable") and not world.walkable(pos):
		pos = Vector3(0,0,42.5 if _savepoint.stage==3 else 29.18)
	me.reset(pos,_savepoint.yaw)
	if _savepoint.has("inventory") and me.has_method("restore_inventory"):
		me.restore_inventory(_savepoint.inventory)
	_sync_inventory()
	_last_z = me.position.z
	_ensure_threat()
	hud.close()
	hud.message(K.t("Kayıttan dönüldü")+"   /   "+K.t(story.goal()))
	_active = true

func _progress(id: String) -> void:
	hud.task.text = story.goal()
	_restore_props()
	match id:
		"core":
			# The survivors leave for the hangar; from here on the world is dark.
			_play_clip("human_departure")
		"hangar_lure":
			_lure_boss()
		"hangar_trap":
			_arm_trap()
		"boss_dead":
			_clear_hunt()
			_play_clip("boss_fall")
	_save()
	_ensure_threat()

func _clear_hunt() -> void:
	if is_instance_valid(hunter):
		hunter.queue_free()
	hunter = null
	_set_threat_dark(false)
	audio.tension(0.)

func _hunt_script() -> Script:
	if _hunter_failed: return null
	if _hunter_script == null:
		_hunter_script = load(HUNTER_PATH)
		if _hunter_script == null: _hunter_failed = true
	return _hunter_script

func _spawn(kind: String, pos: Vector3, wait: float) -> void:
	var script := _hunt_script()
	if script == null: return
	_clear_hunt()
	hunter = script.new()
	world.add_child(hunter)
	if hunter.has_signal("strike"): hunter.strike.connect(_hit)
	if hunter.has_signal("sound"): hunter.sound.connect(audio.cue)
	if hunter.has_signal("warp_requested"): hunter.warp_requested.connect(_warp_shift)
	if hunter.has_method("setup"): hunter.setup(world,kind,pos,wait)
	_set_threat_dark(true)

func _far_spawn(candidates: Array) -> Vector3:
	for p: Vector3 in candidates:
		if world.has_method("walkable") and not world.walkable(p): continue
		if p.distance_to(me.position)>9.: return p
	return Vector3.INF

## Threats live outside the safe rooms. While Derya and Cem are visible — and
## while the player stands in a human zone — nothing spawns; leaving the zone
## respawns the hunt outside, never inside.
func _ensure_threat() -> void:
	if hunter != null or not _active or world == null: return
	if _in_safe_zone(): return
	match story.stage:
		1:
			if story.has("pump") or story.has("filter"):
				_spawn("dinleyici",Vector3(0,0,3),3.2)
		2:
			if story.has("tissue") or story.has("wave"):
				_spawn("suret",Vector3(0,0,6),3.35)
		3:
			if story.has("mirror"):
				var p := _far_spawn([Vector3(0,0,-14),Vector3(0,0,27)])
				if p.is_finite(): _spawn("bukucu",p,3.25)
		4:
			var p := _far_spawn([Vector3(0,0,-28),Vector3(0,0,-14),Vector3(0,0,3)])
			if p.is_finite(): _spawn("bukucu",p,3.)
	if hunter and hunter.position.distance_to(me.position)<6.:
		hunter.position = Vector3(0,0,28) if story.stage==3 else Vector3(-14,0,14)

func _in_safe_zone() -> bool:
	if not _active or story.has("core"): return false
	if world.has_method("safe_human_zone"):
		return world.safe_human_zone(me.position)
	return false

func _warp_shift(pos: Vector3) -> void:
	if world.has_method("shift_maze"):
		world.shift_maze(pos)
	audio.cue("thud",pos)
	hud.message("BUKUÇU   /   Koridorlar yeniden dizildi",3.)
	_reset_touch()

func _set_threat_dark(active: bool) -> void:
	if world != null and world.has_method("set_threat_dark"):
		world.set_threat_dark(active)

func _apply_human_presence() -> void:
	if world != null and world.has_method("set_human_presence"):
		world.set_human_presence(not story.has("core"))

## The boss is Koro’s thickened copy. It lurks in the hangar until the lure
## drags it beneath the shuttle; only the trap then opens the vulnerability.
func _boss_lurk() -> void:
	if story.stage != 5 or hunter != null: return
	if _hunt_script() == null: return
	var p := _far_spawn([Vector3(0,0,-40),Vector3(10,0,-30),Vector3(-10,0,-30)])
	_boss_hp = HuntRules.BOSS_HP
	if p.is_finite():
		_spawn("hangar_boss",p,4.)
	hud.message("HANGAR BEYİ   /   Koro’nun kalın kopyası hangarın karanlığında",4.)

func _shuttle_position() -> Vector3:
	if world == null: return Vector3.INF
	if world.has_method("hangar_shuttle_position"):
		var p: Vector3 = world.hangar_shuttle_position()
		if p.is_finite(): return p
	if "hangar_shuttle_position" in world:
		var p: Vector3 = world.hangar_shuttle_position
		if p is Vector3 and p.is_finite(): return p
	if world.stations.has("hangar_shuttle"):
		var item: Dictionary = world.stations.hangar_shuttle
		var p: Vector3 = item.get("pos",Vector3.INF)
		if p is Vector3 and p.is_finite(): return p
	return Vector3.INF

func _lure_boss() -> void:
	if hunter == null: return
	var p := _shuttle_position()
	if p.is_finite():
		hunter.position = p
		audio.cue("thud",p)
	hud.message("HANGAR BEYİ   /   Yem mekiğin altında",3.)

func _arm_trap() -> void:
	if hunter != null and hunter.has_method("enable_boss_trap"):
		hunter.enable_boss_trap(true)
	_set_threat_dark(true)
	hud.message("TUZAK AÇILDI   /   Zayıflık mekik altında — vur",4.)

## Weapon and flash hits only land once the trap is open; before that the
## boss sheds nothing. take_hit() is authoritative when the hunter script
## provides it; otherwise the controller keeps its own health.
func _hit_boss(damage: float, kind: String) -> void:
	if story.stage != 5 or not story.has("hangar_trap") or story.has("boss_dead"): return
	var mapped := "rivet" if kind=="projectile" else kind
	var dead := false
	if hunter != null and hunter.has_method("take_hit"):
		dead = hunter.take_hit(damage,mapped)
	else:
		_boss_hp = maxf(0.,_boss_hp-HuntRules.hit_damage(damage,mapped))
		dead = _boss_hp<=0.
	if dead and not story.has("boss_dead"):
		story.mark("boss_dead")

func _walk(radius: float) -> void:
	if radius>0:
		audio.cue("splash" if story.stage==2 else "step")
	world.step(me.position)
	if hunter and radius>0 and hunter.position.distance_to(me.position)<radius:
		hunter.heard(me.position)

func _hit(amount: float) -> void:
	me.life = maxf(0,me.life-amount)
	me.hurt = 1.
	if scares==0: audio.cue("jump")
	else: audio.cue("hit")
	if scares<2: _scare = .85 if scares==0 else .31
	if me.life<=0:
		_reset_touch()
		hud.card("death","SİNYAL KESİLDİ   /   "+_title_for(story.stage),"YİNE 03.17",
			_dead_hint(),
			{"Kayıttan dön":"continue","Ana menü":"home"})
	else:
		hud.message("Yaralandın. Yerde yeşil artı işareti olan bir ilk yardım çantası ara.")

func _dead_hint() -> String:
	match story.stage:
		1: return "Dinleyici’nin peşine düşmesini önlemek için çömel. Ses yemini gideceğin yerden uzağa at."
		2: return "Suret’e bakarken geri yürü. Köşeyi dönmeden önce flaşla sersemlet."
		3: return "Bükücü koridorları yeniden dizer. Flaş sersemletir; güvenli odalara sığın."
		4: return "Tünelde koş. Karanlıkta Bükücü kapıları kapatabilir; flaş onu durdurur."
		_: return "Tuzak zayıflığı açmadan bey hasar almaz. Önce gücü ver, sonra beyi mekiğin altına çek."

func _end(key: String,title: String,epilogue: String) -> void:
	audio.cue("ending")
	_clear_hunt()
	_cfg.set_value("endings",key,true)
	_persist()
	if launch_complete.has_connections():
		_active=false
		launch_complete.emit()
		return
	hud.card("ending","SON   /   KALKIŞ",title,epilogue,{"Ana menü":"home"})

func _dialogue(person: String,title: String,body: String,opts: Dictionary) -> void:
	_reset_touch()
	if _focus in ["cem","derya","glass"]:
		world.converse(_focus)
		audio.cue("radio")
	hud.dialogue(person,title,body,opts)

func _event(event: String) -> void:
	if event in ["wrong","mirror","expose","expose_hurt"]:
		_pending = event
	else:
		audio.cue(event)

func _after_dialogue() -> void:
	world.converse("")
	_focus = ""
	if _pending!="":
		var event := _pending
		_pending = ""
		world.lights_out(.88)
		if event=="expose_hurt": _hit(35.)
		if hunter and event=="wrong":
			hunter.heard(me.position)
		if scares<2 and not _in_safe_zone():
			_apparition("suret" if event!="mirror" else "koro",true)
		else: audio.cue("thud")
	if hunter and not story.has("boss_dead"):
		hunter.stun = maxf(hunter.stun,.85)

func _clear_ghost() -> void:
	if is_instance_valid(_phantom):
		_phantom.queue_free()
	_phantom = null

func _apparition(kind: String,close: bool) -> void:
	# The ghost is gone for good; only Koro’s copies still surface, and never
	# while the survivors are visible.
	if scares==2 or _phantom or _in_safe_zone(): return
	var forward: Vector3 = -me.transform.basis.z
	var ahead: Vector3 = me.position+forward*(1.32 if close and scares==0 else 4.6)
	if not close and not world.walkable(ahead):
		audio.cue("whisper",me.position-forward*2.)
		return
	_phantom = Cast.new()
	world.add_child(_phantom)
	_phantom.setup(kind)
	_phantom.position = ahead
	_phantom.rotation.y = me.rotation.y
	_phantom_t = (.42 if close else 1.65) if scares==0 else .8
	_scare = (.8 if close else .32) if scares==0 else .17
	if close and scares==0:
		audio.cue("jump")
		_phantom.position.y -= .13
	else:
		audio.cue("whisper",ahead)

func _haunt(dt: float) -> void:
	# In the Koro layer two physically identical bridges repeat. The same
	# hatch lines up on either side so there is no cut or exposed geometry.
	if story.stage==3 and not story.has("mirror") and _bridge_loops<2 and world.has_method("repeat_bridge"):
		if _last_z>21. and me.position.z<=21. and absf(me.position.x)<1.55:
			me.position.z += 14.
			_bridge_loops += 1
			world.lights_out(.68)
			audio.cue("thud",me.position+Vector3.BACK*2.)
			var second := _bridge_loops==2
			world.repeat_bridge(second)
			hud.message("03.17    /    “Her defasında sola bakıyorsun.”" if second else "03.17    /    Aynı kapı. Aynı kırık ekran.",3.15)
			if second and scares<2:
				_apparition("koro",false)
	_last_z = me.position.z
	_scare = maxf(0,_scare-dt*1.45)
	if _phantom:
		_phantom_t -= dt
		if _phantom_t<=0: _clear_ghost()
	_silence -= dt
	if _silence<=0:
		_silence = randf_range(16.,29.)
		if scares<2 and not story.has("core") and not _in_safe_zone():
			audio.cue("whisper",me.position+me.transform.basis.z*2.)
			world.lights_out(.54)
			if _time>24: _apparition("suret",false)
	var cell := _world_at(me.position)
	if not world.rooms.has(cell): return
	hud.room_label.text = world.rooms[cell][2]
	if _visits.has(cell): return
	_visits[cell] = true
	if story.stage==1 and cell==Vector2i(0,1):
		audio.cue("radio")
		hud.message("DERYA    /    “Şu kapıyı arkamdan biri daha açtı mı?”")
	if story.stage==2 and cell==Vector2i(-1,0):
		audio.cue("thud",Vector3(-14,1,-3))
		hud.message("Camın içindeki şey seninle aynı anda nefes alıyor. Koro’nun bir kopyası.")
	if story.stage==3 and cell==Vector2i(0,1):
		world.lights_out(1.18)
		audio.cue("breath")
		hud.message("03.17   /   Buradan az önce geçtin.")
	if story.stage==4:
		world.lights_out(.7)
		audio.cue("breath")
		hud.message("Tünel nefes alıyor. Bükücü koridorları yeniden diziyor olabilir.",3.)

## World grid helper: prefer the world script’s own statics, fall back to the
## shared 14 m module grid when the script is unavailable.
func _world_at(p: Vector3) -> Vector2i:
	if _world_script != null and _world_script.has_method("at"):
		var c: Vector2i = _world_script.at(p)
		if c is Vector2i: return c
	return Vector2i(roundi(p.x/14.),roundi(p.z/14.))

func _title_for(stage: int) -> String:
	return L.TITLES[stage] if stage<L.TITLES.size() else TITLES5[clampi(stage,1,5)]

func _zone_for(stage: int) -> String:
	return L.ZONES[stage] if stage<L.ZONES.size() else ZONES5[clampi(stage,1,5)]

func _reset_touch() -> void:
	_roles.clear()
	me.touch_axis = Vector2.ZERO
	me.touch_run = false
	if mobile and is_instance_valid(hud.knob): hud.knob.position = Vector2(171,553)

func pause() -> void:
	if hud.panel!="": return
	if _tasks != null and _tasks.has_method("is_open") and _tasks.is_open(): return
	_reset_touch()
	var instructions := "WASD   Yürü      Shift   Koş      Ctrl   Çömel      F   Fener\nE   Etkileş      Q   Ses yemi      Boşluk   Flaş      Sol tık   Ateş      R   Doldur\n1–4   Eşya      Tekerlek   Eşya seç      Tab   Harita"
	if mobile: instructions = "Solda sürükle, çemberi geçince koşarsın. Sağda kaydırarak bak. Hedefe yaklaş ve ETKİLEŞ düğmesine dokun."
	hud.card("pause","PART 2    /   "+_title_for(story.stage),"DURAKLATILDI",K.t(instructions)+"\n\n"+K.t(story.goal())+". "+K.t("Her önemli seçimde otomatik kayıt alınır."),{"Devam et":"close","Ayarlar":"settings","Ana menü":"home"})

func back() -> void:
	# The session routes ESC here; while a minigame runs, ESC closes it.
	if _tasks != null and _tasks.has_method("is_open") and _tasks.is_open():
		_tasks.close_task()
		return
	match hud.panel:
		"": pause()
		"pause","chart","arrival","dialogue": choose("close")
		"confirm": _title()
		"title","death","ending": choose("home")

func choose(id: String) -> void:
	if _exiting: return
	var previous: String = hud.panel
	match id:
		"home":
			_exiting = true
			leave.emit()
		"settings":
			hud.panel = "settings"
			preferences.emit()
		"new":
			if not _savepoint.is_empty():
				hud.card("confirm","YENİ HİKÂYE","BAŞA DÖN","Yeni bir hikâye başlatırsan mevcut Part 2 kaydının üzerine yazılır. Keşfettiğin sonlar korunur.",{"Baştan başla":"start","Geri":"cancel"})
			else: choose("start")
		"cancel": _title()
		"start":
			_begin_fresh()
		"continue": _resume()
		"close":
			hud.close()
			if previous=="dialogue": _after_dialogue()
		"board":
			# Boarding is a story beat only after the takeoff clip has played.
			hud.close()
			_play_clip("launch")
		_:
			hud.close()
			story.interact(id)
			if hud.panel=="": _after_dialogue()

## Task minigames. The task UI owns the minigame; the controller only tracks
## which task was opened, so a misreported id can never advance the wrong flag.
func open_task(id: String) -> void:
	_task_open = id
	_reset_touch()
	if _tasks != null and _tasks.has_method("open_task"):
		if _tasks.open_task(id):
			_focus_screen(id)
			return
	# Fallback (or the UI refused): the story’s own dialog puzzles gate the
	# same flags through solve().
	_task_open = ""
	story.interact(id)
	if hud.panel=="": _after_dialogue()

var _view_before: Transform3D
var _focus_motion: Tween
var _focused := false

func _focus_screen(id: String) -> void:
	hud.field.hide()
	hud.touch.hide()
	hud.prompt.text = ""
	if not world.stations.has(id): return
	var camera: Camera3D = me.camera
	var station: Dictionary = world.stations[id]
	_view_before = camera.transform
	_focused = true
	var center: Vector3 = station.pos + station.face*.1
	var end := Transform3D(Basis.looking_at(-station.face,Vector3.UP),center+station.face*.48)
	_tasks.root.hide()
	_tasks.host.process_mode = Node.PROCESS_MODE_DISABLED
	_focus_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_focus_motion.tween_property(camera,"global_transform",end,.36)
	_focus_motion.tween_callback(func():
		_tasks.root.show()
		_tasks.host.process_mode = Node.PROCESS_MODE_INHERIT
		_tasks.root.modulate.a = 0.)
	_focus_motion.tween_property(_tasks.root,"modulate:a",1.,.13)

func _leave_screen() -> void:
	if _focused:
		_focus_motion.kill()
		me.camera.transform = _view_before
		_tasks.host.process_mode = Node.PROCESS_MODE_INHERIT
		_tasks.root.modulate.a = 1.
		_focused = false
	hud.field.show()
	hud.touch.visible = mobile

func _task_completed(_got: String) -> void:
	_leave_screen()
	var id := _task_open
	_task_open = ""
	if id == "" or not story.is_task(id) or story.has(id): return
	if story.solve(id):
		audio.cue("machine")
		hud.task.text = story.goal()
		if _clip=="" and hud.panel=="": hud.field.show()
	else:
		hud.message("Bu işlem henüz uygun değil. Önceki adımları tamamla.",2.5)

func _task_cancelled() -> void:
	_leave_screen()
	_task_open = ""
	hud.field.show()
	hud.message("İlerleme korundu.",2.)

## Cinematics. The worker’s clip player is preferred; when it is unavailable
## a short blocking timer plays the same beat so the story never stalls.
func _play_clip(id: String, focal := Vector3.ZERO) -> void:
	_reset_touch()
	_clip = id
	_clip_t = -1. # negative means “the worker’s player drives this clip”
	hud.field.hide()
	if _cine != null and _cine.has_method("play"):
		_cine.play(id,me.camera,focal)
		if _cine.has_method("is_playing") and _cine.is_playing(): return
		# The clip player refused or is unavailable; fall back to a timer.
	_clip_t = .25 if _test else 2.6

func skip_clip() -> void:
	if _clip == "": return
	var id := _clip
	_clip = ""
	if _cine != null and _cine.has_method("is_playing") and _cine.is_playing():
		_cine.skip() # emits finished → _on_clip
		if _cine.has_method("is_playing") and _cine.is_playing(): _on_clip(id)
	else:
		_on_clip(id)

func is_busy() -> bool:
	if hud.panel != "": return true
	if _clip != "": return true
	if _tasks != null and _tasks.has_method("is_open") and _tasks.is_open(): return true
	if _cine != null and _cine.has_method("is_playing") and _cine.is_playing(): return true
	return false

func _on_clip(id: String) -> void:
	_clip = ""
	_clip_t = 0.
	if hud.panel == "": hud.field.show()
	match id:
		"arrival":
			hud.message("Kabul salonuna ilerle. Derya ve Cem parlak güvenli odalarda — onlar göründüğü sürece hiçbir canavar yaklaşmaz.",6.)
		"human_departure":
			_apply_human_presence()
			hud.message("Derya ve Cem hangara gitti. Şimdi tünel senin.",5.)
			_ensure_threat()
		"lab_reveal":
			hud.task.text = story.goal()
			hud.message("Sarnıç’ın nöral cihazı mürettebatın anılarını kopyalamıştı. Koro bu kopyaları büktü.",5.)
		"warp":
			hud.task.text = story.goal()
			hud.message("Koro katmanı. Aynı koridorlar, çürümüş anlam.",5.)
		"tunnel":
			hud.task.text = story.goal()
			hud.message("Yürüyen tünel. Bükücü koridorları yeniden diziyor olabilir.",5.)
		"hangar_reveal":
			hud.task.text = story.goal()
			hud.message("Son mekik hangarda. Önce gücünü ver.",5.)
			_boss_lurk()
		"boss_fall":
			hud.task.text = story.goal()
			hud.message("Hangar beyi düştü. Mekiğe bin.",4.)
		"launch":
			story.board()

func _use() -> void:
	if target.is_empty(): return
	_focus = target
	if target in ["firstaid","firstaid2","lastaid"]:
		if me.life>=100: hud.message("İlk yardıma ihtiyacın yok.",1.5)
		else:
			me.life = 100.
			story.mark(target)
			audio.cue("pickup")
			hud.message("Yaraların temizlendi.",2.1)
		return
	if target=="hangar_shuttle" and not world.stations.has("hangar_board"):
		# The hangar shuttle station doubles as the boarding gate.
		target = "hangar_board"
	if target in ["derya","cem","glass"]:
		var base = world.stations[target].get("base",me.position)
		var dir: Vector3 = base-me.position
		if dir.length_squared()>.001:
			me.rotation.y = atan2(-dir.x,-dir.z)
		me.camera.rotation.x = -.045
	if story.is_task(target) and not story.has(target) and _tasks != null:
		if story.task_ready(target):
			open_task(target)
			return
		story.interact(target) # shows the lock; the minigame stays closed
		if hud.panel=="": _after_dialogue()
		return
	story.interact(target)
	if hud.panel=="": _after_dialogue()

func _control(key: String) -> void:
	match key:
		"pause": pause()
		"map":
			_reset_touch()
			hud.chart(story,world,me.position,me.rotation.y)
		"low": me.touch_low = not me.touch_low
		"lamp":
			me.lamp_on = not me.lamp_on
			audio.cue("pickup")
		"use": _use()
		"fire": _fire()
		"reload":
			if me.has_method("inventory_action"):
				var r: Dictionary = me.inventory_action("reload")
				hud.message(_inventory_message(r),1.5)
				_sync_inventory()
		"flash":
			if me.flash>0: return
			if me.has_method("inventory_action"):
				me.inventory_action("flash")
			else:
				me.flash = 10.
			audio.cue("pulse")
			if hunter and hunter.position.distance_to(me.position)<12 and me.sight(hunter.position+Vector3.UP*1.47).is_empty():
				if hunter.kind=="hangar_boss":
					_hit_boss(24.,"flash")
				else:
					hunter.stun = 1.75 if hunter.kind=="koro" else 4.
		"decoy":
			if me.decoy>0: return
			me.decoy = 8.
			var aim: Vector3 = me.camera.global_position-me.camera.global_transform.basis.z*18.
			var hit: Dictionary = me.sight(aim)
			if not hit.is_empty(): aim = hit.position+hit.normal*.62
			aim.y = .14
			audio.cue("thud",aim)
			if hunter: hunter.heard(aim,true)
			hud.message("Ses yemi gönderildi   /   %d m" % roundi(me.position.distance_to(aim)),1.33)

## The map is only drawn when every active objective has real geometry.
func _chart_ready() -> bool:
	for id: String in story.targets():
		if not world.stations.has(id): return false
	return true

func _fire() -> void:
	if not me.has_method("inventory_action"): return
	var r: Dictionary = me.inventory_action("primary")
	if not r.get("fired",false):
		hud.message(_inventory_message(r),1.5)
		_sync_inventory()
		return
	var damage := float(r.get("damage",0))
	var kind := String(r.get("kind",""))
	if damage>0 and hunter != null:
		var to: Vector3 = hunter.position+Vector3.UP*1.2-me.position
		if to.length()<=float(r.get("range",0)):
			var ray: Dictionary = me.sight(hunter.position+Vector3.UP*1.2)
			if ray.is_empty() or ray.position.distance_to(hunter.position+Vector3.UP*1.2)<.6:
				if hunter.kind=="hangar_boss":
					_hit_boss(damage,kind)
					audio.cue("hit",hunter.position)
				else:
					hunter.stun = maxf(hunter.stun,.6)
					audio.cue("hit",hunter.position)
	if float(r.get("noise",0))>.8 and hunter != null and hunter.kind=="dinleyici":
		hunter.heard(me.position)
	_sync_inventory()

func _inventory_message(r: Dictionary) -> String:
	return {"no_ammo":"Şarjör boş. R ile doldur.","no_spare":"Yedek mühimmat kalmadı.",
		"reloaded_rivet":"Rivet dolduruldu.","reloaded_arc":"Arc dolduruldu.",
		"reloaded_lamp":"Pil değişti.","no_secondary":"İkincil işlem yok.",
		"flashbang":"","fired":"","hit":"","toggle":"","lamp_on":""}.get(String(r.get("message","")),"")

func _sync_inventory() -> void:
	if me != null and hud != null and me.has_method("inventory_state") and hud.has_method("inventory"):
		hud.inventory(me.inventory_state())

func _select_slot(index: int) -> void:
	if me.has_method("select_slot"):
		me.select_slot(index)
		_sync_inventory()

func _input(event: InputEvent) -> void:
	if not world or _exiting or hud.panel=="settings": return
	if _tasks != null and _tasks.has_method("is_open") and _tasks.is_open():
		return # the task layer owns the keyboard while a minigame runs
	if _clip != "" or (_cine != null and _cine.has_method("is_playing") and _cine.is_playing()):
		if event is InputEventKey and event.pressed and not event.echo:
			var code: int = event.physical_keycode if event.physical_keycode else event.keycode
			if code in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
				skip_clip()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		if code>=KEY_KP_1 and code<=KEY_KP_4: code = KEY_1+(code-KEY_KP_1)
		if hud.panel!="":
			if hud.panel=="chart" and code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
				hud.chart(story,world,me.position,me.rotation.y,code in [KEY_RIGHT,KEY_D])
				get_viewport().set_input_as_handled()
			elif code>=KEY_1 and code<KEY_1+hud.choices.size():
				choose(hud.choices[code-KEY_1])
				get_viewport().set_input_as_handled()
			elif (code==KEY_ENTER or code==KEY_E) and hud.choices.size()==1:
				choose(hud.choices[0])
				get_viewport().set_input_as_handled()
			elif code==KEY_TAB and hud.panel=="chart":
				choose("close")
				get_viewport().set_input_as_handled()
			return
		var bindings := {KEY_E:"use",KEY_Q:"decoy",KEY_SPACE:"flash",KEY_F:"lamp",KEY_TAB:"map",KEY_R:"reload"}
		if bindings.has(code):
			_control(bindings[code])
			get_viewport().set_input_as_handled()
		elif code>=KEY_1 and code<=KEY_4:
			_select_slot(code-KEY_1)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not mobile and hud.panel=="":
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			_control("fire")
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			_select_slot((_held_slot()+3)%4)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			_select_slot((_held_slot()+1)%4)
			get_viewport().set_input_as_handled()
	elif hud.panel=="":
		if event is InputEventMouseMotion and not mobile and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			me.aim(event.screen_relative)
		if mobile and (event is InputEventScreenTouch or event is InputEventScreenDrag):
			_touch(event)
			get_viewport().set_input_as_handled()

func _held_slot() -> int:
	return int(me.held_tool) if "held_tool" in me else 0

func _touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			for key: String in TOUCH_PAD:
				if TOUCH_PAD[key].has_point(event.position):
					_control(key)
					return
			if event.position.x<600 and not _roles.values().has("move"):
				_stick_base = event.position
				_roles[event.index] = "move"
			else: _roles[event.index] = "aim"
		else:
			if _roles.get(event.index)=="move":
				me.touch_axis = Vector2.ZERO
				me.touch_run = false
				hud.knob.position = Vector2(171,553)
			_roles.erase(event.index)
	elif event is InputEventScreenDrag:
		if _roles.get(event.index)=="move":
			var v: Vector2 = event.position-_stick_base
			me.touch_axis = (v/76.).limit_length()
			me.touch_run = v.length()>105
			hud.knob.position = Vector2(171,553)+v.limit_length(78.)
		elif _roles.get(event.index)=="aim": me.aim(event.relative*2.23)

func _sense() -> void:
	var eye: Vector3 = me.camera.global_position
	var forward: Vector3 = -me.camera.global_transform.basis.z
	var best := -1.
	target = ""
	for id: String in world.stations:
		if story.has(id) and id in ["firstaid","firstaid2","lastaid","glass"]: continue
		if id=="memory" and world.stations.memory.model.visible==false: continue
		var item: Dictionary = world.stations[id]
		var to: Vector3 = item.pos-eye
		var d := to.length()
		if d>2.86 or d<.03: continue
		var dot := forward.dot(to.normalized())
		if dot<.59 and (d>1.62 or dot<.17): continue
		var ray: Dictionary = me.sight(item.pos)
		if not ray.is_empty() and ray.position.distance_to(item.pos)>.52: continue
		var score := dot-d*.13
		if score>best:
			target = id
			best = score
	hud.prompt.text = ((K.t("ETKİLEŞ")+"    /    " if mobile else "[ E ]    ")+K.t(L.ACTIONS.get(target,"Etkileş"))) if target!="" else ""
	hud.aim.color = MINT if target!="" else MILK
	hud.marker.hide()

func _physics_process(dt: float) -> void:
	if not world or _exiting or not _active: return
	if _clip != "":
		# Movement and input stay locked while a clip plays. Only the
		# fallback timer ends it; the worker’s player ends it via finished.
		if _clip_t > 0.:
			_clip_t -= dt
			if _clip_t <= 0.:
				var id := _clip
				_clip = ""
				_on_clip(id)
		return
	if is_busy(): return
	_time += dt
	me.tick(dt)
	world.aim_actors(me.position,dt)
	_sense()
	_haunt(dt)
	if _in_safe_zone():
		if hunter != null: _clear_hunt()
	else:
		_ensure_threat()
	var danger := 0.
	if hunter != null and hunter.has_method("tick"):
		var eye: Vector3 = hunter.position+Vector3.UP*1.58
		var clear: bool = me.sight(eye).is_empty()
		hunter.tick(dt,me.position,me.facing(eye) and clear,clear)
		danger = hunter.danger
		hud.warning.text = K.t(hunter.warning)
	else: hud.warning.text = ""
	audio.tension(danger)
	hud.readout(dt,me.life,me.stamina,me.low,me.sprint,me.flash,me.decoy,danger,_scare,me.hurt)

func cleanup() -> void:
	_exiting = true
	get_viewport().scaling_3d_scale = 1.
	if world:
		world.cleanup()
	queue_free()
