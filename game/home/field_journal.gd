extends Node3D
## The cover, page blocks and ink are in the same coordinate system as the
## hands. Model in millimetres relative to the gutter, expose metres to the rig.
const HINGE := Vector3(0,.804,.406)
const NIB := Vector3(-.048,.804,.390)
const INK := Color("#563e37")
const PENCIL := Color("#927563")
const OCHRE := Color("#b05b37")
const ROWS := 8

var _cover := Node3D.new()
var _log := MeshInstance3D.new()
var _leaves: Array[MeshInstance3D] = []
const NOTES := 2
var _spread := NOTES
var _turn := 0.0
var _illustration := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _surface := SurfaceTool.new()
var _points := PackedVector3Array()
var _times := PackedFloat64Array()
var _middle := 0.0
var _next := 1
var _time := 0.0
var _pace := 1.0
var _page := 0
var _closed := 0.0

func setup() -> void:
	name = "FieldJournal"
	position = HINGE
	_material.shader = preload("res://home/journal.gdshader")
	_cover.name = "FrontCover"
	add_child(_cover)
	_binding(self, -1)
	_binding(_cover, 1)
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_island()
	_finish(_illustration, _cover, "Survey")
	_atlas()
	_new_page()
	set_reading(false)

func set_read_contact(amount: float) -> void:
	_material.set_shader_parameter("read_contact",amount)

func cover_edge(z: float = .406) -> Vector3:
	return HINGE + _cover.basis * Vector3(.160,-.012,z-HINGE.z)

func set_cover(closed: float) -> void:
	_closed = clampf(closed,0.,1.)
	_cover.rotation.z = PI*_closed
	_material.set_shader_parameter("closed",_closed)
	# Change sheets only behind the shut cover. An interrupted line survives
	# looking up, changing activity and coming back to the original bookmark.
	if _closed >= .999 and seconds_left() <= .001:
		_new_page()

func set_reading(active: bool) -> void:
	_spread = (0 if _spread==NOTES else _spread) if active else NOTES
	turn_page(0.)

func set_pen_down(value: bool) -> void:
	_material.set_shader_parameter("pen_down",value)

func bookmark() -> Dictionary:
	return {"page":_page,"ink":_time,"pace":_pace,"spread":_spread,"turn":_turn}

func restore(note: Dictionary) -> void:
	if _page != note.page:
		_page = note.page-1
		_new_page()
	_pace = maxf(note.pace,.0001)
	advance_writing(note.ink/_pace)
	_spread = note.spread
	turn_page(0.)
	_turn = note.turn

func seconds_left() -> float:
	return (_times[-1]-_time)/_pace

func begin_writing(duration: float) -> void:
	# Two visits per spread. End the first visit neatly at the paragraph break.
	var target := _times[-1]
	if _time < _middle-.001:
		target = _middle
	_pace = (target-_time)/maxf(duration,.1)

func advance_writing(delta: float) -> void:
	if _closed > 0. or not _log.visible:
		return
	_time = clampf(_time + maxf(0.,delta)*_pace,0.,_times[-1])
	while _next < _times.size()-1 and _times[_next] < _time:
		_next += 1
	_material.set_shader_parameter("written",_time)
	var shift := nib_offset()
	_material.set_shader_parameter("nib_shift",Vector2(shift.x,shift.z))

func nib_offset() -> Vector3:
	var t := inverse_lerp(_times[_next-1],_times[_next],_time)
	return HINGE-NIB + .001*_points[_next-1].lerp(_points[_next],t)

func _finish(mesh: MeshInstance3D, parent: Node3D, label: String) -> void:
	mesh.mesh = _surface.commit()
	if not mesh.get_parent():
		mesh.name = label
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = _material
		parent.add_child(mesh)

func _vertex(point: Vector3, tint: Color, stamp := 0.) -> void:
	_surface.set_color(tint)
	_surface.set_uv(Vector2(stamp,0.))
	_surface.add_vertex(.001*point)

