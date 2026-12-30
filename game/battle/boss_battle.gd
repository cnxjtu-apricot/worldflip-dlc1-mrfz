extends RefCounted
## Single independent target for a timed defense. In the combatant list for
## contact, PF, skills and Fever. Never owns a lane, leak cost or path cursor.
const Solids := preload("res://battle/ground_solids.gd")
const Maps := preload("res://battle/maps.gd")
const EnemyOffense := preload("res://battle/enemy_offense.gd")
const Actor := preload("res://battle/boss_actor.gd")
const PROGRAMS := preload("res://battle/boss_assets/programs.res")
const LIMIT := 75.0
const INTERRUPTED_RECOVERY := 2.3
const BOSS_ACTION_GAP_MULTIPLIER := 3.75
const ROOSTS := [Vector2(360,380),Vector2(492,485),Vector2(332,603),Vector2(220,458)]

var actor := Actor.new()
var body: Dictionary
var profile: Dictionary
var spec: Dictionary = {}
var index := 0
var anchors := PackedVector2Array()
var station := 0
var start: Vector2
var phase_start := 0.0
var deadline := 0.0
var volley := 0
var shot_plan: Dictionary = {}


func setup(board) -> Dictionary:
	body = Maps.enemy(board.level.world,"boss")
	profile = PROGRAMS.get_meta("profiles")[body.source_id]
	# Wider arenas mean a longer return flight and fewer contacts per pass.
	# Only active squad slots count. A full reserve of recruits is not
	# simultaneous firepower, and opening DP still has to fund the posts.
	var pressure := .90 if board.level.gates.size()>=3 else 1.0
	var hp: float = roundf(290.0*pow(board.zoom,1.18)*pressure)*clampi(board.roster.size(),1,board.MaxTeams)
	var span: float = maxf(144.0,float(profile.display)*1.12)/board.zoom
	var radius := span*.39
	_stations(board,radius*board.zoom)
	start = anchors[0]
	body.erase("leak")
	body.merge({"id":1000000,"is_boss":true,"kind":"boss","at":start,"radius":radius,
		"hp":hp,"hp_max":hp,"slow":0.0,"flash":0.0,"fires":0,"locked":{},"enhanced":false,
		"leaked":false,"ranged":true,"reach":board.world_bounds.size.length(),
		"down_until":0.0,"guard_until":0.0,"phase":"idle","phase_level":0,
		"action":"","action_label":"","break_left":0,"break_hits":0,"marks":[],
		"sequence":"neutral","pose_at":0.0,"pose_duration":0.0},true)
	deadline = float(profile.get("opening_wait",.8+float(abs(str(profile.id).hash())%7)*.12))
	if DisplayServer.get_name() != "headless": actor.prepare(profile,span)
	return body


# Score in screen pixels, keeping the full sprite clear of the relay and
# standing operators. Prefer open, separated attack sites which give each
# post a turn to retaliate, even on the deepest zoom level.
func _stations(board, radius: float) -> void:
	anchors.clear()
	if board.level.has("boss_stations"):
		anchors=board.level.boss_stations.duplicate()
		return
	var posts: Array[Vector3] = []
	# No upper operators are present at t=0. Reserve every platform,
	# favouring sites near enough to let short-range posts retaliate.
	var span: float = radius+board.Operators.cell(board)*3.*board.zoom
	for at: Vector2 in board.level.posts:
		var pos: Vector2 = at*board.zoom
		posts.append(Vector3(pos.x,pos.y,span))
	var sites: Array[Vector3] = []
	for x in range(140,581,20):
		for y in range(310,751,20):
			var screen := Vector2(x,y)
			var at: Vector2 = screen/board.zoom
			if not Geometry2D.is_point_in_polygon(at,board.rim): continue
			var clearance := 86.
			# Reserve even retracted gates and lowered slabs for their next cycle.
			for item: Dictionary in board.level.get("solids",board.level.hardware):
				var near: Vector2 = item.a if item.a==item.b else Geometry2D.get_closest_point_to_segment(at,item.a,item.b)
				clearance = minf(clearance,(near.distance_to(at)-item.radius)*board.zoom)
			for goal: Vector2 in board.level.goals:
				clearance = minf(clearance,goal.distance_to(at)*board.zoom-41.)
			for gate: Vector2 in board.level.gates:
				clearance = minf(clearance,gate.distance_to(at)*board.zoom-41.)
			for post in posts:
				clearance = minf(clearance,screen.distance_to(Vector2(post.x,post.y))-38.)
			if clearance>=radius+.75: sites.append(Vector3(x,y,clearance))
	var served := {}
	if sites.is_empty():
		# Existing arenas all have multiple sites. Use the open return apron
		# on a custom table with no space in the upper field.
		sites.append(Vector3(360.,800.,1.))
	for desired: Vector2 in ROOSTS:
		var result := desired
		var best := -INF
		for site in sites:
			var screen := Vector2(site.x,site.y)
			var score := site.z - 2.5*maxf(0.,40.-site.z) - screen.distance_to(desired)*.26
			for anchor in anchors:
				score -= maxf(0.,134.-screen.distance_to(anchor*board.zoom))*3.
			for i in posts.size():
				var post := posts[i]
				var dist := screen.distance_to(Vector2(post.x,post.y))
				score -= maxf(0.,radius+34.-dist)*13.
				if dist<post.z-3.: score += 16. if served.has(i) else 130.
			if score > best:
				best = score
				result = screen
		anchors.append(result/board.zoom)
		for i in posts.size():
			var post := posts[i]
			if result.distance_to(Vector2(post.x,post.y))<post.z: served[i] = true


