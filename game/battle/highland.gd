extends RefCounted
## Platforms are fixed world points. A ramp is a separate path for ground
## teams and never changes an operator's position or facing.
const PostRange := preload("res://battle/post_range.gd")
const Biome := preload("res://battle/biome.gd")
const Sprites := preload("res://battle/field_sprites.gd")
const DIRECTIONS := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const NAMES := ["朝上","朝右","朝下","朝左"]
# Centres of the four cyan inlays in each cropped painting. At the far
# camera the glass is under two pixels across, so retain the light it casts.
const Inlay := preload("res://battle/field_art.gd")
const LAMPS := [
	[Vector2(0.154,0.102),Vector2(0.870,0.102),Vector2(0.127,0.655),Vector2(0.893,0.655)],
	[Vector2(0.136,0.082),Vector2(0.873,0.082),Vector2(0.120,0.653),Vector2(0.889,0.653)],
	[Vector2(0.123,0.088),Vector2(0.877,0.088),Vector2(0.114,0.656),Vector2(0.892,0.656)],
	[Vector2(0.144,0.166),Vector2(0.850,0.166),Vector2(0.114,0.676),Vector2(0.883,0.676)],
	[Vector2(0.140,0.130),Vector2(0.857,0.130),Vector2(0.119,0.655),Vector2(0.869,0.655)],
	[Vector2(0.149,0.136),Vector2(0.845,0.136),Vector2(0.134,0.657),Vector2(0.857,0.657)],
	[Vector2(0.139,0.133),Vector2(0.864,0.133),Vector2(0.121,0.660),Vector2(0.879,0.660)],
	[Vector2(0.143,0.114),Vector2(0.878,0.114),Vector2(0.119,0.650),Vector2(0.893,0.650)],
	[Vector2(0.126,0.109),Vector2(0.871,0.109),Vector2(0.099,0.704),Vector2(0.901,0.704)],
	[Vector2(0.137,0.113),Vector2(0.863,0.113),Vector2(0.120,0.693),Vector2(0.874,0.693)]]
static func draw(canvas: CanvasItem, level: Dictionary) -> void:
	if not level.has("posts"): return
	# Keep all four corner lamps legible at the farthest camera distance.
	var footprint := Vector2(55.,41.)*maxf(1.,.68/level.zoom)
	var art := preload("res://battle/return_parts.gd").piece(Biome.landmark(level.site),footprint.x*level.zoom,footprint.y*level.zoom)
	for at: Vector2 in level.posts:
		var box:=Rect2(at-footprint*.5,footprint)
		canvas.draw_texture_rect(art,Rect2(box.position+Vector2(1.,4.)*footprint.y/41.,footprint),false,Color("#231d22c7"))
		canvas.draw_texture_rect(art,box,false)
		for uv:Vector2 in LAMPS[level.site]:
			var light:=box.position+uv*box.size
			var size:Vector2=Vector2.ONE*maxf(7.8,9.1*level.zoom)/level.zoom
			Inlay._lit(canvas,light,size,Color(.05,.93,1.,.56))
			Inlay._lit(canvas,light,size*.52,Color(.81,1.,1.,.96))


static func vacant(board, id: int) -> bool:
	if id<0 or id>=board.level.get("posts",[]).size(): return false
	if board is Node and "program" in board and board.program.enabled:
		for obj: Dictionary in board.program.devices:
			if obj.get("berth",-1)==id and obj.get("hp",1.)>0. and obj.until>board.clock: return false
	for t in board.teams:
		if t.highland and not t.members.is_empty() and t.post_id==id: return false
	return true


static func locate(board, screen: Vector2) -> int:
	var best := -1
	var distance := 35.
	for i in board.level.get("posts",[]).size():
		var center: Vector2 = board.level.posts[i]*board.zoom
		var d := center.distance_to(screen)
		if d>=distance: continue
		distance = d
		best = i
	return best


