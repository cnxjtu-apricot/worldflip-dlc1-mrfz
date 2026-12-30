extends RefCounted
## Recut the seated panels in an upright bind pose. The hem opening and the
## stride are corrections in pattern space. All motion is then skeletal.
const ORIGIN := Vector3(0.,1.178,0.)
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var weights := PackedFloat32Array()
var bones := PackedInt32Array()
var indices := PackedInt32Array()
var seated := PackedVector3Array()
var right := PackedVector3Array()
var left := PackedVector3Array()
var shared := {}
var uv := PackedVector2Array()

static func _drape(v: Vector3, hanging: float, gait: float) -> Vector3:
	var drop := -v.y
	var side := signf(v.x)
	v.x *= 1.-smoothstep(.003,.115,drop)*.076-smoothstep(.158,.34,drop)*.072*hanging
	if drop > .174 and hanging > 0.:
		var radius := .84+.17*smoothstep(.36,.58,drop)
		var section := Vector2(absf(v.x),v.z/radius)
		var opening := atan2(section.x,section.y)
		var front := smoothstep(.24,1.35,opening)*(1.-smoothstep(1.48,3.10,opening))
		var fold := .55*smoothstep(.174,.328,drop)+.24*smoothstep(.324,.55,drop)
		var knee := maxf(0.,side*gait)*smoothstep(.255,.55,drop)
		var angle := opening-front*hanging*fold*(1.-.78*knee)
		v.x = section.length()*side*sin(angle)
		v.z = section.length()*radius*cos(angle)
	return v+ORIGIN

