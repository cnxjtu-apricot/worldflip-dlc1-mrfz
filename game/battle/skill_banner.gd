extends RefCounted
## Composited over the playfield in 720 x 1280 screen coordinates.
## The host's SkillBanner supplies the prism, type, opening spark and tile rhythm.
const PRISM := preload("res://battle/native/cast_banner/prism_ribbon.png")
const TITLE := preload("res://battle/native/cast_banner/expedition_cast_display.ttf")
const RING := preload("res://battle/native/cast_banner/part_008.png")
const SPARK := preload("res://battle/native/cast_banner/part_000.png")
const CUTIN_PATH := "res://battle/native/cast_banner/%s.png"
# Left, top and width in the banner. The robot's sensor sits lower than the faces.
const FRAMING := {
	"char_4235_thumpy": Vector3(49,-111,613),
	"char_237_gravel": Vector3(87,-79,537),
	"char_4051_akkord": Vector3(68,-81,575),
	"char_122_beagle": Vector3(85,-69,541),
	"char_4247_oxi": Vector3(108,-74,508),
	"char_600_cpione": Vector3(107,-87,506),
	"char_1028_texas2": Vector3(74,-95,563),
	"char_4072_ironmn": Vector3(70,-96,571),
	"char_4171_wulfen": Vector3(54,-112,603),
	"char_194_leto": Vector3(74,-94,563),
	"char_416_zumama": Vector3(73,-95,565),
	"char_1051_headb2": Vector3(56,-110,599),
	"char_4126_fuze": Vector3(50,-114,611),
	"char_127_estell": Vector3(68,-100,575),
	"char_1039_thorn2": Vector3(84,-86,543),
	"char_4164_tecno": Vector3(94,-82,523),
	"char_1014_nearl2": Vector3(82,-91,547),
	"char_289_gyuki": Vector3(84,-89,543),
	"char_508_aguard": Vector3(54,-113,603),
	"char_4048_doroth": Vector3(77,-96,557),
	"char_609_acguad": Vector3(101,-84,518),
	"char_4123_ela": Vector3(107,-95,515),
	"char_4063_quartz": Vector3(74,-98,563),
	"char_458_rfrost": Vector3(110,-89,506),
	"char_172_svrash": Vector3(18,-89,642),
	"char_107_liskam": Vector3(45,-77,638),
	"char_277_sqrrel": Vector3(31,-75,627),
	"char_278_orchid": Vector3(42,-83,654),
	"char_285_medic2": Vector3(39,-103,554),
	"char_502_nblade": Vector3(53,-109,600),
	"char_503_rang": Vector3(47,-82,625),
	"char_235_jesica": Vector3(56,-106,585),
	"char_118_yuki": Vector3(34,-80,625),
	"char_102_texas": Vector3(42,-95,618),
	"char_112_siege": Vector3(105,-64,485),
	"char_180_amgoat": Vector3(59,-93,592),
	"char_291_aglina": Vector3(53,-86,620),
}
const FIELD := Rect2(0,112,720,1010)
const SLOPE := 0.105
const BODY := [
	Vector2(-54,80),Vector2(67,80),Vector2(67,66),Vector2(138,66),
	Vector2(138,79),Vector2(229,79),Vector2(229,65),Vector2(334,65),
	Vector2(334,83),Vector2(449,83),Vector2(449,68),Vector2(535,68),
	Vector2(535,79),Vector2(662,79),Vector2(662,68),Vector2(774,68),
	Vector2(774,271),Vector2(-54,271)
]
const PLATE := [
	Vector2(-40,234),Vector2(116,234),Vector2(131,220),Vector2(603,220),
	Vector2(618,233),Vector2(762,233),Vector2(762,304),Vector2(670,304),
	Vector2(654,320),Vector2(92,320),Vector2(79,308),Vector2(-40,308)
]
static var _display: FontVariation
static var _portraits := {}


static func cutin(id: String) -> Texture2D:
	# The banner draws only a few operators per battle. Keep recent full-size
	# art warm, without loading all 473 sheets at title-screen startup.
	if not _portraits.has(id):
		var path := CUTIN_PATH % id
		if not ResourceLoader.exists(path): return null
		if _portraits.size()>=4: _portraits.erase(_portraits.keys().front())
		_portraits[id] = load(path)
	return _portraits[id]