func _pose(sequence: String, now: float, duration := 0.0) -> void:
	body.sequence = sequence
	body.pose_at = now
	body.pose_duration = duration


func _phase(name_: String, now: float, duration: float) -> void:
	body.phase = name_
	phase_start = now
	deadline = now+duration


func advance(board, dt: float) -> void:
	var now: float = board.clock
	if body.hp<=0.0 or body.down_until > now: return
	if body.phase_level==0 and body.hp < body.hp_max*.5:
		body.phase_level = 1
		board.cue("boss", body.at, -1., .88)
		index = int(profile.get("phase_two_start",index))
	var delay := dt if body.get("stun_until",0.0)>now else minf(body.slow,dt)*.35
	deadline += delay
	phase_start += delay
	body.pose_at += delay
	if body.phase=="windup":
		# A short electric stun delays the original locked shot. A break or
		# Fever knockdown instead clears the plan and enters recovery.
		shot_plan.at = deadline
		body.locked = shot_plan
	match body.phase:
		"idle":
			var progress:=smoothstep(phase_start,deadline,now)
			body.at = start.lerp(anchors[station],progress)
			# A relocation only becomes airborne while it actually overlaps a
			# ground fixture. Tell and attack always start from a clear landing.
			var over:bool=not Solids.clear(board.level,body.at,body.radius,false)
			if over: body.hopping=true
			var air:bool=body.get("hopping",false) and progress>0. and progress<1.
			body.hop_height=sin(PI*progress)*body.radius*.92 if air else 0.
			body.flying=air and over
			if now >= deadline: _begin_cast(board)
		"windup":
			var charge_at: float = phase_start+spec.get("charge_after",body.windup*.32)
			if now >= deadline:
				_release(board)
			elif now >= charge_at and body.sequence != spec.animations.charge:
				_pose(spec.animations.charge,now)
		"active":
			if volley < int(spec.get("volleys",1)) and now>=phase_start+volley*float(spec.get("volley_interval",.3)):
				_fire(board)
			if now >= deadline:
				_phase("recovery",now,spec.recovery)
				_pose(spec.animations.recovery,now,spec.recovery)
		"recovery":
			if now >= deadline:
				start = body.at
				station = (station+1)%anchors.size()
				body.hopping = not Solids.segment_clear(board.level,start,anchors[station],body.radius,false)
				var rest := float(spec.get("rest",.45))
				var recovery := float(spec.get("recovery",.3))
				_phase("idle",now,rest+(recovery+rest)*(BOSS_ACTION_GAP_MULTIPLIER-1.0))
				_pose(profile.get("phase_two_neutral","neutral") if body.phase_level else "neutral",now)