func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, start: Color, end: Color,
		t0 := 0., t1 := 0.) -> void:
	_vertex(a,start,t0)
	_vertex(b,start,t0)
	_vertex(c,end,t1)
	_vertex(c,end,t1)
	_vertex(b,start,t0)
	_vertex(d,end,t1)

func _block(x: float, z: float, size: Vector2, base: float, top: float, radius: float,
		low: Color, high: Color) -> void:
	# Bevels follow the corner radius all the way round the binding.
	var rim := PackedVector3Array()
	var center := Vector3(x,base,z)
	var bevel := minf(.5,(top-base)*.23)
	for i in 4:
		var corner := size*.5-Vector2.ONE*radius
		corner *= Vector2(1 if i in [0,3] else -1,1 if i < 2 else -1)
		for k in 5:
			var p := corner + radius*Vector2.from_angle((i+k*.25)*PI*.5)
			rim.push_back(center+Vector3(p.x,0,p.y))
	var rise := Vector3.UP*(top-base)
	for i in rim.size():
		var a := rim[i-1]
		var b := rim[i]
		var c := (a-center).normalized()*bevel
		var d := (b-center).normalized()*bevel
		var h := Vector3.UP*bevel
		_strip(a-c,b-d,a+h,b+h,low,low)
		_strip(a+h,b+h,a+rise-h,b+rise-h,low,high)
		_strip(a+rise-h,b+rise-h,a+rise-c,b+rise-d,high,high)
		_vertex(center,low)
		_vertex(a-c,low)
		_vertex(b-d,low)
		_vertex(center+rise,high)
		_vertex(a+rise-c,high)
		_vertex(b+rise-d,high)

func _binding(parent: Node3D, side: int) -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if side < 0:
		_spine()
	_block(side*80,0,Vector2(160,196),-23.96,-18.2,7,Color("#543431"),Color("#9f6948"))
	_block(side*145,94,Vector2(20,7),-23.98,-17.6,2,Color("#a96841"),Color("#efbd78"))
	_block(side*145,-94,Vector2(20,7),-23.98,-17.6,2,Color("#a96841"),Color("#efbd78"))
	for i in 6:
		_block(side*80,0,Vector2(145-i%2*.38,184-i%3*.35),-18.3+2.7*i,-15.55+2.7*i,
				4,Color("#b98c64"),Color("#ebcf9d"))
	# Curl the leaf down into the crease, keeping the writing area flat.
	var last := Vector3.ZERO
	var paper := Color("#f9ead0")
	var shade := paper
	for x: float in [0.,1.,3.,5.,8.,12.,18.,140.,146.,148.,150.,151.,152.]:
		var fold := exp(-pow(x/5.,2.))
		var edge := exp(-pow((x-152.)/4.,2.))
		var p := Vector3(x*side,-5.8*fold-.9*edge,92.-(4.-sqrt(16.-pow(maxf(0.,x-148.),2.))))
		var next := paper.lerp(Color("#b0805f"),.63*exp(-pow(x/9.,2.))+.31*edge)
		if x > 0.:
			var mirror := Vector3(1,1,-1)
			_strip(last,last*mirror,p,p*mirror,shade,next)
			for s in [1,-1]:
				var a := last*Vector3(1,1,s)
				var b := p*Vector3(1,1,s)
				_strip(a,b,a+Vector3.DOWN*2,b+Vector3.DOWN*2,paper,Color("#d6ae82"))
		last = p
		shade = next
	_strip(last,last*Vector3(1,1,-1),last+Vector3.DOWN*2,last*Vector3(1,1,-1)+Vector3.DOWN*2,
			shade,Color("#d6ae82"))
	if side < 0:
		var ribbon := [Vector3(-8,-4,89),Vector3(-8,-5,94),Vector3(-9,-16,96),
			Vector3(-10,-20,100),Vector3(-14,-22,111)]
		for i in range(1,ribbon.size()):
			var w := Vector3.RIGHT*5.5
			_strip(ribbon[i-1]-w,ribbon[i-1]+w,ribbon[i]-w,ribbon[i]+w,
					Color("#286c78"),Color("#51b0b1"))
	else:
		# Recessed dark inlay and a narrow brass rule on the outside front.
		_block(81,0,Vector2(138,177),-24.15,-23.90,5,Color("#274543"),Color("#274543"))
		_block(137,0,Vector2(7,196),-24.35,-23.88,2,Color("#c08144"),Color("#e8ad65"))
		# Saddle stitching on the inset cloth, below the book strap.
		var thread := Color("#b2986a")
		for i in 4:
			var a := Vector3(18 if i in [0,3] else 144,-24.24,82 if i < 2 else -82)
			var dir := [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]
			var w: Vector3 = dir[i].cross(Vector3.UP)*.33
			for j in (18 if i%2 == 0 else 23):
				var b: Vector3 = a + dir[i]*4.2
				_strip(a-w,a+w,b-w,b+w,thread,thread)
				a += dir[i]*7.
	_finish(MeshInstance3D.new(),parent,"Binding")

