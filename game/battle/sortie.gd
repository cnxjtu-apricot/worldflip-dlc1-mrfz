extends RefCounted
## A free-moving enemy commits to one relay only when the warning starts.
const WARNING := preload("res://ui/marks/breach.png")
const LIGHT := preload("res://assets/beacon/native/starting_effect_e.png")
const Sprites := preload("res://battle/field_sprites.gd")
const TELL := 1.45
const Space := preload("res://battle/sortie_space.gd")
const Solids := preload("res://battle/ground_solids.gd")

static func spawn(board, f: Dictionary, entry: Dictionary) -> void:
	var gate: int = int(entry.get("gate",0))%board.level.gates.size()
	var p: Vector2 = board.level.gates[gate]
	if not f.get("flying",false): p = Space.safe_point(board,p,f.radius)
	var center: Vector2 = board.level.frame*Vector2(180,183)
	var facing := p.direction_to(center).rotated(board.rng.randf_range(-.68,.68))
	var delay: float = {"heavy":10.8,"runner":6.9,"thrower":10.1}.get(f.kind,8.7)
	if board.encounter.get("variant")=="urgent": delay -= .8
	f.merge({"at":p,"gate":gate,"motion":"roam","heading":facing,"turn_at":board.clock+1.15,
		"warn_at":board.clock+delay+board.rng.randf_range(-.45,.45),"until":0.,
		"target_goal":Vector2.INF,"travel":0.,"rush_speed":0.},true)

static func _aim(board, f: Dictionary) -> void:
	# Each excursion picks another part of the arena; it never samples a road.
	var best := -INF
	var heading: Vector2 = f.heading
	for j in 5:
		var dest: Vector2 = board.level.frame*Vector2(board.rng.randf_range(49,311),board.rng.randf_range(64,366+board.level.edition*13))
		if not Geometry2D.is_point_in_polygon(dest,board.rim): continue
		var dir: Vector2 = f.at.direction_to(dest)
		var score: float = minf(180.,dest.distance_to(f.at)*board.zoom)+dir.dot(f.heading)*42.
		if score>best:
			heading = dir
			best = score
	f.heading = heading
	f.turn_at = board.clock+board.rng.randf_range(1.05,2.1)

static func _drift(board, f: Dictionary, dt: float) -> void:
	if board.clock>=f.turn_at: _aim(board,f)
	var z: float = board.zoom
	var dir: Vector2 = f.heading
	var repel := Vector2.ZERO
	for other in board.foes:
		if other==f or other.hp<=0 or other.get("is_boss",false): continue
		var gap: Vector2 = f.at-other.at
		var min_gap: float = (other.radius+f.radius)*1.38
		if gap.length_squared()<min_gap*min_gap:
			repel += gap.normalized()*(1.-gap.length()/min_gap)*1.8
	for goal: Vector2 in board.level.goals:
		var delta: Vector2 = f.at-goal
		if delta.length()*z<78.: repel += delta.normalized()*1.9
	var speed: float = float(f.speed)/sqrt(z)
	var p: Vector2 = f.at+(dir+repel).limit_length(1.3)*speed*dt
	var limit: float = board.level.paddle_center.y-150./z
	if p.y>limit:
		dir.y = -absf(dir.y)
		p.y = minf(p.y,maxf(f.at.y,limit))
	if not _free(board,f,p):
		# Glance off local geometry. Try either tangent before reversing;
		# never snap across an obstacle into an authored shot lane.
		var motion: Vector2 = p-f.at
		p = f.at
		for turn: float in [PI*.36,-PI*.36,PI*.59,-PI*.59,PI]:
			var trial: Vector2 = f.at+motion.rotated(turn)
			if trial.y <= limit and _free(board,f,trial):
				dir = motion.rotated(turn).normalized()
				p = trial
				break
		if p==f.at: f.turn_at = board.clock
	f.heading = dir
	f.at = p

static func _free(board, f: Dictionary, p: Vector2) -> bool:
	if f.get("flying",false): return Geometry2D.is_point_in_polygon(p,board.rim)
	return Space.segment(board,f.at,p,f.radius)

static func _warn(board, f: Dictionary) -> void:
	var choices: PackedVector2Array = board.level.goals.duplicate()
	if choices.size()==2 and f.at.distance_squared_to(choices[1])<f.at.distance_squared_to(choices[0]):
		choices.reverse()
	# Keep the previously announced relay on a replan when still reachable.
	if f.motion!="roam" and choices.find(f.target_goal)>0: choices.reverse()
	var route := PackedVector2Array()
	for goal: Vector2 in choices:
		route = PackedVector2Array([goal]) if f.get("flying",false) else Space.path(board,f.at,goal,f.radius)
		if not route.is_empty(): break
	if route.is_empty():
		# A closed gate can isolate an approach temporarily. Stay mobile,
		# and retry without ever substituting a line through the blocker.
		f.motion = "roam"
		f.warn_at = board.clock+.55
		f.turn_at = board.clock
		f.target_goal = Vector2.INF
		f.erase("approach")
		return
	f.target_goal = route[-1]
	f.approach = route
	f.motion = "warning"
	f.until = board.clock+TELL
	f.locked = {}
	f.heading = f.at.direction_to(route[0])
	var seconds: float = {"runner":1.45,"heavy":2.7}.get(f.kind,2.15)
	f.rush_speed = clampf(_remaining(f)/seconds,64./board.zoom,365./board.zoom)*float(f.get("_relic_speed",1.))

static func _remaining(f: Dictionary) -> float:
	if not f.has("approach"): return f.at.distance_to(f.target_goal)
	var p: Vector2 = f.at
	var length := 0.
	for q: Vector2 in f.approach:
		length += p.distance_to(q)
		p = q
	return length

