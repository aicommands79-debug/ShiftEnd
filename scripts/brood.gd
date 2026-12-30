extends Node3D
## One director per shift. Host runs encounters, clients receive phase changes,
## team progress and hunter poses. Personal inventory travels with the operator.
const Actor := preload("res://scripts/ai/hunter.gd")
const Operator := preload("res://scripts/operator.gd")
const Bunker := preload("res://scripts/bunker.gd")
const Hunters := preload("res://scripts/hunters.gd")
const Sound := preload("res://scripts/sound.gd")
const Mode := Actor.Mode
const Kind := Actor.Kind
enum Phase { LOG, PUMP, LOCKER, HUNT, OPEN, DUEL, PURSUIT, DEFEND, LAST, EVAC }
const PIECES := 3
const CAPACITY := 16
const CHARGE_TIME := 16.0
const PACK_SIZE := 10
const FIRST_CHANCE := .12
const BONUS := .065
const RECORDS := [
	["EMERGENCY WAKE    /    03:17", "Impact in cargo. No reply from the bridge. Find a way off the ship."],
	["VALE    /    BRIDGE RECORDER", "Every suit stopped transmitting at 03:17. Restart the pump to recover the logs."],
	["LIN    /    PUMP LOG", "The things in the water flinch at a flash. I left a riveter in cargo. Locker 07."],
	["LIN    /    LOCKER 07", "Collect the tubes. Follow the guide to the hidden lift."],
	["VALE    /    FINAL ENTRY", "We sealed ourselves in. Something under my visor was breathing in time with me."],
	["ISOLATION    /    TANK 04", "Vale. Lin. Reyes. Ten missing crew, ten pulses. All beating in perfect time."],
	["LIN    /    RECOVERED TAPE", "It follows the pump signal. Lure it to the relay and arm the transmitter."],
	["RELAY    /    CHARGING", "Stay inside the ring. Drive the swarm off the transmitter to keep the pulse charging."],
	["RELAY    /    DISCHARGE", "The plates are opening. Fire the D-21 at the core."],
	["AIRLOCK    /    ALL CLEAR", "Ten suit signals go silent together. The airlock is clear. Get everyone out."]
]

var game: Node3D
var squad: Node3D
var hunters: Hunters
var world: Bunker
var phase: int = Phase.LOG
var pieces: int = 0
var dry: int = 0
var swarm_kills: int = 0
var charge: float = 0.0
var jammed: bool = false
var charging: bool = false
var record_left: float = 0.0
var boss: Actor
var pack: Array[Actor] = []
const CROSSING_TIME := 3.7
var _nav: RID
var _wave_in: float = 6.0
var _publish_in: float = 0.0
var _ambush_in: float = 0.0
var _ambush_pos: Vector3
var _rush_target: Vector3
var _rng := RandomNumberGenerator.new()


func setup(shift: Node3D) -> void:
	game = shift
	squad = game.squad
	hunters = game.hunters
	world = game.world
	_nav = get_world_3d().navigation_map
	hunters.patrol_only = true
	# Stable slots let the existing snapshot stream cover repeated spawns.
	for i in PACK_SIZE:
		pack.append(_slot(Kind.SKITTER))
	boss = _slot(Kind.MATRIARCH)
	record_left = 8.0


func _slot(kind: int) -> Actor:
	var actor := Actor.new()
	hunters.add_child(actor)
	actor.setup(hunters.actors.size(),kind,world.NEST,world.ceiling_height)
	hunters.actors.append(actor)
	return actor


func exit_ready() -> bool:
	return phase == Phase.EVAC and game.power == 4 and (world.systems & 2) != 0


func in_pulse_range() -> bool:
	return boss.state != Mode.DORMANT and boss.position.distance_to(world.RELAY) < 24.0


