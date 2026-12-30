extends RefCounted
## World-space swept circles against capsule-shaped banks, structures and posts.
## A zero-length axis is a circular body. Ground navigation shares these tests.

const SKIN := .045
const RESTITUTION := .94
const MAX_CONTACTS := 6

static func _nearest(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	return a if a == b else Geometry2D.get_closest_point_to_segment(p,a,b)

static func clear(level: Dictionary, p: Vector2, radius: float, for_foe := true) -> bool:
	for body: Dictionary in level.get("solids",[]):
		if body.get("disabled",false) or (not for_foe and body.get("foes_only",false)): continue
		var r: float = radius + body.radius
		if p.distance_squared_to(_nearest(p,body.a,body.b)) < r*r: return false
	return true

static func segment_clear(level: Dictionary, a: Vector2, b: Vector2, radius: float, for_foe := true) -> bool:
	if a == b: return clear(level,a,radius,for_foe)
	for body: Dictionary in level.get("solids",[]):
		if body.get("disabled",false) or (not for_foe and body.get("foes_only",false)): continue
		var r: float = radius + body.radius
		var c: Vector2 = body.a
		var d: Vector2 = body.b
		if c == d:
			if c.distance_squared_to(_nearest(c,a,b)) < r*r: return false
		else:
			var pair := Geometry2D.get_closest_points_between_segments(a,b,c,d)
			if pair[0].distance_squared_to(pair[1]) < r*r: return false
	return true

# Positive distance to the near intersection with a round end, along a unit ray.
static func _cap(offset: Vector2, ray: Vector2, r: float) -> float:
	var toward := -offset.dot(ray)
	if toward <= 0.: return INF
	var lateral := offset.cross(ray)
	var reach := r*r-lateral*lateral
	if reach <= 0.: return INF
	return maxf(0.,toward-sqrt(reach))

static func _first(bodies: Array, p: Vector2, move: Vector2, radius: float) -> Dictionary:
	var length := move.length()
	var ray := move.normalized()
	var lo := p.min(p+move)
	var hi := p.max(p+move)
	var best := INF
	var hit := {}
	for body: Dictionary in bodies:
		if body.get("disabled",false) or body.get("foes_only",false): continue
		var a: Vector2 = body.a
		var b: Vector2 = body.b
		var r: float = radius + body.radius
		if hi.x < minf(a.x,b.x)-r or lo.x > maxf(a.x,b.x)+r: continue
		if hi.y < minf(a.y,b.y)-r or lo.y > maxf(a.y,b.y)+r: continue
		var offset := p-_nearest(p,a,b)
		var gap := offset.length()
		if gap < r:
			# E.g. a gate closed or a team just disembarked from an overpass.
			var normal := offset.normalized()
			if gap < .0001:
				normal = (b-a).orthogonal().normalized() if a != b else -ray
				if normal.dot(ray) > 0.: normal = -normal
				if normal == Vector2.ZERO: normal = Vector2.UP
			return {"id":body.id,"surface":body,"normal":normal,"depth":r-gap,"distance":0.}
		if length < .0001: continue
		var t := _cap(p-a,ray,r)
		if a != b:
			t = minf(t,_cap(p-b,ray,r))
			var axis := b-a
			var n := axis.orthogonal().normalized()
			if n.dot(ray)>0.: n = -n
			var v := n.dot(ray)
			if v < -.000001:
				var side := (r-(p-a).dot(n))/v
				if side >= 0. and side <= length:
					var projection := (p+ray*side-a).dot(axis)
					if projection >= 0. and projection <= axis.length_squared():
						t = minf(t,side)
		if t > length or t >= best: continue
		var point := p+ray*t
		var normal := (point-_nearest(point,a,b)).normalized()
		if normal.dot(ray) >= 0.: continue
		best = t
		hit = {"id":body.id,"surface":body,"normal":normal,"depth":0.,"distance":t}
	return hit

# Active banks and the painted side props use the same sweep as other solids.
static func _inside(level: Dictionary, p: Vector2, radius: float, lip: float) -> bool:
	if level.has("rim"):
		var rim: PackedVector2Array = level.rim
		if not Geometry2D.is_point_in_polygon(p,rim): return false
		for i in range(1,rim.size()):
			if p.distance_squared_to(_nearest(p,rim[i-1],rim[i])) < (radius+lip)*(radius+lip)-.01:
				return false
	return true

# Last resort for an invalid spawn in touching solids. Search locally for the
# nearest exposed point rather than alternating between two blocked normals.
static func _free_side(level: Dictionary, p: Vector2, n: Vector2, depth: float, r: float, lip: float) -> Vector2:
	for k in 10:
		var distance := depth+SKIN+k*r*.35
		for j in 24:
			var turn := ((j+1)/2)*(1 if j%2==1 else -1)
			var point := p+n.rotated(turn*TAU/24.)*distance
			if clear(level,point,r,false) and _inside(level,point,r,lip): return point
	return p

# A perfectly vertical rebound can land on the very same flat pixel for
# dozens of seconds. On the second such landing, use the downhill normal of
# the post's bevel. Preserve speed, leave the contact and swept path intact.
static func _roll_off_post(board,team: Dictionary,hit: Dictionary,p: Vector2,n: Vector2) -> void:
	if hit.surface.get("kind","")!="post" or n.y>-.99999 or not (board is Object): return
	var prev:Dictionary=team.get("post_landing",{})
	var now:float=board.clock
	var z:float=board.zoom
	team.post_landing={"id":hit.id,"t":now,"x":p.x}
	if prev.is_empty() or prev.id!=hit.id or now-prev.t<.05 or now-prev.t>2.2: return
	if absf(p.x-prev.x)*z>2. or absf(team.vel.x)*z>4. or team.vel.y*z> -44.: return
	var mid:Vector2=(hit.surface.a+hit.surface.b)*.5
	var edge:=1. if p.x>=mid.x else -1.
	var tilt:=atan2(1.,maxf(9.,hit.surface.a.distance_to(hit.surface.b)*z))
	team.vel=team.vel.rotated(edge*tilt)
	team.erase("post_landing")

# Do not let gravity settle a team forever on an exactly level shelf. A small
# tangential roll is allowed only after repeated low-speed contacts in place.
# Its direction comes solely from the contact, never a route or an enemy.
static func _release_perch(board, team: Dictionary, p: Vector2, n: Vector2) -> void:
	var now: float = board.clock
	if team.vel.length_squared() > 90.*90.:
		team.erase("perch")
		return
	var perch: Dictionary = team.get("perch",{})
	if perch.is_empty() or now-perch.last>.19 or p.distance_squared_to(perch.at)>144.:
		team.perch = {"since":now,"last":now,"at":p}
		return
	perch.last = now
	if now-perch.since < .65: return
	var tangent := n.orthogonal()
	if tangent.dot(team.vel)<0.: tangent = -tangent
	for direction in [tangent,-tangent]:
		var next: Vector2 = p+direction*9.
		if not clear(board.level,next,board.Radius,false): continue
		if not _inside(board.level,next,board.Radius,board.RailRadius): continue
		team.vel += direction*108.
		break
	team.erase("perch")

# A short rolling impulse cannot lift a resting ball over a bridge post.
# Only the real table applies a relief bounce, and only after a group of
# contacts stayed inside the same shallow pocket for more than a second.
# No destination, route or change to position is involved.
static func _clear_pocket(board, team: Dictionary, p: Vector2, n: Vector2) -> void:
	if not (board is Object and board.has_method("_reset_formation")): return
	var now: float = board.clock
	var z: float = board.zoom
	if n.y>-.08 or team.get("pocket_lock",-1.)>now: return
	var watch: Dictionary = team.get("pocket",{})
	if watch.is_empty() or now-watch.touched>.64 or absf(watch.p.y-p.y)*z>58. or absf(watch.p.x-p.x)*z>122.:
		team.pocket={"touched":now,"since":now,"p":p,"count":1}
		return
	watch.touched=now
	watch.count+=1
	if watch.count<6 or now-watch.since<1.22 or team.vel.length()*z>475.: return
	var step:=int(team.get("nudges",0))%4
	var side:=signf(board.level.paddle_center.x-p.x)
	if is_zero_approx(side): side=1.
	if absf(board.level.paddle_center.x-p.x)*z<197. and step%2==1: side=-side
	var g:float=board.Blades.GRAVITY*board.HostScale*z
	var up:=sqrt(2.*g*(129.+step*14.))
	var across:float=[134.,185.,98.,241.][step]*g/(2.*up)
	var impulse:=Vector2(across*side,-up)/z
	if impulse.dot(n)<=0.: impulse=impulse.slide(n)+n*135.
	team.vel=impulse
	team.nudges=step+1
	team.pocket_lock=now+.81
	team.erase("pocket")
	team.erase("perch")
	board._fx("ring",p-n*board.Radius,p,Color("#fff4b4"),30./z,.22)

static func resolve(board, team: Dictionary, origin: Vector2) -> void:
	if team.get("highland",false) or not team.get("ride",{}).is_empty(): return
	var level: Dictionary = board.level
	var bodies: Array = level.get("solids",[])
	if bodies.is_empty(): return
	var r: float = board.Radius
	var p := origin
	var motion: Vector2 = team.at-origin
	for contact in MAX_CONTACTS:
		var hit := _first(bodies,p,motion,r)
		if hit.is_empty():
			if contact == 0: return
			if _inside(level,p+motion,r,board.RailRadius): p += motion
			break
		var n: Vector2 = hit.normal
		var travel: Vector2 = motion.normalized()*hit.distance
		p += travel
		motion -= travel
		var next: Vector2 = p+n*(hit.depth+SKIN)
		if not _inside(level,next,r,board.RailRadius) or (hit.depth>0. and not clear(level,next,r,false)):
			# An ordinary impact can stop at tangency in a tight corner.
			# Only an already overlapping start needs to be pushed out.
			next = p if hit.depth==0. else _free_side(level,p,n,hit.depth,r,board.RailRadius)
			if hit.depth>0. and next!=p: n = p.direction_to(next)
		p = next
		if motion.dot(n)<0.: motion -= n*motion.dot(n)*(1.+RESTITUTION)
		var inward: float = team.vel.dot(n)
		if inward < 0.:
			if board is Object and board.has_method("cue") and inward * board.zoom < -125. and hit.surface.get("contact",hit.id) != "bell":
				var kind := "post" if str(hit.id).begins_with("post_") else "wall"
				board.cue(kind, p, clampf(-inward * board.zoom * .01 - 6., -5., 2.))
			team.solid_hit = hit.surface.get("contact",hit.id)
			team.solid_when = board.clock
			team.solid_normal = n
			team.solid_point = p
			team.solid_incoming = team.vel
			team.vel -= n*inward*(1.+RESTITUTION)
			if hit.surface.has("reaction") and board is Object and board.has_method("play_bumper") and team.has("relay_ready"):
				preload("res://battle/field_hardware.gd").touch(board,team,hit.surface.reaction,p,n)
			_roll_off_post(board,team,hit,p,n)
			_release_perch(board,team,p,n)
			_clear_pocket(board,team,p,n)
		if team.has("ground_run"):
			team.erase("ground_run")
			team.road_lock = board.clock+.15
		if motion.length_squared()<.000001: break
	team.at = p
