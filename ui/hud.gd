extends Control

const K := preload("res://ui/kit.gd")
const Operator := preload("res://scripts/operator.gd")
const Bunker := preload("res://scripts/bunker.gd")
const Brood := preload("res://scripts/brood.gd")
const Phase := Brood.Phase
const GOLD := Color("81bda8")
const MID := Vector2(720,405)
const DIM := Color("081012da")
const RED := Color("ca8570")
const GREEN := Color("a3b598")
const POWER := Color("bbb9a8")
const DECK_TAGS := ["LOWER", "MID", "UPPER"]
var game: Node3D
var world: Bunker
var me: Operator
var message: String = ""
var until: float = 0.0
var touch_log := false
const GHOST := preload("res://ui/guide_ghost.svg")
const ROUTE := Color("75dfff")
const CAUTION := Color("ff922e")
const URGENT := Color("ff3832")
var _ghost_pos := Vector3.INF
var _ghost_time := 0.0
var _carry_age := 0.
var _last_objective := ""
var _log_left := 0.
var _belt_idle := 0.
var _last_hand := -1

func _ghost_color() -> Color:
	if me.marked>=0:
		return Color.WHITE
	if game.rear<6.:
		return URGENT
	return CAUTION if is_finite(game.rear) else ROUTE

func _mobile_text(s: String) -> String:
	return s.replace("HOLD E    /","HOLD USE    /").trim_prefix("E    /    ").replace("PRESS V","TAP SURGE").replace("[1/2 SWAP]","[TAP GUN TO SWAP]")

func _ready() -> void:
	K.glass(self)

func bind(shift: Node3D, unit: Operator) -> void:
	game = shift
	me = unit
	world = shift.world

func _process(dt: float) -> void:
	until -= dt
	if is_instance_valid(me) and game.active and visible and me.hp_state == 0 and me.shelter < 0 and game.feed < 0:
		_update_ghost(dt, game.guide)
		_carry_age = _carry_age+dt if me.carried else 0.
		if game.objective!=_last_objective:
			_last_objective = game.objective
			_log_left = 2.5
			K.S.ui(self,true)
		_log_left = maxf(0.,_log_left-dt)
		_belt_idle = _belt_idle+dt if _last_hand==me.hand and me.progress<=0. and game.hit_until<=0. else 0.
		_last_hand = me.hand
	queue_redraw()

func _update_ghost(dt: float, target: Vector3) -> void:
	if not target.is_finite():
		_ghost_pos = Vector3.INF
		return
	_ghost_time += dt
	if not _ghost_pos.is_finite() or _ghost_pos.distance_to(target) > 6.0:
		_ghost_pos = target
	else:
		_ghost_pos = _ghost_pos.lerp(target, 1.0 - exp(-8.0 * dt))

func _text(x: float,y: float,s: String,sz: int = 18,c: Color = K.WHITE,center: bool = false,f: Font = K.MONO) -> void:
	s = K.t(s)
	var pos := Vector2(x,y)
	if center:
		pos.x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(0,0,0,.72))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _bar(x: float,y: float,w: float,h: float,ratio: float,col: Color) -> void:
	draw_rect(Rect2(x,y,w,h),Color("101818d2"))
	draw_rect(Rect2(x,y,w*clampf(ratio,0,1),h),col)