const Tailoring:=preload("res://home/tailoring.gd")
var cloth_marks:=PackedVector4Array()
var badge_indices := PackedInt32Array()
func _panel(part: MeshInstance3D, offset: Vector3, hips: int, spine: int, chest: int, neck: int) -> void:
	var a := part.mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var faces: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var is_neck := part.name.begins_with("Neck ")
	if is_neck: return
	var badge := part.name.begins_with("ID •") or part.name.begins_with("Lanyard")
	var remap := PackedInt32Array()
	remap.resize(p.size())
	# Weld repeated quad corners inside the same garment piece. Never
	# stitch the lining, applied binding, straps or zipper to the shell.
	var piece:=Tailoring.cloth(part.name)
	var lut := {}
	if part.name == "Raincoat • left" or part.name == "Raincoat • right": lut = shared
	for i in p.size():
		var v := p[i]+offset
		# Recut the underarm of the knit to the fitting layer as well. Its
		# old broad side panel used to poke through the fitted storm shell.
		if part.name=="Sweater • fine rib" or part.name=="Ribbed ivory • standing collar":
			var armhole:=smoothstep(.054,.128,absf(v.x))*(1.-smoothstep(.028,.119,v.y))
			var cover:=1.-smoothstep(.035,.097,v.z)
			v.x*=1.-armhole*(.239+.109*cover)
			v.z*=1.-.13*armhole
		var key := Vector3i((v*100000.).round())
		if lut.has(key):
			remap[i] = lut[key]
			continue
		remap[i] = vertices.size()
		lut[key] = remap[i]
		var waist := smoothstep(.065,.265,-v.y)
		var arc := 1.5*waist*(1.-waist)
		# The nape broadens into the trapezius. Leave room under the jaw,
		# and fade the two sternocleidomastoid ridges into the collar.
		if is_neck:
			var h := v.y
			var rise := smoothstep(.147,.210,h)
			var foot := 1.-smoothstep(.140,.171,h)
			var nape := 1.-smoothstep(.015,.056,v.z)
			var centre := .038+.004*rise
			var ridge := exp(-pow((absf(v.x)-lerpf(.010,.026,rise))/.006,2.))*smoothstep(.040,.058,v.z)
			v.x *= .952+.145*foot+.072*rise+.032*ridge
			v.z = centre+(v.z-centre)*(.850+.092*foot+.048*rise)
			v.z -= .0038*nape+.0029*foot+.0014*rise
			v.z += .00145*ridge
			v.y -= .0034*foot*(1.-nape)
			# Continuously spread twist across four rings of influence, with
			# the back attached lower and the underside of the chin following
			# the skull sooner than the sides. Keep four weights per vertex.
			var zone := h+.0036*(1.-nape)-.003*nape
			var low := smoothstep(.138,.173,zone)
			var mid := smoothstep(.158,.202,zone)
			var tip := smoothstep(.181,.223,zone)
			var saddle := exp(-pow((h-.178)/.014,2.))
			var jaw := smoothstep(.177,.212,h)
			v.x *= 1.005+.104*foot+.105*nape*(1.-rise)+.135*jaw-.044*saddle
			v.z -= .0028*foot*nape+.0023*nape*saddle
			v.z += .0030*jaw*(1.-nape)
			# Seat the bottom ring inside the knit, including behind the neck.
			var socket := 1.-smoothstep(.146,.168,h)
			v.x *= 1.-.277*socket
			v.z=lerpf(v.z,.036+(v.z-.036)*.70,socket)
			bones.append_array(PackedInt32Array([chest,neck,neck+1,neck+2]))
			weights.append_array(PackedFloat32Array([1.-low,low-mid,mid-tip,tip]))
		else:
			# The knit collar compresses against the neck; its outer edge
			# falls off towards the chest so the lapels never turn with the chin.
			var zone := smoothstep(.107,.174,v.y)*(1.-smoothstep(.047,.087,Vector2(v.x,v.z-.024).length()))
			var follow := zone*.57
			bones.append_array(PackedInt32Array([chest,spine,hips,neck]))
			weights.append_array(PackedFloat32Array([1.-waist-arc*.5-follow,arc,waist-arc*.5,follow]))

		var upright := _drape(v,1.,0.)
		vertices.append(upright)
		cloth_marks.append(Vector4(v.x,v.y,v.z,piece))
		colors.append(c[i])
		if badge: badge_indices.append(vertices.size()-1)
		seated.append(_drape(v,0.,0.))
		right.append(_drape(v,1.,-1.) if v.y<-.255 and v.x<0. else upright)
		left.append(_drape(v,1.,1.) if v.y<-.255 and v.x>0. else upright)
	for i in range(0,faces.size(),3):
		var x := remap[faces[i]]
		var y := remap[faces[i+1]]
		var z := remap[faces[i+2]]
		if x != y and y != z and x != z:
			indices.append(x)
			indices.append(y)
			indices.append(z)

# Both sleeves, shoulder panels, back seam and lower shell form one piece.
# Only weld the original cut lines. Details on the sleeve retain their edges.
func _seam(a: Array, side: float) -> void:
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tex: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var remap := PackedInt32Array()
	remap.resize(p.size())
	for i in p.size():
		var v := p[i]
		if tex[i] == Vector2.ZERO and (absf(v.y-ORIGIN.y)<.00001 or absf(v.x)<.00001):
			var key := Vector3i(((v-ORIGIN)*100000.).round())
			if shared.has(key):
				remap[i] = shared[key]
				continue
			shared[key] = vertices.size()
		remap[i] = vertices.size()
		vertices.append(v)
		colors.append(a[Mesh.ARRAY_COLOR][i])
		# The sign marks the forearm which can support the sleeping cheek.
		uv.append(Vector2(tex[i].x*side,tex[i].y))
		for j in range(4*i,4*i+4):
			bones.append(a[Mesh.ARRAY_BONES][j])
			weights.append(a[Mesh.ARRAY_WEIGHTS][j])
		seated.append(v)
		right.append(v)
		left.append(v)
	for i in a[Mesh.ARRAY_INDEX]: indices.append(remap[i])

