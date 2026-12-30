extends RefCounted
## Contacts use world positions. Free enemies never consume a pinball track.
## The layout owns every solid and sensor, including its rendering state.
const Water := preload("res://battle/channel_profile.gd")
const PF := preload("res://battle/native/power_flip_data.gd")
const Terrain := preload("res://battle/field_terrain.gd")
const Solids := preload("res://battle/ground_solids.gd")

static func _flash(level: Dictionary, id: String, now: float) -> void:
	if level.device.has(id): level.device[id].flash = now+.5

static func _ground(team: Dictionary) -> bool:
	return not team.highland and team.recover<=0. and not team.members.is_empty() and team.get("ride",{}).is_empty()

static func _walks(f: Dictionary, now: float) -> bool:
	return f.hp>0. and not f.get("is_boss",false) and not f.get("flying",false) and f.get("lift_t",0.)<=now

static func _close_to(p: Vector2, s: Dictionary, radius: float) -> bool:
	var closest: Vector2 = s.a if s.a==s.b else Geometry2D.get_closest_point_to_segment(p,s.a,s.b)
	return p.distance_squared_to(closest)<=pow(s.radius+radius+.25,2.)

# Reserve the actual path through the last occupied slot. The chord
# between two followers can cut the corner of a gate they already passed.
static func _occupies(team:Dictionary,s:Dictionary,r:float) -> bool:
	if not _ground(team): return false
	if _close_to(team.at,s,r): return true
	if team.members.size()<2: return false
	for member:Dictionary in team.members:
		if member.has("stand") and _close_to(member.stand,s,r): return true
	var remaining:float=team.get("spacing",0.)*(team.members.size()-1)
	var prev:Vector2=team.at
	for point:Vector2 in team.get("tail",[]):
		if remaining<=.001: break
		var end:=prev.move_toward(point,remaining)
		if _gap(s,prev,end)<=r+.25: return true
		remaining-=prev.distance_to(end)
		prev=end
	return false

# Defer closure while a body is over the threshold or a telegraphed
# attack is still committed to it. Never displace a body to make it fit.
static func _passage(board, id: String, open: bool) -> bool:
	var level: Dictionary = board.level
	for s: Dictionary in level.solids:
		if s.id!=id or s.get("disabled",false)==open: continue
		if not open:
			if not s.get("foes_only",false):
				for team: Dictionary in board.teams:
					if _occupies(team,s,board.Radius): return false
			for f: Dictionary in board.foes:
				if _walks(f,board.clock) and _close_to(f.at,s,f.radius): return false
			if board.Sortie.reserved(board,s): return false
		s.disabled = open
		level.solid_revision += 1
	return true

static func _near_line(p: Vector2, a: Vector2, b: Vector2, radius: float) -> bool:
	var q := a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
	return p.distance_squared_to(q)<=radius*radius

# Intersect the swept centre with both axis slabs. Both endpoints may
# be outside a thin hazard on a fast step.
static func _cross_rect(a: Vector2, b: Vector2, extent: Vector2) -> bool:
	var first := 0.
	var last := 1.
	for k in 2:
		var v := b[k]-a[k]
		if absf(v)<.000001:
			if absf(a[k])>extent[k]: return false
			continue
		var begin := (-extent[k]-a[k])/v
		var end := (extent[k]-a[k])/v
		first = maxf(first,minf(begin,end))
		last = minf(last,maxf(begin,end))
		if first>last: return false
	return true

static func _sensor(level: Dictionary, key: String, a: Vector2, b: Vector2, extra:=0.) -> bool:
	var obj: Dictionary = level.device[key]
	if obj.has("polygon"):
		var outline:PackedVector2Array=obj.polygon
		if not obj.bounds.grow(extra+.01).intersects(Rect2(a,b-a).abs().grow(.01)): return false
		if Geometry2D.is_point_in_polygon(a,outline) or Geometry2D.is_point_in_polygon(b,outline): return true
		for i in outline.size():
			if Geometry2D.segment_intersects_segment(a,b,outline[i-1],outline[i])!=null: return true
		return false
	return _near_line(obj.at,a,b,obj.radius+extra)