func _fit(text: String, font: Font, pixels: int, width: float) -> int:
	var measured := font.get_string_size(K.t(text),HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	return mini(pixels,floori(pixels*width/maxf(1.,measured)))

func _subtitle() -> void:
	if game.guide_left>0.:
		var line := K.t("GUIDE")+"    /    "+K.t(game.guide_line)
		_text(720,550,line,_fit(line,K.HEAD,roundi(.25*K.subtitle_percent),1150),ROUTE,true,K.HEAD)

func _crossing() -> void:
	# The guide opens its mouth over the lens. Keep the corridor visible
	# through the translucent veil, then let it recede in front of the player.
	var end := smoothstep(Brood.CROSSING_TIME-.55,Brood.CROSSING_TIME,_carry_age)
	var growth := smoothstep(.0,.96,_carry_age)*(1.-end)
	var veil := smoothstep(.48,.94,_carry_age)*(1.-smoothstep(.0,.72,end))
	var height := lerpf(85.,2450.,growth*growth)
	var size := Vector2(height*2./3.,height)
	var center := MID+Vector2(0.,height*.14-87.*(1.-growth))
	if veil<1.:
		draw_texture_rect(GHOST,Rect2(center-size*.5,size),false,Color(ROUTE,1.-veil))
		var mouth := center-Vector2(0.,height*.14)
		draw_circle(mouth,height*(.014+.125*growth),Color(.012,.091,.134,1.-veil),true,-1,true)
	draw_rect(Rect2(0,0,1440,810),Color(.18,.74,.99,.16*veil))
	for i in 16:
		var radius := 415.+i*28.+8.*sin(_carry_age*5.+i*.41)
		draw_arc(MID,radius,0.,TAU,96,Color(ROUTE,veil*(.023+i*.018)),31.,true)
	for i in 52:
		var t := fmod(_carry_age*.72+i*.381,1.)
		var dir := Vector2.from_angle(i*2.4)
		var pt := MID+dir*(145.+710.*t*t)
		draw_line(pt,pt+dir*(3.+24.*t),Color(ROUTE,veil*sin(t*PI)*.74),1.6,true)
	_subtitle()

func _draw() -> void:
	if not is_instance_valid(me) or not game.active or game.startle.face >= 0:
		return
	if me.scouting:
		_text(720,60,K.t("SCOUT")+"    %.1f"%game.spirit.scan_left,24,POWER,true,K.HEAD)
		return
	if me.rising:
		var wrap: float = smoothstep(1.1,.0,game.spirit.pulse)
		draw_rect(Rect2(0,0,1440,810),Color(.22,.64,1.,wrap*.22))
		draw_arc(MID,520.-wrap*275.,0.,TAU,72,Color(.3,.77,1.,wrap*.7),44.)
		return
	if me.carried:
		_crossing()
		return
	if me.shelter>=0:
		if game.items[me.shelter].get("room",false):
			_room_view()
		else:
			_slats()
		return
	if me.doomed>0:
		_text(720,405,"SIGNAL LOST",36,RED,true,K.HEAD)
		return
	if game.feed>=0:
		draw_rect(Rect2(0,0,1440,83),DIM)
		var camera: Transform3D = world.cameras[game.feed]
		var floor_id: int = world.deck_at(camera.origin - Vector3.UP*3)
		_text(54,52,"CAM %02d   /   %s   /   %s" % [game.feed+1,DECK_TAGS[floor_id+1],world.sector(camera.origin).to_upper()],27,RED,false,K.HEAD)
		_text(970,52,("POWER   %d / 4" if me.touch_enabled else "POWER   %d / 4       A D   SWITCH     E   CLOSE") % game.power,18)
		_text(51,761,"LOCAL FEED    //    USV-04",21)
		return
	var area := world._area(me.position)
	var b: Brood = game.brood
	if me.hp_state==0 and (touch_log or Input.is_physical_key_pressed(KEY_TAB)):
		_logbook(b)
		return
	var vitality := Color("76ebc1") if me.health>50 else (CAUTION if me.health>25 else URGENT)
	_subtitle()
	_text(53,33,"HP %3d" % me.health,18,vitality)
	_bar(131,22,113,8,float(me.health)/(160. if me.armored else 100.),vitality)
	if me.armored: _bar(131,35,113,6,me.shield/90.,POWER)
	draw_rect(Rect2(44,45,4,52),K.AMBER)
	_text(63,66,"−21   /   D–21" if game.depth.inside else "%s   /   %s" % [DECK_TAGS[world.deck_at(me.position)+1],world.sector(me.position).to_upper()],25,K.WHITE,false,K.HEAD)
	if b.phase < Phase.HUNT:
		_text(63,93,"QUARANTINE   /   NO CREW SIGNAL",16,K.FAINT)
	else:
		_text(63,93,"FUSES %d/6   •   %d HELD   /   POWER %d/4" % [game.fuses,game.bank,game.power],17,K.WHITE)
		_text(63,118,"SEALS   %d/3    /    %s" % [b.pieces, "KEY ASSEMBLED" if b.phase>=Phase.OPEN else ("KEY READY" if b.pieces==3 else "HUNT SKITTERS")],16,GOLD)
	var quiet: bool = not game.prompt().is_empty() or me.progress>0.
	if _log_left>0. and not quiet:
		var hint := K.t(game.objective)
		_text(1140 if me.touch_enabled else 1180,94,hint,_fit(hint,K.HEAD,roundi(.21*K.objective_percent),360),Color(GOLD,smoothstep(0.,.55,_log_left)),true,K.HEAD)
	elif me.touch_enabled and not quiet:
		_text(1150,94,"TAP LOG",18,K.FAINT,true)
	var y := 168
	for ally: Operator in game.squad.get_children():
		if ally==me:
			continue
		var tint := ally.tint if ally.hp_state==0 else RED
		var detail := "%s  %d m" % [DECK_TAGS[world.deck_at(ally.position)+1],roundi(ally.position.distance_to(me.position))]
		if ally.hp_state==1:
			detail += "   DOWN %02d" % ceili(ally.bleed)
		elif ally.hp_state==2:
			detail = "LOST"
		elif ally.shelter>=0:
			detail = "HIDDEN"
		_text(1070,y,ally.nick.left(12)+"  "+detail,16,tint)
		y += 26
		if ally.hp_state!=2 and me.hp_state!=2 and ally.shelter<0:
			var marker := ally.position + Vector3.UP*(2.13 if ally.hp_state==0 else 1.2)
			if not me.camera.is_position_behind(marker):
				var pt := me.camera.unproject_position(marker)
				if Rect2(80,110,1280,585).has_point(pt):
					draw_circle(pt,4,tint)
					_text(pt.x,pt.y-11,ally.nick+"  "+detail,15,tint,true)
	if me.hp_state!=0:
		var state := "DOWNED   /   %02d s    •    AWAITING REVIVE" % ceili(me.bleed) if me.hp_state==1 else "SIGNAL LOST    /    E   CYCLE SURVIVOR"
		_text(720,615 if me.touch_enabled else 671,state.trim_suffix("    /    E   CYCLE SURVIVOR") if me.touch_enabled else state,32,RED,true,K.HEAD)
		return
	var active_prompt: String = game.prompt()
	if me.touch_enabled:
		active_prompt = _mobile_text(active_prompt)
	for drop in game.spirit.drops.values():
		var spot: Vector3 = drop[0].position
		if drop[3] and not me.camera.is_position_behind(spot) and not game.depth.inside:
			var marker := me.camera.unproject_position(spot)
			draw_arc(marker,12.,0.,TAU,24,GOLD,2.)
	if _ghost_pos.is_finite() and game.spirit.hunger<=0. and not (me.crossed and game.brood.phase==game.Brood.Phase.DUEL):
		_waypoint(_ghost_pos)
	if is_finite(game.rear) and me.marked<0:
		draw_rect(Rect2(573,242,294,39),DIM)
		_text(720,270,"BEHIND YOU    /    %d M" % ceili(game.rear),23,_ghost_color(),true,K.HEAD)
	draw_circle(MID,4,Color(0,0,0,.58))
	draw_circle(MID,2.5,K.WHITE if active_prompt.is_empty() else K.AMBER)
	if game.hit_until > 0.0:
		var hc := RED if game.hit_kill else K.AMBER
		for d: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(-1,1), Vector2(1,1)]:
			draw_line(MID + d * 6.0, MID + d * 13.0, hc, 2.2)
	if not active_prompt.is_empty():
		var w := K.MONO.get_string_size(active_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+47
		draw_rect(Rect2(720-w*.5,472,w,42),DIM)
		_text(720,500,active_prompt,19,K.WHITE,true)
		if me.progress>0:
			_bar(720-w*.5,514,w,4,me.progress,K.AMBER)
	if b.phase in [Phase.DUEL,Phase.PURSUIT,Phase.DEFEND,Phase.LAST]:
		var state := b.boss.state
		var warning := "ARMORED"
		var color := GOLD
		if state == Brood.Mode.CHASE:
			warning = "RUSH   /   SIDESTEP"
			color = RED
		elif state == Brood.Mode.STUNNED:
			warning = "EXPOSED"
			color = POWER
		elif state == Brood.Mode.DORMANT:
			warning = "IN THE DUCTS"
			color = RED
		if state in [Brood.Mode.STUNNED,Brood.Mode.STALK] and b.phase in [Phase.PURSUIT,Phase.DEFEND] and b.boss.hp<=int(b.boss.max_hp/3.0):
			warning = "PULSE REQUIRED"
			color = GOLD
		_text(720,60,"MATRIARCH    /    "+warning,23,color,true,K.HEAD)
		_bar(520,73,400,6,float(b.boss.hp)/maxi(b.boss.max_hp,1),color)
		if b.phase != Phase.LAST:
			draw_rect(Rect2(652,72,3,8),DIM)
		if b.phase == Phase.DUEL:
			draw_rect(Rect2(785,72,3,8),DIM)
		if b.phase == Phase.DEFEND:
			var ratio := b.charge / Brood.CHARGE_TIME
			var tint := RED if b.jammed else (POWER if b.charging else K.FAINT)
			_text(720,106,("JAMMED" if b.jammed else "PULSE")+"   %03d%%" % floori(ratio*100),17,tint,true)
			_bar(520,117,400,4,ratio,tint)
	elif game.surge_state == 2 and not (game.power==4 and b.phase==Phase.HUNT and not game.memories.complete):
		_text(720,76,"EMERGENCY LIGHTS   /   %.1f s" % maxf(0.0, game.surge_left), 26, GOLD, true, K.HEAD)
		_bar(522,92,396,6,game.surge_left / game.SURGE_DURATION, GOLD)
	if game.power==4 and b.phase==Phase.HUNT and not game.memories.complete:
		var status: String = game.memories.signal_status()
		_text(720,65,status,_fit(status,K.HEAD,roundi(.23*K.objective_percent),560),ROUTE,true,K.HEAD)
		_bar(530,80,380,5,clampf(1.-game.memories.cooldown/game.memories.interval,0.,1.),ROUTE)
	if game.extraction>0:
		_text(720,93,"EXTRACTING    /    %.1f s" % maxf(0,8.-game.extraction),30,GREEN,true,K.HEAD)
		_bar(522,109,396,6,game.extraction/8.,GREEN)
	elif until>0:
		_text(720,155,_mobile_text(message) if me.touch_enabled else message,19,GOLD,true)
	if b.record_left>0 and me.marked<0:
		var entry: Array = Brood.RECORDS[b.phase]
		if me.touch_enabled:
			draw_set_transform(Vector2(20,-338 if game.squad.get_child_count()>1 else -393),0,Vector2(.94,1))
		draw_rect(Rect2(302,582,836,78),DIM)
		draw_rect(Rect2(302,582,3,78),POWER)
		_text(322,609,entry[0],16,POWER)
		_text(322,640,entry[1],_fit(entry[1],K.MONO,roundi(.18*K.subtitle_percent),800),K.WHITE)
		if me.touch_enabled:
			draw_set_transform(Vector2.ZERO)
	if me.marked>=0:
		draw_rect(Rect2(448,297,544,49),DIM)
		_text(720,329,"HIDE   /   %s   /   %.1f s" % [game.shelter_name(me.marked),maxf(0.,me.warning)],25,K.WHITE,true,K.HEAD)
	if me.touch_enabled:
		return
	draw_set_transform(Vector2(180,184),0.,Vector2(.75,.75))
	var fade := 1.-.43*smoothstep(2.,4.,_belt_idle)
	for slot in 4:
		var x := 474+slot*124
		var active := me.hand==slot
		draw_rect(Rect2(x,712,118,3 if active else 1),Color(GOLD if active else K.FAINT,fade))
		_text(x+59,744,"%d  %s"%[slot+1,K.t(me.slot_name(slot))],18,Color(GOLD if active else K.FAINT,fade),true,K.HEAD)
	draw_set_transform(Vector2.ZERO)
	var glow := RED if me.charge<16 else (K.WHITE if me.lit else K.FAINT)
	draw_rect(Rect2(45,733,81,24),glow,false,2)
	draw_rect(Rect2(127,739,4,12),glow)
	for i: int in 10:
		draw_rect(Rect2(50+i*7.3,738,5,14),glow if i<ceili(me.charge*.1) else DIM)
	_text(145,752,"%03d%%   /   R  ×%d" % [ceili(me.charge),me.cells],19,glow)
	if me.stamina < 99.8:
		_bar(45,768,232,3,me.stamina*.01,K.AMBER)
	var flash := "READY" if me.flash_cd<=0.0 else "%.1f s" % me.flash_cd
	if me.charge<2:
		flash = "LOW   /   F  RECHARGE"
	_text(45,711,"SPACE   FLASH   /   "+flash,17,POWER if flash=="READY" else K.FAINT)
	if me.wound>0:
		_text(45,686,"WOUNDED   /   EVADE FOR %d s" % ceili(me.wound),17,RED)
	elif me.crouching or not me.lit:
		_text(45,686,("CROUCHED   " if me.crouching else "")+("LAMP OFF" if not me.lit else ""),16,K.FAINT)
	if game.surge_state in [1,2]:
		_text(319,752,"V   SURGE READY" if game.surge_state==1 else "SURGE   %.1f s" % game.surge_left,17,GOLD)
	if not quiet and not game.depth.inside and game.brood.phase<game.Brood.Phase.OPEN:
		_right(695,"X   "+K.t("SCOUT")+("  %d"%ceili(game.spirit.next_scout) if game.spirit.next_scout>0. else ""),16,POWER)
	if not quiet and me.relic>=0: _right(669,"C   "+K.t(game.spirit.NAMES[me.relic]),17,GOLD)
	if quiet and not _at_locker() and me.hand<Operator.Slot.RIVETER: return
	if me.probing():
		_right(729,"LMB   /   LISTEN",24,K.WHITE,K.HEAD)
		_right(758,"CHECK BEFORE ENTERING" if _at_locker() else "AIM AT A SHELTER",16,GOLD)
		return
	if me.hand==Operator.Slot.CUTTER and _at_locker():
		_right(729,"LMB   /   LISTEN",24,K.WHITE,K.HEAD)
		_right(758,"CHECK BEFORE ENTERING",16,GOLD)
		return
	if me.hand==Operator.Slot.WRENCH:
		_right(729,"LMB   /   SWING",24,K.WHITE,K.HEAD)
		_right(758,"HOLD E   /   FAST CRANK",16,GOLD)
		return
	if me.hand==Operator.Slot.LAMP or me.weapon<0:
		_right(730,"LMB   /   FLASH TO STUN",24,K.WHITE,K.HEAD)
		_right(758,"F   LAMP      E   INTERACT",16,K.FAINT)
		return
	var wname: String = "D-21" if me.deep and me.weapon==0 else game.WEAPON_NAMES[me.weapon]
	var ammo_col := RED if me.ammo == 0 else (GOLD if me.ammo <= 4 else K.WHITE)
	_right(764,"%s%s    /    %02d" % ["",wname,me.ammo],25,ammo_col,K.HEAD)


func _room_view() -> void:
	draw_rect(Rect2(0,0,1440,95),DIM)
	draw_rect(Rect2(0,616,1440,194),DIM)
	_text(720,63,"REFUGE    /    STAY HIDDEN" if me.marked>=0 else "REFUGE    /    CLEAR TO LEAVE",31,K.WHITE,true,K.HEAD)
	if game.elapsed<game.haunt.found_until:
		_text(720,162,"FOUND    /    "+game.haunt.found,26,Color("76ebc1"),true,K.HEAD)
	if not me.touch_enabled:
		_text(720,704,"E    /    LEAVE REFUGE",22,K.WHITE,true)

func _slats() -> void:
	var iron := Color("0b0a09")
	draw_rect(Rect2(0,0,1440,205),iron)
	draw_rect(Rect2(0,601,1440,209),iron)
	for i in 5:
		var y := 205+i*95
		draw_rect(Rect2(0,y,1440,29),iron)
		draw_rect(Rect2(0,y,1440,3),Color("433a2f"))
		draw_rect(Rect2(0,y+29,1440,9),Color("100d0a94"))
	for x in [0,1290]:
		draw_rect(Rect2(x,192,150,418),iron)
	var waiting := me.marked>=0
	_text(720,142,"KEEP STILL    /    DO NOT LEAVE" if waiting else "QUIET    /    CLEAR TO LEAVE",30,GOLD,true,K.HEAD)
	if not me.touch_enabled:
		_text(720,696,"E    /    LEAVE LOCKER",20,K.WHITE,true)

func _at_locker() -> bool:
	return game.target>=0 and game.items[game.target].kind=="refuge"

func _right(y: int, label: String, sz: int, tint: Color, f: Font = K.MONO) -> void:
	label = K.t(label)
	_text(1396 - f.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x,y,label,sz,tint,false,f)


func _waypoint(pos: Vector3) -> void:
	var behind := me.camera.is_position_behind(pos)
	var side := 1.0 if me.camera.to_local(pos).x>=0 else -1.0
	var pt := MID+Vector2(side*800,0) if behind else me.camera.unproject_position(pos)
	var center := pt.clamp(Vector2(67,268),Vector2(1056,520)) if me.touch_enabled else pt.clamp(Vector2(67,202),Vector2(1373,564))
	var tint := _ghost_color()
	var emergency := me.marked >= 0
	var pulse := .5+.5*sin(_ghost_time*(8. if game.rear<6. else 3.8))
	var height := (103.+pulse*7. if game.arrived else 66.+pulse*3.) + (12. if emergency else 0.)
	height *= 1.+game.spirit.fullness*.42
	if game.arrived:
		center.y = maxf(center.y-height*.55,208.)
	if absf(center.x-MID.x)<94.:
		center.y = minf(center.y, MID.y-height*.5-16.)
	if emergency and absf(center.x-MID.x)<310. and absf(center.y-321.)<80.:
		center.y = 224.
	if is_finite(game.rear) and not emergency and absf(center.x-MID.x)<188. and absf(center.y-260.)<70.:
		center.y = 338.
	center += Vector2(2.5 * sin(_ghost_time * 1.65), 4.0 * sin(_ghost_time * 2.6))
	var size := Vector2(height * 2.0 / 3.0, height)
	for i in 6:
		var age := fmod(_ghost_time * .63 + i * .37, 1.0)
		var drift := Vector2(sin(i * 4.0 + age * 3.0) * .19, .18 + age * .42)
		draw_circle(center + drift * height, 1.6 * (1.0 - age), Color(tint,1.-age), true, -1, true)
	var glow := 1. if emergency else (.78 if game.arrived or is_finite(game.rear) else .26)
	for ring in 9:
		draw_circle(center, height*(.26+ring*.044), Color(tint,glow*(.045+.025*pulse)*(1.-ring/10.)),true,-1,true)
	draw_texture_rect(GHOST,Rect2(center-size*.5,size),false,tint*(1.+glow*.36))
	var turn := behind or absf(pt.x-MID.x)>175.
	if game.arrived and not turn:
		var tip := center+Vector2.DOWN*height*.53
		draw_polyline([tip+Vector2(-8,-7),tip,tip+Vector2(8,-7)],tint,3.,true)
	else:
		var dir := Vector2(side,0) if turn else Vector2.UP
		var tip := center + dir*(height*(.34 if turn else .46)+9.)
		for j in 2:
			var end := tip+dir*j*9.
			draw_polyline([end-dir*7.+dir.orthogonal()*8.,end,end-dir*7.-dir.orthogonal()*8.],tint,3.,true)


func _logbook(b: Brood) -> void:
	draw_rect(Rect2(138,86,1164,636),Color("081012f7"))
	draw_rect(Rect2(138,86,1164,3),K.AMBER)
	_text(177,145,"SHIP LOG",38,K.WHITE,false,K.HEAD)
	_text(375,143,"USV-04    /    %02d RECORDS" % (b.phase+1),17,GOLD)
	_text(1024,143,"TAP TO CLOSE" if me.touch_enabled else "LIVE   /   RELEASE TAB",20 if me.touch_enabled else 16,POWER)
	var line := K.t(game.objective)+"   /   "+K.t(game.objective_detail)
	_text(177,174,line,_fit(line,K.HEAD,roundi(.18*K.objective_percent),1080),GOLD,false,K.HEAD)
	for i in b.phase+1:
		var y := 207+i*41
		draw_line(Vector2(177,y+10),Vector2(1263,y+10),Color("4e9a8445"))
		_text(177,y,"%02d  %s" % [i+1,K.t(Brood.RECORDS[i][0])],15,POWER if i==b.phase else K.FAINT)
		_text(490,y,Brood.RECORDS[i][1],16,K.WHITE)
	draw_line(Vector2(177,594),Vector2(1263,594),Color("486166"))
	_text(177,633,"OPTIONAL CONTRACTS   /   %d OF 4" % game.contracts_done(),21,GOLD,false,K.HEAD)
	var labels: Array = ["AFT ARMORY   /   CUTTER","HULL CRAWLERS   %d/2" % mini(2,game.crawler_kills),"RUST BRUTE   %d/1" % mini(1,game.brute_kills),"USE LIGHT SURGE"]
	var completed: Array = [game.has_cutter_squad,game.crawler_kills>=2,game.brute_kills>=1,game.surge_state>=2]
	for i in labels.size():
		_text(177+i*282,676,("[X]  " if completed[i] else "[ ]  ")+K.t(labels[i]),16,GREEN if completed[i] else K.FAINT)
