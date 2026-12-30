extends MeshInstance3D
## Carry the tailored cross sections from the wrist back to the shoulder.
## The two cuffs keep their original solid geometry, including the ribbing.
const CUTS := [preload("res://home/sleeve_r.res"),preload("res://home/sleeve_l.res")]
const STEPS := 12
const RINGS := STEPS*2+1
var frames := PackedVector3Array()
var cloth: ShaderMaterial
var side := 1.
var original: Array[MeshInstance3D] = []

func fit(index: int, paint: ShaderMaterial, mount: Node3D) -> void:
	name = "SleeveR" if index == 0 else "SleeveL"
	mesh = CUTS[index]
	side = -1. if index == 0 else 1.
	cloth = paint.duplicate() as ShaderMaterial
	cloth.set_shader_parameter("sleeve",true)
	frames.resize(RINGS*3)
	material_override = cloth
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-.55,.60,-.30),Vector3(1.10,1.25,.95))
	mount.add_child(self)

func enable(on: bool) -> void:
	if on == visible: return
	visible = on
	for part in original: part.visible = not on

# A rounded hinge has parallel straight sections and a finite bend radius.
# Unlike mixing rotated skins the inner and outer folds retain their girth.
static func _hinge(x: float, width: float) -> float:
	if x < -width: return 0.
	if x > width: return x
	return (x+width)*(x+width)/(4.0*width)

func dress(root: Vector3, elbow: Vector3, grip: Transform3D, _lift: float, pillow: float,
		spine: Transform3D) -> void:
	enable(true)
	var tangent := grip.basis*Vector3(-side*.47125047,-.13034588,.87231471)
	var radial := grip.basis*Vector3.RIGHT*side
	radial = radial.slide(tangent).normalized()
	# The last straight section is nested inside the rolled cuff.
	var join := grip.origin-tangent*.070
	var upper := elbow-root
	var fore := (join-elbow)/.70
	var hem := tangent*(.070/.30)
	var last := tangent
	for i in range(RINGS-1,-1,-1):
		var u := float(i)/STEPS
		var a := u-1.
		var b := u-1.70
		var p := root+upper*u+(fore-upper)*_hinge(a,.355)+(hem-fore)*_hinge(b,.222)
		var axis := (upper+(fore-upper)*clampf((a+.355)/.71,0.,1.)+(hem-fore)*clampf((b+.222)/.444,0.,1.)).normalized()
		# Rotation-minimizing transport has no pole at the overhead stretch.
		radial = (Quaternion(last,axis)*radial).slide(axis).normalized()
		last = axis
		frames[i*3] = p
		frames[i*3+1] = radial
		frames[i*3+2] = axis.cross(radial)*side
	_set_shoulder(spine,upper)
	# Keep enough ease to round the seam. A full lift used to inflate the
	# outside of the cap by 42 mm as the wrist passed the shoulder.
	cloth.set_shader_parameter("pillow",pillow)

# Fit the top ring inside the storm shell. Its plane follows the chest
# even when the arm solver slides its pivot to keep a hand on the book.
func _set_shoulder(spine: Transform3D, upper: Vector3) -> void:
	var out := spine.basis.x*side
	var normal := (out+spine.basis.y*.19).normalized()
	var crown := (spine.basis.y-out*.19).normalized()
	var lifting:=smoothstep(-.59,.91,upper.normalized().dot(spine.basis.y))
	var socket := spine*Vector3(.120*side,.936+.036*lifting,.009)
	var along := upper.normalized()
	var unbend := Quaternion(along,normal)
	# During the stretch the cuff turns just over half a revolution. Put
	# the angle cut outside that arc, on opposite sides for the two arms.
	var twist := (unbend.inverse()*crown).signed_angle_to(frames[1],along)
	twist = -side*wrapf(-side*twist,-PI*.45,PI*1.55)
	var correction := -side*1.05-twist
	var offset := socket-frames[0]
	var tangent := normal*.163-upper
	for i in range(2*STEPS):
		var u := float(i)/STEPS
		var k := i*3
		# Match the arm direction before the rounded elbow starts at .645.
		var swing := unbend.slerp(Quaternion.IDENTITY,smoothstep(0.,.63,u))
		var axis := swing*(frames[k+1].cross(frames[k+2])*side)
		var radial := swing*frames[k+1]
		# Leave the elbow crease stable during pronation. The arm and
		# forearm have separate roll falloffs; lock the last cuff ring.
		var humerus := smoothstep(.132,1.018,u)
		var radius := smoothstep(.96,1.89,u)
		var share := .42*humerus+.58*radius
		radial = radial.rotated(axis,correction*(1.-share))
		# A cubic displacement fixes both centre and slope at the socket
		# and fades to zero with zero slope before the elbow.
		var t := clampf(u/.76,0.,1.)
		frames[k] += (offset*(1.+2.*t)+tangent*u)*(1.-t)*(1.-t)
		frames[k+1] = radial
		frames[k+2] = axis.cross(radial)*side
