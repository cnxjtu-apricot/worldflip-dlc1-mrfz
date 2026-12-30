extends RefCounted
## Wind-up snapshots a direction or impact site. Once released the same trajectory
## drives the visible sprite and hit test, including during deployment slow motion.

# Originals in game/assets/common/painted_fx and skill_source_clips/
# charge_red_07d5df68, claw_horizontal_red_62d85506, spread_red_d4a3580d.
const DART := preload("res://battle/native/enemy_shots/ember_dart.png")
const HEAVY := preload("res://battle/native/enemy_shots/heavy_dart.png")
const SEAL := preload("res://battle/native/enemy_shots/summon_sigil.png")
const Sprites := preload("res://battle/field_sprites.gd")
const CHARGE := "enemy_charge"
const CLAW := "enemy_claw"
const BURST := "enemy_spread"

class Volley:
	var attacker := -1
	var redirect := ""
	var damage: float
	var arts: bool
	var elemental:=false
	var spent := false
	var target_team := -1
	var highland := false

class Shot:
	var walls := {}
	var volley: Volley
	var origin: Vector2
	var target: Vector2
	var bend: Vector2
	var start: float
	var duration: float
	var radius: float
	var lob: bool
	var heavy: bool

	func position(t: float) -> Vector2:
		return origin.lerp(target,t) + bend*(4.0*t*(1.0-t))

var shots: Array[Shot] = []


static func target(board, foe: Dictionary) -> Dictionary:
	# A stationary upper squad is exposed to ranged attacks. Spread overlapping
	# tells across available targets, but never grant immunity during a slide.
	if foe.has("taunt_until") and foe.taunt_until<=board.clock:
		foe.erase("taunt_serial")
		foe.erase("taunt_until")
	if foe.has("lure_pet"):
		var bait: int = foe.lure_pet
		for obj in board.program.devices:
			if obj.id!=bait or obj.get("hp",0.)<=0. or obj.until<=board.clock or obj.at.distance_to(foe.at)>foe.reach: continue
			foe.erase("lure_pet")
			return {"point":obj.at,"velocity":Vector2.ZERO,"target_team":-1,"highland":false,"lure":bait}
	if foe.ranged and board.program.enabled:
		for obj in board.program.devices:
			if obj.kind!="decoy" or obj.until<=board.clock or obj.get("hp",1.)<=0. or obj.at.distance_to(foe.at)>foe.reach: continue
			return {"point":obj.at,"velocity":Vector2.ZERO,"target_team":-1,"highland":false,"lure":obj.id}
	var committed := {}
	if foe.ranged:
		for other: Dictionary in board.foes:
			var lock: Dictionary = other.get("locked",{})
			if lock.has("target_team") and other.hp>0. and other.attack>0.:
				committed[lock.target_team] = true
		for shot: Shot in board.enemy_offense.shots:
			committed[shot.volley.target_team] = true
	var best := {}
	var best_priority := -1
	var closest := INF
	var reach_sq: float = foe.reach*foe.reach
	for team: Dictionary in board.teams:
		if team.members.is_empty() or team.recover>0.: continue
		var high: bool = team.highland or not team.get("ride",{}).is_empty()
		if high and not foe.ranged: continue
		var priority := 1
		if team.highland and team.get("highland_move",{}).is_empty(): priority = 2
		if committed.has(team.id): priority = 0
		for i in team.members.size():
			var at: Vector2 = board._body(team,i)
			if board.program.enabled and board.program.untargetable(team.members[i]): continue
			if not foe.ranged and board.program.airborne(team.members[i]): continue
			var span: float = foe.at.distance_squared_to(at)
			# Beagle diverts only this foe's next in-range lock. A ground
			# taunt cannot make a melee attack cross between floors.
			if span<reach_sq and foe.has("taunt_serial") and team.members[i].get("_serial",-1)==foe.taunt_serial:
				foe.erase("taunt_serial")
				return {"point":at,"velocity":Vector2.ZERO if high else team.vel,
					"target_team":team.id,"highland":high,"serial":team.members[i].get("_serial",-1)}
			if priority<best_priority: continue
			if span>=reach_sq: continue
			if board.program.enabled: span += board.program.aggro(team.members[i])
			if priority==best_priority and span>=closest: continue
			closest = span
			best_priority = priority
			best = {"point":at,"velocity":Vector2.ZERO if high else team.vel,
				"target_team":team.id,"highland":high,"serial":team.members[i].get("_serial",-1)}
	return best


