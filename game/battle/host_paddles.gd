extends RefCounted
## The original board uses a polygon with a built-in slope and rotates it about the shaft.
const Geometry := preload("res://battle/native/prototype_board_geometry.gd")
const Parts := preload("res://battle/return_parts.gd")
# Retain the native unit for gravity and launch forces when moving the pivots.
const WORLD_SCALE := 414.0/214.0
const SHAFT_SPAN := 384.0
const DRAIN_WIDTH := 60.0
const RAISE := TAU / 7.875
const UP_SPEED := PI * 6.0
const DOWN_SPEED := PI * 5.0
# game/scripts/expedition/squad_ball.gd, launch() and motion_steps().
const LAUNCH_COOLDOWN := .28
const OPPOSITE_GRACE := .055
# squad_ball.gd recover_from_fall() and resolve_paddles(). The DLC mouth
# already sits at the visible catch point; the native fall line is lower.
const CATCH_VELOCITY := Vector2(70.,-430.)
const RECOVERY_SECONDS := 1.6
const GRAVITY := 640.
const AUTO_DASH_GAP := (494.-420.)*WORLD_SCALE
const ROLL_MARKS := [.63,.46,.32,.78]
const SWING_DB := -28.
const LAUNCH_DB := -19.
const LENGTH := .91
const REST_BIAS := 4.0*PI/180.0
# Opaque edges of one 24 x 51 atlas frame. Points 1 and 2 define the playable
# face. Both mirroring and rotation go through the exact same sprite mount.
const OUTLINE := [Vector2(20,0),Vector2(24,8),Vector2(5,51),Vector2(2,51),Vector2(1,48),Vector2(15,0)]
const SHOT_POINTS := [0.14, 0.36, 0.78]
const ADJUST := [Vector4(-25,.80,1.0,125), Vector4(-5,.50,.85,0), Vector4(48,.70,.65,0)]
const LEVELS := [9, 15, 39]
const TINT := [Color("ffdf52"), Color("a9ff65"), Color("b9fdff")]
const ATLAS := preload("res://battle/native/paddle_levels.png")
const LIGHT := preload("res://assets/beacon/native/starting_effect_e.png")

static func _mount(side: int, hinge: Vector2, angle: float, scale_px: float) -> Transform2D:
	var rotation := angle + (-REST_BIAS if side==0 else REST_BIAS)
	var pivot := Transform2D(rotation,Vector2(scale_px*LENGTH,scale_px),0,hinge)
	var frame := Transform2D(Geometry.SPRITE_ROTATIONS[side],Vector2(1,1 if side==0 else -1),0,Geometry.SPRITE_OFFSETS[side])
	return pivot*frame

static func polygon(side: int, hinge: Vector2, angle: float, scale_px: float) -> PackedVector2Array:
	var half_frame := ATLAS.get_size()*Vector2(.125,.5)
	var mount := _mount(side,hinge,angle,scale_px)
	var outline := PackedVector2Array()
	for pixel: Vector2 in OUTLINE:
		outline.append(mount*(pixel-half_frame))
	return outline

static func contact(center: Vector2, radius: float, outline: PackedVector2Array) -> Dictionary:
	var nearest := Vector2.ZERO
	var distance := INF
	for i in outline.size():
		var p := Geometry2D.get_closest_point_to_segment(center,outline[i],outline[(i+1)%outline.size()])
		var gap := p.distance_to(center)
		if gap < distance:
			distance = gap
			nearest = p
	var inside := Geometry2D.is_point_in_polygon(center,outline)
	if not inside and distance > radius:
		return {}
	var normal := (nearest-center if inside else center-nearest).normalized()
	if normal.is_zero_approx(): normal = Vector2.UP
	return {"normal":normal, "surface":nearest, "at":nearest+normal*(radius+0.15)}