func _spine() -> void:
	# Negative timestamps reserve the strip for the part of the binding which
	# unfolds as the front cover rotates. Its two end caps close the cross section.
	const TOP := Vector3(0,-23.94,-95)
	const BOTTOM := Vector3(0,-23.94,95)
	for i in 16:
		var start := -1.-i/16.
		var end := start-1./16.
		var color := Color("#563734").lerp(Color("#986549"),sin(i*PI/16.))
		_strip(TOP,BOTTOM,TOP,BOTTOM,color,color,start,end)
		for side in [-1,1]:
			var edge := Vector3(0,-23.94,side*95)
			_vertex(edge,Color("#452935"),start)
			_vertex(edge,Color("#452935"),end)
			_vertex(Vector3(0,0,side*95),Color("#725044"),start)
	# Inside the hinge each stack rests on a rolled cloth binding.
	_block(0,0,Vector2(14,187),-22,-6,3,Color("#653a2d"),Color("#875b40"))

func _line(path: PackedVector2Array, color := PENCIL, width := 1., writing := false) -> void:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var stamp := 0.
	if writing:
		_move_to(Vector3(path[0].x,0,path[0].y))
		stamp = _times[-1]
	for i in path.size():
		var p := path[i]
		var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var offset := Vector3(tangent.y,0,-tangent.x)*width*.5
		var point := Vector3(p.x,.18,p.y)
		var arrival := stamp
		if writing and i > 0:
			arrival += .034 + .016*p.distance_to(path[i-1])
			_points.append(Vector3(p.x,0,p.y))
			_times.append(arrival)
		if i > 0:
			_strip(a,b,point-offset,point+offset,color,color,stamp,arrival)
		a = point-offset
		b = point+offset
		stamp = arrival

func _circle(center: Vector2, radius: float, tint: Color) -> void:
	var path := PackedVector2Array()
	for i in 25:
		path.append(center+Vector2.from_angle(TAU*i/24.)*radius)
	_line(path,tint,1.1)

func _move_to(start: Vector3) -> void:
	if _points.is_empty():
		_points.append(start)
		_times.append(0.)
		return
	# Both the pen and ink sample the same trajectory. Between words the
	# nib comes off the paper. A carriage return follows a longer arc.
	var a := _points[-1]
	var time := _times[-1]
	var newline := a.distance_to(start) > 20.
	for i in range(1,13):
		var t := i/12.
		var arc := Vector3.UP*sin(t*PI)*(6. if newline else 2.)
		_points.append(a.lerp(start,smoothstep(0.,1.,t))+arc)
		_times.append(time+t*(.69 if newline else .18))