static func plan(foe: Dictionary, target: Dictionary, now: float, bounds: Rect2) -> Dictionary:
	var boss: bool = foe.kind == "boss"
	var origin: Vector2 = foe.at
	# A moving squad can bait a shot and turn back. Do not consult its position
	# again at launch. Stationary deployments have no predictive offset.
	var lead: Vector2 = target.get("velocity",Vector2.ZERO)
	var aim: Vector2 = target.point
	if foe.ranged:
		aim += (lead*0.12).limit_length(54.0)
		aim = aim.clamp(bounds.position,bounds.end)
	var direction := origin.direction_to(aim)
	if direction.is_zero_approx(): direction = Vector2.DOWN
	var points: Array[Vector2] = [aim]
	var lob: bool = foe.move in ["orb","mine","gravity","summon","bubbles"]
	if foe.move in ["fan","wind","wave","ring"]:
		var angle := 0.36 if boss else 0.29
		for side in [-1,1]:
			points.append(origin+direction.rotated(side*angle)*maxf(origin.distance_to(aim),foe.reach*0.74))
	elif boss and foe.move == "mine":
		# Three delayed impacts laid across the player's escape route.
		for side in [-1,1]:
			points.append((aim+direction.orthogonal()*side*92.0).clamp(bounds.position,bounds.end))
	elif foe.move == "orbit":
		# Two curved shots meet behind a straight opener.
		points.append(aim)
		points.append(aim)
	target.merge({"at":now+foe.windup, "point":aim, "dir":direction, "points":points,
		"hp":foe.hp, "lob":lob, "radius":52.0 if boss else 43.0},true)
	return target


func fire(board, foe: Dictionary, lock: Dictionary) -> void:
	foe["fired_at"] = board.clock
	foe["strike_dir"] = lock.dir
	if lock.has("lure"):
		board._fx("bolt" if foe.ranged else CLAW,foe.at,lock.point,Color.WHITE,5. if foe.ranged else .21,.24)
		for obj in board.program.devices:
			if obj.id!=lock.lure or obj.get("hp",0.)<=0. or obj.until<=board.clock: continue
			obj.hp -= foe.attack
			if obj.get("hologram",false):
				obj.hp = 0.
				board.program.actor(obj.owner).decoy_t=0.
			board.potential.event("petHurt",board.program.actor(obj.owner),foe,{"val":foe.attack},{},obj)
			break
		return
	if not foe.ranged:
		_melee(board,foe,lock.dir,lock.get("redirect",""))
		return
	# A fan spreads the threatened space, never the per-attack damage budget.
	var volley := Volley.new()
	volley.attacker = int(foe.get("id",-1))
	volley.redirect = str(lock.get("redirect",""))
	volley.damage = foe.attack
	volley.target_team = lock.get("target_team",-1)
	volley.highland = lock.get("highland",false)
	# The host categorizes attack actions separately from elemental affinity.
	volley.arts = foe.move in ["orb","orbit","summon","ring"] or foe.action in ["dark_thunder","curse_bullets"]
	# Keep the elemental tag after the caster has left the board. It is
	# independent of ordinary arts projectiles and the monster's affinity.
	volley.elemental=foe.action in ["dark_thunder","curse_bullets","curse_wave","fire_origin","fox_fire_minions","side_wind","bubble_projectiles"]
	var boss: bool = foe.kind == "boss"
	for i in lock.points.size():
		var shot := Shot.new()
		shot.volley = volley
		shot.origin = foe.at
		shot.target = lock.points[i]
		shot.heavy = boss or foe.enhanced or foe.kind == "heavy"
		shot.lob = lock.lob
		var distance := shot.origin.distance_to(shot.target)
		var delay := 0.0
		if boss:
			delay = i*(0.17 if shot.lob else 0.09)
		shot.start = board.clock + delay
		if shot.lob:
			shot.bend = Vector2.UP*minf(72.0,distance*0.43)
			shot.duration = clampf(distance/340.0,0.32,0.72)
			shot.radius = lock.radius
		else:
			var speed := 740.0 if foe.move == "beam" else 490.0
			shot.duration = clampf(distance/speed,0.12,0.65)
			shot.radius = 27.0 if shot.heavy else 23.0
			if foe.move == "orbit" and i > 0:
				shot.bend = lock.dir.orthogonal()*(94.0 if i == 1 else -94.0)
				shot.duration += 0.18
		shots.append(shot)


