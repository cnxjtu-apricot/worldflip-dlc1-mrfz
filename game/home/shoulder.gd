extends RefCounted
# Local corrective sculpts measured against the independent fitting layer.
# The skinned jacket still has its own sleeve, seam and fold controls.
const FILE:="res://home/shoulder.bin"
const GAIT:="res://home/swing.bin"
const NAME:="Ease_"
static func add(mesh:ArrayMesh,targets:Array[Array],points:PackedVector3Array)->void:
	_read(FILE,NAME,mesh,targets,points)
	_read(GAIT,"Travel_",mesh,targets,points)
static func _read(path:String,prefix:String,mesh:ArrayMesh,targets:Array[Array],points:PackedVector3Array)->void:
	if not FileAccess.file_exists(path):return
	var f:=FileAccess.open(path,FileAccess.READ)
	var count:=f.get_32()
	var steps:=f.get_32()
	var items:=f.get_32()
	assert(count==points.size())
	var ids:=f.get_buffer(items*4).to_int32_array()
	for i in steps:
		var coords:=points.duplicate()
		var delta:=f.get_buffer(items*12).to_float32_array()
		for k in items:
			coords[ids[k]]+=Vector3(delta[k*3],delta[k*3+1],delta[k*3+2])
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=coords
		mesh.add_blend_shape(prefix+str(i))
		targets.append(a)
static func adjust(shell:MeshInstance3D,t:float)->void:
	var k:=shell.find_blend_shape_by_name(NAME+"0")
	if k<0:return
	var stride:=shell.find_blend_shape_by_name("Travel_0")
	var count:=(stride if stride>=0 else shell.get_blend_shape_count())-k
	var phase:=t*(count-1)
	for i in count:
		var weight:=maxf(0.,1.-absf(phase-i))
		if shell.get_blend_shape_value(k+i)!=weight:shell.set_blend_shape_value(k+i,weight)

static func travel(shell:MeshInstance3D,axes:Array,t:float,active:bool,weight:=1.)->void:
	var k:=shell.find_blend_shape_by_name("Travel_0")
	if k<0:return
	var blend:=(1.-smoothstep(.0,.23,t))*weight if active else .0
	for i in 2:
		var direction:float=axes[i].z+.069
		var weights:=Vector4(clampf((-direction-.014)/.32,.0,1.),
			clampf((-direction-.334)/.247,.0,1.),clampf((direction-.014)/.305,.0,1.3),
			clampf((absf(axes[i].x)-.268)/.38,.0,1.))*blend
		for j in 4:
			var id:=k+i*4+j
			if shell.get_blend_shape_value(id)!=weights[j]:shell.set_blend_shape_value(id,weights[j])
