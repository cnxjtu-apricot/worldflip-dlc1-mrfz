extends RefCounted
const Pose := preload("res://battle/skill_pose.gd")
## Screen-space ink and alpha masks come from the same paintings as the field.
const LIGHT := preload("res://assets/beacon/native/starting_effect_e.png")
const HALO := preload("res://assets/beacon/native/starting_effect_a.png")
const SWEEP := preload("res://battle/native/pf_spin/part_010.png")
const STREAK := preload("res://assets/promotion/native/amulet_get_l.png")
const SPARK := preload("res://assets/promotion/native/amulet_get_c.png")
# Texture regions keep each flash anchored to its ignition point. Adjacent
# frames have different silhouettes, pivots and extents in the painted atlas.
const HITS := preload("res://battle/art/fields/hits.png")
const SURGES := preload("res://battle/art/fields/surges.png")
const CELLS := [
	Rect2(35,54,204,204),Rect2(282,0,337,303),Rect2(623,0,310,299),Rect2(984,12,263,274),
	Rect2(24,304,225,279),Rect2(291,306,328,303),Rect2(636,309,315,303),Rect2(971,307,280,305),
	Rect2(26,661,219,234),Rect2(280,617,343,308),Rect2(630,618,322,303),Rect2(968,640,282,278),
	Rect2(32,972,212,214),Rect2(249,938,355,309),Rect2(606,934,325,305),Rect2(963,929,285,317)]
const PIVOTS := [Vector2(.50,.50),Vector2(.24,.51),Vector2(.26,.52),Vector2(.04,.53),
	Vector2(.50,.50),Vector2(.30,.52),Vector2(.23,.52),Vector2(.04,.50)]
const SHOTS := [
	Rect2(12,70,736,168),Rect2(781,67,742,169),Rect2(12,287,742,207),Rect2(784,283,752,218),
	Rect2(14,510,740,236),Rect2(773,507,755,239),Rect2(15,789,739,193),Rect2(784,785,740,195)]
const RESPONSE := {
	"ranged":Vector2(43,.135),"direct":Vector2(72,.16),"skill":Vector2(63,.175),
	"pf":Vector2(95,.23),"kill":Vector2(91,.22),"break":Vector2(110,.25),
	"down":Vector2(122,.28),"final":Vector2(149,.30),"hurt":Vector2(61,.20)}


static func enemy_scale(foe: Dictionary, area: Rect2, zoom: float) -> float:
	var floor_px := 50.0 if foe.kind=="boss" else (46.0 if foe.kind=="heavy" else 37.0)
	return maxf(foe.radius*5.25/112.,floor_px/zoom/maxf(area.size.x,area.size.y))


static func _cel(board, field: Transform2D, index: int, at: Vector2, angle: float, extent: Vector2,
		tint := Color.WHITE, pivot := Vector2(.5,.5), streak := false) -> void:
	board.draw_set_transform_matrix(field*Transform2D(angle,at))
	var rect := Rect2(-pivot*extent,extent)
	board.draw_texture_rect_region(SURGES if streak else HITS,rect,SHOTS[index] if streak else CELLS[index],tint)


static func _light(board, field: Transform2D, art: Texture2D, at: Vector2, size: Vector2, color: Color) -> void:
	board.draw_set_transform_matrix(field)
	board.draw_texture_rect(art,Rect2(at-size*.5,size),false,color)