# The host samples before and after the ball moves at each intermediate
# blade angle. A frame-end polygon alone can jump across the descending
# ball or push it through the outer corner instead of striking the face.
static func sweep(start: Vector2, finish: Vector2, radius: float, hinge: Vector2,
		side: int, initial: float, raised: float, dt: float) -> Dictionary:
	var travel := start.distance_to(finish)
	if travel>radius*3.: return {} # A teleport is not a flight across the flippers.
	var steps := maxi(1,ceili(maxf(travel/WORLD_SCALE,1500.*dt)/3.))
	var step := dt/steps
	var before := start
	var angle := initial
	for i in steps:
		if absf(angle)>=RAISE-.0001: break
		angle = move_toward(angle,raised,UP_SPEED*step)
		var face := polygon(side,hinge,angle,WORLD_SCALE*2.)
		var after := start.lerp(finish,float(i+1)/steps)
		var hit := contact(before,radius,face)
		var used := i
		if hit.is_empty():
			hit = contact(after,radius,face)
			used += 1
		if not hit.is_empty() and hit.normal.y<-.1:
			hit.angle = angle
			hit.remaining = (steps-used)*step
			return hit
		before = after
	return {}

static func launch(side: int, arm: Vector2, incoming: Vector2, normal: Vector2, angle: float) -> Vector2:
	# game/scripts/expedition/prototype_board.gd, launch_velocity(). Work in
	# native 2x board units with the base facility force and the mounted angle.
	var sign_x := 1.0 if side == 0 else -1.0
	angle -= sign_x*REST_BIAS
	var fraction := clampf(arm.length()/(86.0*LENGTH),0,1)
	arm = arm.rotated(-angle)
	var blade := Vector2(sign_x*maxf(18,arm.x*sign_x),arm.y).rotated(angle).normalized()
	var outward := Vector2(blade.y,-blade.x)*sign_x
	if normal.is_zero_approx(): normal = outward
	var tangent := (incoming.dot(blade)*blade*0.16).limit_length(90)
	var v := outward*lerpf(690,1110,fraction)+tangent
	var k := 0 if fraction < SHOT_POINTS[1] else 1
	var weight := clampf(inverse_lerp(SHOT_POINTS[k],SHOT_POINTS[k+1],fraction),0,1)
	var a: Vector4 = ADJUST[k].lerp(ADJUST[k+1],weight)
	v += normal*(v.dot(normal)*(a.z-1)+a.w)
	var direction := lerp_angle(Vector2.UP.angle_to(v),deg_to_rad(a.x)*sign_x,a.y)
	return Vector2.UP.rotated(direction)*minf(900,v.length())*1.3

static func level(combo: int) -> int:
	return 3 if combo >= LEVELS[2] else (2 if combo >= LEVELS[1] else (1 if combo >= LEVELS[0] else 0))

# Keep the same launch law. If consecutive shots only strike the low
# fixtures, let the ball roll to another part of the face before pressing.
# Never wait beyond the tip or hold up another ball's manual stroke.
static func auto_stroke(team: Dictionary, surface: Vector2, center: Vector2) -> bool:
	var low: int = team.get("low_returns",0)
	if low<2: return true
	var distance := absf(surface.x-center.x)
	return distance<=SHAFT_SPAN*.5*ROLL_MARKS[(low-2)%ROLL_MARKS.size()]

# The rear bevel sits inside the bank. Its outward normal and the inward
# rim normal used to form a V that trapped a rolling ball at the axle.
# On a resting blade carry the bearing's top tangent across that contact.
static func seat(hit: Dictionary, outline: PackedVector2Array, center: Vector2, radius: float, side: int) -> void:
	var face := outline[1].direction_to(outline[2])
	var along := (center-outline[1]).dot(face)
	if along>=0. or hit.normal.y>=0.: return
	var normal := face.orthogonal()*(1. if side==0 else -1.)
	hit.normal = normal
	hit.surface = outline[1]+face*along
	hit.at = hit.surface+normal*(radius+.15)