static func _trap(board, team: Dictionary, id: int, at: Vector2, key: String) -> void:
	var spec: Vector4 = Terrain.TRAPS[id]
	var cycle := floori(board.clock/5.6) if id==Terrain.TOWER else floori(board.clock/spec.x)
	if team.get(key,-1)==cycle: return
	team[key] = cycle
	var dir: Vector2 = at.direction_to(team.at)
	if dir.is_zero_approx(): dir = Vector2.UP
	var wire := id==Terrain.LIVE_WIRE
	if wire: board.cue("arc", at)
	elif id == Terrain.SPIKES: board.cue("post", at, 1., .7)
	if wire: team.vel *= .55
	else: team.vel += dir*235./board.zoom
	board._harm_member(team,team.members.front(),spec.w,true,{"terrain":id,"elemental":wire},wire,dir)

static func _wet(level: Dictionary, p: Vector2, now: float) -> bool:
	var st: Dictionary = level.action
	if now>=st.get("wet_until",0.): return false
	var slot := 0 if st.wet_side<0 else 1
	return Water.inside(level,slot,p)

static func _tide(board, dt: float) -> void:
	var l: Dictionary = board.level
	var st: Dictionary = l.action
	var wave := floori(board.clock/6.)
	var side := 1 if wave%2==0 else -1
	st.phase = fposmod(board.clock,6.)
	if l.site==Terrain.WAVE:
		if l.edition==2: side = -side
		st.wave_side = side
		st.hooked = st.get("hook_wave",-1)==wave
		if not st.hooked or st.phase<4.: return
	else:
		if l.edition in [2,4]: side = -side
		st.belt_side = side
		st.raised = st.get("roll_wave",-1)==wave
		if not st.raised: return
	if dt<=0.: return
	var ship: bool = l.site==Terrain.WAVE
	for f: Dictionary in board.foes:
		if not _walks(f,board.clock) or f.get("motion","")!="roam": continue
		if f.get("stun_until",0.)>board.clock or f.get("down_until",0.)>board.clock: continue
		var local: Vector2 = (f.at-l.pivot)/l.unit
		if l.has("apron"):
			if not l.apron.grow(f.radius*.33).has_point(f.at): continue
		elif absf(local.y)>(56. if ship else 28.) or absf(local.x)>(142. if ship else 106.): continue
		var speed := 165. if ship else 124.
		if f.kind=="heavy": speed *= .5
		board.Sortie.push(board,f,f.at-Vector2(side,0),speed*dt*l.unit)

static func _gates(board) -> void:
	var st: Dictionary = board.level.action
	if not st.get("busy",false): return
	var elapsed: float = board.clock-st.switch_at
	if elapsed<.4: return
	var left: bool = st.lever_side<0
	_passage(board,"gate_r" if left else "gate_l",true)
	if elapsed>=.8 and _passage(board,"gate_l" if left else "gate_r",false):
		st.busy = false
		st.lock_until = board.clock+2.
		st.gate_side = -st.lever_side

# A slab has a long centre beam. Use its full capsule, including its
# rounded ends, when selecting an impact and testing the swept footprint.
static func _gap(s: Dictionary, a: Vector2, b: Vector2) -> float:
	if s.a==s.b:
		var closest := a if a==b else Geometry2D.get_closest_point_to_segment(s.a,a,b)
		return closest.distance_to(s.a)-s.radius
	if a==b: return a.distance_to(Geometry2D.get_closest_point_to_segment(a,s.a,s.b))-s.radius
	var pair := Geometry2D.get_closest_points_between_segments(a,b,s.a,s.b)
	return pair[0].distance_to(pair[1])-s.radius

static func _slab_contact(board, team: Dictionary, origin: Vector2, hit: String) -> void:
	var l: Dictionary = board.level
	var st: Dictionary = l.action
	var best: float = board.Radius+22.*l.unit
	for s: Dictionary in l.solids:
		if s.id!="slab_l" and s.id!="slab_r": continue
		if s.disabled: continue
		var side := -1 if s.id=="slab_l" else 1
		var gap := 0. if s.id==hit else _gap(s,origin,team.at)
		if gap<best:
			best = gap
			st.last_at = board.clock
			st.last_side = side
		if st.slab_side!=side or st.slab_phase<1.45 or st.slab_phase>=1.81: continue
		if gap<=board.Radius+8.*l.unit:
			_trap(board,team,Terrain.TOWER,l.device[s.id].at,"tower_cycle")
			break

