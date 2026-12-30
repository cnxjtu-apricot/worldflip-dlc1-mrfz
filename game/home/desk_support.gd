extends RefCounted
## Seat-space contact with the far edge of the desk. Time is measured
## from the start of the hip rise; sitting follows the path in reverse.
const Palm := preload("res://home/watchkeeper_hand.gd")

static func apply(index: int, hand: Palm, wrist: Transform3D, guide: Vector3, time: float) -> Array:
	if time <= -.49 or time >= 1.58:
		return [wrist,guide]
	var writing := index == 0
	var side := -1. if writing else 1.
	# The pen hand is already over the table. The other hand must clear
	# the shut cover first; it carries the load for a moment longer.
	var land := smoothstep(-.49,-.09,time) if writing else smoothstep(-.39,.04,time)
	var leave := smoothstep(.52,1.18,time) if writing else smoothstep(.696,1.53,time)
	var pressure := land*(1.-leave)
	if land <= 0.:
		return [wrist,guide]
	# Press has the thumb, finger pads and heel of the hand on one
	# supporting plane at this slight roll. Keep the ends clear of the pen.
	var flat := Basis.from_euler(Vector3(-.0054,.49*side,-.045*side))
	var edge := Vector3(-.282 if writing else .267,.80128,.191)
	wrist.origin = wrist.origin.lerp(edge,pressure)
	wrist.origin.y += (.015 if writing else .034)*sin(land*PI)
	wrist.origin += Vector3(-.011*side,.014,-.012)*sin(leave*PI)
	# The fingertip sweeps down as the palm rolls off the edge.
	wrist.origin.y+=.018*smoothstep(.46,.71,leave)*(1.-smoothstep(.88,1.,leave))
	if time>0.:
		guide.z-=.025*sin(PI*leave)
	var unfurl:=land*(1.-smoothstep(.23,1.,leave))
	wrist.basis = wrist.basis.slerp(flat,lerpf(pressure,unfurl,.63))
	guide = guide.lerp(Vector3(.264*side,.878,.018),pressure)
	# Spread the fingers before the palm lands. Let them regain their
	# individual curls just after the wrist leaves the table.
	var spread := smoothstep(.04,.93,land)*(1.-smoothstep(.08,.74,leave))
	var curl := .29*sin(leave*PI)
	for i in Palm.PRESS:
		hand.set_blend_shape_value(i,hand.get_blend_shape_value(i)*(1.-spread)*(1.-curl))
	hand.set_blend_shape_value(Palm.PRESS,spread)
	hand.set_blend_shape_value(Palm.CURL,curl*(1.-spread))
	return [wrist,guide]