func use_station(kind: String, p: Operator) -> void:
	if not multiplayer.is_server() or p.hp_state != 0:
		return
	match kind:
		"terminal":
			if phase == Phase.LOG:
				_stage.rpc(Phase.PUMP)
		"relay":
			if phase == Phase.PUMP:
				_stage.rpc(Phase.LOCKER)
			elif phase == Phase.PURSUIT and in_pulse_range():
				_stage.rpc(Phase.DEFEND)
		"locker":
			if phase == Phase.LOCKER:
				_stage.rpc(Phase.HUNT)
		"seal":
			if game.memories.complete and game.depth.forged and not game.depth.inside and phase == Phase.HUNT and pieces == PIECES and game.power == 4 and (world.systems & 2) != 0:
				_stage.rpc(Phase.OPEN)


@rpc("authority","call_local","reliable")
func _stage(next: int) -> void:
	phase = next
	game._next_guide = 0.0
	game.hud.until = 0.0
	record_left = 7.5
	Sound.flat(self,"radio_beep",-8)
	match phase:
		Phase.PUMP:
			_wave_in = minf(_wave_in,1.8)
		Phase.LOCKER:
			world.set_relay("TRANSMITTER   /   IDLE", Color("6de7e5"))
			_wave_in = 2.3
		Phase.HUNT:
			world._locker.hide()
			hunters.patrol_only = false
			for player: Operator in squad.get_children():
				player.weapon = 0
				player.equip(Operator.Slot.RIVETER)
				player.ammo = 12
				player.grace = maxf(player.grace,4.0)
			_wave_in = 3.0
			Sound.flat(self,"fuse_insert",-6)
		Phase.OPEN:
			game.checkpoint = true
			world.open_seal()
			if multiplayer.is_server():
				for i in pack.size():
					var point := Vector3((-1.0 if i%2==0 else 1.0)*(.68+float(i%3)*.64),0,71.5+i*.73)
					_wake(pack[i],point,world.SEAL)
			Sound.at(self,world.SEAL,"door_heavy",-2,35)
			_wave_in = 6.0
		Phase.DUEL:
			hunters.patrol_only = true
			_wave_in = 9.0
			Sound.flat(self,"breacher_roar",-3)
		Phase.PURSUIT:
			world.set_relay("ARM THE PULSE", Color("ff8d47"), true)
			_ambush_in = 3.3
			_wave_in = 8.0
			Sound.flat(self,"brute_bellow",-4)
		Phase.DEFEND:
			world.set_relay("HOLD   /   6 M", Color("70f7db"), true)
			_wave_in = .2
			Sound.at(self,world.RELAY,"generator_start",-3,30)
		Phase.LAST:
			world.set_relay("DISCHARGED", Color("73caff"))
			charge = CHARGE_TIME
			Sound.flat(self,"surge_on",-4)
			_wave_in = 8.0
		Phase.EVAC:
			world.unlock_exit()
			boss.hp = 0
			boss.transition(Mode.DEAD)
			Sound.flat(self,"door_heavy",-4)
			for bug in pack:
				bug.transition(Mode.DORMANT)


@rpc("authority","call_local","reliable")
func _set_checkpoint() -> void:
	game.checkpoint = true
	game.active = true

func pulse(p: Operator) -> void:
	if p.flash_cd > 0.0 or p.charge < 2.0:
		return
	p.flash_cd = 4.0
	p.charge -= 1.5
	p.lit = true
	var flinched := 0
	for bug in pack:
		if bug.state in [Mode.DORMANT,Mode.DEAD]:
			continue
		var ray := bug.eye()-p.eye_pos()
		if ray.length() < 14.0 and p.beam_dir().dot(ray.normalized()) > .53 and hunters._clear(p.eye_pos(),bug.eye()):
			_stun(bug,8.4)
			flinched += 1
	_flash.rpc(p.pid, p.eye_pos(), flinched)