func _note(x: float, z: float, count: int, key: int, live := false) -> void:
	# Write left to right from the seated character's side. Short joins,
	# ascenders and descenders keep the writing legible in the low shot.
	const LOOPS := [
		[1,1, 3,2, 2,3, .5,1.5, 1,-.1], [2,4, 3,5, 3,3, 1,.5, 2,0],
		[.8,2, 1.4,0, 2.7,2.5, 3,1], [3.5,3.4, 1.3,4, .6,2, 3,1, 2.4,-.4],
		[1,3, 1.5,1, 3.5,2.2, 1.9,-2.4, 1,-1.2], [2.,2.5, 2,1., 3.,3., 3.6,2.5],
		[3,3, 1,2.7, .7,.5, 1.7,-.2, 3.3,3], [1.6,1.9, 2.4,.2],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = key*397 + 129
	var start := x
	for j in count:
		var path := PackedVector2Array()
		var pen := Vector2(start,z+rng.randf_range(-.35,.35))
		path.append(pen)
		var letters := rng.randi_range(3,5)
		var stretch := rng.randf_range(14.,18.)/(letters*4.)
		for k in letters:
			var loop: Array = LOOPS[rng.randi_range(0,LOOPS.size()-1)]
			for i in range(0,loop.size(),2):
				path.append(pen+Vector2(-stretch*loop[i],loop[i+1]))
			pen = Vector2(pen.x-4.*stretch,z+rng.randf_range(-.35,.35))
			path.append(pen)
		start = pen.x-rng.randf_range(3.5,5.)
		if live:
			# Round the turns before building both the handwriting and rig path.
			# Keep the contact point at each end of the word exactly in place.
			var rounded := PackedVector2Array([path[0]])
			for k in range(1,path.size()-1):
				rounded.append(path[k].lerp(path[k-1],.19))
				rounded.append(path[k].lerp(path[k+1],.19))
			rounded.append(path[-1])
			path = rounded
		_line(path,INK if live else PENCIL,1.13 if live else .96,live)

func _new_page() -> void:
	_page += 1
	_points.clear()
	_times.clear()
	_next = 1
	_time = 0.
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_line([Vector2(-17,76),Vector2(-130,76)],OCHRE,1.7)
	for i in 3:
		_note(-18.,64.-i*11,5-i%2,i+_page)
	# Margin column for a survey drawing, separated from the live handwriting.
	_line([Vector2(-95,31),Vector2(-95,-62)],Color("#d4ad88"),.8)
	for i in 8:
		var center := Vector2(-118.,17.-i*9.)
		_line([center+Vector2(13,0),center-Vector2(11-i%3*4,0)],PENCIL,.95)
	for i in ROWS:
		var z := 22.-10.6*i
		_line([Vector2(-14,z-3.4),Vector2(-86,z-3.4)],Color("#dbc099"),.62)
		if i%4 == 0:
			_circle(Vector2(-13,z+1.),2.,OCHRE)
		_note(-18.-float((i+_page)%3)*1.4,z,2 if i%4 == 3 else 3,17*_page+i,true)
		if i == 3:
			_middle = _times[-1]
	_finish(_log,self,"Log")
	_material.set_shader_parameter("written",0.)

func _island() -> void:
	# The floating arch and the red surveyor's annotation from the original
	# Field diary, facing the nib. Coordinates are relative to the spine.
	for path in [
		[32,26,41,21,65,22,78,19,104,20,111,24,122,25,110,31,91,32,69,28,52,33,32,26],
		[38,27,42,39,49,42,54,48,61,43,73,63,80,49,85,53,91,43,101,47,108,31],
		[52,22,52,-13,49,-16,50,-21,94,-21,94,-17,91,-13,91,19],
		[60,22,60,-1,62,-6,66,-10,71,-11,76,-10,81,-5,83,0,83,19],
		[52,-13,60,-13,60,0,52,0],[82,-12,91,-12],[66,-21,70,-15,75,-16,78,-21],
		[40,-9,42,-3,49,-1,42,1,39,8,37,1,30,-2,37,-3,40,-9],[110,40,112,46,116,45,110,40]
	]:
		var points := PackedVector2Array()
		for i in range(0,path.size(),2):
			points.append(Vector2(path[i],path[i+1]))
		_line(points,Color("#755b49"),1.45)
	for j in 7:
		_line([Vector2(47+6*j,34),Vector2(52+6*j,38+j)],PENCIL,.84)
	_circle(Vector2(89,2),5.,OCHRE)
	_line([Vector2(93,0),Vector2(109,-11),Vector2(127,-11)],OCHRE,1.2)
	for j in 3:
		_line([Vector2(26,74+j*3),Vector2(60-j*6,74+j*3)],PENCIL)
	_note(126,-40,4,34)
	_note(126,-51,3,36)

func _atlas() -> void:
	# A bound survey with two alternating spreads. Give each face its own
	# paper mesh so the page has a back when she turns it.
	for i in 6:
		var leaf := MeshInstance3D.new()
		var side := 1 if i%2 else -1
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 19:
			var p := Vector3(side*j*7.9,-1. if j == 0 else .04,91.)
			var q := Vector3(side*(j+1)*7.9,.04,91.)
			var edge := Vector3.BACK*182.
			var paper := Color("#f9ead0")
			_strip(p,p-edge,q,q-edge,Color("#cba582") if j == 0 else paper,paper)
		if i >= 4:
			pass # Plain paper carries the actual handwriting and sketch.
		elif i == 1:
			_island()
		else:
			var x := -18 if side < 0 else 132
			var row := 69.
			if i == 0 or i == 3:
				# Two orbits around the nearest star on the old navigation chart.
				var hub := Vector2(side*74,34)
				_circle(hub,32.,Color("#bd9058"))
				_circle(hub,27.,Color("#728383"))
				for k in 7:
					var star := hub+Vector2.from_angle(k*TAU/7.+i)*21.
					var neighbor := hub+Vector2.from_angle((k+2)*TAU/7.+i)*21.
					_line([star,neighbor],Color("#8a7872"),.84)
					_circle(star,2.,OCHRE)
				row = -13.
			while row > -73.:
				_note(x,row,4 if row < -55. else 5,i+int(row))
				row -= 10.
		_finish(leaf,self if side < 0 else _cover,"Atlas%d"%i)
		var mat := _material.duplicate() as ShaderMaterial
		mat.set_shader_parameter("reading",true)
		leaf.material_override = mat
		_leaves.append(leaf)

func turn_page(progress: float, to_notes := false) -> void:
	var destination := NOTES if to_notes else (1 if _spread == 0 else 0)
	if progress >= 1. and _turn < 1.:
		_spread = destination
	_turn = smoothstep(.0,1.,progress)
	var flipping := _turn > .0 and _turn < 1.
	_material.set_shader_parameter("reading",_spread != NOTES)
	for i in _leaves.size():
		var leaf := _leaves[i]
		var current := i/2 == _spread
		leaf.visible = current or (flipping and i/2 == destination)
		# Left and right faces meet along the hinge, including the page
		# with the live strokes when she goes straight from writing to rest.
		var moving := flipping and current == (i%2 == 0)
		leaf.rotation.z = PI*((1. if i%2 else 0.)-_turn) if moving else 0.
		var mat := leaf.material_override as ShaderMaterial
		mat.set_shader_parameter("lift",sin(PI*_turn) if moving else 0.)
		if i >= 4:
			var ink := _illustration if i%2 else _log
			ink.visible = leaf.visible
			ink.rotation.z = leaf.rotation.z
			# The binding supplies the paper of a stationary notes page.
			leaf.visible = leaf.visible and moving

func page_edge(z: float = .46) -> Vector3:
	var angle := PI*_turn
	var p := Vector3(-.149,.006*(z-HINGE.z)/.092*sin(angle),z-HINGE.z)
	return HINGE+p.rotated(Vector3.BACK,-angle)