func cut(study: Node3D, hips: int, spine: int, chest: int, neck: int,
		yokes := [], skeleton: Skeleton3D = null) -> ArrayMesh:
	var collar := study.find_child("Atelier*",false,false) as Node3D
	for part: MeshInstance3D in study.find_children("*","MeshInstance3D",false,false):
		var shell := part.name == "Raincoat • left" or part.name == "Raincoat • right"
		if shell == yokes.is_empty(): continue
		_panel(part,part.position,hips,spine,chest,neck)
	if not yokes.is_empty():
		uv.resize(vertices.size())
		_seam(yokes[0],-1.)
		_seam(yokes[1],1.)
	else:
		for part: MeshInstance3D in collar.find_children("*","MeshInstance3D",false,false):
			if not part.name.begins_with("Storm shell"):
				_panel(part,collar.position+part.position,hips,spine,chest,neck)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var morphs: Array[Array] = []
	for key in ["Sit","Stride_R","Stride_L"]:
		var target := []
		target.resize(Mesh.ARRAY_MAX)
		target[Mesh.ARRAY_VERTEX] = [seated,right,left][morphs.size()]
		mesh.add_blend_shape(key)
		morphs.append(target)
	if not uv.is_empty():
		for i in vertices.size():
			var j:=4*i
			var p:=vertices[i]
			if p.y<1.106 or p.y>1.312 or absf(p.x)<.050:continue
			var side:="_R" if p.x<0. else "_L"
			var helper:=skeleton.find_bone("Underarm"+side)
			if weights[j+2]+weights[j+3]>.0 and bones[j]==chest and uv[i].y>0.:
				var u:=weights[j+2]+weights[j+3]
				var crease:=(1.-u)*lerpf(.47,.99,smoothstep(0.,.58,u))
				bones[j+1]=helper
				weights[j]=1.-u-crease
				weights[j+1]=crease
			elif bones[j]==chest and uv[i]==Vector2.ZERO and weights[j+2]+weights[j+3]<.0001:
				var rise:=smoothstep(1.115,1.200,p.y)*(1.-smoothstep(1.26,1.316,p.y))
				var w:=.53*rise*smoothstep(.055,.122,absf(p.x))
				bones[j+1]=helper
				weights[j]=1.-w
				weights[j+1]=w
	var ink := preload("res://home/coat_fabric.gd").cut(mesh,morphs,vertices,uv,bones,weights,skeleton)
	preload("res://home/coat_hem.gd").cut(mesh,morphs,vertices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = ink
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	if not uv.is_empty():preload("res://home/shoulder.gd").add(mesh,morphs,vertices)
	preload("res://home/pleats.gd").draft(mesh,morphs,vertices,true)
	var normal:=PackedVector3Array()
	normal.resize(vertices.size())
	for j in range(0,indices.size(),3):
		var a:=indices[j]
		var b:=indices[j+1]
		var c:=indices[j+2]
		var v:=(vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
		if v.length_squared()<.0000000000000001:continue
		v/=sqrt(v.length())
		normal[a]+=v
		normal[b]+=v
		normal[c]+=v
	for j in normal.size():
		normal[j]=normal[j].normalized() if normal[j].length_squared()>.00000000001 else Vector3.UP
		var pt:=vertices[j]
		if not uv.is_empty():
			# The neckline was authored with a separate face winding.
			# Use the same gradient on both sides of the chest seam.
			var angle:=Vector3(pt.x*.48,.013,pt.z-.004).normalized()
			if uv[j].y<.031 and normal[j].dot(angle)<0.:normal[j]=-normal[j]
			var edge:=1.-smoothstep(.010,.082,absf(pt.y-1.178))
			var fade:=edge*(1.-smoothstep(.10,.17,absf(pt.x)))
			normal[j]=normal[j].lerp(angle,fade).normalized()
	if uv.is_empty():Tailoring.panels(arrays,cloth_marks)
	else:Tailoring.sleeves(arrays,skeleton)
	arrays[Mesh.ARRAY_NORMAL]=normal
	for target in morphs:target[Mesh.ARRAY_NORMAL]=normal
	mesh.set_meta("badge",badge_indices)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,morphs)
	return mesh