@rpc("authority","call_local","reliable")
func _flash(pid: int, pos: Vector3, count: int) -> void:
	Sound.at(self,pos,"flashlight_click",-1)
	if count > 0:
		Sound.at(self,pos,"watcher_ping",-10)
		if game.me.pid == pid:
			game.notify("FLASH   /   %d SKITTERS STUNNED" % count)


func register_hit(p: Operator, result: Dictionary) -> void:
	if result.kind == Kind.SKITTER and result.killed:
		p.chitin += 1
		var found := false
		if pieces < PIECES:
			found = _rng.randf() < minf(.9,FIRST_CHANCE + dry*BONUS)
			dry = 0 if found else dry+1
		_loot.rpc(p.pid,swarm_kills+1,pieces + int(found),found)
	elif result.kind == Kind.MATRIARCH:
		if result.killed and phase == Phase.LAST:
			_stage.rpc(Phase.EVAC)
		elif phase == Phase.DUEL and boss.hp <= boss.damage_floor:
			# The shell shock triggers the rescue even for a flawless first phase.
			for unit: Operator in squad.get_children():
				if unit.crossed and unit.hp_state==0 and not unit.rising and not unit.armored:
					game.spirit.rescue(unit)
			_stage.rpc(Phase.PURSUIT)
			boss.damage_floor = int(boss.max_hp / 3.0)
			_stun(boss,2.2)
		elif phase == Phase.PURSUIT and result.dealt > 0 and boss.state != Mode.STUNNED:
			_stun(boss,1.3)
		_publish_in = 0.0


@rpc("authority","call_local","reliable")
func _loot(pid: int, count: int, team_pieces: int, found: bool) -> void:
	swarm_kills = count
	pieces = team_pieces
	if found:
		game.notify("QUARANTINE SEAL    /    %d OF %d" % [pieces,PIECES])
		Sound.flat(self,"radio_beep",-5)
	elif game.me.pid == pid:
		game.notify("+1 CHITIN")


func _stun(actor: Actor, seconds: float) -> void:
	actor.transition(Mode.STUNNED)
	actor.age = 0
	actor.stun_seconds = seconds
	actor.think_in = 0
	actor.send_at.clear()


func _nearest(pos: Vector3) -> Operator:
	var target: Operator
	var best := INF
	for p: Operator in squad.get_children():
		if p.hp_state != 0 or p.shelter>=0 or p.doomed>0 or p.is_queued_for_deletion():
			continue
		var distance := p.position.distance_squared_to(pos)
		if distance < best:
			best = distance
			target = p
	return target


func _injure(p: Operator, damage := 32) -> void:
	game.damage_operator(p.pid, damage)


func _spawn_point(anchor: Vector3, min_range: float, max_range: float) -> Vector3:
	# Prefer a blind corner with a short walk to a live player on this deck.
	var best := Vector3.INF
	var rank := -INF
	for i in 15:
		var tangent := Vector3.FORWARD.rotated(Vector3.UP,_rng.randf_range(-PI,PI))
		var point := NavigationServer3D.map_get_closest_point(_nav,anchor+tangent*_rng.randf_range(min_range,max_range))
		if absf(point.y-anchor.y)>2.9 or point.distance_to(anchor)<min_range:
			continue
		var exposed := false
		var unsafe := false
		for p: Operator in squad.get_children():
			if p.hp_state != 0:
				continue
			var ray := point + Vector3.UP*.45 - p.eye_pos()
			if ray.length()<min_range:
				unsafe = true
				break
			if p.beam_dir().dot(ray.normalized())>.30 and hunters._clear(p.eye_pos(),point+Vector3.UP*.45):
				exposed = true
		if unsafe:
			continue
		var path := NavigationServer3D.map_get_path(_nav,point,anchor,true)
		if path.size()<2 or path[-1].distance_to(anchor)>2.6:
			continue
		var distance := 0.0
		for j in range(1,path.size()):
			distance += path[j].distance_to(path[j-1])
		if distance>max_range*1.6:
			continue
		var score := -distance - (40.0 if exposed else 0.0)
		if score>rank:
			best = point
			rank = score
		if not exposed:
			break
	return best