static func catch_ball(board, team: Dictionary) -> void:
	var mouth: Vector2 = board.level.drain_center
	var dx := clampf(team.at.x-mouth.x,-board.Radius,board.Radius)
	team.at = mouth+Vector2(dx,0.)
	team.vel = CATCH_VELOCITY*WORLD_SCALE
	if dx>=0.: team.vel.x = -team.vel.x
	team.facing = team.vel.normalized()
	team.travel = 0.
	team.hit_flipper = 0.
	team.recover = RECOVERY_SECONDS
	team.erase("launch_trace")
	# A catch drops close to the shaft. On auto, roll to the first
	# open shot instead of launching back towards the side wall.
	if board.assist: team.low_returns = 2
	else: team.erase("low_returns")
	board._reset_formation(team)

static func advance_catch(board, team: Dictionary, dt: float) -> void:
	team.recover = maxf(0.,team.recover-dt)
	team.prev = team.at
	team.vel.y += GRAVITY*WORLD_SCALE*dt
	team.at += team.vel*dt
	team.facing = team.vel.normalized()
	# On the way up, clear both blade backs. The first actual face contact
	# on descent hands the ball to the next stroke, without auto-launching it.
	if team.vel.y>=0.:
		board._resolve_rim(team)
		for blade: PackedVector2Array in board.blade_polygons:
			var hit := contact(team.at,board.Radius,blade)
			if hit.is_empty() or hit.normal.y>=-.1: continue
			team.at = hit.at
			team.vel = Vector2.ZERO
			team.recover = 0.
			break
	board._record_formation(team)

static func charge(board) -> int:
	# Watching the bridge must not put an upper squad's combo on a blade.
	# With multiple active balls, favour the selected one, then the nearest.
	var closest := INF
	var combo := 0
	for squad: Dictionary in board.teams:
		if squad.highland or squad.members.is_empty() or squad.recover>0.: continue
		if squad.id==board.selected_team: return squad.combo
		var distance: float = squad.at.distance_squared_to(board.level.paddle_center)
		if distance<closest:
			closest = distance
			combo = squad.combo
	return combo

static func draw_blade(canvas: Control, field: Transform2D, side: int, hinge: Vector2, angle: float, scale_px: float, combo: int, bearing: Texture2D = null) -> void:
	var frame := _mount(side,hinge,angle,scale_px)
	var shape := ATLAS.get_size() * Vector2(.25,1)
	var rank := level(combo)
	var rect := Rect2(-shape*0.5,shape)
	# The uncharged frame is pixel-identical to game/assets/common/scenes/paddle.png.
	var art := ATLAS
	var source := Rect2(Vector2(shape.x*rank,0),shape)
	# The moving plate casts its shadow onto the well. Its underside offsets
	# downward in the field, even at the highest angle of the stroke.
	canvas.draw_set_transform_matrix(field*frame.translated(Vector2(.5,2.5)*scale_px))
	canvas.draw_texture_rect_region(art,rect,source,Color("#16111a62"))
	canvas.draw_set_transform_matrix(field*frame.translated(Vector2(0,1.)*scale_px))
	canvas.draw_texture_rect_region(art,rect,source,Color("#6e4842"))
	canvas.draw_set_transform_matrix(field*frame)
	canvas.draw_texture_rect_region(art,rect,source)
	if rank < 3:
		var prev := 0 if rank == 0 else int(LEVELS[rank-1])
		var ratio := inverse_lerp(prev,LEVELS[rank],combo)
		if ratio > 0.0:
			var fill := shape*Vector2(1,ratio)
			canvas.draw_texture_rect_region(art,Rect2(rect.position,fill),Rect2(Vector2(shape.x*(rank+1),0),fill))
			var edge := rect.position + Vector2(lerpf(20,3,ratio),fill.y)
			var flash := Vector2(10,7)
			canvas.draw_texture_rect(LIGHT,Rect2(edge-flash*.5,flash),false,Color(TINT[rank],.84))
	Parts.hub(canvas,field,hinge,angle,scale_px,bearing)
	canvas.draw_set_transform_matrix(field)
