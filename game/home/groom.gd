extends RefCounted
# Distances in the head's rest frame, in metres. Preserve the roots shared
# with the ears and the bangs directly in front of the eyes.
static func shape(kind:String,points:PackedVector3Array)->PackedVector3Array:
	var outer:=kind.begins_with("Crown sweep")
	var cap:=kind.begins_with("Inner cap")
	var bangs:=kind.begins_with("Fringe")
	if not (outer or cap or bangs or kind.begins_with("Silk")):return points
	var lock:=kind.get_slice("_",1).to_int()
	for i in points.size():
		var p:=points[i]
		var side:=signf(p.x)
		var radial:=smoothstep(.034,.107,absf(p.x))
		var back:=1.-smoothstep(-.059,.042,p.z)
		var top:=smoothstep(1.46,1.589,p.y)
		var base:=smoothstep(1.345,1.478,p.y)
		var flow:=base*(1.-.74*top)
		var body:=1. if outer or cap else (.07 if bangs else .75)
		# Raise the crown off the cap, with unequal parting on the two sides.
		p.y+=top*(.0105+.0028*side*radial)+body*.0019*radial*flow
		p.x+=side*body*radial*(.0038+.0082*flow)
		p.z-=body*back*(.004+.013*flow)
		p.z+=smoothstep(.047,.112,p.z)*top*.007
		if outer:
			var curl:=1.-smoothstep(1.341,1.456,p.y)
			var s:=sin(2.19*lock+.68)
			p.x+=side*(.0018*flow+.0063*curl)*s
			p.y-=curl*(.004+.006*s)
			p.z-=curl*(.003+.008*s)
		elif not cap and not bangs:
			var fall:=(1.-smoothstep(1.318,1.467,p.y))*smoothstep(.014,.081,absf(p.x))
			p.x+=side*fall*(.002+.003*sin(1.85*lock))
			p.z+=.005*fall
		points[i]=p
	return points

# Fine tapered locks with individual silhouettes. The roots stay on Head
# while the tips inherit the existing inertial controls behind the ears.
var v:=PackedVector3Array()
var c:=PackedColorArray()
var tri:=PackedInt32Array()
var w:=PackedFloat32Array()
var bone:=PackedInt32Array()
const EDGES:=7
const STEPS:=32

func strand(curve:Array,side:float,radius:float,head:int,end:int,tint:float)->void:
	var base:=v.size()
	var a:Vector3=curve[0]
	var b:Vector3=curve[1]
	var d:Vector3=curve[2]
	var e:Vector3=curve[3]
	for j in STEPS+1:
		var u:=float(j)/STEPS
		var p:=a.bezier_interpolate(b,d,e,u)
		var axis:=a.bezier_derivative(b,d,e,u).normalized()
		var dir:=axis.cross(Vector3(side,.0,.3)).normalized()
		var other:=axis.cross(dir)
		var r:=radius*(.05+.95*pow(sin(PI*(.036+.964*u)),.78))*(1.15-.46*u)
		var follow:=.92*smoothstep(.23,.89,u)
		for t in EDGES:
			var phase:=TAU*t/EDGES
			var radial:=dir*cos(phase)+other*sin(phase)
			var spot:=p+dir*cos(phase)*r+other*sin(phase)*r*.68
			v.append(spot)
			var hue:=clampf(.38+.34*radial.y+.18*radial.z+.15*tint+.08*cos(phase),0.,1.)
			var ink:=Color("311d20").lerp(Color("875245"),hue)
			var sun:=exp(-pow((p.y-1.542)/.007,2.))
			ink=ink.lerp(Color("d49467"),sun*.59*hue)
			c.append(ink.srgb_to_linear())
			bone.append_array([head,end,0,0])
			w.append_array([1.-follow,follow,0.,0.])
			if j>0:
				var k:=base+EDGES*j+t
				var m:=base+EDGES*j+(t+1)%EDGES
				tri.append_array([k-EDGES,k,m,m,m-EDGES,k-EDGES])

func mount(sk:Skeleton3D,paint:Material) -> void:
	var head:=sk.find_bone("Head")
	for s in [-1,1]:
		var nape:=sk.find_bone("NapeTuft"+str(s))
		var ribbon:=sk.find_bone("Ribbon_"+str(s))
		var delta:=float(s)*.005
		strand([Vector3(s*.051,1.579,.037),Vector3(s*.120,1.566,.052),
			Vector3(s*.144,1.496+delta,.053),Vector3(s*.086,1.385+delta,.094)],s,.0013,head,ribbon,.3)
		strand([Vector3(s*.077,1.548,.053),Vector3(s*.139,1.512,.083),
			Vector3(s*.094,1.404,.089),Vector3(s*.129,1.363+delta,.053)],s,.00155,head,ribbon,-.4)
		strand([Vector3(s*.095,1.522,-.020),Vector3(s*.151,1.449,-.073),
			Vector3(s*.073,1.373,-.077),Vector3(s*.101,1.349+delta,-.038)],s,.00275,head,nape,.4)
		strand([Vector3(s*.040,1.553,-.055),Vector3(s*.111,1.535,-.100),
			Vector3(s*.103,1.405,-.088),Vector3(s*.049,1.34+delta,-.043)],s,.0015,head,nape,-.25)
		strand([Vector3(s*.081,1.479,.078),Vector3(s*.101,1.415,.110),
			Vector3(s*.067,1.343,.155),Vector3(s*.033,1.286+delta,.18)],s,.00135,head,ribbon,.48)
	strand([Vector3(-.016,1.587,.011),Vector3(.022,1.619,.047),
		Vector3(.086,1.579,.086),Vector3(.099,1.52,.077)],1.,.00155,head,head,.58)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_COLOR]=c
	arrays[Mesh.ARRAY_INDEX]=tri
	arrays[Mesh.ARRAY_BONES]=bone
	arrays[Mesh.ARRAY_WEIGHTS]=w
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part:=MeshInstance3D.new()
	part.name="Silk flyaways"
	part.mesh=mesh
	part.material_override=paint
	sk.add_child(part)
