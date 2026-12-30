extends Node3D
## Mirrored survey cabin, side observation bay and front cargo rack. Distances in metres.
## Fixed cabinetry shares a single surface, including the curved piping and stitching.

signal light_changed(weights: Vector4)
var daylight := Vector4(0.,1.,0.,0.)

const WINDOW_SOURCE := preload("res://home/art/rover_cabin.png")
const SILL := Color("#ddbd94")
const CANVAS := Color("#c5996d")
const RESIN := Color("#453c37")
const TRIM := Color("#786353")
const RUBBER := Color("#292526")
const BUCKLE := Color("#58483b")
const STRIPE := Color("#d6852e")
const GREEN := Color("#28534b")

var _surface := SurfaceTool.new()
var _frame := Transform3D.IDENTITY
var _vista := ShaderMaterial.new()
var _panorama := ShaderMaterial.new()
var _hub := Transform3D.IDENTITY
var _hands: Array[MeshInstance3D] = []
var _paint := StandardMaterial3D.new()
var _last_second := -1
var _preview := -1
var clock_seconds := -1
# Share travel across room instances when returning from a full-screen menu.
static var _journey := 0.


func _process(delta: float) -> void:
	_sync_clock()
	_journey += delta
	_vista.set_shader_parameter("journey",_journey)
	_panorama.set_shader_parameter("journey",_journey)


func _ready() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell()
	_corner_window()
	_cargo_rack()
	_conduits()
	_forward_lockers()
	_jacket()
	_top_and_rails()
	_boarding_bay()
	_surface.index()
	var panels := MeshInstance3D.new()
	panels.name = "Cabinetry"
	panels.mesh = _surface.commit()
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 1.0
	_paint.metallic_specular = 0.06
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	panels.material_override = _paint
	# Roof skirt stays clear of the overhead desk camera and the window light.
	panels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panels)
	_surface.clear()
	_sync_clock()


func _shell() -> void:
	# Local +X is on the viewer's left after the room is mirrored.
	_block(Vector3(-.265,1.18,-1.718),Vector3(3.16,2.50,.09),RESIN,.023)
	_block(Vector3(-.265,-.03,.14),Vector3(3.15,.06,3.73),RUBBER)
	_block(Vector3(-.265,2.335,-1.42),Vector3(3.15,.13,.64),TRIM,.015)
	_block(Vector3(-.265,2.145,-1.642),Vector3(3.03,.273,.082),RUBBER,.014)
	for x in [-1.475,-.865,-.255,.355,.965]:
		_block(Vector3(x,2.14,-1.596),Vector3(.591,.22,.04),RESIN,.022)
		_block(Vector3(x,2.206,-1.571),Vector3(.518,.012,.015),CANVAS)
	_frame = Transform3D(Basis(Vector3.UP,-PI*.5), Vector3(1.25,0,0))
	_block(Vector3(.14,1.18,-.043),Vector3(3.73,2.50,.086),RESIN,.014)
	for index in 5:
		var x := -1.309+.728*index
		_block(Vector3(x,1.25,.008),Vector3(.718,2.11,.04),TRIM,.024)
		_block(Vector3(x,1.25,.030),Vector3(.692,2.057,.02),RESIN,.017)
	_block(Vector3(.14,2.006,.048),Vector3(3.69,.097,.083),RUBBER,.009)
	_block(Vector3(.14,1.985,.094),Vector3(3.69,.023,.036),STRIPE,.005)
	_left_wall()
	_frame = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-1.78,0,-.105))
	_observation_window()
	_frame = Transform3D.IDENTITY
	# Perforated kick rail, below the working surface and clear of the seated companion.
	_block(Vector3(0,.375,-1.632),Vector3(1.58,.68,.099),Color("#393738"),.02)
	for i in range(6):
		_block(Vector3(-.61+.241*i,.48,-1.574),Vector3(.145,.021,.02),RUBBER,.008)
	_block(Vector3(.014,1.956,-1.636),Vector3(1.60,.157,.11),TRIM,.023)
	_block(Vector3(.014,1.960,-1.571),Vector3(1.58,.110,.032),RESIN,.014)
	_block(Vector3(-.380,1.958,-1.549),Vector3(.358,.073,.041),BUCKLE,.014)
	for i in range(3):
		_block(Vector3(-.38,1.937+.021*i,-1.525),Vector3(.323,.011,.01),RUBBER,.004)
	_block(Vector3(.318,1.958,-1.549),Vector3(.541,.061,.041),SILL,.018)
	_block(Vector3(.056,1.014,-1.653),Vector3(1.25,.152,.053),RUBBER,.01)


func _observation_window() -> void:
	# Structural beams form a 2.15 m clear opening. The inboard edge
	# of the sill stops 6 cm short of the writing table.
	_block(Vector3(-.24,.474,-.044),Vector3(3.73,.996,.088),RESIN,.017)
	_block(Vector3(-.24,2.156,-.044),Vector3(3.73,.534,.088),RESIN,.017)
	_block(Vector3(1.348,1.43,-.044),Vector3(.494,.986,.088),RESIN,.018)
	_block(Vector3(-1.605,1.43,-.044),Vector3(1.008,.986,.088),RESIN,.018)
	for side: int in [-1,1]:
		_block(Vector3(0,1.43+.47*side,-.017),Vector3(2.244,.082,.104),RUBBER,.013)
		_block(Vector3(0,1.43+.495*side,.021),Vector3(2.31,.091,.071),CANVAS,.011)
		_block(Vector3(1.116*side,1.43,-.017),Vector3(.082,.942,.104),RUBBER,.013)
		_block(Vector3(1.14*side,1.43,.019),Vector3(.098,.914,.075),SILL,.011)
		for y in [1.025,1.834]:
			_block(Vector3(1.146*side,y,.058),Vector3(.022,.022,.013),TRIM,.006)
	_block(Vector3(0,.966,.047),Vector3(2.383,.034,.106),SILL,.009)
	_block(Vector3(0,.933,.039),Vector3(2.382,.038,.081),BUCKLE,.008)
	_block(Vector3(0,2.047,.007),Vector3(2.56,.108,.119),TRIM,.013)
	_block(Vector3(0,2.045,.074),Vector3(2.47,.028,.023),STRIPE,.007)
	for x in [-1.33,-.65,.03,.71,1.39]:
		_block(Vector3(x,.504,.007),Vector3(.645,.749,.046),BUCKLE,.012)
		_block(Vector3(x,.485,.023),Vector3(.580,.634,.033),TRIM,.016)
	# Louvered heater duct under the window. Keep the centre clear at
	# elbow height and both end returns out of the path of the close lens.
	_block(Vector3(-.02,.786,.036),Vector3(2.233,.192,.067),TRIM,.009)
	_block(Vector3(-.02,.788,.069),Vector3(2.164,.138,.022),RUBBER,.01)
	for i in 4:
		_block(Vector3(-.02,.743+i*.03,.082),Vector3(2.148,.008,.013),BUCKLE)
	for x in [-.789,-.246,.28,.742]:
		_block(Vector3(x,.788,.086),Vector3(.027,.146,.016),CANVAS)
	_block(Vector3(-1.43,1.39,.02),Vector3(.41,.916,.078),BUCKLE,.012)
	_block(Vector3(-1.43,1.409,.063),Vector3(.34,.823,.015),TRIM,.006)
	for h in [1.012,1.372,1.763]:
		_block(Vector3(-1.43,h,.084),Vector3(.396,.029,.126),SILL,.006)
	_potted(Vector3(-1.43,1.027,.114),.81)
	_books(Vector3(-1.573,1.389,.105),6)
	var pane := MeshInstance3D.new()
	pane.name = "IslandPanorama"
	var canvas := QuadMesh.new()
	canvas.size = Vector2(3.80,1.59)
	pane.mesh = canvas
	pane.transform = _frame.translated_local(Vector3(0,1.43,-.077))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_panorama.shader = preload("res://home/rolling_sky.gdshader")
	_panorama.set_shader_parameter("view_art",WINDOW_SOURCE)
	_panorama.set_shader_parameter("horizon_art",load("res://assets/interface/edition/panorama.png"))
	_panorama.set_shader_parameter("side_window",true)
	pane.material_override = _panorama
	add_child(pane)


