extends RefCounted
## Read-only pose sampling. All timings and hits still belong to the battle.
const ROOT := "res://battle/native/skill_pose/"
const CELL := Vector2(31,32)
const COLUMNS := 8
# The wind-up and recovery use the existing two views of the skill sheet.
# Borrow the raised sword in the hold cycle between the backswing and extension.
const CUT_FRAMES := [40,39,47,41,42,43,44,45]
const CUT_END_MS := [45,85,130,192,267,330,388,435]
const CUT_STEP := [-.85,-.52,.38,1.52,1.25,.64,.15,0.]
# Hand and tip are in front-view source pixels. The back sheet is two rows higher.
const GRIP := [Vector2(13,15),Vector2(15,18),Vector2(19,16),Vector2(21,17),Vector2(22,19),Vector2(19,18)]
const TIP := [Vector2(6,12),Vector2(13,10),Vector2(25,10),Vector2(29,16),Vector2(29,22),Vector2(25,12)]
static var _clips: Dictionary = {}
static var _sheets: Dictionary = {}
static var _fx: Dictionary = {}
const FX_CELL := Vector2(112,96)
const FX_MARGIN := Vector2(24,32)


static func _cell(clip: Dictionary, elapsed_ms: int, back: bool) -> Rect2:
	var start := int(clip.back if back else clip.front)
	var n := 0
	for duration in clip.ms:
		if elapsed_ms < int(duration): break
		elapsed_ms -= int(duration)
		n += 1
	var index := start + mini(n,clip.ms.size()-1)
	return _region(index)


static func _region(index: int) -> Rect2:
	return Rect2(Vector2(index % COLUMNS,floori(float(index)/COLUMNS))*CELL,CELL)


static func clips(id: String) -> Dictionary:
	if _clips.is_empty():
		_clips = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"clips.json"))
	return _clips.get(id,{})


static func sheet(id: String) -> Texture2D:
	if not _sheets.has(id):
		if _sheets.size()>=16: _sheets.erase(_sheets.keys().front())
		_sheets[id] = load(ROOT+id+".png")
	return _sheets[id]


# Aseprite supplies six unequal durations, including a short blink. The
# detailed portrait and small combat sheets share these front-view timings.
static func idle_index(clip: Dictionary, time: float, back := false) -> int:
	var start := int(clip.back if back else clip.front)
	var elapsed := posmod(floori(time*1000.+.00001),int(clip.length))
	for i in clip.ms.size():
		if elapsed<int(clip.ms[i]): return start+i
		elapsed -= int(clip.ms[i])
	return start


static func idle(board, member: Dictionary, at: Vector2, span: float, velocity: Vector2) -> Dictionary:
	var id := str(member.id)
	var data := clips(id)
	if not data.has("idle"): return {}
	var time := float(board.clock)+.167*int(member.get("_serial",0))
	var heading: Vector2 = member.get("facing",velocity)
	var back := heading.y<0. if member.has("post_id") else velocity.y< -100.
	var index := idle_index(data.idle,time,back)
	var aspect: float = 1./board.DrawerScale.x if board.drawer_open else 1.
	var pitch := Vector2(aspect,1.)*(span/float(data.height))
	var pivot := Vector2(data.center[0],data.center[1])
	var extent := CELL*pitch
	if heading.x<0.:
		pivot.x = CELL.x-pivot.x
		extent.x *= -1.
	return {"tex":sheet(id),"source":_region(index),
		"rect":Rect2(at-Vector2(0,span*.1)-pivot*pitch,extent)}


