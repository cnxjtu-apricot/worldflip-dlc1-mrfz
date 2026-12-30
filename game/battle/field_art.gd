extends RefCounted
## Every moving part is posed about its physical pivot. Previews share this
## painter and start with the same open gates and inactive pressure plates.
const Water := preload("res://battle/channel_profile.gd")
const Contact := preload("res://battle/ground_solids.gd")
const Terrain := preload("res://battle/field_terrain.gd")
const SHEET := preload("res://battle/art/fields/courts/field_machines.png")
const CUTS := [
	Rect2i(13,25,283,286), Rect2i(318,113,307,123), Rect2i(634,109,301,129), Rect2i(946,95,305,150),
	Rect2i(7,385,299,179), Rect2i(321,348,299,262), Rect2i(634,378,300,189), Rect2i(943,399,307,153),
	Rect2i(4,728,306,121), Rect2i(318,673,302,218), Rect2i(663,635,240,290), Rect2i(939,697,315,166),
	Rect2i(6,950,304,286), Rect2i(317,1011,308,177), Rect2i(631,1041,308,129), Rect2i(942,1029,311,153)]
const PART := {"wheel":0,"river":1,"canal":2,"hatch":4,"winch":5,"lever":5,"gate":6,"jamb":7,
	"motor":9,"bell":10,"eave":11,"stove":12,"cliff":13,"rail":14,"kerb":14,"slab":15}
static var plates: Dictionary = {}
static var glow:GradientTexture2D

static func _piece(index: int) -> Texture2D:
	if plates.has(index): return plates[index]
	var sheet := SHEET.get_image()
	if sheet.is_compressed(): sheet.decompress()
	var image := sheet.get_region(CUTS[index])
	# Suppress low-coverage paper haze between cutouts. Keep soft alpha
	# along the bevel and preserve the unmodified source sheet in the pack.
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x,y)
			color.a = smoothstep(.52,.87,color.a)
			image.set_pixel(x,y,color)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	plates[index]=ImageTexture.create_from_image(image)
	return plates[index]

static func _stamp(canvas, tex: Texture2D, p: Vector2, size: Vector2, tint:=Color.WHITE) -> void:
	canvas.draw_texture_rect(tex,Rect2(p-size.abs()*.5,size),false,tint)

static func _lit(c, p: Vector2, size: Vector2, tint: Color) -> void:
	if not glow:
		glow=GradientTexture2D.new()
		glow.gradient=Gradient.new()
		glow.gradient.offsets=PackedFloat32Array([0.,.5,1.])
		glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.42),Color(1.,1.,1.,0.)])
		glow.fill=GradientTexture2D.FILL_RADIAL
		glow.fill_from=Vector2(.5,.5)
		glow.fill_to=Vector2(.5,0.)
	_stamp(c,glow,p,size,tint)

static func _rotated(c, base: Transform2D, p: Vector2, size: Vector2, tex: Texture2D, angle: float, ink:=Color.WHITE) -> void:
	c.draw_set_transform_matrix(base*Transform2D(angle,p))
	_stamp(c,tex,Vector2.ZERO,size,ink)
	c.draw_set_transform_matrix(base)