static func _rubble(board) -> void:
	var l: Dictionary = board.level
	var st: Dictionary = l.action
	var t: float = board.clock
	var cycle := floori(t/5.6)
	st.slab_phase = fposmod(t,5.6)
	if cycle!=st.get("slab_cycle",-1):
		st.slab_cycle=cycle
		var pick:int=st.get("last_side",1) if t-st.get("last_at",-4.)<=2. else -st.get("slab_side",-1)
		if pick==0: pick=1
		# Commit only to a slab which can show the complete warning. Never
		# start a short windup under a team or a reserved enemy crossing.
		st.slab_side=0
		for side:int in [pick,-pick]:
			var key:="slab_l" if side<0 else "slab_r"
			if st.get(key+"_until",0.)>cycle*5.6: continue
			if not _passage(board,key,false): continue
			st.slab_side=side
			break
	if st.slab_side==0:
		for key:String in ["slab_l","slab_r"]:
			_passage(board,key,t<st.get(key+"_until",0.))
		return
	var target := "slab_l" if st.slab_side<0 else "slab_r"
	if st.slab_phase>=1.45 and st.slab_phase<1.81:
		if st.get("slab_sound_cycle", -1) != cycle:
			st.slab_sound_cycle = cycle
			board.cue("slab", l.device[target].at)
		for s: Dictionary in l.solids:
			if s.id!=target or s.disabled: continue
			for f: Dictionary in board.foes:
				if not _walks(f,t) or f.get("slab_cycle",-1)==cycle: continue
				if _gap(s,f.at,f.at)>f.radius+8.*l.unit: continue
				f.slab_cycle = cycle
				f.stun_until = maxf(f.get("stun_until",0.),t+(.22 if f.kind=="heavy" else 1.))
			break
	elif st.slab_phase>=1.81:
		st[target+"_until"] = cycle*5.6+6.81
	for key: String in ["slab_l","slab_r"]:
		_passage(board,key,t<st.get(key+"_until",0.))

static func step(board, dt: float) -> void:
	var l: Dictionary = board.level
	if not l.has("action"): return
	var st: Dictionary = l.action
	var now: float = board.clock
	match l.site:
		Terrain.BRIAR:
			if now>=st.get("open_until",0.):
				if not _passage(board,"vines",false): st.open_until = now+dt
		Terrain.PIT:
			var active:bool=now<st.get("wet_until",0.)
			st.angle=st.get("angle",0.)+dt*(st.get("wet_side",1)*2.15 if active else .18)
			for f: Dictionary in board.foes:
				if _walks(f,now): f.channel_speed = 1.38 if _wet(l,f.at,now) else 1.
		Terrain.WAVE,Terrain.DRIVE:
			_tide(board,dt)
		Terrain.SPIKES:
			_gates(board)
		Terrain.WIND:
			for team: Dictionary in board.teams:
				var cooldown: float = team.get("hit_flipper",0.)
				if not _ground(team) or cooldown>team.get("bell_paddle",0.): team.erase("echo_until")
				team.bell_paddle = cooldown
		Terrain.FROST:
			for team: Dictionary in board.teams:
				if team.recover>0.: team.erase("heat_until")
		Terrain.RIFT:
			_replay(board)
		Terrain.TOWER:
			_rubble(board)

static func _cut(board,team: Dictionary) -> void:
	var l: Dictionary = board.level
	l.action.briar = 0
	l.action.open_until = board.clock+8.
	_passage(board,"vines",true)
	board.cue("vines", l.pivot)
	board._fx("slash",team.at,l.pivot,Color("#dcf093"),100.*l.unit,.22)

