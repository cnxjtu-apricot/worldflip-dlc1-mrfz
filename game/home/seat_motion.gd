extends RefCounted
## Positive X is toward the window. The rail stays perpendicular to the
## camera-side pull. All positions are measured in cabin metres.
const PARK := .64
const DOCK := 1.02
const TRACK_Z := -.590
const HEIGHT := .637
const GRIP := Vector3(-.036,.693,.247)
const HALF := .063
const RADIUS := .01238
const BEND := 4.63
const LANDED := BEND + 1.18
const START := 4.54
const STOP := 5.56

var center := Vector3(PARK,0.,TRACK_Z)
var grasp := 0.
var lean := 0.
var glance := 0.
var take := 0.
var leave := 0.
var distance := 0.
var sit := 0.
var gather := 0.

func sample(t: float, returning: bool) -> void:
	sit = smoothstep(BEND,LANDED,t)
	if returning:
		center.x = preload("res://home/stool_push.gd").carriage(sit,maxf(BEND-t,0.))
	else:
		center.x = lerpf(PARK,DOCK,smoothstep(START,STOP,t))
	distance = inverse_lerp(PARK,DOCK,center.x)
	take = 0. if returning else smoothstep(3.853,4.493,t)
	leave = 0. if returning else smoothstep(5.585,6.204,t)
	grasp = take*(1.-leave)
	lean = 0. if returning else smoothstep(3.9,4.465,t)*(1.-smoothstep(4.65,5.55,t))
	glance = 0. if returning else smoothstep(3.78,4.31,t)*(1.-smoothstep(4.66,5.32,t))
	# The hem starts gathering as the rounded lip catches it. Once the
	# cushion is inside the coat, the fold runs off the edge and unfurls.
	var catch := smoothstep(3.95,4.685,t) if not returning else smoothstep(4.26,4.76,t)
	var drop := smoothstep(.625,.954,sit) if returning else smoothstep(.77,.989,sit)
	gather = catch*(1.-drop)