static func frame(board, m: Dictionary, at: Vector2, span: float, texture: Texture2D) -> Dictionary:
	var casting := bool(m.get("casting",false))
	var start := float(m.get("pose_start",-1.0))
	var swing := -1
	var skill := bool(m.get("swing_skill",false))
	var swing_start := float(m.get("swing_start",-1.0))
	if not casting and swing_start >= 0.0:
		var elapsed: float = board.clock-swing_start
		# The opening freeze advances only the caster and its wave.
		if skill: elapsed += float(m.pose_lead)
		var elapsed_ms := roundi(elapsed*(1000.0 if skill else 1700.0))
		for i in CUT_END_MS.size():
			if elapsed_ms < CUT_END_MS[i]:
				swing = i
				break
	var attacking: bool = float(m.get("action_until",0.))>board.clock and swing<0
	if texture == null or (not casting and start < 0.0 and swing < 0 and not attacking): return {}
	var id := str(m.id)
	var data := clips(id)
	if data.is_empty(): return {}
	var clip: Dictionary = data.skill
	var release := int(data.release)
	var now := float(board.clock)
	var ms := roundi((now-start+float(m.get("pose_lead",0.0)))*1000.0)
	var active_until := float(m.get("active_until",0.0))
	if swing >= 0:
		ms = 0
	elif casting:
		# Stretch just the wind-up across the banner. At release frame 3 starts
		# immediately, including for automatic skills without a banner.
		var progress := clampf(board.skill_show.elapsed / board.skill_show.DURATION,0.0,1.0)
		ms = mini(release-1,floori(progress*release))
	elif data.has("tired") and now >= active_until and now < float(m.get("rest_until",0.0)):
		clip = data.tired
		ms = roundi((now-active_until)*1000.0)
	elif ms < 0:
		return {}
	elif ms+release < int(clip.length):
		ms += release
	elif now < active_until and data.has("hold"):
		ms -= int(clip.length)-release
		clip = data.hold
		ms %= int(clip.length)
	elif attacking and data.has("attack"):
		clip = data.attack
		ms = floori(clip.length*clampf(1.-(m.action_until-now)/.19,0.,.999))
	else:
		return {}

	var aim: Vector2 = m.get("aim",Vector2.RIGHT)
	if swing >= 0: aim = m.swing_facing
	var back := aim.y < -0.50
	var source := _cell(clip,ms,back) if swing < 0 else _region(CUT_FRAMES[swing]+(50 if back else 0))
	# center and height are measured from the visible 15x16 idle, including
	# its offset inside the larger cell. Never scale to the tip of the weapon.
	var aspect: float = 1.0/board.DrawerScale.x if board.drawer_open else 1.0
	var pitch := Vector2(aspect,1.0)*(span/float(data.height))
	var pivot := Vector2(data.center[0],data.center[1])
	var size := CELL*pitch
	if aim.x < -0.01:
		pivot.x = CELL.x-pivot.x
		size.x = -size.x
	var center := at-Vector2(0,span*0.10)
	var pose := {"tex":sheet(id),"source":source}
	if swing >= 0:
		var step := Vector2(-pitch.x if size.x < 0.0 else pitch.x,pitch.y)
		center += aim*float(CUT_STEP[swing])*pitch
		if swing < GRIP.size():
			var offset := Vector2(.5,.5-(2.0 if back else 0.0))-Vector2(data.center[0],data.center[1])
			pose["grip"] = center+(GRIP[swing]+offset)*step
			pose["tip"] = center+(TIP[swing]+offset)*step
			pose["power"] = (1.0 if skill else .54)*[.46,.66,.94,1.,.88,.44][swing]
			pose["sweep"] = signf(step.x)*[0.,0.,.81,1.14,.84,0.][swing]
	pose["rect"] = Rect2(center-pivot*pitch,size)
	# The supplied effects sheet has the same column/frame index and a
	# different transparent margin. Keep the art attached to the hand on
	# either facing. SilverAsh has a separate timed sword trail.
	if swing<0 and not m.get("founder",false) and clip!=data.get("tired",{}):
		if not _fx.has(id):
			if _fx.size()>=12: _fx.erase(_fx.keys().front())
			_fx[id] = load(ROOT+id+"_fx.png")
		var margin := FX_MARGIN
		var extent := FX_CELL*pitch
		if size.x<0.:
			margin.x = FX_CELL.x-CELL.x-margin.x
			extent.x *= -1.
		pose["fx"] = _fx[id]
		pose["fx_source"] = Rect2(source.position/CELL*FX_CELL,FX_CELL)
		pose["fx_rect"] = Rect2(pose.rect.position-margin*pitch,extent)
	return pose


static func draw_effect(board, pose: Dictionary) -> void:
	if pose.has("fx"):
		board.draw_texture_rect_region(pose.fx,pose.fx_rect,pose.fx_source,Color(1,1,1,.88))