func _left_wall() -> void:
	_block(Vector3(.15,.521,.126),Vector3(2.56,.955,.211),BUCKLE,.018)
	_block(Vector3(.15,.958,.145),Vector3(2.581,.027,.251),RUBBER,.006)
	_block(Vector3(.15,.992,.145),Vector3(2.621,.052,.268),SILL,.011)
	for i in 5:
		var x := -.854+i*.502
		_block(Vector3(x,.557,.237),Vector3(.484,.778,.052),GREEN,.014)
		_block(Vector3(x,.857,.272),Vector3(.181,.043,.039),RUBBER,.009)
		_block(Vector3(x,.864,.294),Vector3(.153,.021,.019),TRIM,.004)
		for side: int in [-1,1]:
			_round(Vector3(x+side*.06,.86,.303),.005,.002,RUBBER,Vector3.BACK,10)
	_field_notes(Vector3(.621,1.534,.06))
	_clock(Vector3(-.042,1.644,.047))
	_receiver(Vector3(.089,1.018,.151))
	_tea(Vector3(.31,1.018,.154))
	_books(Vector3(.392,1.018,.164),6)
	_potted(Vector3(.936,1.018,.167),1.04)
	_books(Vector3(-.785,1.018,.151),8)
	_potted(Vector3(-.31,1.018,.156),.82,GREEN)
	_block(Vector3(-.641,1.395,.117),Vector3(.736,.034,.205),SILL,.006)
	_block(Vector3(-.641,1.364,.084),Vector3(.686,.032,.114),BUCKLE)
	_block(Vector3(-.641,1.729,.117),Vector3(.736,.029,.205),CANVAS,.006)
	_case(Vector3(-.742,1.412,.136),.324,.219,GREEN)
	_potted(Vector3(-.437,1.412,.131),.91)
	_books(Vector3(-.954,1.744,.139),11)


func _forward_lockers() -> void:
	_frame = Transform3D(Basis.IDENTITY,Vector3(-1.192,0,-1.653))
	_block(Vector3(0,1.102,0),Vector3(.989,1.666,.184),BUCKLE,.02)
	_block(Vector3(0,.228,.05),Vector3(.974,.441,.199),RESIN,.011)
	_block(Vector3(0,.434,.114),Vector3(.973,.051,.082),TRIM)
	_block(Vector3(0,1.44,.092),Vector3(.937,.856,.028),RUBBER,.014)
	for x in [-.456,.456]:
		_block(Vector3(x,1.456,.162),Vector3(.032,.887,.206),TRIM,.006)
		_block(Vector3(x*.5,.735,.106),Vector3(.431,.497,.035),GREEN,.011)
		_block(Vector3(x*.5,.87,.133),Vector3(.132,.028,.034),CANVAS,.006)
	for level in [1.018,1.327,1.582,1.892]:
		_block(Vector3(0,level,.174),Vector3(.961,.028,.202),CANVAS,.005)
		_block(Vector3(0,level-.014,.274),Vector3(.939,.017,.021),TRIM)
	_books(Vector3(-.36,1.032,.187),11)
	_potted(Vector3(.256,1.032,.205),.839)
	_case(Vector3(-.211,1.341,.201),.307,.16,Color("#747448"))
	_books(Vector3(.044,1.341,.191),8,.83)
	_satchel(Vector3(.147,1.596,.183),.291,.207,Color("#385a60"))
	_case(Vector3(-.251,1.596,.177),.300,.236,SILL)
	_frame = Transform3D.IDENTITY

# Furnishings sit in the same batch as the walls. Only the photographic
# prints and clock hands need their own materials or transforms.
func _round(at: Vector3, r: float, depth: float, tint: Color, axis := Vector3.BACK, n := 24) -> void:
	var right := Vector3.RIGHT
	var top := axis.cross(right)
	var end := at+axis*depth
	for i in n:
		var u := right*cos(i*TAU/n)+top*sin(i*TAU/n)
		var v := right*cos((i+1)*TAU/n)+top*sin((i+1)*TAU/n)
		_triangle(end,end+u*r,end+v*r,axis,tint)
		_face(at+u*r,end+u*r,end+v*r,at+v*r,(u+v).normalized(),tint.darkened(.08))


func _clock(center: Vector3) -> void:
	var rack := _frame
	_frame = rack.translated_local(center)
	_round(Vector3.ZERO,.156,.037,RUBBER,Vector3.BACK,48)
	_round(Vector3.BACK*.037,.146,.009,STRIPE,Vector3.BACK,48)
	_round(Vector3.BACK*.046,.137,.004,Color("#ecd8b4"),Vector3.BACK,48)
	var dial := _frame
	for m in 12:
		_frame = dial.rotated_local(Vector3.BACK,m*TAU/12.)
		_block(Vector3(0,.114,.051),Vector3(.008,.021 if m%3==0 else .011,.003),GREEN)
	_frame = dial
	for i in 3:
		var hand := MeshInstance3D.new()
		hand.name = ["Hour","Minute","Second"][i]
		var needle := BoxMesh.new()
		var length_m: float = [.073,.107,.116][i]
		needle.size = Vector3([.009,.006,.003][i],length_m+.017,.002)
		var enamel := StandardMaterial3D.new()
		enamel.albedo_color = RUBBER if i < 2 else Color("#b5381a")
		needle.material = enamel
		hand.mesh = needle
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hand)
		_hands.append(hand)
	_hub = dial.translated_local(Vector3.BACK*.053)
	_round(Vector3.BACK*.059,.011,.008,BUCKLE)
	_frame = rack