func _wake(actor: Actor, point: Vector3, target: Vector3) -> void:
	actor.position = point
	actor.rotation.y = atan2(point.x-target.x,point.z-target.z)
	actor.destination = target
	actor.hp = actor.max_hp
	actor.velocity = 0.0
	actor.lifetime = 0.0
	actor.think_in = 0.0
	actor.send_at.clear()
	actor.transition(Mode.STALK)


func _wave() -> void:
	var alive: Array[Operator] = []
	for p: Operator in squad.get_children():
		if p.hp_state == 0 and p.shelter<0 and p.doomed<=0:
			alive.append(p)
	if alive.is_empty():
		return
	var defending := phase == Phase.DEFEND
	var early := phase < Phase.HUNT
	var amount := 1 if early else _rng.randi_range(1,2)+int(alive.size()/2.0)
	if defending:
		amount = 1 + alive.size()
	var cap := 2 if early else (amount + 2)
	var available := 0
	for bug in pack:
		if bug.state in [Mode.DEAD,Mode.DORMANT]:
			available += 1
	amount = mini(amount,cap - (pack.size()-available))
	_wave_in = _rng.randf_range(14.,22.) if not early else _rng.randf_range(12.,18.)
	if defending:
		_wave_in = 6.5
	if amount <= 0:
		return
	var start := _rng.randi_range(0,alive.size()-1)
	var spawned := 0
	for bug in pack:
		if bug.state not in [Mode.DEAD,Mode.DORMANT]:
			continue
		var point_of_interest := alive[(start+spawned)%alive.size()].position
		if defending:
			point_of_interest = world.RELAY + Vector3.LEFT*2.0
		var at := _spawn_point(point_of_interest,9.,19.)
		if at == Vector3.INF:
			break
		_wake(bug, at, point_of_interest)
		if spawned == 0:
			game._cue.rpc(at,"crawler_screech")
		spawned += 1
		if spawned >= amount:
			break
	if spawned == 0:
		_wave_in = 2.0


# Recoil along the floor after a hit. Keep the target visible and avoid
# sliding through a bulkhead when a player corners an enemy.
func _recoil(actor: Actor, space: float, dt: float) -> void:
	var p := _nearest(actor.position)
	if not p or actor.position.distance_squared_to(p.position) >= space*space:
		return
	var away := (actor.position-p.position).slide(Vector3.UP)
	var direction := away.normalized() if away.length_squared()>.01 else actor.basis.z
	var dest := actor.position + direction * minf(space-away.length(),dt*4.6)
	var safe := NavigationServer3D.map_get_closest_point(_nav,dest)
	if safe.distance_to(dest)<.36 and hunters._clear(actor.eye(),safe + Vector3.UP*Actor.EYE[actor.kind]):
		actor.position = actor.position.move_toward(safe,dt*4.6)
		actor._face(-direction,dt)


func _skitter(bug: Actor, dt: float) -> void:
	if bug.state in [Mode.DEAD,Mode.DORMANT]:
		return
	bug.advance(dt)
	bug.lifetime += dt
	if bug.lifetime > 33.0 and phase != Phase.DEFEND:
		bug.transition(Mode.DORMANT)
		bug.send_at.clear()
		return
	if bug.state == Mode.STUNNED:
		if bug.age < bug.stun_seconds:
			_recoil(bug,1.55,dt)
			return
		bug.transition(Mode.STALK)
	if bug.think_in <= 0.0:
		bug.think_in = .1
		var p := _nearest(bug.position)
		if not p:
			return
		var distance := p.position.distance_to(bug.position)
		var sabotage := phase == Phase.DEFEND and distance > 2.6
		bug.destination = world.RELAY + Vector3.LEFT*1.25 if sabotage else p.position
		if not sabotage and distance < 1.22 and bug.state == Mode.CHASE and bug.age>.38 and hunters._clear(bug.eye(),p.eye_pos()):
			_injure(p)
			_stun(bug,9.3)
			return
		if bug.state == Mode.STALK and bug.age>.86:
			bug.transition(Mode.CHASE)
		var speed := 4.9 if phase < Phase.HUNT else 6.7
		bug.cruise = (speed if bug.state==Mode.CHASE else 1.8) * (.7 if world.surge else 1.0)
		bug.plan(_nav)
		if bug.failures > 5:
			bug.transition(Mode.DORMANT)
			bug.send_at.clear()
			return
	bug.travel(dt)


