extends RefCounted
## A single stretch after leaving the desk. Time is measured from the start
## of the hip rise. All channels are functions of time so seeking and a slow
## frame cannot accumulate rotations or change contact positions.
var t := -10.
var gather := 0.
var inhale := 0.
var arch := 0.
var side_reach := 0.
var soften := 0.
var shut := 0.
var opening := 0.
var release := 0.
var weight := 0.
var transfer := Vector3.ZERO
var tilt := Vector3.ZERO

static func swell(a:float,b:float,c:float,d:float,x:float) -> float:
	return smoothstep(a,b,x)*(1.-smoothstep(c,d,x))

func sample(time:float) -> float:
	t=time
	# Ease off the palms, draw the elbows in, then open the ribs. The
	# last reach through the left fingertips follows the sternum.
	gather=swell(.91,1.48,1.49,2.03,t)
	inhale=swell(1.32,2.34,2.62,3.52,t)
	arch=.74*swell(1.52,2.37,2.73,3.56,t)+.26*swell(2.12,2.74,2.77,3.41,t)
	side_reach=swell(1.96,2.75,2.81,3.49,t)
	soften=swell(2.90,3.53,3.55,4.01,t)
	shut=swell(1.54,1.95,3.00,3.44,t)
	opening=swell(1.06,2.28,2.78,3.99,t)
	release=swell(2.85,3.28,3.45,3.98,t)
	weight=swell(1.257,1.63,2.96,3.435,t)
	var sink:=.010*swell(1.26,1.55,1.56,2.00,t)+.006*swell(2.98,3.214,3.22,3.44,t)
	transfer=Vector3(.024*side_reach-.009*gather,-.0035*arch-sink,.044*arch-.013*gather)*weight
	tilt=Vector3(-.047*arch+.029*gather,-.082*side_reach,-.025*side_reach)*weight
	return opening

# Integrate the rib height over a curved back, starting at the pelvis.
# The shoulders come behind the hips, while the belt goes towards the desk.
func thorax(base:Transform3D,breath:float) -> Transform3D:
	var w:=swell(1.03,1.55,3.22,3.89,t)
	if w<=0.:return base
	var pelvis:=Basis.from_euler(tilt+Vector3(0,.135,0))
	var lower:=pelvis.slerp(base.basis,.30)
	var upper:=pelvis.slerp(base.basis,.80)
	var centre:=Vector3(0.,1.007,-.034)+transfer
	centre+=(lower.y+upper.y)*(.0855+.0052*inhale-.0024*gather-.002*soften+.001*breath)
	base.origin=base.origin.lerp(centre-base.basis*Vector3(0.,.907,0.),w)
	return base

# Move the hips without dragging the soles along the floor. Use the ankle
# transforms at rest, in the moving frame of the pelvis. The gait resumes
# from its own original stance after the knees have recovered.
func plant(lap:RefCounted) -> void:
	if lap._last!=1.:return
	var rest:=Transform3D(Basis(Vector3.UP,.135),Vector3(0.,1.007,-.034))
	lap.waist.position=rest.origin
	if weight<=0.:return
	lap.waist.transform=Transform3D(Basis.from_euler(Vector3(0,.135,0)+tilt),rest.origin+transfer)
	var to_local:Transform3D=lap.waist.transform.affine_inverse()*rest
	lap._moving=true
	for i in 2:
		var knee:Vector3=lap.knees[i].position
		var side:=signf(knee.x)
		var slot:=0 if side<0. else 4
		var hip:=Vector3(.070*side,-.1,0.)
		var ankle:Vector3=knee+lap._at_rest[i]
		var heel:=to_local*ankle
		var axis:=heel-hip
		var a:=knee.distance_squared_to(hip)
		var b:=knee.distance_squared_to(ankle)
		var along:=(a-b+axis.length_squared())/(2.*axis.length())
		var lifted:=sqrt(maxf(.000001,a-along*along))
		var pole:=Vector3(.052*side,0.,1.).slide(axis.normalized()).normalized()
		var bend:=knee.lerp(hip+axis.normalized()*along+pole*lifted,smoothstep(.0,.46,weight))
		var thigh:=Basis(Quaternion((knee-hip).normalized(),(bend-hip).normalized()))
		var shin:=Basis(Quaternion((ankle-knee).normalized(),(heel-bend).normalized()))
		var hem:=Basis.IDENTITY.slerp(thigh,.68)
		lap.poses[1+slot]=Transform3D(thigh,hip-thigh*hip)
		lap.poses[2+slot]=Transform3D(shin,bend-shin*knee)
		lap.poses[3+slot]=to_local
		lap.poses[4+slot]=Transform3D(hem,hip-hem*hip)
		lap.boots[i].transform=Transform3D(to_local.basis,heel-knee)

