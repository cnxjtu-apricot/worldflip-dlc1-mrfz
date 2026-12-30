extends MeshInstance3D
## The palm, knuckles, limiter and nails share a single set of shape keys.
## Rotate the palm about the wrist as the last fingers let go of the pen.
const HANDS := [preload("res://home/hand_r.res"),preload("res://home/hand_l.res")]
const ROLL := Vector3(.310,0,.951)
# Derived once from the same topology, so nails and rings follow the skin.
# Named indices follow Relax, Reach and Touch in the imported hands.
const PRESS := 3
const CURL := 4
static var fitted: Array[ArrayMesh] = [null,null]

var originals: Array[MeshInstance3D] = []
var writer := false
var _twist := Basis.IDENTITY
var _tip := Vector3.ZERO

func fit(index: int, paint: ShaderMaterial, mount: Node3D) -> void:
	writer = index == 0
	name = "Pen hand • posed" if writer else "Book hand • posed"
	if fitted[index] == null:
		fitted[index] = _build_hand(HANDS[index],-1. if writer else 1.)
	mesh = fitted[index]
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(self)

func enable(on: bool) -> void:
	visible = on
	for original in originals: original.visible = not on

func shape(release: float, stretch: float, touch: float) -> void:
	enable(true)
	var reach := smoothstep(.14,.96,stretch)
	var open := release*(1.-touch)
	set_blend_shape_value(0,open*(1.-reach))
	set_blend_shape_value(1,open*reach)
	set_blend_shape_value(2,release*touch)
	set_blend_shape_value(PRESS,0.)
	set_blend_shape_value(CURL,0.)
	_twist = Basis(ROLL.normalized(),(1.-release)*PI*.5) if writer else Basis.IDENTITY
	var side := 1. if writer else -1.
	_tip = Vector3(.043*side,-.014,.099)
	if writer:
		_tip = _tip.lerp(_twist.inverse()*Vector3(.034,.003,.085),1.-release)

func place(wrist: Transform3D) -> Vector3:
	transform = Transform3D(wrist.basis*_twist,wrist.origin)
	return transform*_tip

# Flex from the knuckle, following the hand's intrinsic forward axis.
# The extended thumb and little finger already touch the worktop. Rotate
# only the central fingers into the same supporting plane. For release,
# flex the second joint as well and let the little finger lead the curl.
static func _flex(shape: Array, side: float, press: bool) -> Array:
	var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX].duplicate()
	var across := Vector3(.913,0,.408*side).normalized()
	var forward := across.cross(Vector3.UP)
	var joint := forward*.065+Vector3.UP*.002
	var middle := forward*.101
	for i in points.size():
		var p := points[i]
		var k := p.dot(forward)
		if k <= .05: continue
		var u := p.dot(across)*side
		var bend: float
		if press:
			if u < -.034: bend = .326*inverse_lerp(-.052,-.034,maxf(u,-.052))
			elif u < -.009: bend = lerpf(.326,.226,inverse_lerp(-.034,-.009,u))
			elif u < .018: bend = lerpf(.226,.133,inverse_lerp(-.009,.018,u))
			else: bend = .133*inverse_lerp(.04,.018,minf(.04,u))
		else:
			bend = lerpf(.125,.215,smoothstep(-.027,.028,u))*smoothstep(-.042,-.029,u)
			var hook := Basis(across,bend*1.25*smoothstep(.088,.112,k))
			p = middle+hook*(p-middle)
		var root := Basis(across,bend*smoothstep(.05,.092,k))
		points[i] = joint+root*(p-joint)
	var result := shape.duplicate()
	result[Mesh.ARRAY_VERTEX] = points
	return result

static func _build_hand(source: ArrayMesh, side: float) -> ArrayMesh:
	var result := ArrayMesh.new()
	result.blend_shape_mode = source.blend_shape_mode
	var shapes := source.surface_get_blend_shape_arrays(0)
	for i in shapes.size():
		result.add_blend_shape(source.get_blend_shape_name(i))
	result.add_blend_shape(&"Press")
	result.add_blend_shape(&"Curl")
	shapes.push_back(_flex(shapes[1],side,true))
	shapes.push_back(_flex(shapes[0],side,false))
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(0),shapes)
	return result
