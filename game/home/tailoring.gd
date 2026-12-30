extends RefCounted
# Labels and woven accents are attached in the individual pattern pieces'
# local coordinates, before skinning and the vent/cord secondary motion.
static func cloth(label:String)->float:
	if label=="ID • graphite":return 41.
	if label.begins_with("Lanyard"):return 42.
	if label.begins_with("Signal strap"):return 43.
	if label.begins_with("Storm flap"):return 44.
	if label=="Hood • rear drape":return 45.
	if label.begins_with("Hanging web"):return 46.
	if label.begins_with("Cargo flap"):return 47.
	if label.begins_with("Cobalt lining"):return 48.
	if label.begins_with("Folded hood"):return 49.
	if label.begins_with("Rear belt"):return 50.
	if label.begins_with("Pearl zipper"):return 51.
	if label=="Woven tracer":return 52.
	return 0.

static func panels(arrays:Array,source:PackedVector4Array)->void:
	var st:=PackedVector2Array()
	var swatch:=PackedVector2Array()
	for v in source:
		st.append(Vector2(v.x,v.y+1.178))
		swatch.append(Vector2(v.z,v.w))
	arrays[Mesh.ARRAY_TEX_UV]=st
	arrays[Mesh.ARRAY_TEX_UV2]=swatch

static func sleeves(arrays:Array,sk:Skeleton3D)->void:
	var st:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var left:=sk.find_bone("Twill00_L")
	var right:=sk.find_bone("Twill00_R")
	var frames:=[]
	for id in sk.get_bone_count():frames.append(sk.get_bone_global_rest(id))
	for i in st.size():
		var start:=ids[4*i]
		var offset:=start-(left if start>=left else right)
		if offset<0 or offset>=24:
			st[i]=Vector2.ZERO
			continue
		var amount:=weights[4*i+1]
		var section:Transform3D=frames[start].interpolate_with(frames[start+1],amount)
		var local:=section.affine_inverse()*points[i]
		# Preserve continuity around the inner arm. Only the outside uses ink.
		var angle:=atan2(local.x,local.y)
		st[i]=Vector2((offset+amount)*(-1. if start<left else 1.),angle)
	arrays[Mesh.ARRAY_TEX_UV]=st