func timing(side:float) -> float:
	# The pen hand leaves first. The opposite arm reaches further and
	# stays extended as the pen hand starts to fall.
	return t-side*(.066-.034*side_reach)*swell(.9,1.42,3.38,3.96,t)

func knuckles(side:float) -> float:
	var u:=timing(side)
	var fold:=swell(1.33,1.86,2.04,2.46,u)
	var loose:=swell(1.32,1.86,3.035,3.585,u)
	return .12*fold+(.97 if side<0. else .90)*loose+.108*side_reach+.064*release

func fingertips(side:float) -> float:
	var u:=timing(side)
	return (.08 if side>0. else .025)*swell(2.12,2.58,2.76,3.22,u)

# Hand paths in metres relative to the moving shoulder. Bend the arms on
# the way up and let the elbows descend first on a different arc.
const TIMES := [1.00,1.32,1.62,1.90,2.13,2.43,2.73,2.99,3.31,3.66,3.99,4.23]
const WRIST := [
	Vector3(.105,-.360,.069),Vector3(.092,-.274,.150),
	Vector3(.041,-.079,.198),Vector3(.039,.102,.169),
	Vector3(.088,.260,.110),Vector3(.097,.346,-.014),
	Vector3(.081,.359,-.057),Vector3(.115,.294,.046),
	Vector3(.132,.067,.184),Vector3(.114,-.209,.186),
	Vector3(.119,-.355,.066),Vector3(.104,-.370,.041)]
const GUIDE := [
	Vector3(.095,-.181,0.),Vector3(.113,-.153,-.037),
	Vector3(.172,-.079,-.030),Vector3(.191,.029,-.009),
	Vector3(.176,.095,-.032),Vector3(.143,.159,-.079),
	Vector3(.133,.170,-.091),Vector3(.176,.110,-.060),
	Vector3(.196,-.04,.018),Vector3(.137,-.165,-.010),
	Vector3(.085,-.181,-.044),Vector3(.066,-.19,-.034)]
# Pitch, yaw and roll of the palm. The thumb leads the upward arc.
const PALM := [
	Vector3(1.25,.54,0.),Vector3(.64,.25,-.27),
	Vector3(-.16,-.84,-.87),Vector3(-.76,-1.03,-1.25),
	Vector3(-1.27,-.47,-1.35),Vector3(-1.54,-.28,-1.43),
	Vector3(-1.79,-.27,-1.60),Vector3(-1.67,-.13,-1.45),
	Vector3(-.57,-.6,-.98),Vector3(.54,-.10,-.46),
	Vector3(1.34,.52,-.06),Vector3(1.42,.56,0.)]

static func at(keys:Array,u:float) -> Vector3:
	var i:=clampi(TIMES.bsearch(u)-1,0,TIMES.size()-2)
	var f:=clampf(inverse_lerp(TIMES[i],TIMES[i+1],u),0.,1.)
	return keys[i].cubic_interpolate(keys[i+1],keys[maxi(0,i-1)],keys[mini(TIMES.size()-1,i+2)],f)

func arms(side:float,start:Vector3,wrist:Transform3D,elbow:Vector3) -> Array:
	var u:=timing(side)
	var w:=swell(.98,1.53,3.67,4.12,u)
	if w<=0.:return [wrist,elbow]
	var target:=at(WRIST,u)
	var pole:=at(GUIDE,u)
	var angle:=at(PALM,u)
	var long_arm:=swell(1.94,2.60,2.80,3.35,u)
	if side>0.:
		target+=Vector3(-.008,.043,-.072)*long_arm
		pole+=Vector3(-.035,.014,-.012)*long_arm
		angle+=Vector3(.071,.005,-.49)*long_arm
	else:
		target+=Vector3(.080,-.064,.074)*long_arm
		pole+=Vector3(.048,-.048,-.021)*long_arm
		angle+=Vector3(.34,-.19,-.25)*long_arm
	target.x*=side
	pole.x*=side
	# Keep the fingers loosely folded over the palm through the hold.
	# As the elbows fall the hands unroll towards the sides of the chest.
	angle.z-=.59*swell(1.71,2.12,3.035,3.58,u)
	var oriented:=Basis(Vector3.UP,angle.y*side)*Basis(Vector3.RIGHT,angle.x)*Basis(Vector3.BACK,angle.z*side)*Basis(Vector3.UP,.406*side)
	wrist.origin=wrist.origin.lerp(start+target.limit_length(.414),w)
	wrist.basis=wrist.basis.slerp(oriented,w)
	return [wrist,elbow.lerp(start+pole,w)]
