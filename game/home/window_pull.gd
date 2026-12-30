extends RefCounted
## Cabinet coordinates shared by the moving leaf and the right hand.
## The support clock runs backwards as she puts the tray away.
const Palm := preload("res://home/watchkeeper_hand.gd")
const Desk := preload("res://home/desk_objects.gd")
const SEAT := Vector3(.105,0,Desk.BACK_EDGE-.285)
const BAR := Vector3(1.054,.946,-.309)
const RADIUS := .013
const HALF := .069
const TRAVEL := .337
const Seat := preload("res://home/seat_motion.gd")
const OFFSET := Vector3(-.06013,.0657,.022)
static var HOLD := Basis.from_euler(Vector3(.3568,PI*.5+.44975,-.02253))*Basis(Vector3.UP,-.4203)
const TAKE := .178
const START := .187
const STOP := .412
const LET_GO := .429

# The free hand bears the weight from the end of the pull until the
# cushion reaches the skirt. Use the same palm plane as the writing desk.
static func brace(hand: Palm, grip: Transform3D, guide: Vector3, travel: Transform3D, reach: float) -> Array:
	var phase := .5+sin(asin(clampf(2.*reach-1.,-1.,1.))/3.)
	var land := smoothstep(.244,.46,phase)
	var release := smoothstep(.752,.946,phase)
	var contact := land*(1.-release)
	if contact <= 0.: return [grip,guide]
	var local := Transform3D(travel.basis,travel.origin+SEAT).affine_inverse()
	# Lift the heel of the hand enough to clear the thick rolled cuff.
	var target := Transform3D(Basis.from_euler(Vector3(.165,1.07,-.045)),Vector3(1.278,.95135,-.461))
	grip = grip.interpolate_with(local*target,contact)
	grip.origin.y += .022*sin(PI*land)+.031*sin(PI*release)
	guide = guide.lerp(Vector3(.183,1.052-travel.origin.y,.076),contact)
	var flat := smoothstep(.1,.92,land)*(1.-smoothstep(.03,.66,release))
	for j in Palm.PRESS:
		hand.set_blend_shape_value(j,hand.get_blend_shape_value(j)*(1.-flat))
	hand.set_blend_shape_value(Palm.PRESS,flat)
	return [grip,guide]

# The D-pull on the seat is perpendicular to the one on the shelf.
# Reuse the finger bend and the measured grip offset in its own frame.
static func draw_stool(hand: Palm, grip: Transform3D, guide: Vector3, shoulder: Vector3,
		travel: Transform3D, step: Seat) -> Array:
	var local := Transform3D(travel.basis,travel.origin+SEAT).affine_inverse()
	var turn := Basis(Vector3.RIGHT,.70)*Basis(Vector3.UP,-PI*.5)
	var center := step.center+Seat.GRIP
	var target := local*Transform3D(turn*HOLD,center+turn*OFFSET)
	var take := step.take
	var release := step.leave
	var weight := step.grasp
	grip = grip.interpolate_with(target,weight)
	# The elbow clears the case first. Keep the thumb above the bar
	# until the last part of the reach. Return around the outside edge.
	var down := sin(PI*take)
	var rise := sin(PI*release)
	var avoid := 1.-smoothstep(.20,.87,release)
	grip.origin += local.basis*Vector3(-.073*down-(.05+.136*avoid)*rise,
		.043*down+(.038+.025*avoid)*rise,.072*down+.076*rise)
	grip.origin += local.basis*Vector3(0.,.115,.060)*(down*pow(take,4.)+rise*pow(1.-release,4.))
	# Free the fingertips under the near side before lifting to the chin.
	grip.origin += local.basis.z*(.019*rise*pow(1.-release,12.))
	var arm := shoulder.lerp(grip.origin,.51)+Vector3(-.042,.017,-.093)
	guide = guide.lerp(arm,weight)
	guide += local.basis*Vector3(-.075*down-.11*rise,.047*down-.086*rise,-.041*down-.096*rise)
	var curl := smoothstep(.01,.76,take)*(1.-smoothstep(0.,.68,release))
	for j in Palm.CURL:
		hand.set_blend_shape_value(j,hand.get_blend_shape_value(j)*(1.-curl))
	hand.set_blend_shape_value(Palm.CURL,lerpf(hand.get_blend_shape_value(Palm.CURL),1.,curl))
	return [grip,guide]

static func offset(reach: float) -> float:
	return TRAVEL*(1.-smoothstep(START,STOP,reach))

static func lead(hand: Palm, grip: Transform3D, guide: Vector3, shoulder: Vector3,
		travel: Transform3D, reach: float) -> Array:
	var phase := .5+sin(asin(clampf(2.*reach-1.,-1.,1.))/3.)
	var take := smoothstep(.0,.264,phase)
	var lift := smoothstep(LET_GO,.783,reach)
	var contact := take*(1.-lift)
	if contact <= 0.: return [grip,guide]
	# The palm spans the rod. Its last three fingers hook around the far
	# side, with room between the thumb and the brass end cap.
	var frame := Transform3D(travel.basis,travel.origin+SEAT).affine_inverse()
	var center := BAR+Vector3.RIGHT*offset(reach)
	var handle := Transform3D(HOLD,center+OFFSET)
	grip = grip.interpolate_with(frame*handle,contact)
	# Lift before translating so the pads clear the moving bar.
	var pass_bar:=smoothstep(.025,.093,reach)*(1.-smoothstep(.096,.154,reach))
	grip.origin.y += .042*pass_bar
	grip.origin.y += .128*sin(PI*take)*lerpf(.40,1.,take)+.073*sin(PI*lift)+.020*sin(PI*lift)*pow(1.-lift,7.)
	grip.origin += frame.basis.x*(.122*sin(PI*take)*take*take-.043*sin(PI*lift)*pow(1.-lift,4.))
	var outside := frame.basis*Vector3(-.089,-.034,.066)
	guide = guide.lerp(shoulder.lerp(grip.origin,.48)+outside,contact)
	var flex := smoothstep(.038,.150,reach)*(1.-smoothstep(.477,.679,reach))
	for j in Palm.CURL:
		hand.set_blend_shape_value(j,hand.get_blend_shape_value(j)*(1.-flex))
	hand.set_blend_shape_value(Palm.CURL,flex)
	return [grip,guide]
