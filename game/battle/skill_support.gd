extends RefCounted
## World-space spell cues. Their clocks belong to the attack, independent of the banner.
## charge_yellow and strengthen_yellow use the host's skill_presentation graphs.
## The two green clips and buff chevron come from common/support_impacts.
## The violet orbit uses the warlock's native crystal cels 003–006, arcs 002/010 and ring 026.
const Clip := preload("res://assets/promotion/native_effect_clip.gd")
const Sprites := preload("res://battle/field_sprites.gd")
const CRYSTALS := [
	preload("res://battle/native/skill_support/crystal_a.png"),
	preload("res://battle/native/skill_support/crystal_b.png"),
	preload("res://battle/native/skill_support/crystal_c.png"),
	preload("res://battle/native/skill_support/crystal_d.png"),
]
const VIOLET_ARC := preload("res://battle/native/skill_support/arc_violet.png")
const BLUE_ARC := preload("res://battle/native/skill_support/arc_blue.png")
const RIPPLE := preload("res://battle/native/skill_support/ripple.png")
const CHEVRON := preload("res://battle/native/skill_support/buff_chevron.png")
const VIOLET := Color("#d5a5ff")
const MINT := Color("#76ffb6")
const GOLD := Color("#ffca56")


# Keep the buff attached to the operator even between legal targets.
static func sustain(board, field: Transform2D, at: Vector2, span: float, arts: bool,
		age: float, strength: float) -> void:
	if arts:
		for i in 3:
			var a := age*3.9+i*TAU/3.
			var point := at + Vector2(cos(a)*.79,sin(a)*.65-.10)*span
			var art: Texture2D = CRYSTALS[(i+floori(age*7.))%CRYSTALS.size()]
			_sprite(board,field,VIOLET_ARC,point,Vector2(.56,.25)*span,a+PI*.5,Color(VIOLET,.63*strength))
			_sprite(board,field,Sprites.LIGHT,point,Vector2.ONE*span*.52,0.,Color(VIOLET,.72*strength))
			_sprite(board,field,art,point,Vector2(.23,.32)*span,a*.47,Color(1,1,1,strength))
	else:
		var foot := at + Vector2.DOWN*span*.27
		var phase := fposmod(age*1.26,1.)
		var ring := Vector2(1.85,.70)*span
		_sprite(board,field,Sprites.HALO,foot,ring,0.,Color(MINT,.60*strength))
		_sprite(board,field,RIPPLE,foot,ring*(.8+.46*phase),0.,Color(MINT,(1.-phase)*strength))
		for i in 6:
			var p := fposmod(age*1.33+i*.384,1.)
			var point := foot + Vector2((.62+.13*cos(i*2.+p*4.))*(-1. if i%2 else 1.),-1.16*p)*span
			_sprite(board,field,Sprites.STREAK,point,Vector2(.11,.39)*span,0.,Color(MINT,strength*sin(PI*p)))
	board.draw_set_transform_matrix(field)


static func draw(board, effect: Dictionary, phase: float, field: Transform2D) -> void:
	var origin: Vector2 = effect.a
	var target: Vector2 = effect.b
	var direction := origin.direction_to(target)
	if direction.is_zero_approx(): direction = Vector2.UP
	# The cue's working radius is two thirds of a leader. Preserve contact points
	# and keep a small amount of screen-space thickness at the deepest zoom.
	var unit := float(effect.size) * (2./3.) * (.75 + .25 / field.y.length())
	match effect.kind:
		"swift_arts":
			_orbit(board,field,origin,direction,unit,phase)
		"heal_boost":
			_regeneration(board,field,origin,direction,unit,phase)
		"command":
			_command(board,field,origin,direction,unit,phase)
		"swift_hit","heal_hit","power_strike":
			_connect(board,field,origin,target,direction,unit,phase,effect.kind)
	board.draw_set_transform_matrix(field)


static func _sprite(board, field: Transform2D, art: Texture2D, point: Vector2, extent: Vector2,
		angle: float, ink: Color) -> void:
	board.draw_set_transform_matrix(field * Transform2D(angle,point))
	board.draw_texture_rect(art,Rect2(-extent*.5,extent),false,ink)


static func _native(board, field: Transform2D, branch: String, frame: float, point: Vector2,
		scale_by: Vector2, ink: Color) -> void:
	var clip := Clip.load_clip("skill_support",branch,"res://battle/native")
	var mount := field * Transform2D(0,scale_by,0,point)
	for pose in clip.render_poses(floorf(frame)):
		board.draw_set_transform_matrix(mount * pose.transform)
		board.draw_texture(pose.texture,Vector2.ZERO,Color(ink,ink.a * float(pose.alpha)))