static func _flow(c, l: Dictionary, _base: Transform2D, t: float) -> void:
	var st:Dictionary=l.action
	var beat:=.5+.5*cos(t*7.)
	match int(l.site):
		0:
			if t>=st.get("open_until",0.):
				var full:bool=st.get("briar",0)==0
				var size:=Vector2(l.ford.x*2.2,l.ford.y*(3.1 if full else 1.95))
				_stamp(c,Terrain._art(0,size),Vector2(0,-2),size,Color.WHITE if full else Color("#d2ad83"))
		1:
			var run:bool=t<st.get("wet_until",0.)
			for i in 2:
				var curve:Curve2D=l.channels[i]
				var side:=i*2-1
				var active:bool=run and side==st.wet_side
				for n in (14 if active else 5):
					var progress:=fposmod(n/(14. if active else 5.)-t*(.66 if active else .1),1.)
					var local:Vector2=(curve.sample_baked(progress*curve.get_baked_length())-l.pivot)/l.unit
					local.x+=sin(n*3.7+t)*12.
					var color:=Color("#bdfffd") if active else Color("#fff2b8")
					color.a=sin(PI*progress)*(.86 if active else .45)
					var room:=Water.room(l,i,l.pivot+local*l.unit)
					if room>2.: _lit(c,local,Vector2(9,23)*minf(1.,room/13.),color)
		2:
			var phase:float=st.get("phase",0.)
			var ready:=phase>=2. and phase<4.
			var hooked:bool=st.get("hooked",false)
			if ready or hooked:
				var u:=fposmod(t*1.48,1.) if st.get("wave_side",1)>0 else 1.-fposmod(t*1.48,1.)
				var s:float=u*(l.cable.size()-1)
				var segment:=mini(floori(s),l.cable.size()-2)
				var spot:Vector2=l.cable[segment].lerp(l.cable[segment+1],s-segment)
				_lit(c,(spot-l.pivot)/l.unit,Vector2(72,62),Color("#6cfff1") if hooked else Color(1.,.68,.19,.5+beat*.5))
		3:
			var size:=Vector2(48,36)
			for key:String in ["spike_l","spike_r"]:
				var p:Vector2=(l.device[key].at-l.pivot)/l.unit
				_stamp(c,Terrain._art(3,size),p,size,Color(.51,.54,.6,.76))
				Terrain._danger(c,{"id":3,"size":size,"at":p},t)
		8:
			var rule:Vector4=Terrain.TRAPS[Terrain.LIVE_WIRE]
			var phase:=Terrain.phase(Terrain.LIVE_WIRE,t)
			if phase>=-rule.y and phase<rule.z:
				var extent:Vector2=l.apron.size/l.unit
				var hot:=phase>=0.
				var hue:=Color("#88d5ff") if hot else Color("#ff602a")
				var alpha:=.57+.37*cos(phase*19.)
				# Pulse the copper trench in the actual asphalt. Only the live
				# window carries an arc, and its ends stop at the concrete curbs.
				for k in 9:
					var x:float=(k/8.-.5)*extent.x
					_lit(c,Vector2(x,0),Vector2(extent.x*.39,extent.y*2.4),Color(hue,.25+.31*alpha))
				if hot:
					var arc:=PackedVector2Array()
					for k in 23:
						var f:=k/22.
						arc.append(Vector2((f-.5)*extent.x,extent.y*.46*sin(f*PI)*sin(k*71.38+floor(t*24.)*3.2)))
					c.draw_polyline(arc,Color("#8375ff9c"),6.,true)
					c.draw_polyline(arc,Color("#e4faff"),1.95,true)
		4:
			var dir:int=st.get("belt_side",1)
			var warm:bool=st.get("phase",0.)>=2. and st.get("phase",0.)<4.
			var tint:=Color("#96ffff") if st.get("raised",false) else (Color("#ffdf8c") if warm else Color.WHITE)
			var extent:Vector2=l.apron.size/l.unit
			for i in 5:
				var dx:=fposmod(t*116.+extent.x*i/5.,extent.x)-extent.x*.5
				_lit(c,Vector2(dx*dir,0),Vector2(16,extent.y),Color(tint,.64*(1.-absf(dx)*2./extent.x)))
		5:
			if t>=st.get("calm_until",0.):
				var leaf:=Color("#fff2c4") if l.edition in [1,4] else Color("#ffb773")
				for i in 10:
					var u:=fposmod(i*.38197+t*.36,1.)
					var dir:=Vector2.RIGHT.rotated(u*TAU)
					var at:=dir*(105.+16.*sin(i*3.8+t*2.))
					for j in 3:
						_lit(c,at.rotated(-j*.058),Vector2(9-j*2,7-j),Color(leaf,(.78-j*.21)*sin(PI*u)))
		6:
			for key:String in ["stove-1","stove1"]:
				var p:Vector2=(l.device[key].at-l.pivot)/l.unit
				_lit(c,p+Vector2.DOWN*16.,Vector2(97,80),Color(1.,.56,.13,.23+.16*beat))
			if l.has("heat_path"):
				for n in 7:
					var u:float=fposmod(n/7.+t*.27,1.)
					var pt:Vector2=l.heat_path[0].lerp(l.heat_path[1],u)
					_lit(c,(pt-l.pivot)/l.unit,Vector2(56,65),Color(1.,.64,.13,.15+.13*sin(n*4.+t*5.)))
			for key:String in ["near","far"]:
				var p:Vector2=(l.device[key].at-l.pivot)/l.unit
				var size:Vector2=Vector2.ONE*l.device[key].radius*2.3/l.unit
				var hot:bool=t<st.get(key+"_until",0.)
				if hot:
					_lit(c,p,size*1.23,Color(1.,.64,.32,.58+.09*beat))
					for i in 5:
						var u:=fposmod(i*.21+t*.74,1.)
						var off:=Vector2(cos(i*10.7)*.32,sin(i*2.3)*.19-u*.23)*size.x
						_lit(c,p+off,Vector2(19,36),Color(1.,.98,.90,.55*sin(u*PI)))
		7:
			for key:String in ["rift_l","rift_r"]:
				var p:Vector2=(l.device[key].at-l.pivot)/l.unit
				var flash:=clampf((l.device[key].flash-t)*2.,0.,1.)
				_lit(c,p,Vector2(115,90),Color(.93,.21,1.,.16+.25*beat+.56*flash))
			var rope:Vector2=(l.device.rope.at-l.pivot)/l.unit
			var armed:bool=t<st.get("rope_until",0.)
			var color:=Color("#7ffbff") if armed else Color("#ebacff")
			var u:Vector2=(l.thread[0]-l.pivot)/l.unit
			var v:Vector2=(l.thread[1]-l.pivot)/l.unit
			# The reflected trace can only prime the brightest portion of the
			# thread. Both ends terminate at the silhouettes of the actual rocks.
			var knots:=PackedVector2Array()
			var colors:=PackedColorArray()
			for i in 25:
				var f:=i/24.
				var pt:=u.lerp(v,f)+Vector2.DOWN*sin(f*PI)*(2.3+sin(f*11.-t*3.)*(2.5 if armed else .65))
				var alpha:=1.-smoothstep(7.,l.device.rope.radius*1.8/l.unit,pt.distance_to(rope))
				knots.append(pt)
				colors.append(Color(color,(.62 if armed else .32)+.38*alpha))
			c.draw_polyline_colors(knots,colors,2.3 if armed else 1.4,true)
			_lit(c,rope,Vector2(84,56),Color(color,(.51 if armed else .16)+.12*beat))
			var flow:=fposmod(t*.49,1.)
			_lit(c,u.lerp(v,flow),Vector2(23,16),Color(color,.79*sin(flow*PI)))