static func _thorns(board,team: Dictionary,a: Vector2,b: Vector2) -> void:
	var l: Dictionary = board.level
	if board.clock<l.action.get("open_until",0.):
		team.erase("vine_entry")
		team.erase("in_vines")
		return
	var half: Vector2 = l.get("ford",Vector2(68,16))
	for cast: Dictionary in board.sword_casts:
		if cast.team.id!=team.id or cast.member not in team.members: continue
		if board.clock-cast.start>PF.duration("sword",cast.rank): continue
		var at := Vector2(clampf(b.x,-half.x,half.x),0.)
		if at.distance_to(b)*l.unit<=PF.sword_radius(cast.rank)+half.y*l.unit:
			_cut(board,team)
			return
	var box := Rect2(-half,half*2.)
	var inside := box.has_point(b)
	if not (inside or _cross_rect(a,b,half)):
		team.erase("vine_entry")
		team.erase("in_vines")
		return
	if not team.get("in_vines",false): team.vel *= .59
	team.in_vines = inside
	if a.y>=half.y and b.y<half.y:
		team.vine_entry = absf(lerpf(a.x,b.x,inverse_lerp(a.y,b.y,half.y)))<=half.x
	if team.get("vine_entry",false) and a.y>=-half.y and b.y< -half.y and absf(lerpf(a.x,b.x,inverse_lerp(a.y,b.y,-half.y)))<=half.x:
		l.action.briar = l.action.get("briar",0)+1
		if l.action.briar>=2: _cut(board,team)
	if not inside: team.erase("vine_entry")

static func _bell(board,team: Dictionary,hit: String,local: Vector2,dt: float) -> void:
	var l: Dictionary = board.level
	var st: Dictionary = l.action
	var t: float = board.clock
	if t<st.get("calm_until",0.): return
	if local.length()<130.:
		var turn := minf(team.get("turn_left",1.27),dt*5.8)
		team.vel = team.vel.rotated(turn)
		team.turn_left = team.get("turn_left",1.27)-turn
	else: team.turn_left = 1.27
	if hit=="bell":
		team.echo_until = t+3.
		board.cue("bell", team.at)
		_flash(l,hit,t)
	if hit not in ["eave_l","eave_r"] or team.get("echo_until",0.)<=t: return
	team.erase("echo_until")
	var side := -1 if hit=="eave_l" else 1
	if side!=st.get("target_side",-1): return
	st.calm_until = t+2.
	board.cue("ready", team.at, 2., .86)
	st.target_side = -side
	_flash(l,hit,t)
	for other: Dictionary in board.teams: other.erase("echo_until")
	for i in range(board.enemy_offense.shots.size()-1,-1,-1):
		var shot = board.enemy_offense.shots[i]
		var pos: Vector2 = shot.position(clampf((t-shot.start)/maxf(.001,shot.duration),0.,1.))
		if (pos.x-l.pivot.x)*side>0.: board.enemy_offense.shots.remove_at(i)
	for f: Dictionary in board.foes:
		if f.get("is_boss",false) or not f.ranged or (f.at.x-l.pivot.x)*side<=0.: continue
		if not f.locked.is_empty():
			f.locked = {}
			f.cool = maxf(f.cool,.75)

static func _snow(board,team: Dictionary,a: Vector2,b: Vector2) -> void:
	var l: Dictionary = board.level
	var t: float = board.clock
	if t>=team.get("heat_until",0.):
		var warm:=_near_line(l.pivot,a,b,l.unit*28.)
		if l.has("heat_path"):
			var line:PackedVector2Array=l.heat_path
			var closest:=Geometry2D.get_closest_points_between_segments(a,b,line[0],line[1])
			warm=closest[0].distance_squared_to(closest[1])<=pow(l.unit*28.,2.)
		if warm: team.heat_until=t+5.
	for key: String in ["near","far"]:
		var touched := _sensor(l,key,a,b)
		if touched and not team.get(key+"_at",false):
			if t>=l.action.get(key+"_until",0.) and team.get("heat_until",0.)>t:
				l.action[key+"_until"] = t+8.
				team.erase("heat_until")
				board.cue("ice", team.at)
				_flash(l,key,t)
			team.vel *= 1.25 if t<l.action.get(key+"_until",0.) else .79
		team[key+"_at"] = touched