## Freeze the wall clock for a shot, without stopping the passing scenery.
## Call with no arguments to resume the local system clock.
func preview_time(hour := -1, minute := 0, second := 0) -> void:
	_preview = -1 if hour < 0 else posmod(hour*3600 + minute*60 + second,86400)
	_last_second = -1
	if is_node_ready(): _sync_clock()


func _sync_clock() -> void:
	var seconds := _preview
	if seconds < 0:
		# Use real second boundaries even when the view has just resumed.
		var now := int(Time.get_unix_time_from_system())
		if now == _last_second: return
		_last_second = now
		var t := Time.get_time_dict_from_system(false)
		seconds = t.hour*3600 + t.minute*60 + t.second
	if seconds == clock_seconds: return
	clock_seconds = seconds
	for i in _hands.size():
		var period: float = [43200.,3600.,60.][i]
		var turn := _hub.rotated_local(Vector3.BACK,fmod(seconds,period)*TAU/period)
		var size: Vector3 = _hands[i].mesh.size
		_hands[i].transform = turn.translated_local(Vector3(0,size.y*.5-.017,.003*i))

	# Weights are dawn, midday, sunset, night. The midnight wrap stays dark.
	var hours := seconds / 3600.
	var dawn := smoothstep(4.5,5.5,hours)
	var day := smoothstep(8.5,9.5,hours)
	var dusk := smoothstep(16.5,17.5,hours)
	var night := smoothstep(19.5,20.5,hours)
	var light := Vector4(dawn-day,day-dusk,dusk-night,1.-dawn+night)
	# A continuous arc through midnight. The sun rises in the first
	# warm interval and sets in the second, opposite the moon.
	var arc := Vector2.UP.rotated(hours*TAU/24.)
	for pane in [_vista,_panorama]:
		pane.set_shader_parameter("daylight",light)
		pane.set_shader_parameter("arc",arc)
	# Keep the workbench legible. The occupant has a separate warm
	# reading light and shares only the window's time of day.
	if daylight != light:
		daylight = light
		light_changed.emit(light)
	_paint.albedo_color = Color("#fff3e9")*light.x + Color.WHITE*light.y \
		+ Color("#ffddbf")*light.z + Color("#b4bdd9")*light.w


func _photo(at: Vector3, width: float, spin: float, artwork: Texture2D) -> void:
	# The impressions of the labyrinth are actual small prints with clips.
	var previous := _frame
	_frame = previous.translated_local(at).rotated_local(Vector3.BACK,spin)
	var h := width*1.18
	_block(Vector3(-.004,-.006,-.002),Vector3(width,h,.003),BUCKLE)
	_block(Vector3.ZERO,Vector3(width,h,.003),Color("#f2dfbc"))
	var printout := MeshInstance3D.new()
	printout.name = "FieldPhotograph"
	var card := QuadMesh.new()
	card.size = Vector2(width*.88,h*.785)
	var photo := StandardMaterial3D.new()
	photo.albedo_texture = artwork
	photo.albedo_color = Color("#ffedce")
	photo.uv1_scale = Vector3(-1.,.61,1.)
	photo.uv1_offset = Vector3(1.,.02,0.)
	photo.cull_mode = BaseMaterial3D.CULL_DISABLED
	card.material = photo
	printout.mesh = card
	printout.transform = _frame.translated_local(Vector3(0,.049*h,.002))
	printout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(printout)
	_round(Vector3(0,h*.45,.003),.008,.009,Color("#943923"),Vector3.BACK,10)
	_frame = previous


func _field_notes(at: Vector3) -> void:
	var old := _frame
	_frame = old.translated_local(at)
	_block(Vector3.ZERO,Vector3(.91,.61,.043),BUCKLE,.014)
	_block(Vector3(0,0,.022),Vector3(.882,.582,.022),CANVAS,.012)
	_block(Vector3(0,0,.033),Vector3(.846,.548,.011),Color("#90604b"),.009)
	# A folded, two-tone survey map. Islands are layers of cut paper
	# with a string route stretched between coloured pushpins.
	var rail := _frame
	_frame = rail.translated_local(Vector3(.096,.015,.041)).rotated_local(Vector3.BACK,.044)
	for i in 5:
		_block(Vector3((i-2)*.113,0,0),Vector3(.113,.406,.003),Color("#efdaa6") if i%2 else Color("#ead19e"))
	var slate := Color("#94a582")
	for i in 7:
		var x := -.20+i*.062
		var y := .11*cos(i*1.4)
		for j in 3:
			var w := .065+.055*absf(sin(i+j*2.41))
			_block(Vector3(x+.01*j,y+.029*j-.028,.002+i*.0002),Vector3(w,.031,.001),slate)
	var path := PackedVector2Array([Vector2(-.21,-.105),Vector2(-.142,.043),Vector2(-.059,.056),
			Vector2(.04,-.023),Vector2(.14,.023),Vector2(.188,.142)])
	var route := Color("#a44926")
	for k in path.size():
		var pin := Vector3(path[k].x,path[k].y,.008)
		_round(pin,.009,.007,route if k < 5 else GREEN,Vector3.BACK,10)
		if k > 0:
			_pipe(Vector3(path[k-1].x,path[k-1].y,.008),pin,.0033,route)
	for sign_x: int in [-1,1]:
		_round(Vector3(.256*sign_x,.18,.003),.009,.009,RUBBER,Vector3.BACK,10)
		_round(Vector3(.256*sign_x,-.18,.003),.009,.009,BUCKLE,Vector3.BACK,10)
	for line in 4:
		_block(Vector3(-.198,.162-line*.009,.006),Vector3(.075-line*.007,.004,.001),BUCKLE)
	_frame = rail
	_photo(Vector3(-.255,.097,.055),.203,.112,preload("res://home/art/labyrinth_causeway.webp"))
	_photo(Vector3(-.161,-.139,.067),.161,-.19,preload("res://home/art/labyrinth_sky.webp"))
	_frame = old


