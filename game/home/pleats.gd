extends RefCounted
# Both layers get the same leg input in pelvis space, with independent
# allowances for the thickness of a folded pleat and the outer lining.
const COUNT:=3361
const NAMES:=["Ease","LeadR","LeadL","TrailR","TrailL","SideR","SideL","Facing"]

static func draft(mesh:ArrayMesh, shapes:Array[Array], base:PackedVector3Array, outer:bool)->void:
	var end:=base.size() if outer else COUNT
	var pattern:Array[PackedVector3Array]=[]
	for key in NAMES:
		pattern.append(base.duplicate())
	for j in end:
		var p:=base[j]
		var depth:=1.007-p.y
		if outer:
			if absf(p.x)>.232:continue
			var seam:=smoothstep(.022,.082,absf(p.x))*smoothstep(.015,.078,depth)*smoothstep(.063,.108,p.z)
			pattern[7][j]+=Vector3(.009*signf(p.x),0.,.014)*seam
		else:
			# The pleated waistband tucks under the knit. Taper only
			# the covered edge so the flare still clears the leg.
			var tuck:=1.-smoothstep(.012,.066,depth)
			pattern[7][j]-=Vector3(.23*p.x,0.,.26*p.z)*tuck
		if depth<=0.:continue
		var k:=smoothstep(.006,.17,depth)
		var hem:=smoothstep(.118,.309,depth)
		var side:=smoothstep(-.064,.064,p.x)
		var front:=smoothstep(-.053,.074,p.z)
		var rear:=1.-smoothstep(-.073,.032,p.z)
		var edge:=smoothstep(.03,.144,absf(p.x))
		if outer:
			var seat:=smoothstep(.027,.111,depth)*(1.-smoothstep(.163,.222,depth))
			var width:=.010*k+.021*hem+.011*seat
			var expand:=signf(p.x)*width*edge
			var back:=.014*k+.029*hem
			pattern[0][j]+=Vector3(expand,0.,-back*rear+.004*k*front)
		else:
			var shape:=smoothstep(.025,.130,depth)*(1.-smoothstep(.14,.286,depth))
			pattern[0][j]+=Vector3(signf(p.x)*edge*(.004*shape-.008*hem),0.,signf(p.z)*.011*shape*smoothstep(.015,.078,absf(p.z)))
		for leg in 2:
			var s:=1. if leg else -1.
			var w:=side if leg else 1.-side
			var lead:Vector3
			var trail:Vector3
			if outer:
				var swing:=smoothstep(.023,.134,depth)
				var facing:=smoothstep(-.071,.115,p.z)
				lead=Vector3(s*edge*swing*(.011+.093*facing),.026*hem*front,.086*front*swing)
				pattern[5+leg][j]+=Vector3(s*edge*w*(.091*k+.14*hem),0.,0.)
				trail=Vector3(s*edge*(.006*k+.017*hem),.006*hem*rear,-.102*rear*hem)
			else:
				var ridge:=smoothstep(.038,.152,depth)*(1.-.72*hem)
				lead=Vector3(s*edge*.009*ridge,.008*front*hem,front*(.055*ridge+.018*hem))
				trail=Vector3(s*edge*.006*ridge,.005*rear*hem,-rear*(.044*ridge+.014*hem))
			pattern[1+leg][j]+=lead*w
			pattern[3+leg][j]+=trail*w
	for i in NAMES.size():
		var shape:=[]
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX]=pattern[i]
		mesh.add_blend_shape(NAMES[i])
		shapes.append(shape)

static func pose(nodes:Array,lap:RefCounted)->void:
	var up:=smoothstep(.2,.95,lap._last)
	for node:MeshInstance3D in nodes:
		var key:=node.find_blend_shape_by_name("Ease")
		node.set_blend_shape_value(key,up)
		node.set_blend_shape_value(key+7,1.-up if node!=nodes[0] else 1.)
		for i in 2:
			var thigh:Transform3D=lap.poses[1+4*i]
			var step:=-thigh.basis.y.z
			node.set_blend_shape_value(key+1+i,up*maxf(0.,step))
			node.set_blend_shape_value(key+3+i,up*maxf(0.,-step))
			node.set_blend_shape_value(key+5+i,up*maxf(0.,-thigh.basis.y.x*(1. if i else -1.)))
