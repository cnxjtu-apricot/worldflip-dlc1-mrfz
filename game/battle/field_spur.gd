extends RefCounted
## Fit one bank to the unoccupied side of the field. Work in the 720-wide
## painting and return the illustration and its physical edge in world units.
const Contour := preload("res://battle/field_contour.gd")
const SPURS := preload("res://battle/art/fields/spurs.png")
const START := 225.0
const STEP := Contour.STEP
const ROWS := 45 # 225..765, above the paddle approaches
const WIDTH := 720.0
const MAX_DEPTH := 164.0 # leaves the fixed terrain, including both rifts, clear
# Trim just inside each solid spine so the image touches the canvas edge.
const CUTS := [Vector2i(90,304),Vector2i(383,585),Vector2i(674,879),Vector2i(958,1175),
	Vector2i(1246,1475),Vector2i(84,309),Vector2i(377,592),Vector2i(667,881),Vector2i(958,1161),Vector2i(1246,1476)]
static var profiles := []

static func _source(index: int) -> Rect2:
	var span: Vector2i = CUTS[index]
	return Rect2(span.x,512*(index/5)+4,span.y-span.x,504)

static func _profile(index: int) -> PackedFloat32Array:
	if profiles.is_empty():
		var image := SPURS.get_image()
		if image.is_compressed(): image.decompress()
		for site in CUTS.size():
			var region := Rect2i(_source(site))
			var samples := PackedFloat32Array()
			for i in 49:
				var y := region.position.y+clampi(roundi(i*region.size.y/48.0),10,region.size.y-12)
				var x := region.end.x-1
				while x>region.position.x and image.get_pixel(x,y).a<.62:
					x -= 1
				samples.append(float(x+1-region.position.x)/region.size.x)
			profiles.append(samples)
	return profiles[index]

# Rotate the same circle/rail clearance test used at the top of the field.
static func _side(p: Vector2, right: bool) -> Vector2:
	return Vector2(p.y-START,WIDTH-p.x if right else p.x)

static func _room(level: Dictionary, right: bool) -> PackedFloat32Array:
	var cap := PackedFloat32Array()
	cap.resize(Contour.N)
	cap.fill(MAX_DEPTH)
	var z: float = level.zoom
	for point: Vector2 in level.posts:
		Contour._limit(cap,_side(point*z,right),40.*z)
	for item: Dictionary in level.hardware:
		var steps := maxi(1,ceili(item.a.distance_to(item.b)*z/6))
		for i in steps+1:
			var at: Vector2 = item.a.lerp(item.b,float(i)/steps)*z
			Contour._limit(cap,_side(at,right),(item.radius+2*Contour.BALL+Contour.LIP)*z+7)
	for point: Vector2 in level.rallies:
		Contour._limit(cap,_side(point*z,right),41)
	for point: Vector2 in level.gates:
		var scale := maxf(z,.82)
		Contour._limit(cap,_side(point*z,right)-Vector2(0,26*scale),6,32*scale)
	for point: Vector2 in level.goals:
		var scale := maxf(.95*z,.72)
		Contour._limit(cap,_side(point*z,right)-Vector2(0,44*scale),6,58*scale)
	return cap

static func _choose(level: Dictionary, index: int) -> Dictionary:
	var samples := _profile(index)
	var best := {}
	var score := -INF
	for right in [false,true]:
		var cap := _room(level,right)
		var lower := START
		for headland: Dictionary in level.headlands:
			var box: Rect2 = headland.rect
			var edge: float = WIDTH-box.end.x*level.zoom if right else box.position.x*level.zoom
			if edge<MAX_DEPTH: lower = maxf(lower,box.end.y*level.zoom+5)
		for count in [24,22,20,18,16,14,12,10]:
			var shape := PackedFloat32Array()
			for i in count+1:
				shape.append(samples[roundi(48.0*i/count)])
			var height: float = count*STEP
			for top in range(ceili((lower-START)/STEP),ROWS-count+1):
				var depth := minf(MAX_DEPTH,height*.64)
				for j in count+1:
					depth = minf(depth,cap[top+j]/shape[j])
				var value := depth + height*.14 - absf(depth-height*.46)*.36
				if right==bool((index+level.edition)%2): value += 4
				if value>score:
					score = value
					best = {"depth":depth,"shape":shape,"top":top,"cap":cap,"right":right}
	return best

static func fit(level: Dictionary, index: int) -> void:
	var fit_ := _choose(level,index)
	var z: float = level.zoom
	var right: bool = fit_.right
	var depth: float = fit_.depth
	var shape: PackedFloat32Array = fit_.shape
	var count := shape.size()-1
	var rect := Rect2(WIDTH-depth if right else 0.0,START+fit_.top*STEP,depth,count*STEP)
	level.spur = {"rect":Rect2(rect.position/z,rect.size/z),"source":_source(index),"right":right}

	# Follow the chosen side from the paddle upward. Both ends of the new
	# span land on the existing wall. The bottom opening and crown stay intact.
	var old: PackedVector2Array = level.rim.duplicate()
	if right: old.reverse()
	var k := 1
	while old[k].y*z>rect.end.y: k += 1
	var rim := old.slice(0,k)
	var edge := PackedVector2Array()
	for i in range(count,-1,-1):
		var y := rect.position.y+i*STEP
		while old[k].y*z>y: k += 1
		var x := remap(y/z,old[k-1].y,old[k].y,old[k-1].x,old[k].x)*z
		var original := WIDTH-x if right else x
		var lip := maxf(original,depth*shape[i])
		var blend := smoothstep(0,18,mini(i,count-i)*STEP)
		edge.append(Vector2(lerpf(original,lip,blend),y))
	# A leaf or a spike can overhang the solid bank. Ease the approach
	# from both ends and remove recesses too small for the moving ball.
	for j in range(1,count):
		var slope := minf(STEP*1.25,j*3.0)
		edge[j].x = minf(edge[j].x,edge[j-1].x+slope)
		edge[count-j].x = minf(edge[count-j].x,edge[count-j+1].x+slope)
	for pass_index in 4:
		var raw := edge.duplicate()
		for j in range(1,count):
			var smoothed := (raw[j-1].x + 2*raw[j].x + raw[j+1].x)*.25
			edge[j].x = minf(smoothed,fit_.cap[fit_.top+count-j])
	for p in edge:
		if right: p.x = WIDTH-p.x
		rim.append(p/z)
	while old[k].y*z>=rect.position.y: k += 1
	rim.append_array(old.slice(k))
	if right: rim.reverse()
	level.rim = rim