func _books(start: Vector3, count: int, ratio := 1.) -> void:
	var bindings := [Color("#a05135"),GREEN,Color("#777445"),Color("#bb854b"),Color("#314b58")]
	var x := start.x
	for i in count:
		var w := .025+.024*absf(cos(i*2.34))
		var h := (.167+.086*absf(cos(i*4.13)))*ratio
		var c: Color = bindings[i%bindings.size()]
		var foot := Vector3(x+w*.5,start.y,start.z+.009*sin(i*3.4))
		_block(foot+Vector3(-.002,.0004,.002),Vector3(w+.004,.001,.153),BUCKLE)
		_block(foot+Vector3.UP*(h*.5),Vector3(w,h,.144),c,.004)
		_block(foot+Vector3.UP*h,Vector3(w-.006,.002,.127),SILL)
		_block(foot+Vector3(0,h*.27,.074),Vector3(w*.77,.008,.003),CANVAS)
		_block(foot+Vector3(0,h*.79,.074),Vector3(w*.55,.021,.003),SILL)
		x += w+.002


func _potted(at: Vector3, scale_m: float, terracotta := Color("#a35034")) -> void:
	var previous := _frame
	_frame = previous.translated_local(at).scaled_local(Vector3.ONE*scale_m)
	_round(Vector3.ZERO,.064,.013,BUCKLE,Vector3.UP)
	_round(Vector3.UP*.013,.057,.082,terracotta,Vector3.UP)
	_round(Vector3.UP*.082,.065,.026,terracotta.lightened(.11),Vector3.UP)
	_round(Vector3.UP*.108,.057,.002,RUBBER,Vector3.UP)
	# Folded blades each have a lighter sun-facing half and a curled tip.
	for k in 17:
		var angle := k*2.4
		var reach := Vector3(sin(angle),0,cos(angle))
		var side := reach.cross(Vector3.UP)
		var start := Vector3.UP*.106+reach*.022
		var high := .093+.116*float(k%6)/5.
		var mid := start+reach*.062+Vector3.UP*high*.68
		var tip := start+reach*(.12+.037*cos(angle*2.))+Vector3.UP*(high-.073+.05*sin(k))
		var color := GREEN.lerp(Color("#aabc59"),.32+.28*sin(k*3.9))
		for s: int in [-1,1]:
			var flank := mid+side*(s*.023)-Vector3.UP*.012
			var tint := color if s==1 else color.lightened(.19)
			_triangle(start,mid,flank,Vector3.UP,tint)
			_triangle(mid,flank,tip,Vector3.UP,tint)
	_frame = previous


func _tea(foot: Vector3) -> void:
	_round(foot,.058,.006,BUCKLE,Vector3.UP)
	_round(foot+Vector3.UP*.006,.043,.081,Color("#cf7530"),Vector3.UP)
	_round(foot+Vector3.UP*.087,.045,.006,SILL,Vector3.UP)
	_round(foot+Vector3.UP*.093,.039,.001,Color("#6c3821"),Vector3.UP)
	for i in 10:
		var a := i*PI/10.
		var b := (i+1)*PI/10.
		_pipe(foot+Vector3(.036+.033*sin(a),.05+.027*cos(a),0),
			foot+Vector3(.036+.033*sin(b),.05+.027*cos(b),0),.0058,CANVAS)


func _receiver(foot: Vector3) -> void:
	var old := _frame
	_frame = old.translated_local(foot)
	var brass := Color("#d19c56")
	_block(Vector3(0,.0004,0),Vector3(.285,.001,.103),TRIM)
	for x in [-.11,.11]:
		_block(Vector3(x,.015,0),Vector3(.043,.03,.087),RUBBER,.004)
		_block(Vector3(x,.216,0),Vector3(.015,.082,.023),BUCKLE,.004)
	_block(Vector3(0,.257,0),Vector3(.233,.022,.026),BUCKLE,.005)
	_block(Vector3(0,.115,0),Vector3(.32,.19,.119),Color("#954826"),.018)
	_block(Vector3(0,.115,.06),Vector3(.298,.166,.016),brass,.006)
	_block(Vector3(0,.115,.068),Vector3(.281,.152,.009),RESIN)
	for i in 12:
		_block(Vector3(-.063,.055+.011*i,.074),Vector3(.135,.005,.005),CANVAS)
	_block(Vector3(.076,.155,.077),Vector3(.093,.039,.006),SILL)
	for i in 9:
		_block(Vector3(.04+.009*i,.154,.081),Vector3(.002,.023 if i%2==0 else .011,.002),BUCKLE)
	_block(Vector3(.096,.154,.083),Vector3(.004,.032,.002),Color("#aa4528"))
	for x in [.048,.105]:
		_round(Vector3(x,.088,.073),.025,.014,RUBBER)
		_round(Vector3(x,.088,.087),.02,.011,brass)
		_block(Vector3(x,.098,.099),Vector3(.004,.013,.002),BUCKLE)
	_pipe(Vector3(-.115,.193,-.022),Vector3(-.281,.517,-.022),.0035,SILL)
	_frame = old



