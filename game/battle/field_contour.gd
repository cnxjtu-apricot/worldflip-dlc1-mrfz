extends RefCounted
## Fit in the 720-wide painting. Return world coordinates to both consumers.
const BANKS := preload("res://battle/art/fields/banks.png")
const ROWS := [0,309,597,899,1205,1536]
const STEP := 12
const BALL := 19.0
const LIP := 6.0
const N := 61
static var profiles := []

static func cut(index: int) -> Rect2:
	var row := index/2
	return Rect2(index%2*512,ROWS[row],512,ROWS[row+1]-ROWS[row])

static func _profile(index: int) -> PackedFloat32Array:
	# Sample the opaque foot, ignoring the faint fringe of baked shadow.
	if profiles.is_empty():
		var image := BANKS.get_image()
		if image.is_compressed(): image.decompress()
		for site in 10:
			var rect := Rect2i(cut(site))
			var samples := PackedFloat32Array()
			for i in 33:
				var y := rect.end.y-1
				var x := rect.position.x+clampi(16*i,16,489)
				while y>rect.position.y and image.get_pixel(x,y).a<.62:
					y -= 1
				samples.append(float(y-rect.position.y)/rect.size.y)
			profiles.append(samples)
	return profiles[index]

static func _limit(cap: PackedFloat32Array, center: Vector2, radius: float, half_width := 0.0) -> void:
	# Half a sample of extra width protects the chords between vertices.
	var w := half_width+STEP*.5
	for i in range(maxi(0,ceili((center.x-radius-w)/STEP)),mini(N,1+floori((center.x+radius+w)/STEP))):
		var dx := maxf(0.0,absf(i*STEP-center.x)-w)
		cap[i] = minf(cap[i],center.y-sqrt(maxf(0.0,radius*radius-dx*dx)))

static func _reserve(level: Dictionary, z: float) -> PackedFloat32Array:
	var cap := PackedFloat32Array()
	cap.resize(N)
	cap.fill(306)
	for p: Vector2 in level.posts: _limit(cap,p*z,40.*z)
	for p: Vector2 in level.gates:
		var s := maxf(z,.82)
		_limit(cap,p*z-Vector2(0,32*s),6,26*s)
	for p: Vector2 in level.goals:
		var s := maxf(.95*z,.72)
		_limit(cap,p*z-Vector2(0,58*s),6,44*s)
	for item: Dictionary in level.hardware:
		var steps := maxi(1,ceili(item.a.distance_to(item.b)*z/6))
		for i in steps+1:
			var center: Vector2 = item.a.lerp(item.b,float(i)/steps)*z
			_limit(cap,center,(item.radius+BALL*2+LIP)*z+5)
	return cap

static func _foot(samples: PackedFloat32Array, u: float) -> float:
	var k := clampf(32*u,0.0,31.999)
	return lerpf(samples[int(k)],samples[int(k)+1],k-int(k))

static func _place(cap: PackedFloat32Array, samples: PackedFloat32Array, index: int, edition: int) -> Rect2:
	# Fit the widest deep projection between mounted fixtures.
	var best := Rect2()
	var score := -INF
	for half in [14,12,10,8,7,6,5]:
		var width: float = half*2*STEP
		var height := minf(width*.84,210)
		for mid in range(6+half,55-half):
			var y := 117.0
			for k in range(-half,half+1):
				var v := _foot(samples,.5+.5*k/half)
				y = minf(y,cap[mid+k]-height*v)
			var depth := y+height*_foot(samples,.5)
			var preference := 1 if (index+edition)%2 else -1
			var value: float = depth+minf(width,270)*.14-absf(y-85)*.10+preference*(mid-30)*.38
			if value>score:
				score = value
				best = Rect2(mid*STEP-width*.5,y,width,height)
	return best

static func _widen_sides(rim: PackedVector2Array, level: Dictionary, z: float) -> void:
	# Some narrow rooms had less than one ball of space behind a fixture.
	for i in range(1,rim.size()):
		var a := rim[i-1]
		var b := rim[i]
		if minf(a.y,b.y)>810 or maxf(a.y,b.y)<181: continue
		var sign_x := -1.0 if a.x<360 else 1.0
		for item: Dictionary in level.hardware:
			var closest := Geometry2D.get_closest_points_between_segments(a,b,item.a*z,item.b*z)
			var gap := closest[0].distance_to(closest[1])
			var missing: float = (item.radius+2*BALL+LIP)*z-gap
			if missing<=0: continue
			a.x += sign_x*(missing+1.0)
			b.x += sign_x*(missing+1.0)
			rim[i-1] = a
			rim[i] = b

static func fit(level: Dictionary, index: int) -> void:
	var z: float = level.zoom
	var cap := _reserve(level,z)
	var samples := _profile(index)
	var bank := _place(cap,samples,index,level.edition)
	level.headlands = [{"rect":Rect2(bank.position/z,bank.size/z),"site":index}]
	var old: PackedVector2Array = Transform2D(0.0,Vector2.ONE*z,0.0,Vector2.ZERO)*level.rim
	_widen_sides(old,level,z)
	var left := 0
	var right := old.size()-1
	while old[left].y>170: left += 1
	while old[right].y>170: right -= 1
	var rim := old.slice(0,left+1)
	var j := left+1
	var limits := PackedVector2Array()
	var first := ceili((old[left].x+5)/STEP)
	var last := floori((old[right].x-5)/STEP)
	for i in range(first,last+1):
		var x := float(i*STEP)
		while old[j].x<x: j += 1
		var y := remap(x,old[j-1].x,old[j].x,old[j-1].y,old[j].y)
		var base := minf(y,cap[i])
		limits.append(Vector2(y,base))
		var u := (x-bank.position.x)/bank.size.x
		var outcrop := bank.position.y+_foot(samples,u)*bank.size.y
		# Bevel the shoulders where foliage gives way to the old bank.
		var edge := minf(u,1.0-u)*bank.size.x
		var toe := lerpf(base,outcrop,smoothstep(-13.,16.,edge))
		rim.append(Vector2(x,clampf(toe,base,cap[i])))
	rim.append_array(old.slice(right))
	for pass_index in 2:
		var raw := rim.duplicate()
		for i in limits.size():
			var k := i+left+1
			rim[k].y = minf(cap[first+i],(raw[k-1].y+2*raw[k].y+raw[k+1].y)*.25)
	# A horizontal ledge precisely over a bumper centre can trap a purely
	# vertical shot indefinitely. Offset the tangent by a subpixel.
	for i in limits.size():
		var k := i+left+1
		if absf(rim[k].y-rim[k-1].y)<.05: rim[k].y -= .36
	level.crown_offset = first
	level.crown = limits
	level.rim = Transform2D(0.0,Vector2.ONE/z,0.0,Vector2.ZERO)*rim
