extends RefCounted
## Join the storm-shell panels to the tailored sleeve in the standing bind pose.
## The cut edge and first surviving sleeve row are shared by the new faces.

# The cloth pattern is in the neckline's local frame. Its last row
# meets the main raincoat exactly at the standing chest height, 1.178 m.
const ORIGIN := Vector3(0,1.3805,.0075)
# Storm twill is the first panel in both sleeve cuts. Retain its first
# complete row below the socket (63 mm) and the bound seam just beyond it.
const AROUND := 48
const START := 13 * AROUND
const STEPS := 5
const PHASE := -PI/3. # Stitch zero sits behind the shoulder crown.
var points := PackedVector3Array()
var tint := PackedColorArray()
var uv := PackedVector2Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var triangles := PackedInt32Array()
var rim: Array[Vector2] = []
var hand := 1.
var body := 0
var shoulder := 0

static func stitch(side: float, shell: MeshInstance3D, sleeve: MeshInstance3D,
		frames: Array[Transform3D], indices: PackedInt32Array, chest: int, clavicle: int) -> Array:
	var cut := new()
	cut.hand = side
	cut.body = chest
	cut.shoulder = clavicle
	cut._panel(shell.mesh.surface_get_arrays(0))
	var start := cut.points.size()
	cut._sleeve(sleeve.mesh.surface_get_arrays(0),frames,indices)
	cut._sew(start)
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = cut.points
	result[Mesh.ARRAY_COLOR] = cut.tint
	result[Mesh.ARRAY_TEX_UV] = cut.uv
	result[Mesh.ARRAY_INDEX] = cut.triangles
	result[Mesh.ARRAY_BONES] = cut.bones
	result[Mesh.ARRAY_WEIGHTS] = cut.weights
	return result

func _point(p: Vector3, color: Color, tex: Vector2, b0: int, b1: int, f: float,
		b2 := 0, b3 := 0, g := 0., blend := 0.) -> int:
	var index := points.size()
	points.append(p)
	tint.append(color)
	uv.append(tex)
	bones.append(b0)
	bones.append(b1)
	bones.append(b2)
	bones.append(b3)
	weights.append((1.-f)*(1.-blend))
	weights.append(f*(1.-blend))
	weights.append((1.-g)*blend)
	weights.append(g*blend)
	return index

# Coordinates on the outside of the armhole. Leave an intact strip of the
# original panel along the hood, front zip and the bottom join to the coat.
static func _hole(p: Vector3) -> Vector2:
	var dy := p.y-1.2335
	return Vector2(dy/.046,(p.z-.013-dy*.16)/.051)

# Taper the clavicle influence to zero at all shared neck and chest edges.
static func _raise(p: Vector3) -> float:
	return .48*smoothstep(1.178,1.238,p.y)*(1.-smoothstep(1.253,1.309,p.y))*smoothstep(.095,.154,absf(p.x))

func _panel(data: Array) -> void:
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	# The imported panel stores separate corners for each quad. Weld these
	# before the cut and cache intersections by edge so neither side splits.
	var weld := {}
	var source := PackedInt32Array()
	var level := PackedFloat32Array()
	for i in verts.size():
		var p := verts[i]+ORIGIN
		var d := _hole(p).length_squared()-1. if absf(p.x)>.082 else 1.
		level.append(d)
		if d<0.:
			source.append(-1)
		else:
			if not weld.has(p):
				weld[p] = _point(p,colors[i],Vector2.ZERO,body,shoulder,_raise(p))
			source.append(weld[p])
	var cuts := {}
	for t in range(0,faces.size(),3):
		var face := PackedInt32Array()
		var a := faces[t+2]
		for j in 3:
			var b := faces[t+j]
			if (source[a]<0) != (source[b]<0):
				var edge := [verts[a],verts[b]] if level[a]<0. else [verts[b],verts[a]]
				if not cuts.has(edge):
					var f := level[a]/(level[a]-level[b])
					var p := verts[a].lerp(verts[b],f)+ORIGIN
					var k := _point(p,colors[a].lerp(colors[b],f),Vector2.ZERO,body,shoulder,_raise(p))
					cuts[edge] = k
					rim.append(Vector2(fposmod(_hole(p).angle()-PHASE,TAU),k))
				face.append(cuts[edge])
			if source[b]>=0: face.append(source[b])
			a = b
		for j in range(2,face.size()):
			triangles.append(face[0])
			triangles.append(face[j-1])
			triangles.append(face[j])
	rim.sort()