static func _body(c,l: Dictionary,base: Transform2D,s: Dictionary,t: float) -> void:
	var id:String=s.id
	var st:Dictionary=l.action
	var a:Vector2=(s.a-l.pivot)/l.unit
	var b:Vector2=(s.b-l.pivot)/l.unit
	var p:Vector2=(a+b)*.5
	var diameter:float=s.radius*2./l.unit
	var size:=Vector2(diameter+a.distance_to(b),diameter)
	var angle:float=(b-a).angle()
	var pulse:=.68+.29*cos(t*8.)
	var ink:=Color.WHITE
	var lift:=0.
	if s.kind=="slab":
		var phase:float=st.get("slab_phase",0.)
		if s.disabled or st.get("slab_side",0)!=(-1 if id=="slab_l" else 1) or phase>=1.81: return
		_lit(c,p,size*Vector2(1.4,2.1),Color(1.,.23,.07,pulse*.59))
		if phase>=1.45:
			var u:float=clampf((phase-1.45)/.36,0.,1.)
			for i in 14:
				var dir:=Vector2.RIGHT.rotated(i*2.41)
				var dust:=p+dir*(size*.41+Vector2.ONE*23.*u)
				_lit(c,dust,Vector2.ONE*(24.+u*27.),Color(1.,.85,.63,.74*(1.-u)))
		return
	var tex:=_piece(PART[s.kind])
	if angle>PI*.5: angle-=PI
	if angle< -PI*.5: angle+=PI
	match s.kind:
		"wheel":
			size*=1.09
			angle=st.get("angle",0.)
			_lit(c,p,size*1.7,Color("#07506080"))
		"river": size*=Vector2(1.03,1.05)
		"bell":
			size*=Vector2(1.,1.24)
			lift=5.
			angle=sin(t*30.)*.19*clampf((l.device[id].flash-t)*2.,0.,1.)
		"gate":
			if s.disabled: return
			size.y*=1.78
			lift=4.
		"lever","eave":
			var side:=-1 if id.ends_with("_l") else 1
			var target:bool=side==st.get("target_side" if s.kind=="eave" else "gate_side",-1)
			if target and t>=st.get("calm_until",0.) and t>=st.get("lock_until",0.):
				_lit(c,p,size*2.17,Color(1.,.68,.21,pulse))
				ink=Color(1.35,1.21,.97)
			else: ink=Color("#aca1a7")
			size.y*=1.25
		"stove":
			size=Vector2(size.y,size.x)*Vector2(1.22,1.)
			angle=0.
			_lit(c,p,size*1.76,Color(1.,.4,.08,pulse))
		"motor": size.y*=1.18
	_rotated(c,base,p+Vector2(1,4),size,tex,angle,Color("#140e1579"))
	_rotated(c,base,p-Vector2(0,lift),size,tex,angle,ink)
	var alpha:float=clampf((l.device[id].flash-t)*2.,0.,1.)
	if alpha>0.: _lit(c,p,size*1.7,Color(.63,1.,.98,alpha))