static func predict(f: Dictionary, distance: float) -> Vector2:
	var p: Vector2 = f.at
	if not f.has("approach"): return p.move_toward(f.target_goal,distance)
	for q: Vector2 in f.approach:
		var span := p.distance_to(q)
		if distance<=span: return p.move_toward(q,distance)
		distance -= span
		p = q
	return p

static func reserved(board, solid: Dictionary) -> bool:
	# Ask before closing. Include the footprint of a wandering or halted
	# enemy and every segment that has already been shown in a tell.
	var shape := {"solids":[{"a":solid.a,"b":solid.b,"radius":solid.radius}]}
	for f: Dictionary in board.foes:
		if f.hp<=0. or f.get("flying",false) or f.get("is_boss",false): continue
		var p: Vector2 = f.at
		if not Solids.clear(shape,p,f.radius): return true
		if f.get("motion","roam")=="roam": continue
		for q: Vector2 in f.get("approach",[f.target_goal]):
			if not Solids.segment_clear(shape,p,q,f.radius): return true
			p = q
	return false

static func _rush(board, f: Dictionary, step: float) -> bool:
	var distance: float = f.rush_speed*step
	if not f.has("approach"): f.approach = PackedVector2Array([f.target_goal])
	while not f.approach.is_empty() and distance>0.:
		var target: Vector2 = f.approach[0]
		var next: Vector2 = f.at.move_toward(target,distance)
		if not _free(board,f,next):
			_warn(board,f)
			return false
		f.heading = f.at.direction_to(target)
		distance -= f.at.distance_to(next)
		f.at = next
		if next!=target: return false
		f.approach.remove_at(0)
	return f.approach.is_empty()

static func advance(board, f: Dictionary, dt: float) -> bool:
	if f.hp<=0 or f.get("is_boss",false): return false
	# Rewind skills can restore a point that was free before a gate moved.
	# Recover the nearest valid footprint, then telegraph a fresh approach.
	if not f.get("flying",false) and f.get("_walk_at",Vector2.INF)!=f.at:
		var safe := Space.safe_point(board,f.at,f.radius)
		if safe!=f.at:
			f.at = safe
			if f.motion!="roam": _warn(board,f)
		f._walk_at = f.at
	if f.get("down_until",0.)>board.clock or f.get("stun_until",0.)>board.clock or f.get("halt_until",0.)>board.clock:
		if f.motion=="warning": f.until += dt
		elif f.motion=="roam": f.warn_at += dt
		return false
	var before: Vector2 = f.at
	var slowed := minf(f.slow,dt)
	f.slow = maxf(0.,f.slow-dt)
	var step := (dt-.30*slowed)*(.75 if f.get("ice_until",0.)>board.clock else 1.)
	if board.program.enabled: step *= board.program.movement(f)
	step *= float(f.get("channel_speed",1.))
	if f.motion=="roam":
		if board.clock>=f.warn_at:
			_warn(board,f)
		elif f.locked.is_empty():
			_drift(board,f,step)
	elif f.motion=="warning":
		if board.clock>=f.until: f.motion = "rush"
	else:
		if _rush(board,f,step): return true
	f._walk_at = f.at
	f.travel += f.at.distance_to(before)
	return false

static func push(board, f: Dictionary, origin: Vector2, amount: float) -> void:
	if f.get("is_boss",false) or not f.has("motion"): return
	var dir := origin.direction_to(f.at)
	var candidate: Vector2 = f.at+dir*amount
	for i in 6:
		if candidate.y<board.level.paddle_center.y-98. and _free(board,f,candidate):
			f.at = candidate
			f._walk_at = f.at
			break
		candidate = candidate.lerp(f.at,.5)
	if f.motion=="roam": f.heading = dir
	elif f.has("approach") and not f.approach.is_empty() and not _free(board,f,f.approach[0]):
		_warn(board,f)

static func priority(f: Dictionary) -> float:
	if f.get("is_boss",false): return 520. # Rushers first, then the boss, then wandering enemies.
	if f.get("motion","")=="roam": return 10000.+f.warn_at*10.
	if not f.has("target_goal"): return 9000.
	return _remaining(f)/maxf(1.,f.rush_speed)*100.+(145. if f.motion=="warning" else 0.)

static func paint(board) -> void:
	var highlights := {}
	for f: Dictionary in board.foes:
		if f.hp<=0 or f.get("motion","roam")=="roam": continue
		var at: Vector2 = f.at
		var dir := at.direction_to(predict(f,2.))
		var z: float = board.zoom
		if not highlights.has(f.target_goal):
			highlights[f.target_goal] = true
			var size := Vector2.ONE*(78.+sin(board.clock*15.)*13.)/z
			board.draw_texture_rect_region(Sprites.HITS,Rect2(f.target_goal-size*.5,size),Sprites.CELLS[14],Color(1.,.50,.17,.94))
		if f.motion=="rush":
			var streak := Vector2.ONE*31./z
			for i in range(1,4):
				board.draw_texture_rect(LIGHT,Rect2(at-dir*i*13./z-streak*.5,streak),false,Color(1.,.39,.1,.62-.15*i))
			continue
		var points := PackedVector2Array([at])
		points.append_array(f.get("approach",PackedVector2Array([f.target_goal])))
		board.draw_polyline(points,Color(1.,.42,.15,.42),2./z,true)
		var size := Vector2(27.,46.)*(1.+.08*sin(board.clock*18.))/z
		var origin := at-Vector2(size.x*.5,f.radius+size.y+8./z)
		if origin.y*z<113.: origin = at+Vector2(f.radius,-size.y*.5)
		board.draw_texture_rect(WARNING,Rect2(origin,size),false)
