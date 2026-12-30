extends RefCounted
## Fixed truck coordinates are shared by the home camera, facility hit areas and beacon film.

const BODY := preload("res://home/art/scout_rover.webp")
const WORKSHOP := preload("res://home/art/service_bay.webp")
const QUARTERS := preload("res://home/art/bunk_module.webp")
const DISH := preload("res://home/art/radio_dish.webp")
const CONSOLE := preload("res://home/art/field_console.webp")
const SCOUT := preload("res://assets/actors/char_123_fang/idle.png")
const SCOUT_FOOT := Vector2(7.5,15) # Bottom centre of Fang's foot pixel (7,14).
const DARK := Color("#242735")
const STEEL := Color("#596374")
const EDGE := Color("#aaa79e")
const AMBER := Color("#e9aa45")
const Relay := preload("res://gacha/relay_head.gd")
const SUPPORT := preload("res://assets/interface/cabin_review/relay_base.png")
const MAST := Vector2(471, 40)
const DOOR := [Vector2(268,167), Vector2(333,148), Vector2(335,272), Vector2(273,291)]
# Clear opening inside the jamb, above the ramp and to the left of the sliding panel.
const APERTURE := [Vector2(271,172),Vector2(322,157),Vector2(326,268),Vector2(275,284)]
const SHUTTER := [Vector2(345,142), Vector2(486,102), Vector2(486,185), Vector2(345,225)]
const ANCHORS := {
	"command": Vector2(107,209), "quarters": Vector2(25,137),
	"workshop": Vector2(513,241), "departure": Vector2(318,345), "radio": Vector2(476,-122),
}
const OUTLINES := {
	"command": [Vector2(9,198),Vector2(46,145),Vector2(178,156),Vector2(210,172),
		Vector2(186,247),Vector2(105,277),Vector2(15,253)],
	"quarters": [Vector2(-68,136),Vector2(-34,96),Vector2(154,43),Vector2(215,48),
		Vector2(216,81),Vector2(131,109),Vector2(77,154),Vector2(16,195),Vector2(-59,193)],
	"workshop": [Vector2(410,203),Vector2(628,150),Vector2(647,160),Vector2(645,268),
		Vector2(426,308),Vector2(405,291)],
	"departure": [Vector2(269,174),Vector2(327,153),Vector2(338,277),Vector2(371,349),
		Vector2(305,373),Vector2(269,292)],
	"radio": [Vector2(417,-108),Vector2(437,-177),Vector2(481,-211),Vector2(519,-194),
		Vector2(531,-159),Vector2(524,-62),Vector2(474,-53),Vector2(442,-67)],
}


static func facility_anchor(id: String) -> Vector2:
	return ANCHORS.get(id, Vector2(281,179))


static func facility_outline(id: String) -> PackedVector2Array:
	return PackedVector2Array(OUTLINES.get(id,[]))


static func lens(opening: float) -> Vector2:
	return support(opening) - Vector2(0,78*smoothstep(.56,.82,opening))


static func support(opening: float) -> Vector2:
	return MAST - Vector2(0,132*smoothstep(.65,.93,opening))


static func _quad(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([a,b,c,d]),color)


static func _shadow(canvas: CanvasItem, center: Vector2, half_size: Vector2, alpha: float) -> void:
	var contour := PackedVector2Array()
	for i in 36:
		var direction := Vector2.from_angle(TAU * i / 36.0)
		var x := direction.x * half_size.x
		contour.append(center + Vector2(x, direction.y * half_size.y - 0.22*x))
	canvas.draw_colored_polygon(contour,Color(0.045,0.052,0.081,alpha))


static func _ram(canvas: CanvasItem, socket: Vector2, joint: Vector2, width: float) -> void:
	if socket.distance_to(joint) < 0.5:
		return
	var edge := (joint-socket).normalized().orthogonal() * width * 0.20
	var sleeve := socket.lerp(joint,0.55)
	canvas.draw_line(socket,joint,DARK,width+3)
	canvas.draw_line(socket,joint,Color("#929797"),width*0.65)
	canvas.draw_line(socket-edge*0.42,joint-edge*0.42,Color("#d3cab5"),width*0.22)
	canvas.draw_line(socket,sleeve,STEEL,width)
	canvas.draw_line(socket-edge,sleeve-edge,EDGE,width*0.24)
	canvas.draw_circle(sleeve,width*0.56,DARK)
	canvas.draw_circle(sleeve,width*0.32,AMBER)