static func contact(board, field: Transform2D, e: Dictionary) -> void:
	var hurt: bool = e.kind=="hurt"
	var style: String = e.get("reaction","hurt")
	var spec: Vector2 = RESPONSE[style]
	var t := clampf((board.clock-e.start)/spec.y,0.,1.)
	if t>=1.: return
	var angle: float = e.direction.angle()
	var origin: Vector2 = e.get("point",e.a)
	var force := float(e.size) if hurt else 1.0
	var heavy: bool = e.get("heavy",force>1.1)
	var diameter: float = spec.x*force*(.70+.30/board.zoom)
	var expansion := 1.-(1.-t)*(1.-t)
	var alpha := 1.-smoothstep(.27,1.,t)
	var step := 0 if t<.13 else (1 if t<.39 else (2 if t<.67 else 3))
	var color := Color("#ff7967") if hurt else Color("#ffcd74")
	if style=="break": color = Color("#8efffd")
	if t<.38:
		_light(board,field,LIGHT,origin,Vector2.ONE*diameter*.82,Color(color,.31*(1.-t/.38)))
	if heavy:
		var ring := Vector2.ONE*diameter*(.7+expansion*.94)
		_cel(board,field,12+mini(3,int(t*4.8)),origin,angle,ring,Color(color.lightened(.58),alpha*.77))
	var id := step+(8 if hurt else 0)
	var pivot: Vector2 = PIVOTS[step+(4 if hurt else 0)]
	var size := diameter*(.57 if step==0 else .69+.44*expansion)
	var offset: Vector2 = e.direction*diameter*.21*maxf(t-.26,0.)
	_cel(board,field,id,origin+offset,angle,Vector2(size,size*.90),Color(1,1,1,alpha),pivot)
	board.draw_set_transform_matrix(field)


static func attack(board, effect: Dictionary, phase: float, tone: Color) -> void:
	var field := Transform2D(0,(board.DrawerScale if board.drawer_open else Vector2.ONE)*board.zoom,0,Vector2.ZERO)
	var a: Vector2 = effect.a
	var b: Vector2 = effect.b
	var span: float = effect.size
	var axis := a.direction_to(b)
	var angle := axis.angle()
	var unit: float = 1.0/board.zoom
	var fade := 1.-smoothstep(.32,1.,phase)
	var ink := Color(1,1,1,fade)
	var time: float = board.clock-effect.start
	var beat := int(time*21.)%2
	var stage := mini(3,int(phase*4.8))
	var length := a.distance_to(b)
	match effect.kind:
		"slash","fan","truesilver":
			var close: bool = effect.kind=="slash"
			var reach := span*(.82+.18*sqrt(phase))
			var extent := Vector2(reach*.94,reach*1.57)
			var center := (b if close else a)+axis*reach*(.08 if close else .54)
			_cel(board,field,4+stage,center,angle+(phase-.35)*.36,extent,ink)
		"electric","chain":
			var width := clampf(length*.31,29,54)
			_cel(board,field,2+beat,(a+b)*.5,angle,Vector2(length,width),ink,Vector2(.5,.5),true)
		"spray":
			var tip := a.lerp(b,.78+.22*smoothstep(0.,.2,phase))
			var swell := Vector2(a.distance_to(tip),span*(.87+.33*sin(phase*PI)))
			_cel(board,field,4+beat,(a+tip)*.5,angle,swell,ink,Vector2(.5,.56),true)
		"bolt","shots":
			var grip := minf(length*.36,14.)
			var distance := lerpf(grip,length,phase)
			var tail := minf(distance-grip*.72,42.+10.*unit)
			_cel(board,field,0,a+axis*distance,angle,Vector2(tail,tail*.38),Color.WHITE,Vector2(.88,.5),true)
		"arts_burst","arts_mark","volcano","storm":
			var mark: bool = effect.kind=="arts_mark"
			var size := span*(1.6-.9*phase if mark else 1.+1.08*sqrt(phase))
			_light(board,field,LIGHT,b,Vector2.ONE*size*1.4,Color(tone,fade*.54))
			_cel(board,field,12+(3-stage if mark else stage),b,angle,Vector2.ONE*size,Color(tone,fade))
		"line","dash":
			var dash: bool = effect.kind=="dash"
			var from := a.lerp(b,phase*.80 if dash else phase*.38)
			var wide := maxf(14.*unit,span*2.6)
			_cel(board,field,6+beat if dash or tone.g>tone.b else 1,(from+b)*.5,angle,
				Vector2(from.distance_to(b),wide),ink,Vector2(.5,.5),true)
		_:
			var diameter := span*(.72+1.52*phase)
			_light(board,field,HALO,a,Vector2.ONE*diameter,tone)
	board.draw_set_transform_matrix(field)