static func _melee(board, foe: Dictionary, direction: Vector2, redirect := "") -> void:
	var sweep: bool = foe.move in ["sweep","swing"]
	var center: Vector2 = foe.at + direction * foe.reach * 0.62
	board._fx(CLAW,foe.at,center,Color.WHITE,0.27 if sweep else 0.20,0.35)
	for team: Dictionary in board.teams:
		if team.highland or not team.get("ride",{}).is_empty() or team.recover > 0.0: continue
		for i in team.members.size():
			if board.program.enabled and board.program.airborne(team.members[i]): continue
			var at: Vector2 = board._body(team,i)
			var delta: Vector2 = at - foe.at
			if delta.length() > foe.reach or delta.dot(direction) < 0.0: continue
			if sweep:
				if delta.dot(direction) < delta.length()*0.30: continue
			elif absf(delta.cross(direction)) > 22.0:
				continue
			board._harm_member(team,team.members[i],foe.attack,true,{"foe":foe,"redirect":redirect},false,direction)
			board._fx(BURST,at,at,Color.WHITE,0.32,0.32)
			return


func advance(board, dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		if shot.volley.spent: continue
		if board.program.enabled and board.program.alter_bullet(shot,dt):
			shots.remove_at(i)
			continue
		var age: float = board.clock - shot.start
		if age < 0.0: continue
		var landed := age >= shot.duration
		if shot.lob and not landed: continue
		var tip := shot.position(minf(1.0,age/shot.duration))
		var previous := tip if shot.lob else shot.position(clampf((age-dt)/shot.duration,0.0,1.0))
		var struck := _intercept(board,shot,previous,tip)
		if not struck and not landed: continue
		var size := shot.radius/59.0 if shot.lob else (0.48 if struck else 0.18)
		board._fx(BURST,tip,tip,Color.WHITE,size,0.50 if shot.lob else 0.31)
		shots.remove_at(i)
		if struck:
			shot.volley.spent = true
			# Remaining shots in a spent volley cannot harm another member.
			# Withdraw their marks and fade out visible fragments immediately.
			for other in shots:
				if other.volley != shot.volley or other.start > board.clock: continue
				var p := other.position(clampf((board.clock-other.start)/other.duration,0.0,1.0))
				board._fx(BURST,p,p,Color.WHITE,0.21,0.25)
	for i in range(shots.size()-1,-1,-1):
		if shots[i].volley.spent: shots.remove_at(i)


static func _intercept(board, shot: Shot, previous: Vector2, tip: Vector2) -> bool:
	# An incoming dart can be screened by a ground operator. A lob lands
	# on the announced deck, never on an ally passing directly below it.
	var volley := shot.volley
	var victim := {}
	var slot := -1
	var closest := INF
	for team: Dictionary in board.teams:
		if team.recover>0. or team.members.is_empty(): continue
		var upper: bool = team.highland or not team.get("ride",{}).is_empty()
		if upper!=volley.highland:
			if shot.lob or upper: continue
		for i in team.members.size():
			var point: Vector2 = board._body(team,i)
			if not _touches(point,previous,tip,shot.radius): continue
			var distance := previous.distance_squared_to(point)
			if distance>=closest: continue
			closest = distance
			victim = team
			slot = i
	if slot<0: return false
	# At landing previous == tip. Use the tangent of the authored final arc.
	var direction := shot.target - shot.origin - 4.0*shot.bend if shot.lob else tip - previous
	board._harm_member(victim,victim.members[slot],volley.damage,true,{"foe":board.program.enemy(volley.attacker) if board.program.enabled else {},"redirect":volley.redirect,"elemental":volley.elemental},volley.arts,direction)
	return true


static func _touches(at: Vector2, previous: Vector2, tip: Vector2, radius: float) -> bool:
	var nearest := tip if previous == tip else Geometry2D.get_closest_point_to_segment(at,previous,tip)
	return at.distance_squared_to(nearest) <= radius*radius


static func _field(board) -> Transform2D:
	var view: Vector2 = board.DrawerScale if board.drawer_open else Vector2.ONE
	return Transform2D(0.0,view*board.zoom,0.0,Vector2.ZERO)


static func draw_body(board, foe: Dictionary, sheet: Texture2D, source: Rect2, pose: Vector2, tint: Color) -> float:
	# Normalize against the eight walking frames, keeping a stable scale through
	# windup and recovery. The visible ink varies widely inside each 112px cell.
	var art := Sprites.prepare(board,sheet)
	if not art.has("walk_area"):
		var pixels := sheet.get_image()
		if pixels.is_compressed(): pixels.decompress()
		var walk_area := Rect2i()
		for i in 8:
			var bounds := pixels.get_region(Rect2i(i*112,0,112,112)).get_used_rect()
			if bounds.has_area():
				walk_area = walk_area.merge(bounds) if walk_area.has_area() else bounds
		art.walk_area = Rect2(walk_area) if walk_area.has_area() else Rect2(24,24,64,64)
	var area: Rect2 = art.walk_area
	var unit: float = 1.0/board.zoom
	var aspect: float = 1.0/board.DrawerScale.x if board.drawer_open else 1.0
	var scale_by := Sprites.enemy_scale(foe,area,board.zoom)
	var size := Vector2(aspect,1.0)*scale_by
	var rect := Rect2((pose-area.get_center()*size).round(),source.size*size)
	var edge := Vector2(aspect,1.0)*unit*1.35
	var outline := Color("#ff9669ce") if foe.locked.is_empty() else Color("#ffcb78")
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		board.draw_texture_rect_region(art.mask,Rect2(rect.position+axis*edge,rect.size),source,outline)
	board.draw_texture_rect_region(sheet,rect,source,tint)
	if foe.flash > 0.0:
		board.draw_texture_rect_region(art.mask,rect,source,Color(1.0,0.91,0.74,0.84*foe.flash/0.19))
	return area.size.y*scale_by*0.5


static func _stamp(board, texture: Texture2D, at: Vector2, span: Vector2, angle: float, tint: Color) -> void:
	var field := _field(board)
	board.draw_set_transform_matrix(field*Transform2D(angle,at))
	board.draw_texture_rect(texture,Rect2(-span*0.5,span),false,tint)
	board.draw_set_transform_matrix(field)


static func _seal(board, at: Vector2, size: float, progress: float) -> void:
	var scale := 1.0 + 0.23*(1.0-progress)
	_stamp(board,SEAL,at,Vector2.ONE*size*scale,progress*1.45,
		Color(1.15,0.58,0.47,0.58+0.40*progress))


static func windup(board, foe: Dictionary, phase: float) -> void:
	var lock: Dictionary = foe.locked
	var frame := fmod(phase*34.0,17.0)
	var clip: RefCounted = board.field_fx.clip(CHARGE,"charge_red")
	var radius := maxf(foe.radius,14.0/board.zoom)
	var signal_scale := maxf(1.0,0.78/board.zoom)
	board.field_fx.paint(board,_field(board),clip,frame,foe.at,radius*0.016,0.55+0.45*phase)
	if foe.ranged and lock.lob:
		for point: Vector2 in lock.points:
			_seal(board,point,lock.radius*2.0,phase)
	else:
		for point: Vector2 in lock.points:
			var dir: Vector2 = foe.at.direction_to(point) if foe.ranged else lock.dir
			var center: Vector2 = foe.at + dir*(radius+(14.0+phase*6.0)*signal_scale)
			_stamp(board,HEAVY,center,Vector2(17,31)*signal_scale,dir.angle()+PI*0.5,Color(1.0,0.89,0.77,0.58+phase*0.42))
		if foe.ranged:
			_seal(board,lock.point,48.0*signal_scale,phase)


func draw_shots(board) -> void:
	for shot in shots:
		var t := clampf((board.clock-shot.start)/shot.duration,0.0,1.0)
		if shot.lob: _seal(board,shot.target,shot.radius*2.0,1.0)
		if board.clock < shot.start: continue
		var tip := shot.position(t)
		var tangent := shot.target-shot.origin+shot.bend*(4.0-8.0*t)
		var angle := tangent.angle()+PI*0.5
		if shot.lob:
			var clip: RefCounted = board.field_fx.clip(BURST,"spread_red")
			var frame := 13.0 + fmod(t*22.0,12.0)
			var scale := 0.37+0.14*sin(PI*t)
			board.field_fx.paint(board,_field(board),clip,frame,tip,scale)
			continue
		var texture := HEAVY if shot.heavy else DART
		var span := Vector2(26,43) if shot.heavy else Vector2(20,38)
		span *= maxf(1.0,0.78/board.zoom)
		for offset: float in [0.08,0.04]:
			var past := t-offset/shot.duration
			if past < 0: continue
			_stamp(board,texture,shot.position(past),span*0.8,angle,Color(1.0,0.52,0.55,0.25))
		_stamp(board,texture,tip,span,angle,Color.WHITE)


static func draw_impact(board, effect: Dictionary, phase: float) -> void:
	var claw: bool = effect.kind == CLAW
	var clip: RefCounted = board.field_fx.clip(effect.kind,"claw_horizontal_red" if claw else "spread_red")
	var field := _field(board)
	var angle: float = (effect.b-effect.a).angle()+PI if claw else 0.0
	var base := field * Transform2D(angle,Vector2.ONE*effect.size,0.0,effect.b)
	# Skip the tiny distant sphere on the opening frames of a blast. The
	# arcing projectile shows that phase before touching down.
	var frame := lerpf(0.0 if claw else 10.0,clip.duration_frames-1,phase)
	for pose in clip.render_poses(floori(frame)):
		board.draw_set_transform_matrix(base*pose.transform)
		board.draw_texture(pose.texture,Vector2.ZERO,Color(1,1,1,pose.alpha))
	board.draw_set_transform_matrix(field)
