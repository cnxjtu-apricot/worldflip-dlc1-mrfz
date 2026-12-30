extends RefCounted
## Reserve playable floor in the 720-wide painting after the bridge, posts,
## area switches and Fever sockets have all been seated. Only geometry is
## cached. Every run gets its own cut, thaw, warning and cooldown state.
const STEP := 12
const COLS := 61
const ROWS := 48
const TOP := 192
const RIFT := 7
const CITY := 9
const TARGET := [
	Vector2(166,66),Vector2(142,106),Vector2(166,72),Vector2(102,78),
	Vector2(180,60),Vector2(114,100),Vector2(138,96),Vector2(78,80),
	Vector2(152,62),Vector2(112,92)]
static var plans := {}


static func _reserve(space: PackedFloat32Array, at: Vector2, radius: float) -> void:
	var reach := radius+61.
	var left := maxi(0,ceili((at.x-reach)/STEP))
	var right := mini(COLS,1+floori((at.x+reach)/STEP))
	var top := maxi(0,ceili((at.y-TOP-reach)/STEP))
	var bottom := mini(ROWS,1+floori((at.y-TOP+reach)/STEP))
	for j in range(top,bottom):
		var y := TOP+STEP*j-at.y
		var index := j*COLS+left
		for i in range(left,right):
			var x := i*STEP-at.x
			space[index] = minf(space[index],sqrt(x*x+y*y)-radius)
			index += 1


static func _segment(space: PackedFloat32Array, a: Vector2, b: Vector2, radius: float) -> void:
	var steps := maxi(1,ceili(a.distance_to(b)/13.))
	for i in steps: _reserve(space,a.lerp(b,float(i)/steps),radius)


static func _floor(level: Dictionary) -> PackedFloat32Array:
	var space := PackedFloat32Array()
	space.resize(COLS*ROWS)
	space.fill(60.)
	var z: float = level.zoom
	for item in level.hardware+level.banks:
		var a: Vector2 = item.a*z
		var b: Vector2 = item.b*z
		var pad: float = item.radius*z*1.20+6.
		if a!=b: _segment(space,a,b,pad)
		_reserve(space,b,pad)
	for p in level.gates: _reserve(space,p*z-Vector2(0,9),44.)
	for p in level.goals: _reserve(space,p*z-Vector2(0,14),50.)
	for p in level.rallies: _reserve(space,p*z,24.)
	for p in level.ports: _reserve(space,p,clampf(z*34.,23.,44.)+5.)
	for i in range(1,level.rim.size()):
		_segment(space,level.rim[i-1]*z,level.rim[i]*z,10.)
	for p in level.posts: _reserve(space,p*z,40.*z)
	for rail: Dictionary in level.skies:
		var length: float = rail.length*z
		for s in range(0,ceili(length),12):
			_reserve(space,rail.curve.sample_baked(s/z)*z,31.)
		_reserve(space,rail.entry*z,47.)
		_reserve(space,rail.exit*z,35.)
		# Keep the manual opening shot and the whole funnel clear.
		_segment(space,(level.paddle_center+Vector2(-59,-97))*z,rail.entry*z,24.)
	return space


# The horizontal centre line and the two rounded ends are the same capsule
# that the game will test. No surface is squeezed onto the deck or a socket
# just to reach its nominal width.
static func _place(level: Dictionary, space: PackedFloat32Array, id: int, goal: Vector2, avoid: Vector2) -> Dictionary:
	var wanted: Vector2 = TARGET[id]
	var best := -INF
	var pick := {}
	var max_arm := maxi(0,roundi((wanted.x-wanted.y)/(2*STEP)))
	for j in range(5,ROWS-1):
		var y := TOP+STEP*j
		for i in range(8,COLS-8):
			var p := Vector2(i*STEP,y)
			if avoid!=Vector2.INF and p.distance_to(avoid)<220.: continue
			var index := j*COLS+i
			var radius := minf(space[index]-2.,wanted.y*.5)
			if radius<18.: continue
			var center_cost := p.distance_to(goal)*(.14 if id==CITY else .10)
			if wanted.x*.52+radius*1.45-center_cost<=best: continue
			var at: Vector2 = p/level.zoom
			if not Geometry2D.is_point_in_polygon(at,level.rim): continue
			for half in max_arm+1:
				if half>0:
					radius = minf(radius,minf(space[index-half],space[index+half])-2.)
				if radius<18.: break
				var width := 2.*(radius+half*STEP)
				var score := minf(width,wanted.x)*.52+radius*1.45-center_cost
				if score>best:
					best = score
					pick = {"id":id,"at":p,"size":Vector2(width,2.*radius),"arm":Vector2(half*STEP,0)}
	return pick


# The tower is scenery on an existing bank. Its warning and actual contact
# use a different, fixed patch of clear floor, never the tower silhouette.
static func _tower(level: Dictionary, target: Vector2) -> Vector2:
	var z: float = level.zoom
	var best := -INF
	var location := Vector2.ZERO
	for x in [36.,684.]:
		for y in range(248,695,18):
			if x>360. and absf(y-498.)<70.: continue
			var p := Vector2(x,y)
			var room := 85.
			for item in level.hardware+level.banks:
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(p,item.a*z,item.b*z) if item.a!=item.b else item.a*z
				room = minf(room,q.distance_to(p)-item.radius*z)
			for gate in level.gates+level.goals: room = minf(room,p.distance_to(gate*z)-42.)
			for rail in level.skies:
				room = minf(room,rail.curve.get_closest_point(p/z).distance_to(p/z)*z-26.)
			for post in level.posts: room = minf(room,p.distance_to(post*z)-40.*z)
			var value := room*1.5-p.distance_to(target-Vector2(0,145))*.12
			if value>best:
				best = value
				location = p
	return location


static func fit(level: Dictionary, id: int) -> void:
	var key := "%s/%d"%[level.world,level.edition]
	if not plans.has(key):
		var space := _floor(level)
		var goal := Vector2(360,511)
		if id==RIFT: goal = Vector2(280,353)
		var first := _place(level,space,id,goal,Vector2.INF)
		var sites: Array[Dictionary] = [first]
		if id==RIFT:
			var second := _place(level,space,id,Vector2(460,643),first.at)
			sites.append(second)
			for site in sites:
				# Clear at least one ball's radius beyond the emergence point.
				var outward := Vector2(site.at).direction_to(Vector2(360,510))
				var best := -INF
				for k in 16:
					var axis := outward.rotated(TAU*k/16.)
					var p: Vector2 = site.at+axis*38.
					var row := clampi(roundi((p.y-TOP)/STEP),0,ROWS-1)
					var room := space[row*COLS+roundi(p.x/STEP)]
					var score := minf(32.,room)+axis.dot(outward)*5.
					if score>best:
						best = score
						site.outward = axis
		elif id==CITY:
			first.tower = _tower(level,first.at)
		plans[key] = sites
	level.terrain = plans[key].duplicate(true)