static func prepare(board, texture: Texture2D, target := Vector2i.ZERO) -> Dictionary:
	# Nearest sampling is essential for operators, but aliases the 200px painted
	# props at deep zoom. Downsample a prop just once per board and target size.
	var key := "%d:%s" % [texture.get_instance_id(),target]
	if board.visual_cache.has(key):
		return board.visual_cache[key]
	var image := texture.get_image()
	if image.is_compressed(): image.decompress()
	var art := texture
	if target != Vector2i.ZERO:
		image.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
		art = ImageTexture.create_from_image(image)
	var area := image.get_used_rect()
	# Retain partial alpha on leaves and soft silhouettes. A binary mask would
	# turn the faintest pixels from downsampling into opaque speckles.
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data().to_int32_array()
	for i in pixels.size():
		pixels[i] |= 0xffffff
	var mask := Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels.to_byte_array())
	var result := {"art":art,"mask":ImageTexture.create_from_image(mask),"area":Rect2(area)}
	board.visual_cache[key] = result
	return result


static func wake(board, team: Dictionary, tone: Color) -> void:
	# Only light the most recent physics steps, independent of slot spacing.
	var scale_px: float = 1.0/board.zoom
	var field := Transform2D(0,(board.DrawerScale if board.drawer_open else Vector2.ONE)*board.zoom,0,Vector2.ZERO)
	var head: Vector2 = team.at
	for i in mini(8,team.tail.size()):
		var next: Vector2 = team.tail[i]
		var length := head.distance_to(next)
		if length > 1.0 and length < 100.0:
			var fade := 1.0 - float(i)/8.0
			var width := (11.0+5.0*scale_px)*fade
			var extent := Vector2(length+width*1.1,width)
			board.draw_set_transform_matrix(field*Transform2D(head.angle_to_point(next),(head+next)*.5))
			board.draw_texture_rect(LIGHT,Rect2(-extent*.5,extent),false,Color(tone,fade*.64))
			var glint := Vector2(extent.x,width*.30)
			board.draw_texture_rect(LIGHT,Rect2(-glint*.5,glint),false,Color(tone.lightened(.56),fade*.86))
		head = next
	board.draw_set_transform_matrix(field)