# Rain shell on a timber hanger in the narrow space beside the cargo rack.
# Uneven horizontal sections let the lower fabric fall in long loose pleats.
func _cloth_ring(center: Vector3, width: float, depth: float, fold: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for k in 36:
		var a := TAU*k/36.
		var rib := sin(7.*a+.22)+.23*sin(11.*a-.3)
		ring.append(center+Vector3((width+fold*.25*rib)*sin(a),fold*.42*cos(5.*a), (depth+rib*fold)*cos(a)))
	return ring


func _fabric(sections: Array, tint: Color, stripe_index: int) -> void:
	var lower: PackedVector3Array
	for j in sections.size():
		var row: Array = sections[j]
		var upper := _cloth_ring(row[0],row[1],row[2],row[3])
		if j > 0:
			var dye := tint
			if j == stripe_index: dye = Color("#ce7133")
			if j == stripe_index-1: dye = tint.darkened(.33)
			for k in lower.size():
				var next := (k+1)%lower.size()
				var n := (upper[k]-lower[k]).cross(lower[next]-lower[k]).normalized()
				_face(lower[k],upper[k],upper[next],lower[next],n,dye)
		lower = upper


func _jacket() -> void:
	var old := _frame
	_frame = Transform3D(Basis.IDENTITY,Vector3(.951,1.292,-1.604))
	_block(Vector3(0,.501,0),Vector3(.474,.061,.137),TRIM,.012)
	_round(Vector3(0,.491,.053),.016,.127,STRIPE,Vector3.BACK,12)
	_pipe(Vector3(0,.482,.12),Vector3(0,.37,.12),.008,CANVAS)
	for s: int in [-1,1]:
		_pipe(Vector3(0,.411,.12),Vector3(s*.126,.306,.12),.009,SILL)
	var indigo := Color("#34495b")
	_fabric([[Vector3(0,-.405,.127),.139,.063,.017],[Vector3(0,-.38,.127),.146,.074,.015],
			[Vector3(0,-.352,.127),.142,.074,.015],[Vector3(.004,-.123,.119),.128,.066,.013],
			[Vector3(.004,.167,.119),.116,.061,.009],[Vector3(0,.313,.124),.147,.064,.005],
			[Vector3(0,.365,.126),.102,.055,.002],[Vector3(0,.381,.125),.044,.045,.001]],
			indigo,2)
	for s: int in [-1,1]:
		_fabric([[Vector3(.152*s,-.248,.171),.031,.033,.002],[Vector3(.151*s,-.209,.171),.034,.034,.002],
				[Vector3(.151*s,-.198,.167),.037,.037,.001],[Vector3(.156*s,-.172,.164),.047,.05,.006],
				[Vector3(.161*s,.014,.145),.049,.052,.006],[Vector3(.149*s,.153,.138),.046,.062,.004],
				[Vector3(.12*s,.283,.129),.054,.067,.003],[Vector3(.107*s,.33,.126),.045,.055,.002],
				[Vector3(.093*s,.351,.126),.018,.023,0.]],indigo.lightened(.04),2)
		_pipe(Vector3(.073*s,.328,.184),Vector3(.014*s,.152,.201),.013,GREEN.lightened(.19))
		_pipe(Vector3(.105*s,-.105,.205),Vector3(.06*s,-.19,.214),.008,Color("#5a7171"))
		_block(Vector3(.119*s,.302,.194),Vector3(.043,.016,.008),BUCKLE)
		_round(Vector3(.112*s,.302,.198),.005,.004,SILL)
	_pipe(Vector3(0,.209,.198),Vector3(0,-.388,.216),.0045,CANVAS)
	_fabric([[Vector3(0,.283,.140),.067,.059,.005],[Vector3(0,.322,.145),.089,.070,.007],
			[Vector3(0,.351,.146),.071,.071,.005],[Vector3(0,.393,.126),.056,.059,.002]],
			Color("#99402b"),9)
	_frame = _frame.rotated_local(Vector3.BACK,-.134)
	_fabric([[Vector3(-.006,-.028,.234),.041,.012,.004],[Vector3(-.003,-.008,.234),.041,.012,.004],
			[Vector3(.002,.018,.234),.04,.013,.004],[Vector3(.004,.176,.231),.034,.014,.003],
			[Vector3(.005,.322,.197),.038,.017,.002]],Color("#b44e2d"),2)
	for i in 9:
		_pipe(Vector3(-.042+i*.009,-.027,.235),Vector3(-.039+i*.009,-.051-.006*sin(i),.24),.0025,STRIPE)
	_frame = old


func _top_and_rails() -> void:
	# Above the overhead camera is a continuous dark lining. Deep ribs and
	# the roof skirts remain outside the projected tabletop.
	_block(Vector3(-.265,2.79,.142),Vector3(3.19,.089,3.78),RESIN)
	_block(Vector3(-.265,2.47,-1.697),Vector3(3.19,.61,.087),TRIM)
	for x in [-1.798,1.268]:
		var inward := signf(-x)
		_block(Vector3(x,2.44,.14),Vector3(.064,.69,3.7),BUCKLE)
		_block(Vector3(x+.2*inward,2.326,.14),Vector3(.399,.167,3.7),RUBBER,.027)
		_block(Vector3(x+.342*inward,2.261,.14),Vector3(.066,.084,3.69),CANVAS,.017)
	for i in 6:
		_block(Vector3(-.265,-.005,-1.31+.588*i),Vector3(2.96,.019,.562),Color("#473f39"))
		for j in 6:
			_block(Vector3(-.264+.43*(j-2.5),.004,-1.31+.588*i),Vector3(.034,.004,.475),RUBBER)


# The entry vestibule continues the main cabin floor at z=2.00. Coordinates
# are local metres before the same mirror and journal-depth offset are applied.
func _boarding_bay() -> void:
	_frame = Transform3D.IDENTITY
	_block(Vector3(-.265,-.055,3.49),Vector3(3.18,.102,3.06),RUBBER)
	_block(Vector3(-.265,2.79,3.49),Vector3(3.18,.09,3.06),RESIN)
	for side: int in [-1,1]:
		var jamb := -.265+1.535*side
		_block(Vector3(jamb,.47,3.46),Vector3(.10,.97,3.03),BUCKLE,.012)
		_block(Vector3(jamb,2.35,3.46),Vector3(.10,.83,3.03),RESIN,.018)
		for z in [2.045,3.95,4.945]:
			_block(Vector3(jamb,1.42,z),Vector3(.143,1.135,.17),TRIM,.018)
		_block(Vector3(jamb,1.42,4.46),Vector3(.089,1.034,1.02),RESIN)
		for h in [.937,1.939]:
			_block(Vector3(jamb-.052*side,h,3.013),Vector3(.164,.095,1.925),RUBBER,.012)
			_block(Vector3(jamb-.081*side,h+.028,3.013),Vector3(.163,.025,1.925),CANVAS,.005)
		# Reuse the real-time landscape behind the front windows.
		var glass := MeshInstance3D.new()
		glass.name = "CabWindshield" if side==1 else "CabSideWindow"
		var pane := QuadMesh.new()
		pane.size = Vector2(2.09,1.17)
		glass.mesh = pane
		glass.transform = Transform3D(Basis(Vector3.UP,-PI*.5*side),Vector3(jamb+.038*side,1.42,3.003))
		glass.material_override = _panorama
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glass)
		# Metal-lined sleeve of the doorway. Its far edges slide past the eye.
		var x := -.224 + .507*side
		_block(Vector3(x,1.08,4.838),Vector3(.13,2.22,.24),RUBBER,.019)
		_block(Vector3(x,1.07,4.951),Vector3(.079,2.12,.036),TRIM,.013)
		_block(Vector3(x,1.06,4.972),Vector3(.015,2.12,.012),CANVAS)
		_block(Vector3(x,1.405,4.707),Vector3(.047,.615,.059),STRIPE,.018)
		for h in [1.13,1.68]:
			_block(Vector3(x,h,4.72),Vector3(.085,.075,.127),BUCKLE,.01)
		# Low floor rails, luggage rack and safety grab bar beside the walkway.
		_block(Vector3(-.224+side*.468,.006,3.408),Vector3(.068,.028,2.87),TRIM,.006)
		_block(Vector3(-.224+side*.456,.021,3.408),Vector3(.012,.005,2.87),STRIPE)
		_block(Vector3(jamb-side*.29,2.114,3.44),Vector3(.548,.119,3.10),TRIM,.017)
		_block(Vector3(jamb-side*.551,2.105,3.44),Vector3(.04,.14,3.10),BUCKLE,.012)
		_block(Vector3(jamb-side*.555,2.096,3.44),Vector3(.043,.032,3.10),STRIPE,.005)
		_round(Vector3(-.265+side*.64,2.133,1.55),.023,3.2,STRIPE)
		for z in [1.65,2.32,3.12,3.87,4.62]:
			_block(Vector3(-.265+side*.64,2.28,z),Vector3(.042,.306,.056),TRIM,.009)
	# Four leather grab loops hang off the brass rail above the front seats.
	for z in [1.91,2.39,3.06,3.68]:
		var anchor:=Vector3(.375,2.132,z)
		_round(anchor,.037,.059,BUCKLE)
		_pipe(anchor,anchor+Vector3.DOWN*.127,.014,TRIM)
		var buckle:=anchor+Vector3.DOWN*.117
		var left:=buckle+Vector3(-.075,-.123,0.)
		var right:=buckle+Vector3(.075,-.123,0.)
		_pipe(left,buckle,.012,CANVAS)
		_pipe(right,buckle,.012,CANVAS)
		_pipe(left,right,.016,STRIPE)
		_block(buckle,Vector3(.048,.043,.035),BUCKLE,.005)
	_block(Vector3(-.224,2.25,4.82),Vector3(1.14,.24,.238),RUBBER,.022)
	_block(Vector3(-.224,2.15,4.854),Vector3(.52,.037,.057),Color("#ffdfab"))
	_block(Vector3(-.224,.026,4.83),Vector3(1.042,.065,.185),TRIM,.01)
	for i in 6:
		var depth := 2.186+.475*i
		_block(Vector3(-.227,-.002,depth),Vector3(.833,.026,.458),RESIN,.008)
		for j in 4:
			_block(Vector3(-.52+j*.195,.012,depth),Vector3(.024,.005,.347),RUBBER)
	# Cross frames mark out distance above and beside the aisle.
	for z in [.94,1.871,2.892,4.056]:
		_block(Vector3(-.266,2.523,z),Vector3(3.044,.463,.151),BUCKLE,.026)
		_block(Vector3(-.245,2.285,z),Vector3(.624,.071,.164),RUBBER,.012)
		_block(Vector3(-.245,2.254,z),Vector3(.527,.034,.147),Color("#ffe0a6"),.009)
		for side: int in [-1,1]:
			_block(Vector3(-.266+side*1.339,1.20,z),Vector3(.084,2.39,.076),TRIM,.014)
			_block(Vector3(-.266+side*1.339,1.45,z),Vector3(.094,.18,.082),STRIPE,.009)
	# Locker bay opposite the driver's station.
	_frame = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-1.69,0,3.08))
	_block(Vector3(0,.446,0),Vector3(1.90,.866,.421),TRIM,.027)
	_block(Vector3(0,.891,.031),Vector3(1.96,.051,.499),SILL,.011)
	for x in [-.64,0.,.64]:
		_block(Vector3(x,.48,.221),Vector3(.61,.693,.04),GREEN,.02)
		_block(Vector3(x,.718,.254),Vector3(.196,.04,.048),CANVAS,.008)
	_case(Vector3(.22,.919,.131),.554,.322,Color("#586a5a"))
	_satchel(Vector3(-.39,.919,.119),.42,.339,Color("#a45a30"))
	_frame = Transform3D.IDENTITY
	_drivers_station()
	# Chamfered apron and adjustable feet support the worktop, whose front
	# and back edges are authored in the unmirrored workstation coordinates.
	for side in [-1.,1.]:
		var x: float = .465*side
		_block(Vector3(x,.672,.098),Vector3(.11,.108,1.915),BUCKLE,.013)
		for z in [-.71,.994]:
			_block(Vector3(x,.467,z),Vector3(.079,.431,.082),TRIM,.009)
			_block(Vector3(x,.274,z),Vector3(.093,.046,.092),CANVAS,.004)
			_block(Vector3(x,.145,z),Vector3(.055,.28,.06),RUBBER,.009)
			_block(Vector3(x,.027,z),Vector3(.11,.054,.12),BUCKLE,.009)
	_block(Vector3(0,.698,1.039),Vector3(1.05,.067,.097),TRIM,.012)
	_block(Vector3(0,.658,1.051),Vector3(1.011,.019,.068),CANVAS,.004)
	for x in [-.221,.221]:
		_block(Vector3(x,.585,.99),Vector3(.411,.118,.183),BUCKLE,.013)
		_block(Vector3(x,.591,1.084),Vector3(.394,.107,.031),GREEN,.007)
		_block(Vector3(x,.603,1.111),Vector3(.11,.016,.026),CANVAS,.004)