func _begin_cast(board) -> void:
	var end: int = profile.get("phase_two_start",profile.actions.size()) if body.phase_level==0 else profile.actions.size()
	if index >= end:
		index = int(profile.get("loop_start",0))
		if body.phase_level: index = int(profile.get("phase_two_start",index))
	spec = profile.actions[index]
	index += 1
	body.action = spec.id
	body.action_label = spec.label
	body.attack = float(spec.get("damage",0.0))
	body.move = {"meteor":"mine","storm":"mine","rotating_beam":"beam","missiles":"fan"}.get(spec.shape,spec.shape)
	_window()
	_phase("windup",board.clock,body.windup)
	_pose(spec.animations.ready,board.clock,spec.get("charge_after",body.windup*.32))
	var target: Dictionary = board._enemy_target(body)
	if target.is_empty(): target = {"point":board.level.paddle_center}
	body.locked = EnemyOffense.plan(body,target,board.clock,board.world_bounds)
	_pattern(board)
	shot_plan = body.locked
	board.cue("charge", body.at)


# Host WorldEnemyCatalog.prepare_breakable_move and EnemyActionRunner's
# half-health timing. Only explicitly breakable actions expose sights.
func _window() -> void:
	var pressure := int(spec.get("break_hits",0))
	var tell := float(spec.tell)
	var points := 0
	if pressure > 0:
		var seconds := 2.0
		points = 1
		if pressure>=10 or body.attack>=28:
			seconds = 8.0
			points = 3
		elif pressure>=8 or body.attack>=24:
			seconds = 6.0
			points = 3
		elif pressure>=5 or body.attack>=17 or spec.shape in ["heal","shield","gravity"]:
			seconds = 4.0
			points = 2
		tell = clampf(spec.get("weakpoint_seconds",maxf(tell,seconds)),2.0,8.0)
		points = clampi(spec.get("weakpoint_count",points),1,3)
	if body.phase_level: tell = maxf(.75,tell*.85)
	body.windup = clampf(tell,2.0,8.0) if points>0 else tell
	body.break_hits = points
	body.break_left = points
	body.marks.clear()
	for i in points:
		var offset := Vector2.DOWN.rotated((i-(points-1)*.5)*.99)*float(body.radius)
		body.marks.append({"offset":offset,"broken_at":-1.0})


# Translate authored positions relative to the locked squad. This board has
# six actual world scales and no fixed central player like the host arena.
func _pattern(board) -> void:
	var lock: Dictionary = body.locked
	var points: Array[Vector2] = []
	var at: Vector2 = body.at
	var field: Rect2 = board.world_bounds.grow(-14.0/board.zoom)
	if spec.has("target_points") or spec.has("impact_offsets"):
		var offsets: Array = spec.get("target_points",spec.get("impact_offsets",[]))
		var middle := Vector2.ZERO
		for p in offsets: middle += Vector2(p[0],p[1])/offsets.size()
		for p in offsets:
			var to: Vector2 = lock.point+(Vector2(p[0],p[1])-middle)/board.zoom
			points.append(to.clamp(field.position,field.end))
		lock.radius = clampf(spec.get("radius",lock.radius),33.0,95.0)/board.zoom
	elif spec.shape in ["fan","missiles","radial","ring"]:
		var radial: bool = spec.shape in ["radial","ring"]
		var count := int(spec.get("shot_count",8 if radial else 3))
		var step: float = TAU/count if radial else spec.get("shot_spread",.25)
		for i in count:
			points.append(_edge(field,at,lock.dir.rotated((i-(count-1)*.5)*step)))
	elif spec.shape=="orbit":
		for i in int(spec.orbit_count): points.append(lock.point)
	elif body.move=="beam":
		var offset: Array = spec.get("origin_offset",[0,0])
		lock.origin = at+Vector2(offset[0],offset[1])/board.zoom
		var dir: Vector2 = Vector2.DOWN if spec.get("beam_direction")=="down" else lock.dir
		for angle in spec.get("beam_angles",[0]):
			for sweep in ([-1,0,1] if spec.shape=="rotating_beam" else [0]):
				points.append(_edge(field,lock.origin,dir.rotated(angle+sweep*spec.get("scan_angle",.37))))
		lock.point = points[points.size()/2]
		lock.point = lock.point.clamp(board.world_bounds.position,board.world_bounds.end)
	if not points.is_empty(): lock.points = points