static func _outrigger(canvas: CanvasItem, root: Vector2, reach: Vector2, opening: float) -> void:
	var slide := smoothstep(0.0,0.17,opening)
	var press := smoothstep(0.10,0.28,opening)
	var end := root + reach*slide
	var pad := end + Vector2(0,10+32*press)
	_ram(canvas,root,end,12)
	_ram(canvas,end,pad,9)
	var a := pad+Vector2(-12,0)
	var b := pad+Vector2(7,-5)
	var c := pad+Vector2(17,1)
	var d := pad+Vector2(-3,7)
	_quad(canvas,a,b,c,d,Color("#9a906f"))
	_quad(canvas,a,d,d+Vector2(0,5),a+Vector2(0,5),DARK)
	_quad(canvas,d,c,c+Vector2(0,5),d+Vector2(0,5),Color("#514a46"))
	canvas.draw_line(a,b,AMBER,2)
	canvas.draw_circle(root,7,DARK)
	canvas.draw_circle(root,4,STEEL)
	canvas.draw_circle(root-Vector2(1,1),1.6,EDGE)


static func _quarters(canvas: CanvasItem, opening: float) -> void:
	var travel := smoothstep(0.13,0.55,opening)
	if travel <= 0.0:
		return
	# Rigid endcaps flank a flexible accordion. The folded part is occluded by the hull.
	var size := Vector2(173+119*travel,166)
	var mount := Vector2(380,271).lerp(Vector2(220,200),travel)
	var rect := Rect2(mount-size,size)
	var tex := QUARTERS.get_size()
	var geometry := [0.0,68.0,size.x-30.0,size.x]
	var cuts := [0.0,129.0,tex.x-60.0,tex.x]
	var skid := rect.position + Vector2(38,155)
	var girder := Vector2(234,219)
	var stroke := skid - girder
	var cross := Vector2(59,-17)
	_shadow(canvas,skid+cross*0.7+Vector2(0,62),Vector2(109,27),0.25*travel)
	# Two box beams socket into the chassis. Their crossmembers remain visible
	# underneath the cabin and the front carriage when the cantilever is loaded.
	for column in [Vector2.ZERO,cross]:
		var back: Vector2 = girder+column
		var front: Vector2 = skid+column
		_quad(canvas,back,front,front+Vector2(0,15),back+Vector2(0,15),DARK)
		_quad(canvas,back-Vector2(3,4),front-Vector2(3,4),front,back,EDGE)
		canvas.draw_line(back+Vector2(0,11),front+Vector2(0,11),STEEL,4)
		for i in range(1,6):
			var lock: Vector2 = back+stroke*float(i)/6.0
			canvas.draw_line(lock,lock+Vector2(0,15),STEEL,5)
	for fraction in [0.16,0.52,0.88]:
		var bar: Vector2 = girder+stroke*fraction
		canvas.draw_line(bar,bar+cross,DARK,8)
		canvas.draw_line(bar-Vector2(0,2),bar+cross-Vector2(0,2),EDGE,2)
	var jack := smoothstep(0.21,0.52,opening)
	for foot in [Vector2(0.07,0.88),Vector2(0.26,0.95),Vector2(0.69,0.82),Vector2(0.89,0.68)]:
		var socket: Vector2 = rect.position+size*foot
		var pad := socket+Vector2(-6,63)*jack
		_shadow(canvas,pad+Vector2(2,6),Vector2(16,5),0.44*jack)
		_ram(canvas,socket,pad,12)
		var a := pad+Vector2(-13,1)
		var b := pad+Vector2(6,-5)
		var c := pad+Vector2(17,1)
		var d := pad+Vector2(-4,7)
		_quad(canvas,a,b,c,d,EDGE)
		_quad(canvas,a,d,d+Vector2(0,6),a+Vector2(0,6),DARK)
		_quad(canvas,d,c,c+Vector2(0,6),d+Vector2(0,6),STEEL)
		canvas.draw_line(a,b,AMBER,2)
	for i in 3:
		canvas.draw_texture_rect_region(QUARTERS, Rect2(rect.position+Vector2(geometry[i],0),
			Vector2(geometry[i+1]-geometry[i],size.y)), Rect2(cuts[i],0,cuts[i+1]-cuts[i],tex.y))