static func suggest(board, op: Dictionary, id: int = -1, reserved: Array=[]) -> Dictionary:
	var selection := {}
	var best := -INF
	var probe := op.duplicate()
	# Hostiles roam before committing to a goal. Score actual positions,
	# entrances, objectives and the open floor instead of a nominal lane.
	var unguarded := {}
	if board.level.gates.size()>=3 and board.boss.is_empty() and op.get("attack_module")!="heal":
		for goal in board.level.goals:
			unguarded[goal] = true
			for deployed in board.teams:
				if not deployed.highland or deployed.members.is_empty(): continue
				var ranged: Dictionary = deployed.members[0]
				if ranged.attack_module!="heal" and PostRange.contains(board,ranged,deployed.at,goal):
					unguarded.erase(goal)
					break
	var floor_points := PackedVector2Array()
	# The first sortie fans towards the centre before it starts roaming.
	# Covering the mouth alone stops helping as soon as it leaves the gate.
	var entry_points := PackedVector2Array()
	if board.boss.is_empty() and op.get("attack_module")!="heal":
		var middle: Vector2 = board.level.frame*Vector2(180,183)
		for gate: Vector2 in board.level.gates:
			entry_points.append(gate.move_toward(middle,80./board.zoom))
	for x in range(60,321,60):
		for y in range(75,366,55):
			var point: Vector2 = board.level.frame*Vector2(x,y)
			if Geometry2D.is_point_in_polygon(point,board.rim): floor_points.append(point)
	# Evaluate the approach to each nearest objective, not just the exact pixel
	# where the foe disappears. Widely spaced perches can cover a rush even
	# if the final cell is out of reach. Prefer gaps in existing coverage.
	# The first sentry has time to intercept the opening pack. Weight the
	# actual upcoming mouths by their spawn schedule and approximate the
	# first leg of free motion without sampling or changing the combat RNG.
	var opening:=PackedVector2Array()
	if board.boss.is_empty() and op.get("attack_module")!="heal" and board.clock<6.:
		var first: bool=not board.teams.any(func(team):return team.highland and not team.members.is_empty() and team.members[0].attack_module!="heal")
		if first:
			var middle: Vector2=board.level.frame*Vector2(180,183)
			for wave: Dictionary in board.waves:
				var wait: float=wave.time-board.clock
				if wait>5.25: break
				if wait<-.45: continue
				var mouth: Vector2=board.level.gates[int(wave.gate)%board.level.gates.size()]
				var forward:=mouth.direction_to(middle)
				opening.append(mouth)
				for tilt in [-.42,0.,.42]:
					opening.append(mouth+forward.rotated(tilt)*78./board.zoom)
	var approaches:=PackedVector2Array()
	if op.get("attack_module")!="heal" and board.boss.is_empty():
		for origin: Vector2 in floor_points:
			var near: Vector2=origin
			var best_gap:=INF
			for goal: Vector2 in board.level.goals:
				var gap:=origin.distance_squared_to(goal)
				if gap<best_gap:
					near=goal
					best_gap=gap
			for weight in [.48,.72,.87]:
				var spot:=origin.lerp(near,weight)
				var seen:=false
				for t in board.teams:
					if not t.highland or t.members.is_empty() or t.members[0].attack_module=="heal": continue
					if PostRange.contains(board,t.members[0],t.at,spot):
						seen=true
						break
				if not seen: approaches.append(spot)
	for i in board.level.get("posts",[]).size():
		if (id!=-1 and i!=id) or i in reserved or not vacant(board,i): continue
		var at: Vector2 = board.level.posts[i]
		for facing: Vector2 in DIRECTIONS:
			probe.facing = facing
			var score := 0.
			for point in floor_points:
				if PostRange.contains(board,probe,at,point): score += 1.
			for point in opening:
				if PostRange.contains(board,probe,at,point): score+=1.35
			for spot in approaches:
				if PostRange.contains(board,probe,at,spot): score+=.77 if opening.is_empty() else .12
			for goal: Vector2 in board.level.goals:
				if PostRange.contains(board,probe,at,goal):
					score += 14. if unguarded.has(goal) and opening.is_empty() else 3.
			if op.get("attack_module")=="heal":
				for ally in board.teams:
					if not ally.members.is_empty() and PostRange.contains(board,probe,at,ally.at):
						score += 15.
			else:
				for entrance: Vector2 in board.level.gates:
					if PostRange.contains(board,probe,at,entrance): score += 4. if board.boss.is_empty() else 2.
				for entry: Vector2 in entry_points:
					if PostRange.contains(board,probe,at,entry): score += 5.
				for foe in board.foes:
					if foe.hp<=0.: continue
					var boss: bool = foe.get("is_boss",false)
					if PostRange.contains(board,probe,at,foe.at,foe.radius if boss else 0.):
						score += 32. if boss else 3.
				if board.boss_controller and not board.boss.is_empty():
					for anchor: Vector2 in board.boss_controller.anchors:
						if PostRange.contains(board,probe,at,anchor,board.boss.radius): score += 12.
			# Fixed impact points and ordinary masks both use operator cells.
			if op.get("template",{}).has("offset"):
				var d: Dictionary=op.template
				var cell: float=board.program.unit_size
				var target: Vector2=at+facing*cell*float(d.offset)
				var landing: Vector2=board.program.safe_position(target,at)
				var radius:=cell*float(d.get("r",1.))
				score-=minf(28.,target.distance_to(landing)*.23)
				for pt: Vector2 in floor_points:
					if pt.distance_to(landing)<=radius: score+=4.
					if board.program.line_of(op,at,facing,pt,d): score+=1.6
				for pt: Vector2 in entry_points:
					if pt.distance_to(landing)<=radius: score+=7.
				for goal: Vector2 in board.level.goals:
					if goal.distance_to(landing)<=radius: score+=12.
				for foe: Dictionary in board.foes:
					if foe.hp>0. and foe.at.distance_to(landing)<=radius+foe.radius:
						score+=36. if foe.get("is_boss",false) else 5.
				if board.boss_controller and not board.boss.is_empty():
					for anchor: Vector2 in board.boss_controller.anchors:
						if anchor.distance_to(landing)<=radius+board.boss.radius: score+=16.
			if score>best:
				best = score
				selection = {"id":i,"at":at,"facing":facing}
	return selection