# End straight projectiles where they meet the field edge. Clamping X and Y
# separately would point every ray in a fan toward the same corner.
static func _edge(field: Rect2, origin: Vector2, axis: Vector2) -> Vector2:
	var end := field.size.length()
	for i in 2:
		if is_zero_approx(axis[i]): continue
		var limit := field.end[i] if axis[i]>0 else field.position[i]
		end = minf(end,(limit-origin[i])/axis[i])
	return origin+end*axis


func _release(board) -> void:
	board.cue("guard" if spec.shape == "shield" else "blast", body.at)
	_phase("active",board.clock,spec.duration)
	_pose(spec.animations.active,board.clock,spec.duration)
	body.break_left = 0
	body.locked = {}
	volley = 0
	if spec.shape=="shield": body.guard_until = deadline+spec.recovery
	if spec.has("summon_count"): _summon(board)
	_fire(board)


func _fire(board) -> void:
	if body.attack>0.0:
		body.fires += 1
		var emitter := body.duplicate()
		emitter.attack*=float(body.get("_relic_atk",1.))
		emitter.at = shot_plan.get("origin",body.at)
		if volley>0 and spec.has("volley_turn"):
			var field: Rect2 = board.world_bounds.grow(-14.0/board.zoom)
			for i in shot_plan.points.size():
				var dir: Vector2 = emitter.at.direction_to(shot_plan.points[i])
				shot_plan.points[i] = _edge(field,emitter.at,dir.rotated(spec.volley_turn))
		var first: int = board.enemy_offense.shots.size()
		board.enemy_offense.fire(board,emitter,shot_plan)
		for i in range(first,board.enemy_offense.shots.size()):
			var shot: EnemyOffense.Shot = board.enemy_offense.shots[i]
			var n := i-first
			if spec.shape=="orbit":
				shot.bend = Vector2.RIGHT.rotated(TAU*n/spec.orbit_count)*spec.orbit_radius/board.zoom
			elif spec.shape=="rotating_beam":
				shot.start = board.clock+(n%3)*spec.duration*.33
			elif spec.has("impact_interval"):
				shot.start = board.clock+n*spec.impact_interval
	volley += 1


# Advance, never duplicate, the next scheduled reinforcements. A second
# summon sharing the same gate keeps a gap behind the first.
func _summon(board) -> void:
	var ready: float = board.clock+.4
	for i in int(spec.summon_count):
		var cursor: int = board.queue_cursor+i
		if cursor>=board.waves.size(): break
		var entry: Dictionary = board.waves[cursor]
		var gate: Vector2 = board.level.gates[entry.gate]
		for foe in board.foes:
			if foe.get("gate",-1)!=entry.gate or foe.hp<=0: continue
			ready = maxf(ready,board.clock+(foe.radius+32.-gate.distance_to(foe.at))/75.)
		entry.time = minf(entry.time,ready)
		ready = entry.time+1.4


func hit(now: float, axis: Vector2, tag: String, knocked_down: bool) -> bool:
	if body.get("hopping",false) and body.phase=="idle" and (body.hp<=0. or knocked_down):
		body.at=anchors[station] if now>(phase_start+deadline)*.5 else start
		body.hop_height=0.
		body.flying=false
	if body.hp<=0.0:
		body.locked = {}
		body.phase = "dead"
		body.break_left = 0
		_pose("dead",now,Actor.Impact.FADE_TIME)
		return false
	if not knocked_down:
		if body.phase!="windup" or body.break_left<=0: return false
		for strike in mini(body.break_left,2 if tag=="合击" else 1):
			var selected := {}
			var best := -INF
			for mark in body.marks:
				if mark.broken_at>=0.0: continue
				var score := -axis.dot(mark.offset)
				if score>best:
					best = score
					selected = mark
			selected.broken_at = now
			body.break_left -= 1
		if body.break_left>0: return false
		body.down_until = now+INTERRUPTED_RECOVERY
	body.locked = {}
	body.break_left = 0
	body.guard_until = 0.0
	shot_plan = {}
	_phase("recovery",now,body.down_until-now)
	_pose("stun",now)
	return true