func _sleeve(data: Array, frames: Array[Transform3D], indices: PackedInt32Array) -> void:
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var tex: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var index := PackedInt32Array()
	index.resize(verts.size())
	index.fill(-1)
	for i in range(START,verts.size()):
		var h := tex[i]
		if h.y < tex[START].y: continue
		index[i] = points.size()
		var station := clampf(h.x*12.,0.,23.999)
		var j := int(station)
		var f := station-j
		# The pattern's two radial coordinates already include the mirror.
		# Only the axial offsets on seams and snaps need the side sign.
		var v := verts[i]
		v.z *= hand
		v += Vector3(v.x,v.y,0.).normalized()*.0054*(1.-smoothstep(.060,.153,h.y))
		var p := (frames[j]*v).lerp(frames[j+1]*v,f)
		_point(p,colors[i],h,indices[j],indices[j+1],f)
	for i in range(0,faces.size(),3):
		var a := index[faces[i]]
		var b := index[faces[i+1]]
		var c := index[faces[i+2]]
		if a<0 or b<0 or c<0: continue
		triangles.append(a)
		triangles.append(b)
		triangles.append(c)

func _face(a: int,b: int,c: int) -> void:
	triangles.append(a)
	triangles.append(b if hand<0. else c)
	triangles.append(c if hand<0. else b)

func _sew(start: int) -> void:
	var last := points.size()
	var cursor := 0
	for j in AROUND:
		var alpha := TAU*j/AROUND
		while cursor<rim.size() and rim[cursor].x<alpha: cursor+=1
		var lo := rim[cursor-1]
		var hi := rim[cursor%rim.size()]
		var a := int(lo.y)
		var b := int(hi.y)
		var f := fposmod(alpha-lo.x,TAU)/fposmod(hi.x-lo.x,TAU)
		var p := points[a].lerp(points[b],f)
		var color := tint[a].lerp(tint[b],f)
		var end := start+j
		var delta := points[end]-p
		var sleeve_dir := (points[end+AROUND]-points[end]).normalized()
		var crown:=smoothstep(-.52,.85,cos(alpha+PHASE))
		var ease := Vector3((.0032+.002*crown)*hand,.0025*cos(alpha+PHASE)+.0028*crown,.0028*sin(alpha+PHASE))
		# Match the sleeve tangent at the last row. Each new vertex blends
		# the panel's chest/clavicle pair with the sleeve's two stations.
		for i in STEPS:
			var u := float(i+1)/(STEPS+1)
			var q := p+delta*u+ease*(4.*u*(1.-u))
			# Additional cloth on the underside unfolds as the arm rises.
			var gusset:=smoothstep(.12,.94,-cos(alpha+PHASE))
			q+=Vector3(hand*.002,-.006,.001)*sin(PI*u)*gusset
			q += (delta-4.*ease-sleeve_dir*delta.length()*.80)*(u*u*(1.-u))
			_point(q,color.lerp(tint[end],u),uv[end]*u,body,shoulder,_raise(p),
				bones[4*end],bones[4*end+1],weights[4*end+1],lerpf(u,smoothstep(.0,1.,u),.30))
	# The cut loop has one point per intercepted triangle edge. Join those
	# intervals in angular order to the regularly spaced sleeve pattern.
	cursor = 0
	for j in AROUND:
		var k := (j+1)%AROUND
		var a := last+j*STEPS
		var b := last+k*STEPS
		while cursor<rim.size() and rim[cursor].x<TAU*(j+.5)/AROUND:
			_face(int(rim[cursor-1].y),int(rim[cursor].y),a)
			cursor+=1
		_face(int(rim[cursor-1].y),b,a)
		for i in STEPS:
			var c := b+i+1 if i+1<STEPS else start+k
			var d := a+i+1 if i+1<STEPS else start+j
			_face(a+i,b+i,c)
			_face(a+i,c,d)
	while cursor<rim.size():
		_face(int(rim[cursor-1].y),int(rim[cursor].y),last)
		cursor+=1