static func install(board, team: Dictionary, id: int, facing: Vector2) -> void:
	var member: Dictionary = team.members.front()
	team.post_id = id
	member.post_id = id
	team.facing = facing if facing in DIRECTIONS else Vector2.UP
	member.facing = team.facing
	member.aim = team.facing
	team.at = board.level.posts[id]
	team.placed_at = board.clock
	board._clear_meeting(team)
	board._reset_formation(team)


static func move(board, team: Dictionary, _dt: float) -> void:
	team.prev = board.level.posts[team.post_id]
	team.at = team.prev
	team.vel = Vector2.ZERO
	team.travel = 0.


static func draw_occupied(board, focus: int) -> void:
	if not board.drawer_open or focus<0: return
	for team in board.teams:
		if not team.highland or team.members.is_empty() or team.id==focus: continue
		var other: Dictionary = team.members.front()
		var active: bool = other.get("active_until",0.)>board.clock or other.get("skill_kind")=="gravity"
		PostRange.paint(board,other,team.at,team.facing,active,false)
	var chosen: Dictionary = board.teams[focus]
	var member: Dictionary = chosen.members.front()
	var skill: bool = board.post_skill if board.inspect_team>=0 else member.get("active_until",0.)>board.clock or member.get("skill_kind")=="gravity"
	PostRange.paint(board,member,chosen.at,chosen.facing,skill)
	board.Links.direction(board,chosen.at,chosen.facing,Vector2.ONE)


static func draw_target(board, op: Dictionary, selected: int, facing: Vector2) -> void:
	if not board.drawer_open: return
	var can_pay: bool = board._can_pay(op)
	for i in board.level.get("posts",[]).size():
		if selected>=0 and board.drag_id<0 and i!=selected: continue
		if not vacant(board,i): continue
		var at: Vector2 = board.level.posts[i]
		var glow: Vector2 = Vector2(112.,78.)*maxf(1.,.68/board.zoom)
		var color: Color = board.Teal if can_pay else board.Red
		color.a = (.8+.2*sin(board.clock*8.)) if i==selected else .54
		board.draw_texture_rect(Sprites.HALO,Rect2(at-glow*.5,glow),false,color)
		if i!=selected:
			var size: Vector2 = Vector2(53.,42.)/board.zoom
			board.Marks.paint(board,"rally",Rect2(at-size*Vector2(.4,.79),size))
	if not vacant(board,selected): return
	var position: Vector2 = board.level.posts[selected]
	PostRange.paint(board,op,position,facing,board.post_skill or op.get("skill_kind")=="gravity")
	var tex: Texture2D = board._operative_frame(op,Vector2.ZERO)
	if tex:
		var frame := Sprites.prepare(board,tex)
		var source: Rect2 = frame.area
		var h: float = board.Operators.cell(board)*.88
		var extent := Vector2(h*source.size.x/source.size.y,h)
		var box := Rect2(position-extent*Vector2(.5,.78),extent)
		board.draw_texture_rect_region(tex,box,source,Color.WHITE if can_pay else Color("#ffaaa9"))
	board.Links.direction(board,position,facing,Vector2.ONE)