static func _font() -> Font:
	if not _display:
		var fallback := SystemFont.new()
		fallback.font_names = ["Microsoft YaHei UI","Noto Sans CJK SC","PingFang SC","sans-serif"]
		fallback.font_weight = 800
		_display = FontVariation.new()
		_display.base_font = TITLE
		_display.fallbacks = [fallback]
	return _display

static func _face(id: String) -> Texture2D:
	var path := "res://assets/actors/%s/portrait.png" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _text(c: Control, text: String, at: Vector2, width: float, size: int, ink: Color) -> void:
	var face := _font()
	var span := face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var px := maxi(1, floori(size * minf(1.0,width/maxf(1.0,span))))
	c.draw_string(face,at+Vector2(1,3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0.02,0.04,0.12,ink.a*0.8))
	c.draw_string(face,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

static func _spark(c: Control, origin: Vector2, p: float) -> void:
	var u := clampf(p / 0.32,0.0,1.0)
	var alpha := smoothstep(0.0,0.10,u)*(1.0-smoothstep(0.28,1.0,u))
	if alpha <= 0.0: return
	for art: Texture2D in [RING,SPARK]:
		var span := Vector2.ONE * (lerpf(26,133,u) if art == RING else lerpf(60,12,u))
		var box := Rect2(origin - span*0.5,span)
		var visible := box.intersection(FIELD)
		if not visible.has_area(): continue
		var texels := art.get_size()/span
		c.draw_texture_rect_region(art,visible,Rect2((visible.position-box.position)*texels,visible.size*texels),Color(1,1,1,alpha))

# Sample the same sheet in every fragment, so the moving facets rejoin seamlessly.
static func _facet(c: Control, points: Array, shift: Vector2, tint: Color, band := Vector2(0,0.64)) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for v: Vector2 in points:
		vertices.append(v+shift)
		var local_y := (v.y-220.0)/100.0 if band.x > 0.0 else v.y/271.0
		var ty := lerpf(band.x,band.y,local_y)
		uv.append(Vector2((v.x+55.0)/830.0,ty))
	c.draw_polygon(vertices,PackedColorArray([tint]),uv,PRISM)

static func _ribbon(c: Control, p: float, accent: Color) -> void:
	var alpha := smoothstep(0.004,0.045,p)*(1.0-smoothstep(0.925,1.0,p))
	var shine := Color.WHITE.lerp(accent,0.22)
	for i in 30:
		var row := floori(float(i)/6)
		var col := i%6
		var lane := (row*3+col*2)%7
		var enter := clampf(inverse_lerp(float(lane)*0.008,0.22,p),0,1)
		var leave := clampf(inverse_lerp(0.79+float((row*2+col*3)%7)*0.011,1.0,p),0,1)
		var arrival := pow(1.0-enter,2.6)
		var departure := leave*leave
		var x := 23.0+col*126.0+((i*3)%7-3)*13.0
		var y := 8.0+row*18.0+((i*11)%7)*4.0
		var w := 27.0+row*12.0+(i*5%7)*6.0
		var h := 10.0+row*3.0+i%3*2.0
		var dx := ((900-x)*departure-(x+200)*arrival) if (row+col)%2==0 else ((900-x)*arrival-(x+200)*departure)
		var shift := Vector2(dx,(26 if row%2==0 else -30)*(arrival-departure))
		var tile := [Vector2(x,y+4),Vector2(x+0.3*w,y+4),Vector2(x+0.3*w,y),
			Vector2(x+w-5,y),Vector2(x+w,y+5),Vector2(x+w-4,y+h),Vector2(x,y+h)]
		_facet(c,tile,shift+Vector2(0,4),Color(0.34,0.60,0.73,alpha))
		_facet(c,tile,shift,Color(shine,alpha))
	var land := smoothstep(0.025,0.19,p)
	var away := smoothstep(0.82,0.995,p)
	var offset := Vector2(290*away-165*(1.0-land),0)
	alpha = land*(1.0-away)
	_facet(c,BODY,offset+Vector2(0,8),Color(0.28,0.49,0.66,alpha))
	_facet(c,BODY,offset,Color(shine,alpha))

static func _portrait(c: Control, entry: Dictionary, top: float, p: float, grouped: bool) -> void:
	var land := smoothstep(0.032,0.205,p)
	var away := smoothstep(0.837,0.976,p)
	var alpha := land*(1.0-away)
	if alpha <= 0.0: return
	var art := cutin(entry.id)
	if not art: return
	var frame: Vector3 = FRAMING.get(entry.id,Vector3(40,-95,625))
	var span := art.get_size() * (frame.z/art.get_width())
	var drift := lerpf(-10.0,12.0,smoothstep(0.17,0.87,p))
	var left := frame.x + drift - 170.0*(1.0-land) + 264*away - (12 if grouped else 0)
	var box := Rect2(Vector2(left,top+frame.y),span)
	# Leave the blade and effects free above the facets. Trim feet behind the sloped plate.
	var visible := box.intersection(Rect2(0,maxf(FIELD.position.y,top-67),720,338))
	if not visible.has_area(): return
	var factor := art.get_size()/box.size
	var crop := Rect2((visible.position-box.position)*factor,visible.size*factor)
	c.draw_texture_rect_region(art,visible,crop,Color(1,1,1,alpha))

static func _nameplate(c: Control, entry: Dictionary, p: float, accent: Color) -> void:
	var land := smoothstep(0.062,0.22,p)
	var away := smoothstep(0.81,0.98,p)
	var alpha := land*(1.0-away)
	if alpha <= 0.0: return
	var shift := Vector2(-103.0*(1.0-land)-205.0*away,0)
	var edge := Color.WHITE.lerp(accent,0.52)
	_facet(c,PLATE,shift+Vector2(0,6),Color(edge,alpha),Vector2(0.62,0.645))
	_facet(c,PLATE,shift,Color(0.55,0.60,0.72,alpha),Vector2(0.71,1.0))
	_text(c,entry.name,Vector2(52,284)+shift,162,33,Color(edge,alpha))
	_text(c,entry.skill,Vector2(232,289)+shift,443,54,Color(1,1,1,alpha))

static func _companions(c: Control, entries: Array, p: float, top: float) -> void:
	var count := mini(entries.size()-1,4)
	for i in count:
		var entry: Dictionary = entries[i+1]
		var land := smoothstep(0.064+i*0.016,0.208+i*0.016,p)
		var away := smoothstep(0.79+i*0.014,0.965,p)
		var alpha := land*(1.0-away)
		if alpha <= 0.0: continue
		var at := Vector2(387+245*(1.0-land+away),top+235-(count-i)*50)
		var light := Color.WHITE.lerp(entry.color,0.43)
		c.draw_texture_rect_region(PRISM,Rect2(at,Vector2(336,48)),Rect2(Vector2(0,0.73)*PRISM.get_size(),Vector2(1,0.26)*PRISM.get_size()),Color(0.56,0.61,0.75,alpha*0.97))
		var icon := _face(entry.id)
		if icon: c.draw_texture_rect(icon,Rect2(at+Vector2(5,2),Vector2(43,44)),false,Color(1,1,1,alpha))
		_text(c,entry.name,at+Vector2(56,33),98,22,Color(light,alpha))
		_text(c,entry.skill,at+Vector2(163,33),159,25,Color(1,1,1,alpha))

static func draw(canvas: Control, entries: Array, progress: float) -> void:
	if entries.is_empty() or progress <= 0.0 or progress >= 1.0: return
	var lead: Dictionary = entries[0]
	var p := progress
	var veil := smoothstep(0,0.047,p)*(1.0-smoothstep(0.84,1,p))
	canvas.draw_rect(FIELD,Color(0.012,0.018,0.045,0.68*veil))
	for i in mini(5,entries.size()): _spark(canvas,entries[i].at,p)
	# Use the opposite half from the primary caster, even when a teammate joins late.
	var top := 709.0 if lead.at.y < FIELD.get_center().y else 195.0
	var slant := Transform2D(Vector2(1,SLOPE),Vector2.DOWN,Vector2(0,top-360*SLOPE))
	canvas.draw_set_transform_matrix(slant)
	_ribbon(canvas,p,lead.color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_portrait(canvas,lead,top,p,entries.size()>1)
	canvas.draw_set_transform_matrix(slant)
	_nameplate(canvas,lead,p,lead.color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_companions(canvas,entries,p,top)