func _drivers_station() -> void:
	# A real seat, pedals and instrument console face the side window. The
	# column tilts out of the dashboard; all spokes and bezels turn with it.
	_frame = Transform3D(Basis(Vector3.UP,-2.12),Vector3(.719,0,2.728))
	var chair := _frame
	_block(Vector3(0,.14,.279),Vector3(.47,.282,.395),RUBBER,.035)
	_block(Vector3(0,.322,.304),Vector3(.596,.106,.512),TRIM,.019)
	_block(Vector3(0,.441,.274),Vector3(.559,.155,.55),Color("#744933"),.045)
	_block(Vector3(0,.48,.242),Vector3(.451,.093,.438),Color("#935f3c"),.039)
	for side in [-1.,1.]:
		_block(Vector3(.241*side,.483,.251),Vector3(.065,.09,.476),Color("#634633"),.018)
		_block(Vector3(.219*side,.53,.251),Vector3(.007,.006,.431),Color("#cda37d"))
		_block(Vector3(.301*side,.288,.347),Vector3(.036,.315,.062),BUCKLE,.006)
		_block(Vector3(.301*side,.518,.431),Vector3(.042,.328,.066),BUCKLE,.007)
		_block(Vector3(.301*side,.696,.282),Vector3(.078,.072,.39),TRIM,.021)
		_block(Vector3(.301*side,.722,.28),Vector3(.076,.04,.37),Color("#624b3e"),.015)
	_frame = chair.translated_local(Vector3(0,.829,.521)).rotated_local(Vector3.RIGHT,.128)
	_block(Vector3.ZERO,Vector3(.557,.753,.145),Color("#52443b"),.048)
	_block(Vector3(0,.029,-.051),Vector3(.548,.73,.119),Color("#714c36"),.046)
	_block(Vector3(0,.044,.072),Vector3(.439,.455,.025),TRIM,.012)
	_block(Vector3(0,.061,.079),Vector3(.407,.394,.031),BUCKLE,.012)
	_block(Vector3(0,.141,.091),Vector3(.432,.039,.036),CANVAS,.005)
	for y in [-.22,-.128,-.036,.056,.148,.24]:
		_block(Vector3(0,y,-.111),Vector3(.391,.077,.024),BUCKLE,.008)
	for side: int in [-1,1]:
		_block(Vector3(.235*side,.004,-.109),Vector3(.093,.666,.09),TRIM,.032)
		_block(Vector3(.123*side,.418,0),Vector3(.021,.183,.021),CANVAS,.005)
	_block(Vector3(0,.533,0),Vector3(.402,.212,.154),RUBBER,.042)
	_block(Vector3(0,.529,-.054),Vector3(.395,.201,.109),Color("#8a5941"),.045)
	_frame = chair
	_block(Vector3(0,.465,-.566),Vector3(.908,.913,.223),BUCKLE,.021)
	_block(Vector3(0,.866,-.444),Vector3(.889,.236,.378),RUBBER,.043)
	_block(Vector3(0,.944,-.428),Vector3(.868,.027,.389),STRIPE,.005)
	for side: int in [-1,1]:
		_block(Vector3(side*.095,.141,-.375),Vector3(.093,.04,.194),TRIM,.011)
		_frame = chair.translated_local(Vector3(side*.294,.89,-.235)).rotated_local(Vector3.RIGHT,-.35)
		_block(Vector3.ZERO,Vector3(.198,.134,.039),TRIM,.01)
		_block(Vector3(0,0,.025),Vector3(.166,.106,.028),Color("#116665"),.009)
		for j in 5:
			var h := .033+.018*sin(6.*side+2.*j)
			_block(Vector3(-.06+j*.028,h*.5-.028,.041),Vector3(.014,h,.005),Color("#8bf9dd"))
	_frame=chair
	for side in [-1.,1.]:
		for k in 4:
			var x:float=side*(.217+k*.052)
			_block(Vector3(x,.827,-.227),Vector3(.041,.038,.064),TRIM,.004)
			_block(Vector3(x,.829,-.185),Vector3(.029,.021,.031),STRIPE if k!=2 else Color("#82d4ae"),.006)
	_frame = chair.translated_local(Vector3(0,.844,-.266)).rotated_local(Vector3.RIGHT,-.64)
	_round(Vector3.ZERO,.036,.21,RUBBER)
	_round(Vector3(0,0,.157),.049,.065,TRIM)
	_round(Vector3(0,0,.213),.056,.024,RUBBER)
	_round(Vector3(0,0,.237),.023,.012,STRIPE)
	var wheel := _frame
	for j in 30:
		var a := j*TAU/30.
		var b := (j+1)*TAU/30.
		_pipe(Vector3(cos(a)*.185,sin(a)*.185,.218),Vector3(cos(b)*.185,sin(b)*.185,.218),.018,RUBBER)
	for j in 3:
		_frame = wheel.rotated_local(Vector3.BACK,PI+.5*PI*j)
		_block(Vector3(.106,0,.216),Vector3(.144,.031,.021),TRIM,.009)
	_frame = Transform3D.IDENTITY