# Keep an actual contiguous sample of the incoming flight. Do not connect a
# portal exit, rail exit or redeployment to an earlier arc.
static func _rift(board,team: Dictionary,a: Vector2,b: Vector2,dt: float) -> void:
	var l: Dictionary = board.level
	var t: float = board.clock
	var samples: Array = team.get_or_add("rift_samples",[])
	if not samples.is_empty() and (t-samples.back().t>dt*1.5 or not a.is_equal_approx(samples.back().p)):
		samples.clear()
	if samples.is_empty(): samples.append({"t":t-dt,"p":a})
	samples.append({"t":t,"p":b})
	while samples.size()>1 and samples[0].t<t-.8: samples.pop_front()
	if t<team.get("gate_ready",-1.) or team.has("echo_path"): return
	for src: String in ["rift_l","rift_r"]:
		if not _sensor(l,src,a,b) or _sensor(l,src,a,a): continue
		var dest := "rift_r" if src=="rift_l" else "rift_l"
		var body: Dictionary = l.device[dest]
		var p: Vector2 = body.at
		var located := false
		# Mirror the incoming momentum as well as the replay. In particular
		# a falling team exits falling, not on a scripted vertical launch.
		var entry:Vector2=team.vel if not team.vel.is_zero_approx() else b-a
		if entry.is_zero_approx(): entry=Vector2.DOWN
		var mirrored:=entry.normalized()*Vector2(-1,1)
		var dir:=mirrored
		for angle:float in [0.,.38,-.38,.76,-.76,1.2,-1.2,1.6,-1.6,2.15,-2.15,2.65,-2.65,PI]:
			dir=mirrored.rotated(angle)
			p = body.at+dir*(body.radius+board.Radius+1.)
			if not Geometry2D.is_point_in_polygon(p,board.rim): continue
			if not Solids._inside(l,p,board.Radius,board.RailRadius): continue
			if Solids.clear(l,p,board.Radius):
				located = true
				break
		team.gate_ready = t+1.42
		if not located:
			team.vel = -team.vel
			samples.clear()
			return
		if not team.has("echo_path"):
			var echo_path: Array = []
			var rope: Vector2 = l.device.rope.at
			var mirror := Vector2(l.pivot.x,rope.y)
			var first: float = samples.front().t
			for sample: Dictionary in samples:
				var q: Vector2 = mirror+(sample.p-l.device[src].at)*Vector2(-1,1)
				echo_path.append({"t":t+.6+sample.t-first,"p":q})
			team.echo_path = echo_path
		samples.clear()
		team.erase("ground_run")
		team.at = p
		team.vel = dir*maxf(team.vel.length(),430.)
		team.facing = dir
		team.skip_sweep = true
		board._reset_formation(team)
		team.contacts.clear()
		board._clear_meeting(team)
		_flash(l,src,t)
		_flash(l,dest,t)
		board.cue("rift", p)
		return

static func _replay(board) -> void:
	var l: Dictionary = board.level
	var t: float = board.clock
	var st: Dictionary = l.action
	for team: Dictionary in board.teams:
		if not team.has("echo_path"): continue
		var samples: Array = team.echo_path
		if samples.is_empty():
			team.erase("echo_at")
			team.erase("echo_path")
			continue
		while not samples.is_empty() and samples.front().t<=t:
			var p: Vector2 = samples.pop_front().p
			var prev: Vector2 = team.get("echo_at",p)
			team.echo_at = p
			if _sensor(l,"rope",prev,p):
				st.rope_until = t+2.
				_flash(l,"rope",t)
				samples.clear()
				break
	if st.get("rope_until",0.)<=t: return
	for f: Dictionary in board.foes:
		if not _walks(f,t) or f.kind=="heavy" or not _sensor(l,"rope",f.at,f.at,f.radius): continue
		f.halt_until = maxf(f.get("halt_until",0.),t+2.)
		st.rope_until = t
		_flash(l,"rope",t)
		break