static func _orbit(board, field: Transform2D, at: Vector2, facing: Vector2, unit: float, t: float) -> void:
	# The trailing arc lengthens as the three rotating stones accelerate, then scatters.
	var swell := smoothstep(0.,.26,t)
	var release := smoothstep(.69,1.,t)
	var opacity := (1.-release)*(.40+.60*swell)
	var turn := facing.angle() + t*(1.5+7.2*t)
	var center := at + Vector2.UP*unit*.12
	var radius := unit*(1.55-.34*swell+.55*release)
	for i in 3:
		var angle := turn + i*TAU/3.
		var arc_angle := angle - (.34+.25*t)
		var arc_at := center + Vector2.from_angle(arc_angle)*radius*.91
		var size := Vector2(.95+.73*t,.47)*unit
		_sprite(board,field,BLUE_ARC if i==1 else VIOLET_ARC,arc_at,size,arc_angle+PI*.5,Color(1,1,1,.84*opacity))
		var point := center + Vector2.from_angle(angle)*radius
		var index := (i+floori(2.*t+6.*t*t)) % CRYSTALS.size()
		_sprite(board,field,Sprites.LIGHT,point,Vector2.ONE*unit*.96,0,Color(VIOLET,.53*opacity))
		_sprite(board,field,CRYSTALS[index],point,Vector2(.48,.61)*unit,angle*.5,Color(1,1,1,opacity))


static func _regeneration(board, field: Transform2D, at: Vector2, facing: Vector2, unit: float, t: float) -> void:
	# The lower ellipse expands below the treads. The native ribbons then rise on both sides.
	var foot := at + Vector2.DOWN*unit*.49
	var fade := 1.-smoothstep(.58,1.,t)
	var ring := Vector2(3.18,1.08)*unit*(.42+.58*smoothstep(.0,.47,t))
	_sprite(board,field,Sprites.HALO,foot,ring,0,Color(MINT,fade*.86))
	_native(board,field,"enhancing_regeneration",t*96.,at,Vector2(.017,.014)*unit,Color(.70,1,.88,.92))
	for i in 4:
		var angle := facing.angle()+i*PI*.5+t*1.1
		var point := foot + Vector2.from_angle(angle)*ring*.46
		point.y -= unit*1.32*smoothstep(.18+.08*i,1.,t)
		_sprite(board,field,Sprites.STREAK,point,Vector2(.14,.55)*unit,0,Color(MINT,fade))


static func _command(board, field: Transform2D, at: Vector2, facing: Vector2, unit: float, t: float) -> void:
	var alpha := 1.-smoothstep(.62,1.,t)
	var scale_by := Vector2.ONE*unit
	# Preserve the native 17- and 25-frame loops. Frame 25 of strengthen is a blank tail.
	_native(board,field,"charge_yellow",fmod(30.*t,17.),at,scale_by*.0058,Color(1,.83,.42,.77*alpha))
	_native(board,field,"strengthen_yellow",fmod(30.*t,25.),at,scale_by*.028,Color(1,.94,.63,alpha))
	for i in 2:
		var rise := t-i*.16
		if rise < 0.: continue
		var point := at + facing*unit*(.93+.99*rise)
		var size := Vector2(.74,.42)*unit*(1.-.18*i)
		_sprite(board,field,Sprites.LIGHT,point,size*1.65,0,Color(GOLD,.42*alpha))
		_sprite(board,field,CHEVRON,point,size,facing.angle()+PI*.5,Color(1,.93,.76,alpha))


static func _connect(board, field: Transform2D, start: Vector2, end: Vector2, axis: Vector2,
		unit: float, t: float, kind: String) -> void:
	# These cues are emitted at damage/heal time. Show the destination immediately
	# and let the tail catch up. A self heal has no intervening beam.
	var heal := kind=="heal_hit"
	var burst := kind=="power_strike"
	var length := start.distance_to(end)
	var angle := axis.angle()
	var fade := 1.-smoothstep(.26,.89,t)
	if length > .40*unit and fade>0.:
		var from := start + axis*minf(.48*unit,.33*length)
		var tail := from.lerp(end,.83*smoothstep(.02,.83,t))
		var width := minf(.79*unit,.31*length)*(.70+.30*fade)
		var cell := (6+floori(8.*t)%2) if heal else (0 if burst else 1)
		Sprites._cel(board,field,cell,(tail+end)*.5,angle,Vector2(tail.distance_to(end),width),
			Color(1,1,1,fade),Vector2(.5,.5),true)
	if heal:
		_native(board,field,"heal",t*72.,end,Vector2(.0064,.0056)*unit,Color(.48,1,.86,.77))
		return
	var spread := 1.-(1.-t)*(1.-t)
	if burst:
		# A short, single amber impact keeps automatic casts distinct from a manual cut-in.
		var step := mini(3,floori(5.*t))
		var span := unit*(.84+1.10*spread)
		Sprites._cel(board,field,step,end,angle,Vector2.ONE*span,Color(1,1,1,fade),Sprites.PIVOTS[step])
		return
	var ripple := end + Vector2.DOWN*unit*.39
	_sprite(board,field,RIPPLE,ripple,Vector2(1.79,.68)*unit*(.45+spread),0,Color(1,1,1,1.-t))
	_sprite(board,field,Sprites.LIGHT,end,Vector2.ONE*unit*(.83+spread),0,Color(VIOLET,.69*fade))
	for i in 3:
		var direction := axis.rotated((i-1)*1.30)
		var point := end + direction*unit*(.11+.77*spread)
		_sprite(board,field,CRYSTALS[i],point,Vector2(.27,.38)*unit,direction.angle()+PI*.5,Color(1,1,1,fade))
