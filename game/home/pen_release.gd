extends RefCounted
## The nib lands first. Guide the shaft down over the edge of the grip
## before withdrawing the fingers. Pickup retraces the same contacts.
const Palm := preload("res://home/watchkeeper_hand.gd")
const TIP := Vector3(.077,-.027,.094)
const PARK := Vector3(-.202,.78594,.464)
const AXIS := Vector3(-.57,1.,-.335)
const REST := Vector3(-.234,0.,-.972)

# Height of the nib when the pen rests on its point, then its shoulders,
# the narrow brass band and finally the cap. Dimensions from fountain().
static func _contact(slope: float) -> float:
	var shoulder := maxf(.00142-.005*slope,.00405-.013*slope)
	var barrel := maxf(.00536-.0168*slope,.00557-.068*slope)
	return PARK.y-.00557+maxf(0.,maxf(shoulder,barrel))

static func put_down(right: Transform3D, park: float) -> Array:
	# park is already eased at both ends by the activity timeline.
	var t := .5+sin(asin(clampf(2.*park-1.,-1.,1.))/3.)
	# Reserve a little more time for the wrist to unwind after release.
	t += .052*smoothstep(.43,.716,t)*(1.-smoothstep(.742,.908,t))
	if t <= .035: return [right,right,0.]
	var land := smoothstep(.035,.43,t)
	var tilt := deg_to_rad(36.)*(1.-smoothstep(.477,.756,t))
	var roll := deg_to_rad(74.+36.*smoothstep(.455,.723,t))
	var shaft := REST.normalized()*cos(tilt)+Vector3.UP*sin(tilt)
	var turn := Basis(shaft,roll)*Basis(Quaternion(AXIS.normalized(),shaft))
	var point := Vector3(PARK.x,_contact(shaft.y),PARK.z)
	var pen := Transform3D(turn,point-turn*TIP)
	# Keep the pen rigidly in the writing hand over the page and across
	# the binding. The fingers cannot slip along it before the nib lands.
	right = right.interpolate_with(pen,land)
	right.origin.y += .017*sin(PI*land)
	if t <= .43: return [right,right,0.]
	# Roll the nib-side grip out through the gap between thumb and index.
	# These are lateral offsets in the pen's cross section, not a slide to
	# the cap. Keep the same fingertips alongside the shaft as it settles.
	var loosen := smoothstep(.43,.553,t)
	var open := smoothstep(.535,.745,t)
	var across := AXIS.cross(Vector3.BACK).normalized()
	var under := AXIS.cross(across).normalized()
	var radial := across*(.003*loosen+.0156*open)-under*(.00236*loosen+.0025*sin(PI*open))
	right.origin += shaft*(.017*smoothstep(.43,.674,t))-turn*radial
	var release := .186*loosen+.814*smoothstep(.757,.995,t)
	# Counter the implicit palm roll in Palm.shape while the fingers
	# open. Only then let the palm itself turn back toward the desk.
	right.basis = turn*Basis(Palm.ROLL.normalized(),.186*loosen*PI*.5)
	var pull := smoothstep(.752,1.,t)
	right.origin = right.origin.lerp(Vector3(-.237,.852,.25),pull)
	right.origin += Vector3(-.020,.029,-.010)*sin(PI*pull)
	right.basis = right.basis.slerp(Basis.from_euler(Vector3(-.13,-.28,0)),pull)
	return [right,pen,release]