static func actor(board, tex: Texture2D, at: Vector2, span: float, tone: Color, tint: Color, aura: Color, active: bool, member: Dictionary = {}, velocity := Vector2.ZERO) -> void:
	var frame := prepare(board,tex)
	var source: Rect2 = frame.area
	var aspect: float = 1.0/board.DrawerScale.x if board.drawer_open else 1.0
	var ink := Vector2(span*aspect*source.size.x/source.size.y,span)
	var center := at - Vector2(0,span*.10)
	var rect := Rect2(center-ink*.5,ink)
	var pose := {}
	if member.get("trial_operator",false):
		pose = Pose.frame(board,member,at,span,tex)
		if pose.is_empty(): pose = Pose.idle(board,member,at,span,velocity)
		if not pose.is_empty():
			tex = pose.tex
			frame = prepare(board,tex)
			source = pose.source
			rect = pose.rect
	var unit: float = 1.0/board.zoom
	var edge := Vector2(aspect,1.0)*(unit+0.8)
	if aura.a > 0.0:
		var glow := Vector2(aspect,1.0)*span*(1.39+sin(board.clock*6.0)*.04)
		board.draw_texture_rect(HALO,Rect2(center-glow*.5,glow),false,Color(aura,.82))
		if active and member.get("skill_kind","") != "silver_slash":
			var field := Transform2D(0,(board.DrawerScale if board.drawer_open else Vector2.ONE)*board.zoom,0,Vector2.ZERO)
			board.draw_set_transform_matrix(field*Transform2D(board.clock*4.5,center))
			board.draw_texture_rect(SWEEP,Rect2(-glow*.54,Vector2(glow.x*1.08,glow.y*.54)),false,aura)
			board.draw_set_transform_matrix(field)
	# A short trail moves with the hand after a fast bounce. The large
	# crescent stays on the actual hit location in world space.
	if pose.has("tip") and pose.sweep != 0.:
		var ray: Vector2 = (pose.tip-pose.grip)*(1.+.25*pose.power)
		var trail := PackedVector2Array()
		var ink_trail := PackedColorArray()
		for i in 13:
			var u := float(i)/12.
			trail.append(pose.grip+ray.rotated(-pose.sweep*u)*(1.0-.17*u))
			ink_trail.append(Color(.55,.96,1.,.85*pose.power*(1.-u)))
		board.draw_polyline_colors(trail,ink_trail,.045*span,true)
	var shadow := rect
	shadow.position.y += edge.y*2.1
	board.draw_texture_rect_region(frame.mask,shadow,source,Color("#091121d0"))
	var outline := Color(tone.lightened(.4),.95) if aura.a == 0.0 else aura.lightened(.26)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		board.draw_texture_rect_region(frame.mask,Rect2(rect.position+axis*edge,rect.size),source,outline)
	board.draw_texture_rect_region(tex,rect,source,tint)
	Pose.draw_effect(board,pose)
	if pose.has("tip"):
		# Short glint attached to the painted blade, separate from the travelling slash.
		var power: float = pose.power
		var blade: Vector2 = pose.tip-pose.grip
		var hilt: Vector2 = pose.grip+blade*.28
		var tip: Vector2 = pose.tip+blade*.25*power
		var half := blade.normalized().orthogonal()*span*.054
		board.draw_line(hilt,tip,Color(.06,.68,1.,.40*power),span*.115,true)
		board.draw_colored_polygon(PackedVector2Array([hilt+half,tip+blade*.12,hilt-half]),
			Color(.68,.96,1.,power))
		board.draw_line(hilt+half*.42,tip,Color(1.,1.,1.,power),span*.032,true)


static func impact(board, item: Dictionary, field: Transform2D, flash: float) -> void:
	if not item.has("hit_at"): return
	var charged: bool = item.type == "relay"
	var strength: float = item.strength
	var color := Color("#6cfff5") if charged else Color("#ffca77")
	var elapsed := 1.0-flash
	var spread := 1.0-flash*flash
	var height: float = strength*(22.0+28.0/board.zoom)
	var origin: Vector2 = item.hit_at
	var axis: Vector2 = item.departure
	var size := Vector2.ONE*height*(.92+spread*.36)
	board.draw_texture_rect(LIGHT,Rect2(origin-size*.5,size),false,Color(color,flash*flash*.94))
	# A short fan departs along the actual outgoing velocity, even on a rail.
	for i in [-2,-1,0,1,2]:
		var direction := axis.rotated(i*.61)
		var reach: float = height*[1.16,.89,.68][absi(i)]
		var tip := origin+direction*reach*(.16+spread*.84) + Vector2.DOWN*elapsed*elapsed*8
		var streak := Vector2(reach*.18,reach*(.24+.62*flash))
		board.draw_set_transform_matrix(field*Transform2D(direction.angle()+PI*.5,tip))
		board.draw_texture_rect(STREAK,Rect2(-streak*.5,streak),false,Color(color.lightened(.3),flash))
		if not charged and i%2 == 0:
			var spark := Vector2(streak.y*.60,streak.x*1.1)
			board.draw_set_transform_matrix(field*Transform2D(direction.angle(),tip))
			board.draw_texture_rect(SPARK,Rect2(-spark*.5,spark),false,Color(1,1,1,flash*.85))
	board.draw_set_transform_matrix(field)
