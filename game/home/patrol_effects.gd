extends Node2D
## Reuse the combat atlas for bolts, contact, magic and the pickup sparkle.
const Ink := preload("res://battle/field_sprites.gd")
const Stone := preload("res://ui/star_stone.gd").ART
const Paper := preload("res://ui/ship_plate.gd")
const PICKUP := Vector2(500,63)
const WHITE := Color("#fff6de")
const LIME := Color("#a7feba")
const AMBER := Color("#ffde75")
const BLUE := Color("#84dbff")
const drawer_open := false
const zoom := 1.
var clock := 0.
var flashes: Array[Dictionary] = []
var _pen := Paper.display_face()

func add(kind: String, a: Vector2, b: Vector2, duration: float, extent: float, color:=Color.WHITE, text:="") -> void:
	flashes.append({"kind":kind, "a":a, "b":b, "start":clock, "size":extent, "duration":duration, "tone":color, "value":text})

func tick(dt: float) -> void:
	clock+=dt
	for i in range(flashes.size()-1,-1,-1):
		var e:=flashes[i]
		if clock-e.start>=e.duration: flashes.remove_at(i)
	queue_redraw()

func pickup(origin: Vector2, count: int) -> void:
	# One visible pickup per receipt, even if it represents a bigger pile.
	add("stone",origin,PICKUP,1.08,58.,WHITE,"+"+str(count))

func _number(at: Vector2, text: String, pixels: int, tone: Color) -> void:
	var pen:=at+Vector2(-_pen.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x*.5,pixels*.35)
	draw_string_outline(_pen,pen,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,7,Color(.07,.055,.067,tone.a*.9))
	draw_string(_pen,pen,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,tone)

func _draw() -> void:
	for e in flashes:
		if e.kind in ["stone","digit"]: continue
		var t:=clampf((clock-e.start)/e.duration,0.,1.)
		var tint:=Color(e.tone,1.-smoothstep(.45,1.,t))
		match e.kind:
			"hit","break":
				var w: float=e.size*(.57+.53*sin(PI*t))
				var cell:=mini(3,floori(t*4.))
				if e.kind=="break": cell+=8
				draw_texture_rect_region(Ink.HITS,Rect2(e.b-Vector2.ONE*w*.5,Vector2.ONE*w),Ink.CELLS[cell],tint)
			"charge":
				var width:float=e.size*(.62+.4*sin(PI*t))
				draw_texture_rect(Ink.HALO,Rect2(e.a-Vector2.ONE*width*.5,Vector2.ONE*width),false,Color(tint,tint.a*.78))
			"heal":
				var center: Vector2=e.a.lerp(e.b,t)
				draw_texture_rect_region(Ink.HITS,Rect2(center-Vector2.ONE*19.,Vector2.ONE*38.),Ink.CELLS[12],tint)
			_: Ink.attack(self,e,t,e.tone)
	for e in flashes:
		if e.kind not in ["stone","digit"]: continue
		var t:=clampf((clock-e.start)/e.duration,0.,1.)
		if e.kind=="stone":
			var fly:=smoothstep(.50,1.,t)
			var start:Vector2=e.a+Vector2(-34.*smoothstep(0.,.4,t),-168.*smoothstep(0.,.26,t)-55.*sin(minf(t*2.8,1.)*PI))
			start.x=clampf(start.x,78.,620.)
			var center:=start.lerp(PICKUP,fly)+Vector2(98.*sin(fly*PI),0.)
			var radius:=30.-13.*fly+8.*sin(minf(1.,t*4.)*PI)
			draw_texture_rect(Ink.HALO,Rect2(center-Vector2.ONE*63.,Vector2.ONE*126.),false,Color(1.,.93,.43,.78))
			draw_texture_rect(Stone,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.),false)
			if fly<.1: _number(center+Vector2(0.,-57.),e.value,38,AMBER)
		else:
			var at:Vector2=e.a.lerp(e.b,1.-pow(1.-t,2.))
			_number(at,e.value,roundi(e.size*(1.+.25*sin(minf(1.,t*4.)*PI))),Color(e.tone,1.-smoothstep(.50,1.,t)))