func _corner_window() -> void:
	# The forward pane wraps toward the side wall. Its deep gasket hides the edge
	# of the moving landscape from both the boarding shot and the seated camera.
	_frame = Transform3D(Basis(Vector3.UP,.31),Vector3(-.364,1.368,-1.509))
	_block(Vector3(0,-.220,-.063),Vector3(.677,1.425,.095),TRIM,.033)
	_block(Vector3(0,0,-.010),Vector3(.629,.859,.069),RUBBER,.043)
	_block(Vector3(0,0,.026),Vector3(.599,.825,.056),SILL,.038)
	_block(Vector3(0,0,.054),Vector3(.541,.76,.03),Color("#493d35"),.025)
	_block(Vector3(0,0,.068),Vector3(.512,.731,.024),RUBBER,.015)
	_floating_ruins()
	_block(Vector3(0,-.457,.044),Vector3(.657,.065,.194),TRIM,.013)
	_block(Vector3(0,-.433,.065),Vector3(.651,.028,.162),SILL,.009)
	_block(Vector3(0,-.542,.009),Vector3(.592,.134,.060),RESIN,.017)
	for j in range(4):
		_block(Vector3(0,-.497-.026*j,.045),Vector3(.489,.014,.022),RUBBER,.006)
	for side in [-1,1]:
		for level in [-1,1]:
			_block(Vector3(.269*side,.382*level,.057),Vector3(.012,.012,.009),TRIM,.005)
	_frame = Transform3D.IDENTITY


func _floating_ruins() -> void:
	var pane := MeshInstance3D.new()
	pane.name = "FloatingRuins"
	var quad := QuadMesh.new()
	quad.size = Vector2(.491,.708)
	pane.mesh = quad
	pane.transform = _frame.translated_local(Vector3(0,0,.081))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vista.shader = preload("res://home/rolling_sky.gdshader")
	_vista.set_shader_parameter("view_art",WINDOW_SOURCE)
	_vista.set_shader_parameter("horizon_art",load("res://assets/interface/edition/panorama.png"))
	pane.material_override = _vista
	add_child(pane)


func _cargo_rack() -> void:
	_frame = Transform3D(Basis.IDENTITY,Vector3(.027,0,-1.639))
	_block(Vector3(.32,1.416,-.010),Vector3(.775,.858,.043),Color("#342e2d"),.018)
	for post in [-.026,.597]:
		_block(Vector3(post,1.34,.021),Vector3(.032,.973,.05),TRIM,.007)
		for i in range(8):
			_block(Vector3(post,1.068+i*.094,.049),Vector3(.009,.035,.011),RUBBER,.003)
	for h in [.984,1.295,1.590]:
		_block(Vector3(.296,h-.015,.127),Vector3(.695,.048,.257),BUCKLE,.008)
		_block(Vector3(.296,h,.135),Vector3(.703,.026,.263),CANVAS,.005)
		_block(Vector3(.296,h-.002,.266),Vector3(.710,.031,.014),SILL,.005)
		for x in [-.028,.311,.619]:
			_block(Vector3(x,h-.037,.137),Vector3(.029,.038,.213),TRIM,.004)
			_block(Vector3(x,h+.007,.268),Vector3(.024,.054,.024),TRIM,.004)
	# Tightly strapped cloth satchel, soft dispatch pouch and storage case.
	_satchel(Vector3(.142,1.31,.142),.285,.227,GREEN)
	_satchel(Vector3(.436,1.31,.127),.242,.173,Color("#ba6726"))
	_case(Vector3(.152,1.608,.125),.302,.160,Color("#e1bf95"))
	_case(Vector3(.460,1.608,.116),.240,.149,Color("#787655"))
	# A row of field journals held in place by a single retaining strap.
	var binding := [Color("#803f2a"),GREEN,Color("#685947"),Color("#cea05f"),Color("#344647")]
	for i in binding.size():
		var height: float = [.195,.223,.214,.202,.179][i]
		var x := .005+i*.047
		_block(Vector3(x,1.004+height*.5,.127),Vector3(.044,height,.178),binding[i],.005)
		for y in [1.04,1.004+height-.035]:
			_block(Vector3(x,y,.217),Vector3(.039,.009,.004),SILL,.001)
	_block(Vector3(.128,1.077,.234),Vector3(.34,.027,.018),BUCKLE,.004)
	_case(Vector3(.420,1.006,.123),.284,.174,Color("#76654e"))
	_frame = Transform3D.IDENTITY


