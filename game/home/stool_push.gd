extends RefCounted
## Window stool on the way out. The thigh first catches the lip of
## the cushion, then the carriage coasts along the rail to its stop.
const PARKED := .640
const DOCK := 1.020
const RELEASE := .36
const RISE_SECONDS := 1.18
const COAST_AFTER_STANDING := .23

# Horizontal tangent to the outer thigh at the rounded cushion edge
# (y=.627, z=-.590, r=.171), sampled from LowerGarment in cabin space.
# Fit over the pushing interval, with room for seams and bevels.
static func _contact(s: float) -> float:
	return .77165+s*(.4286+s*(.45845*s-.30443))

# Invert the smoothstep used for the weight transfer, so the slide
# retains its velocity when the feet are already planted.
static func _phase(s: float) -> float:
	return .5+sin(asin(clampf(2.*s-1.,-1.,1.))/3.)

static func carriage(sit: float, elapsed_after := 0.) -> float:
	if sit >= RELEASE:
		# Round the first contact over 42 mm, never crossing the thigh.
		var x := _contact(sit)
		var edge := maxf(0.,.021-absf(x-DOCK))
		return minf(x,DOCK)-edge*edge/.084
	var start := _phase(RELEASE)
	var duration := RISE_SECONDS*start+COAST_AFTER_STANDING
	var u := clampf((RISE_SECONDS*(start-_phase(sit))+elapsed_after)/duration,0.,1.)
	var distance := _contact(RELEASE)-PARKED
	# Match the derivative of the contact curve, then ease into the
	# stop. No frame-to-frame integration, so seeking gives the same pose.
	var slope := .4286+RELEASE*(3.*.45845*RELEASE-.60886)
	var speed := slope*6.*start*(1.-start)/RISE_SECONDS
	var a := speed*duration/distance
	var travel := u*(a+u*u*u*(5.-4.*a+(3.*a-4.)*u))
	return PARKED+distance*(1.-travel)