static func draw(c,l:Dictionary,field:Transform2D,t:float,board=null) -> void:
	if not l.has("device"): return
	var base:=field*Transform2D(0.,Vector2.ONE*l.unit,0.,l.pivot)
	c.draw_set_transform_matrix(base)
	_flow(c,l,base,t)
	for s:Dictionary in l.solids:
		if s.get("moving",false): _body(c,l,base,s,t)
		elif l.device.has(s.id) and s.kind in ["lever","eave","bell","stove","motor","winch"]:
			var p:Vector2=(s.a.lerp(s.b,.5)-l.pivot)/l.unit
			var alpha:=clampf((l.device[s.id].flash-t)*2.,0.,1.)
			var side:=-1 if s.id.ends_with("_l") else 1
			if s.kind=="lever" and l.action.get("gate_side",-1)==side and t>=l.action.get("lock_until",0.):
				_lit(c,p,Vector2(63,82),Color(1.,.66,.13,.63+.23*cos(t*6.)))
			if s.kind=="eave" and l.action.get("target_side",-1)==side and t>=l.action.get("calm_until",0.):
				_lit(c,p,Vector2(92,98),Color(1.,.71,.25,.51+.25*cos(t*5.)))
			if alpha>0.: _lit(c,p,Vector2(122,128),Color(.65,1.,.94,alpha))
	c.draw_set_transform_matrix(field)
	if board==null: return
	for team:Dictionary in board.teams:
		if team.highland or team.members.is_empty(): continue
		if team.has("echo_at") and Contact._inside(l,team.echo_at,12.,0.) and Contact.clear(l,team.echo_at,9.,false):
			var free:=Contact._inside(l,team.echo_at,27.,0.) and Contact.clear(l,team.echo_at,24.,false)
			_stamp(c,Terrain.HALO,team.echo_at,Vector2.ONE*(60. if free else 32.),Color("#ba88ff") if free else Color("#ba88ff88"))
		if t<team.get("echo_until",0.) or t<team.get("heat_until",0.):
			var color:=Color("#ffc139") if l.site==6 else Color("#abfff3")
			_stamp(c,Terrain.HALO,team.at,Vector2.ONE*board.Radius*4.,color)