func _satchel(at: Vector3, width: float, height: float, fabric: Color) -> void:
	var previous := _frame
	_frame = previous.translated_local(at)
	_block(Vector3(0,height*.5,0),Vector3(width,height,.167),fabric,.032)
	_block(Vector3(0,height*.728,.064),Vector3(width*.998,height*.48,.058),fabric.darkened(.24),.018)
	_block(Vector3(0,height*.765,.065),Vector3(width*.998,height*.48,.059),fabric.lightened(.05),.018)
	_block(Vector3(0,height+.016,.004),Vector3(width*.372,.019,.031),BUCKLE,.008)
	for side in [-1,1]:
		var x: float = side*width*.255
		_block(Vector3(x*.65,height+.005,.005),Vector3(.018,.035,.030),BUCKLE,.006)
		_block(Vector3(x,height+.003,.018),Vector3(.028,.013,.124),CANVAS,.006)
		_block(Vector3(x,height*.50,.091),Vector3(.028,height,.02),CANVAS,.006)
		_block(Vector3(x,height*.54,.105),Vector3(.045,.047,.018),RUBBER,.008)
		_block(Vector3(x,height*.54,.115),Vector3(.028,.025,.008),BUCKLE,.003)
		_block(Vector3(x,height*.57,.121),Vector3(.021,.005,.004),TRIM,.001)
		_block(Vector3(x,height*.258,.105),Vector3(.026,height*.192,.01),CANVAS.darkened(.095),.003)
	_frame = previous


func _case(at: Vector3, width: float, height: float, paint: Color) -> void:
	var previous := _frame
	_frame = previous.translated_local(at)
	_block(Vector3(0,height*.5,0),Vector3(width,height,.174),paint,.016)
	_block(Vector3(0,height*.618,.087),Vector3(width-.022,.008,.005),paint.darkened(.42),.002)
	_block(Vector3(0,height*.82,0),Vector3(width+.006,height*.35,.18),paint.lightened(.075),.011)
	for side in [-1,1]:
		var x: float = width*side*.31
		_block(Vector3(x,height*.595,.093),Vector3(.028,.056,.016),BUCKLE,.004)
		_block(Vector3(x,height*.604,.105),Vector3(.022,.043,.01),TRIM,.003)
		_block(Vector3(x,height*.642,.111),Vector3(.017,.004,.002),CANVAS,.0008)
	_frame = previous


func _conduits() -> void:
	for i in range(2):
		var tint := STRIPE if i == 0 else CANVAS
		var radius := .053 + .033*i
		var center := Vector3(.242,1.751,-1.37)
		var route := PackedVector3Array([Vector3(-.761,center.y+radius,center.z)])
		for j in range(9):
			var angle := j*PI/16.0
			route.append(center + Vector3(sin(angle),cos(angle),0)*radius)
		route.append(Vector3(center.x+radius,.979,center.z))
		for j in range(9):
			var angle := j*PI/16.0
			route.append(Vector3(.242,.944,center.z)+Vector3(cos(angle),-sin(angle),0)*radius)
		route.append(Vector3(-.043,.944-radius,center.z))
		for j in range(1,route.size()):
			_pipe(route[j-1],route[j],.012,tint)
	for x in [-.49,-.24,.026,.192]:
		_block(Vector3(x,1.82,-1.359),Vector3(.033,.075,.037),SILL,.006)
	for y in [1.018,1.267,1.578,1.714]:
		_block(Vector3(.312,y,-1.358),Vector3(.076,.033,.037),SILL,.006)


func _pipe(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var right := (b-a).normalized().cross(Vector3.BACK)
	for j in range(8):
		var angle := j*TAU/8
		var next := (j+1)*TAU/8
		var n := right*cos(angle)+Vector3.BACK*sin(angle)
		var m := right*cos(next)+Vector3.BACK*sin(next)
		_face(a+radius*n,b+radius*n,b+radius*m,a+radius*m,(n+m).normalized(),color)


func _block(at: Vector3, size: Vector3, color: Color, bevel := .003) -> void:
	# Three orthogonal pairs of planes meet on a chamfer. Unlike independently
	# scaled meshes the bevel remains uniformly wide on slim rails and large doors.
	var half := size*.5
	var edge := minf(bevel,half[half.min_axis_index()]*.92)
	var inner := half-Vector3.ONE*edge
	for axis in range(3):
		var direction := Vector3.ZERO
		direction[axis] = 1.0
		var across := Vector3.ZERO
		across[(axis+1)%3] = 1.0
		var up := direction.cross(across)
		var right := across*inner
		var top := up*inner
		for sign_a in [-1.0,1.0]:
			var base: Vector3 = at+direction*half*sign_a
			_face(base-right-top,base+right-top,base+right+top,base-right+top,direction*sign_a,color)
			for sign_b in [-1.0,1.0]:
				var corner: Vector3 = base+right*sign_b
				var side: Vector3 = corner+(across*sign_b-direction*sign_a)*edge
				var normal: Vector3 = (direction*sign_a+across*sign_b).normalized()
				_face(corner-top,corner+top,side+top,side-top,normal,color)
	for i in range(8):
		var outward := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
		var corner := at+inner*outward
		_triangle(corner+outward*Vector3.RIGHT*edge,corner+outward*Vector3.UP*edge,
			corner+outward*Vector3.BACK*edge,outward.normalized(),color)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	_triangle(a,b,c,normal,color)
	_triangle(a,c,d,normal,color)


func _triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	_surface.set_normal(_frame.basis*normal)
	_surface.set_color(color)
	_surface.add_vertex(_frame*a)
	if (b-a).cross(c-a).dot(normal) > 0:
		_surface.add_vertex(_frame*c)
		_surface.add_vertex(_frame*b)
	else:
		_surface.add_vertex(_frame*b)
		_surface.add_vertex(_frame*c)