func _defend(dt: float) -> void:
	charging = false
	jammed = false
	for player: Operator in squad.get_children():
		if player.hp_state == 0 and player.shelter<0 and player.position.distance_to(world.RELAY)<6.0 and absf(player.position.y)<2.0:
			charging = true
	for bug in pack:
		if bug.state == Mode.CHASE and bug.position.distance_to(world.RELAY)<2.0:
			jammed = true
			break
	if charging and not jammed:
		charge = minf(CHARGE_TIME,charge+dt)
	if charge >= CHARGE_TIME:
		_stage.rpc(Phase.LAST)
		boss.damage_floor = 0
		_stun(boss,5.5)
		for bug in pack:
			if bug.state not in [Mode.DORMANT,Mode.DEAD]:
				_stun(bug,4.0)


func _ambush(p: Operator) -> void:
	# Retreat through the ducts, then signal the new attack from the flank.
	var anchor := p.position + p.beam_dir().slide(Vector3.UP)*3.0
	var point := _spawn_point(anchor,6.5,13.0)
	if point == Vector3.INF:
		return
	_ambush_pos = point
	boss.transition(Mode.DORMANT)
	boss.send_at.clear()
	game._cue.rpc(point,"brute_bellow")
	_ambush_in = _rng.randf_range(6.5,9.0)


func _matriarch(dt: float) -> void:
	boss.advance(dt)
	var destination := world.RELAY if phase == Phase.DEFEND else boss.position
	var p := _nearest(destination)
	if not p:
		return
	if boss.state == Mode.DORMANT:
		if boss.age >= 1.15:
			boss.position = _ambush_pos
			boss.velocity = 0.0
			boss.transition(Mode.STALK)
			boss.think_in = 0.0
			boss.send_at.clear()
		return
	if boss.state == Mode.STUNNED:
		if boss.age < boss.stun_seconds:
			_recoil(boss,3.4,dt)
			return
		boss.transition(Mode.STALK)
	if phase == Phase.PURSUIT:
		_ambush_in -= dt
		if _ambush_in <= 0 and boss.state == Mode.STALK:
			_ambush_in = 1.5
			_ambush(p)
			if boss.state == Mode.DORMANT:
				return
	if boss.think_in <= 0.0:
		boss.think_in = .09
		var distance := p.position.distance_to(boss.position)
		var visible_target := distance < 13.0 and hunters._clear(boss.eye(),p.eye_pos())
		var raging := phase == Phase.LAST
		var chasing := phase == Phase.PURSUIT
		if boss.state == Mode.STALK:
			boss.destination = p.position
			boss.cruise = 5.65 if chasing else (4.6 if raging else 3.1)
			if visible_target and distance<3.15:
				boss.cruise = 0.0
			if visible_target and boss.age > .45:
				# Commit to the announced lane. A sidestep exposes the core.
				_rush_target = p.position
				boss.transition(Mode.CHASE)
				boss.cruise = 0
				boss.velocity = 0
				game._cue.rpc(boss.eye(),"breacher_roar")
		if boss.state == Mode.CHASE:
			var windup := .61 if raging else .94
			boss.destination = _rush_target
			boss.cruise = 0.0 if boss.age<windup else (10.8 if raging else 8.6)
			if boss.age >= windup:
				var hit := visible_target and distance < 1.85
				if hit:
					_injure(p,105 if phase==Phase.DUEL and not p.armored else 50)
				if hit or boss.position.distance_to(_rush_target)<.8 or boss.age > windup+1.75:
					_stun(boss,.9 if chasing else (1.7 if raging else 2.45))
					return
		boss.plan(_nav)
		if boss.failures > 4 or (distance > 29.0 and phase in [Phase.DEFEND,Phase.LAST]):
			_ambush(p)
			return
	boss.travel(dt)