static func _hinged_panel(canvas: CanvasItem, outline: Array, displacement: Vector2, height: float) -> void:
	# Sample the corresponding panels of the folded truck so their paint and seams
	# remain attached to the moving doors.
	var verts := PackedVector2Array(outline)
	var uv := PackedVector2Array()
	for point: Vector2 in verts:
		uv.append(point / BODY.get_size())
	verts[2] = verts[1] + (verts[2]-verts[1])*height + displacement
	verts[3] = verts[0] + (verts[3]-verts[0])*height + displacement
	canvas.draw_polygon(verts,PackedColorArray([Color.WHITE]),uv,BODY)
	canvas.draw_line(verts[3],verts[2],DARK,4)
	canvas.draw_line(verts[3]-Vector2(0,1),verts[2]-Vector2(0,1),EDGE,1.5)


static func _service_deck(canvas: CanvasItem, opening: float) -> void:
	var travel := smoothstep(0.26,0.60,opening)
	if travel <= 0.0:
		return
	var a := Vector2(354,252)
	var b := Vector2(554,209)
	var slide := Vector2(87,62)*travel
	var c := b+slide
	var d := a+slide
	_quad(canvas,a,b,c,d,Color("#5a6271"))
	_quad(canvas,d,c,c+Vector2(0,7),d+Vector2(0,7),Color("#383d4b"))
	canvas.draw_line(d,c,EDGE,3)
	for i in range(1,12):
		var inner := a.lerp(b,i/12.0)
		canvas.draw_line(inner,inner+slide,DARK,2)
	for f in [0.07,0.92]:
		var tip := d.lerp(c,f)
		_ram(canvas,tip-Vector2(0,1),tip+Vector2(0,31*travel),7)
		canvas.draw_line(tip+Vector2(-5,30*travel),tip+Vector2(7,30*travel),EDGE,3)


static func _workshop(canvas: CanvasItem,opening: float) -> void:
	var release := smoothstep(0.23,0.52,opening)
	if release <= 0.0:
		return
	var well := PackedVector2Array(SHUTTER)
	canvas.draw_polygon(well,PackedColorArray([Color("#637783")]),PackedVector2Array([
		Vector2(0.25,0.41),Vector2(0.9,0.35),Vector2(0.9,0.82),Vector2(0.25,0.85)]),WORKSHOP)
	_service_deck(canvas,opening)
	var slide := smoothstep(0.33,0.64,opening)
	var raise := smoothstep(0.41,0.76,opening)
	var floor_at := Vector2(348,234) + Vector2(59,64)*slide
	if raise > 0.0:
		# A screw lift brings the equipment out of a hard drawer; clipping follows its lip.
		var height := 141.0*raise
		var rect := Rect2(floor_at-Vector2(0,height),Vector2(240,height))
		var tex := WORKSHOP.get_size()
		canvas.draw_texture_rect_region(WORKSHOP,rect,Rect2(0,0,tex.x,tex.y*raise))
	var edge := Vector2(55,17)*release
	for corner in [SHUTTER[0],SHUTTER[1]]:
		_ram(canvas,corner+Vector2(1,70),corner+edge+Vector2(0,25*(1-release)),6)
	_hinged_panel(canvas,SHUTTER,edge,lerpf(1.0,0.025,release))


static func _ramp(canvas: CanvasItem, opening: float) -> void:
	var slide := smoothstep(0.37,0.65,opening)
	if slide <= 0.0:
		return
	var well := PackedVector2Array(DOOR)
	canvas.draw_colored_polygon(well, Color("#232b34"))
	canvas.draw_texture_rect(CONSOLE,Rect2(276,209,46,45),false,Color("#96acaf"))
	for i in 4:
		canvas.draw_line(Vector2(276,263+i*5),Vector2(322,251+i*5),STEEL,2)
	# Keep landing lights and tread edges inside the well. The lintel
	# and the steel lining continue past the fully opened door.
	var liner := PackedVector2Array(APERTURE)
	liner.append(APERTURE[0])
	canvas.draw_polyline(liner,Color("#151924"),2.)
	canvas.draw_line(Vector2(319,173),Vector2(321,225),AMBER,3.5)
	canvas.draw_line(Vector2(279,167),Vector2(315,156.5),Color("#bb905d"),1.35)
	canvas.draw_line(Vector2(282,175),Vector2(322,163),Color("#ffdc9a"),2)
	var open_door := PackedVector2Array()
	var uv := PackedVector2Array()
	for p: Vector2 in well:
		open_door.append(p + Vector2(56,-14)*slide)
		uv.append(p/BODY.get_size())
	canvas.draw_polygon(open_door,PackedColorArray([Color.WHITE]),uv,BODY)
	var unfold := smoothstep(0.48,0.82,opening)
	if unfold <= 0.0:
		return
	var near := Vector2(273,290)
	var far := Vector2(335,273)
	var extension := Vector2(35,70)*unfold
	_quad(canvas,near,far,far+extension,near+extension,Color("#626979"))
	for i in range(1,7):
		var end := extension*i/6.0
		canvas.draw_line(near+end,far+end,DARK,5.0)
		canvas.draw_line(near+end-Vector2(0,2),far+end-Vector2(0,2),EDGE,2.0)
	canvas.draw_line(near+extension,far+extension,AMBER,3)
	var rail := smoothstep(0.66,0.85,opening)*26
	for side in [near,far]:
		var foot: Vector2 = side+extension
		canvas.draw_line(foot,foot-Vector2(0,rail),STEEL,3.5)
		var bracket: Vector2 = side-Vector2(0,rail)
		if side == near: bracket.x -= rail*.075
		canvas.draw_line(foot-Vector2(0,rail),bracket,AMBER,3.0)