static func cross_ball(board,team: Dictionary,origin: Vector2,dt: float) -> void:
	var l: Dictionary = board.level
	if not l.has("action") or not _ground(team): return
	var st: Dictionary = l.action
	# A first movement directly after deployment can precede step().
	if l.site in [Terrain.WAVE,Terrain.DRIVE] and not st.has("phase"): _tide(board,0.)
	if l.site==Terrain.TOWER and not st.has("slab_phase"): _rubble(board)
	var a: Vector2 = (origin-l.pivot)/l.unit
	var b: Vector2 = (team.at-l.pivot)/l.unit
	var t: float = board.clock
	var hit: String = team.get("solid_hit","") if team.get("solid_when",-1.)==t else ""
	match l.site:
		Terrain.BRIAR:
			_thorns(board,team,a,b)
		Terrain.PIT:
			if hit=="wheel":
				var normal: Vector2 = team.solid_normal
				var velocity: Vector2 = team.get("solid_incoming",team.vel)
				var tangent := normal.cross(velocity.normalized())
				var side := signi(roundi(tangent*100.))
				if absf(tangent)>=.55 and t>=st.get("dial_until",0.) and (st.get("wet_side",0)!=side or st.get("wet_until",0.)<=t):
					st.wet_side = side
					st.wet_until = t+6.
					st.dial_until = t+1.
					board.cue("wheel", team.at)
					_flash(l,hit,t)
			if _wet(l,team.at,t): team.vel *= exp(1.3*dt)
		Terrain.WAVE:
			var side: int = st.wave_side
			if st.phase>=2. and st.phase<4. and not st.hooked and (b.x-a.x)*side>0.:
				for i in range(1,l.cable.size()):
					if Geometry2D.segment_intersects_segment(origin,team.at,l.cable[i-1],l.cable[i])==null: continue
					st.hooked = true
					st.hook_wave = floori(t/6.)
					board.cue("cable", team.at)
					board._fx("ring",team.at,team.at,Color("#71f8e7"),36.*l.unit,.24)
					break
			if st.phase>=4. and l.apron.has_point(team.at): team.vel.x += float(side)*920.*dt*l.unit
		Terrain.SPIKES:
			# The folding leaf in the fourth fort drives the same hinge as its lever.
			var leaf:bool=l.get("hinged",false) and hit in ["gate_l","gate_r"]
			if (leaf or hit in ["lever_l","lever_r"]) and not st.get("busy",false) and t>=st.get("lock_until",0.):
				var side:int=st.get("gate_side",-1) if leaf else (-1 if hit=="lever_l" else 1)
				if side==st.get("gate_side",-1):
					st.busy = true
					st.lever_side = side
					st.switch_at = t
					board.cue("gate", team.at)
					_flash(l,hit,t)
			var phase := Terrain.phase(Terrain.SPIKES,t)
			if phase>=0. and phase<Terrain.TRAPS[Terrain.SPIKES].z:
				for key: String in ["spike_l","spike_r"]:
					if _sensor(l,key,origin,team.at):
						_trap(board,team,Terrain.SPIKES,l.device[key].at,"spikes_cycle")
						break
		Terrain.DRIVE:
			if a.y>=0. and b.y<0. and st.phase>=2. and st.phase<4. and absf(lerpf(a.x,b.x,inverse_lerp(a.y,b.y,0.)))*l.unit<=l.apron.size.x*.5:
				if not st.raised: board.cue("roller", team.at)
				st.raised = true
				st.roll_wave = floori(t/6.)
			if l.apron.has_point(team.at): team.vel.x += st.belt_side*1300.*dt*l.unit
		Terrain.WIND:
			_bell(board,team,hit,b,dt)
		Terrain.FROST:
			_snow(board,team,origin,team.at)
		Terrain.RIFT:
			_rift(board,team,origin,team.at,dt)
		Terrain.LIVE_WIRE:
			var phase := Terrain.phase(Terrain.LIVE_WIRE,t)
			if phase>=0. and phase<Terrain.TRAPS[Terrain.LIVE_WIRE].z and _cross_rect(a,b,l.apron.size*(.5/l.unit)):
				_trap(board,team,Terrain.LIVE_WIRE,l.pivot,"wire_cycle")
		Terrain.TOWER:
			_slab_contact(board,team,origin,hit)