func _crossing(dt: float) -> void:
	var ready: Operator
	for p: Operator in squad.get_children():
		if p.hp_state != 0 or p.doomed>0 or p.shelter>=0:
			continue
		var inside := p.position.z>=68.6 and p.position.z<78. and absf(p.position.x)<4.
		if phase in [Phase.OPEN,Phase.DUEL] and not p.carried and not p.crossed and inside:
			p.carried = true
			p.carry_age = 0.
			p.carry_from = p.position
			var lane := float(p.get_index()) - (squad.get_child_count()-1)*.5
			p.carry_to = Vector3(lane*1.44,.04,79.4)
			p.grace = maxf(p.grace,CROSSING_TIME+1.4)
			game._cue.rpc(world.SEAL+Vector3.BACK*7.,"crawler_screech")
		if p.carried:
			p.carry_age += dt
			var t := smoothstep(.78, CROSSING_TIME-.35, p.carry_age)
			p.position = p.carry_from.lerp(p.carry_to,t)+Vector3.UP*sin(PI*t)*.53
			p.snapshot = p.position
			if p.carry_age < CROSSING_TIME:
				continue
			p.carried = false
			p.crossed = true
			p.stamina = 100.
		if p.position.z>=78.:
			ready = p
	if phase!=Phase.OPEN:
		return
	if ready:
		for bug in pack:
			if bug.state!=Mode.DEAD:
				bug.transition(Mode.DORMANT)
				bug.send_at.clear()
		boss.max_hp = 45 + 9*(squad.get_child_count()-1)
		boss.damage_floor = int(boss.max_hp*2.0/3.0)
		_wake(boss,world.NEST,ready.position)
		_stage.rpc(Phase.DUEL)
		return
	# Keep the pack inside the airlock until the guide takes its passenger.
	for bug in pack:
		if bug.state in [Mode.DEAD, Mode.DORMANT]:
			continue
		var victim := _nearest(bug.position)
		if victim and victim.carried:
			_skitter(bug,dt)
		else:
			bug.advance(dt)
			bug.velocity = 0.


func tick(dt: float) -> void:
	if not hunters._navigation_ready:
		return
	if phase in [Phase.OPEN,Phase.DUEL]:
		_crossing(dt)
		if phase==Phase.OPEN:
			return
	else:
		for p: Operator in squad.get_children():
			if p.carried:
				_crossing(dt)
				break
	if phase==Phase.EVAC:
		return
	_wave_in -= dt
	if _wave_in <= 0:
		_wave()
	for bug in pack:
		_skitter(bug,dt)
	if phase >= Phase.DUEL:
		if phase == Phase.DEFEND:
			_defend(dt)
		_matriarch(dt)
		_publish_in -= dt
		if _publish_in <= 0:
			_publish_in = .12
			if multiplayer.get_peers().size() > 0:
				_status.rpc(boss.hp,boss.max_hp,charge,charging,jammed)


@rpc("authority","call_remote","unreliable_ordered",2)
func _status(hp: int,maximum: int,progress: float,in_range: bool,blocked: bool) -> void:
	if phase == Phase.EVAC:
		return
	boss.hp = hp
	boss.max_hp = maximum
	charge = progress
	charging = in_range
	jammed = blocked