static func _relay(canvas: CanvasItem,opening: float,clock: float,receiver: Relay) -> void:
	var hinge := smoothstep(.56,.82,opening)
	var axis := support(opening)
	# Keep the bolted foot planted and reveal the telescoping column above
	# its bearing. Source anchor is (129, 325) on the 067-a crop.
	var box := SUPPORT.get_size()
	var factor := 132./325.
	var extent := Vector2(box.x,box.y-325.)*factor
	var base := MAST - Vector2(129.*factor,0)
	var exposed := minf(1.,hinge*1.5)
	_shadow(canvas,MAST+Vector2(6,7),Vector2(54,16),.27*exposed)
	if exposed<=0.: return
	var rise := maxf(31.*exposed,MAST.y-axis.y)
	canvas.draw_texture_rect_region(SUPPORT,Rect2(base-Vector2(0,rise),Vector2(extent.x,extent.y+rise)),
		Rect2(0,325.-rise/factor,box.x,rise/factor+box.y-325.))
	var socket := MAST-Vector2(0,rise-3.)
	if receiver:
		receiver.paint(canvas,socket,hinge)
	else:
		var width := 136.
		var height := 165.*hinge
		canvas.draw_texture_rect_region(DISH,Rect2(socket-Vector2(72,height),Vector2(width,height)),
			Rect2(Vector2.ZERO,DISH.get_size()*Vector2(1,hinge)))
	var blink := .5+.5*sin(clock*3.1)
	canvas.draw_texture_rect(Relay.FX.glow,Rect2(MAST+Vector2(3,-25),Vector2(19,13)),false,
		Color(.13,.98,1.,(.35+.5*blink)*exposed))


static func _crew(canvas: CanvasItem,opening: float,clock: float) -> void:
	var walk := smoothstep(0.78,1.0,opening)
	if walk <= 0.0:
		return
	var boot := Vector2(298,291).lerp(Vector2(277,373),walk)
	var gait := 1.8*absf(sin(walk*PI*4)) + 0.55*walk*sin(clock*2.2)
	var frame := SCOUT.get_size()
	var rect := Rect2(boot-SCOUT_FOOT*4.0-Vector2(0,gait),frame*4.0)
	# The near door jamb occludes the scout on the way down the steps.
	var visible_part := smoothstep(0,0.22,walk)
	rect.size.x *= visible_part
	canvas.draw_texture_rect_region(SCOUT,rect,Rect2(Vector2.ZERO,Vector2(frame.x*visible_part,frame.y)))


static func draw_rover(canvas: CanvasItem, opening: float, clock: float, show_crew: bool, receiver: Relay = null) -> void:
	_shadow(canvas,Vector2(280,305),Vector2(257,55),0.34)
	_quarters(canvas,opening)
	if opening > 0.0:
		_outrigger(canvas,Vector2(74,264),Vector2(-68,-11),opening)
		_outrigger(canvas,Vector2(505,183),Vector2(56,-23),opening)
	canvas.draw_texture(BODY,Vector2.ZERO)
	if opening > 0.0:
		_outrigger(canvas,Vector2(175,305),Vector2(-33,40),opening)
		_outrigger(canvas,Vector2(525,227),Vector2(72,23),opening)
	_workshop(canvas,opening)
	_ramp(canvas,opening)
	_relay(canvas,opening,clock,receiver)
	if show_crew:
		_crew(canvas,opening,clock)
