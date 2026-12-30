extends Node3D
## The print is an atlas. Every cut-out has its own mesh, hinge, shadow and input control.
const PAPER := preload("res://home/window_light.gdshader")
const PRINT := preload("res://home/art/watch_guidestone.png")
const Stock := preload("res://ui/desk_print.gd")
const SIZE := Vector2(941,1672)
const LEVEL := .78
# Space beyond the 19th concept's print for the field journal. Extend only
# the rear edge so the overhead camera and every interaction polygon stay put.
const WRITING_DEPTH := .28
const BACK_EDGE := -.86 - WRITING_DEPTH
const SHAPES := {
	"base": [0,0,315,0,315,80,232,169,161,242,0,317],
	"reports": [319,296,357,90,568,80,576,60,614,60,610,22,627,7,657,7,674,20,655,49,661,63,699,64,696,87,913,101,900,323,555,318],
	"nav_operators": [36,853,86,418,105,398,212,398,224,335,278,334,280,399,363,400,382,415,374,856,359,869,56,869],
	"nav_library": [435,834,476,391,497,375,805,363,805,358,879,360,891,379,919,783,910,854,893,870,462,870,441,857],
	"nav_recruit": [19,1182,51,916,58,910,549,897,555,902,580,1141,547,1177,25,1191],
	"radio": [581,1169,582,995,602,954,818,951,850,979,859,892,876,889,881,979,891,999,884,1162,877,1174,592,1177],
	"depart": [0,1475,65,1246,294,1200,507,1245,814,1180,890,1224,941,1504,941,1609,787,1664,676,1649,437,1665,245,1623,0,1646],
}
const TITLES := {"base":"基地巡剿","reports":"前哨记录与设置","nav_operators":"干员","nav_library":"藏品图鉴",
	"nav_recruit":"寻访","radio":"电台寻访","depart":"出发"}
const DURATION := {"nav_operators":.48,"nav_library":.64,"nav_recruit":.94,"depart":.58,"reports":.27,"base":.26}
var items := {}
var pointer := ""
var keyboard := ""
var action := ""
var progress := 0.0
var layers: Array[Node3D] = []
var leaves: Array[Node3D] = []
var survey := MeshInstance3D.new()
var survey_ink: ShaderMaterial
var hinged_flap: Node3D
var note: Node3D
var dial: Node3D
var tuner: MeshInstance3D
var tuning_bar: MeshInstance3D
var covers: Node3D
var desk_print: Texture2D
var top_finish: ShaderMaterial

class Prop:
	var pivot := Node3D.new()
	var shadow := Node3D.new()
	var rest: Vector3
	var lift := 0.0

static func outline(id: String) -> PackedVector2Array:
	return points(SHAPES[id])

static func points(values: Array) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for i in range(0,values.size(),2):
		polygon.append(Vector2(values[i],values[i+1]))
	return polygon

static func offset(pixel: Vector2) -> Vector3:
	return Vector3(pixel.x,0,pixel.y)*.001

func stock(color: Color, texture: Texture2D = null) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = PAPER
	surface.set_shader_parameter("paper_tint",color)
	surface.set_shader_parameter("printed",texture != null)
	if texture:
		surface.set_shader_parameter("print_sheet",texture)
	return surface

func setup(readings: Texture2D, seat: Vector3) -> void:
	desk_print = readings
	var surface := stock(Color("#4b4138"))
	top_finish = surface
	surface.set_shader_parameter("table",true)
	# The field diary is 320 x 196 mm and centred 406 mm from the seat.
	surface.set_shader_parameter("diary_center",Vector2(seat.x,seat.z+.406))
	var slab := MeshInstance3D.new()
	slab.name = "Worktop"
	var cube := BoxMesh.new()
	cube.size = Vector3(1.08,.058,1.72 + WRITING_DEPTH + .094)
	slab.mesh = cube
	slab.material_override = surface
	slab.position = Vector3(0, LEVEL-.029, -WRITING_DEPTH*.5-.047)
	add_child(slab)
	var shade := stock(Color("#2d2620"))
	for id: String in SHAPES:
		var shape := outline(id)
		var center := bounds(shape).get_center()
		var prop := Prop.new()
		items[id] = prop
		prop.pivot.name = id+"Mesh"
		prop.rest = offset(center-SIZE*.5) + Vector3.UP*.788
		prop.pivot.position = prop.rest
		prop.shadow.position = prop.rest
		prop.shadow.position.y = .7805
		prop.shadow.name = id+"Shadow"
		add_child(prop.shadow)
		add_child(prop.pivot)
		cut(prop.shadow,shape,center,shade)
		match id:
			"nav_operators": make_passes(prop.pivot,shape,center)
			"nav_library": make_book(prop.pivot,shape,center)
			"nav_recruit": make_envelope(prop.pivot,shape,center)
			"radio": make_radio(prop.pivot,shape,center)
			"depart": make_map(prop.pivot,center)
			"reports": cut(prop.pivot,shape,center,stock(Color.WHITE,desk_print))
			_: cut(prop.pivot,shape,center,stock(Color.WHITE,PRINT))
	var strap := points([0,362,59,308,112,283,196,278,246,290,275,309,278,348,223,350,220,311,200,296,155,293,110,323,0,458])
	cut(self,strap,SIZE*.5,stock(Color.WHITE,PRINT)).position.y = .781
	update_pose(0)

static func bounds(shape: PackedVector2Array) -> Rect2:
	var rect := Rect2(shape[0],Vector2.ZERO)
	for p in shape:
		rect = rect.expand(p)
	return rect

# Source polygons use the reference's pixel coordinates. A metre in the cabin is 1000 px.
func cut(parent: Node3D, shape: PackedVector2Array, anchor: Vector2, surface: Material) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	for point in shape:
		vertices.append(offset(point-anchor))
		uv.append(point/SIZE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(shape)
	var result := MeshInstance3D.new()
	var face := ArrayMesh.new()
	face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.mesh = face
	result.material_override = surface
	parent.add_child(result)
	return result

func hinge(parent: Node3D, title: String, pivot: Vector2, origin: Vector2, height: float) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	joint.position = offset(pivot-origin) + Vector3.UP*height
	parent.add_child(joint)
	return joint

func make_passes(parent: Node3D, shape: PackedVector2Array, center: Vector2) -> void:
	var badge := points([87,418,105,398,363,400,382,415,374,856,359,869,56,869,37,853])
	for i in 3:
		var card := hinge(parent,"Personnel%d"%i,Vector2(165,819),center,-.005+i*.0015)
		var tone: Color = [Color("#d7ded8"),Color("#ebcca8"),Color("#fef4e2")][i]
		cut(card,badge,Vector2(165,819),stock(tone,PRINT))
		layers.append(card)
	cut(parent,shape,center,stock(Color.WHITE,PRINT))

func make_book(parent: Node3D, shape: PackedVector2Array, center: Vector2) -> void:
	var spine := Vector2(473,605)
	cut(parent,shape,center,stock(Color("#16352f")))
	var page := points([477,390,876,373,898,788,880,842,464,847,454,826])
	for i in 5:
		var leaf := hinge(parent,"Page%d"%i,spine,center,.001+i*.0012)
		cut(leaf,page,spine,stock(Color("#dac7a7") if i%2 == 0 else Color("#f4e5c6")))
		leaves.append(leaf)
	covers = hinge(parent,"Hardcover",spine,center,.008)
	cut(covers,shape,spine,stock(Color.WHITE,PRINT))
	var inside := points([487,392,870,382,892,784,881,833,473,839])
	cut(covers,inside,spine,stock(Color("#dac7a5"))).position.y = -.0007
	# Ink on both faces stays attached when a leaf turns around its spine.
	for i in leaves.size():
		for side in [-1.,1.]:
			var lines := PackedVector3Array()
			var ink := stock(Color("#987957") if i%2 else Color("#737668"))
			for row in 11:
				var x := 513.0 if row>4 else 661.0
				var z := 452.0+row*32
				var end := 848.0-float((row+3*i)%5)*21.0
				for v in [Vector2(x,z),Vector2(end,z),Vector2(end,z+4),Vector2(x,z),Vector2(end,z+4),Vector2(x,z+4)]:
					lines.append(offset(v-spine)+Vector3.UP*.00036*side)
			var writing := MeshInstance3D.new()
			var data := []
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX] = lines
			writing.mesh = ArrayMesh.new()
			writing.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			writing.material_override = ink
			leaves[i].add_child(writing)
			var photo := cut(leaves[i],points([109,442,358,443,358,732,71,732]),Vector2(109,442),stock(Color("#e6d4ba"),PRINT))
			photo.material_override.set_shader_parameter("duplex",true)
			photo.position = offset(Vector2(538,440)-spine)+Vector3.UP*.0004*side
			photo.scale = Vector3(.41,1,.47)

func make_envelope(parent: Node3D, shape: PackedVector2Array, center: Vector2) -> void:
	cut(parent,shape,center,stock(Color("#967151")))
	var mouth := points([63,924,548,913,525,991,284,1037,90,983])
	cut(parent,mouth,center,stock(Color("#6e4932"))).position.y = .001
	note = hinge(parent,"Dispatch",center,center,.002)
	cut(note,points([88,938,519,927,522,1090,87,1090]),center,stock(Color("#f7ead0")))
	for i in 3:
		var top := 960.0+15*i
		cut(note,points([126,top,433-i*40,top-7,433-i*40,top-3,126,top+4]),center,stock(Color("#9e8265"))).position.y = .0002
	var pocket := points([51,911,91,977,288,1007,513,976,555,900,580,1141,547,1177,23,1191,19,1185])
	cut(parent,pocket,center,stock(Color.WHITE,PRINT)).position.y = .003
	var fold := Vector2(53,907)
	hinged_flap = hinge(parent,"Seal",fold,center,.004)
	cut(hinged_flap,points([51,910,554,897,520,970,296,1008,89,978]),fold,stock(Color.WHITE,PRINT))

func make_radio(parent: Node3D, shape: PackedVector2Array, center: Vector2) -> void:
	cut(parent,shape,center,stock(Color.WHITE,PRINT))
	var anchor := Vector2(830,1075)
	dial = hinge(parent,"TuningDial",anchor,center,.014)
	var grip := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = .036
	cylinder.bottom_radius = .037
	cylinder.height = .022
	grip.mesh = cylinder
	grip.material_override = stock(Color("#896f5c"))
	dial.add_child(grip)
	var notch := points([815,1045,820,1043,828,1060,823,1062])
	cut(dial,notch,anchor,stock(Color("#f2c18d"))).position.y = .0115
	tuner = cut(parent,points([619,1131,663,1131,663,1153,619,1153]),center,stock(Color("#ffd383")))
	tuner.position.y = .001
	tuning_bar = cut(parent,points([611,1090,614,1090,614,1107,611,1107]),center,stock(Color("#edb05a")))
	tuning_bar.position.y = .002

func make_map(parent: Node3D, center: Vector2) -> void:
	# One indexed strip. Both triangles at a crease share its two vertices,
	# including the diagonal joins in the original print.
	var top := points([0,1475,65,1246,294,1200,507,1245,728,1198,814,1180,890,1224,941,1504])
	var bottom := points([0,1646,65,1640,245,1623,437,1665,676,1649,787,1664,890,1627,941,1609])
	var ridge := [0.,.029,.122,0.,.089,.128,.055,0.]
	var vertices := PackedVector3Array()
	var bent := PackedVector3Array()
	var open := PackedVector3Array()
	var uv := PackedVector2Array()
	var page := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in top.size():
		var u := (top[i].x+bottom[i].x)*.5/SIZE.x
		for edge in 2:
			var pixel := top[i] if edge==0 else bottom[i]
			var v := offset(pixel-center)
			vertices.append(v)
			uv.append(pixel/SIZE)
			bent.append(Vector3(-v.x*.14,ridge[i],0.))
			# At full spread project the flat survey sheet onto the same
			# 696 x 1308 area used by the region screen.
			open.append(Vector3((u-.5)*.778,0.,(edge-.5)*1.463)-v)
			page.append((Stock.REGIONS.map.position+Vector2(u,edge)*Stock.REGIONS.map.size)/Stock.PRINT.get_size())
		if i>0:
			var j := i*2
			indices.append_array([j-2,j-1,j,j,j-1,j+1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = page
	arrays[Mesh.ARRAY_INDEX] = indices
	var sheet := ArrayMesh.new()
	sheet.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var poses: Array[Array] = []
	for key in ["Lift","Spread"]:
		sheet.add_blend_shape(key)
		var pose := []
		pose.resize(Mesh.ARRAY_MAX)
		pose[Mesh.ARRAY_VERTEX] = bent if key=="Lift" else open
		poses.append(pose)
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,poses)
	survey.name = "SurveySheet"
	survey.mesh = sheet
	survey_ink = stock(Color.WHITE,PRINT)
	survey_ink.set_shader_parameter("survey_stock",Stock.PRINT)
	survey.material_override = survey_ink
	parent.add_child(survey)

func update_pose(delta: float) -> void:
	var focus := pointer if not pointer.is_empty() else keyboard
	for id: String in items:
		var prop: Prop = items[id]
		var paired := id == "radio" or id == "nav_recruit"
		var selected := action == id or (action == "nav_recruit" and paired)
		var over := focus == id or (paired and focus in ["radio","nav_recruit"])
		var rest := action.is_empty() and over
		var level := 1.0 if selected or rest else 0.0
		prop.lift = lerpf(prop.lift,level,1.0-exp(-18.0*delta))
		var lift := prop.lift
		var at := prop.rest
		var curve := smoothstep(0.0,.78,progress) if selected else 0.0
		at.y += .046*lift
		at.z -= .012*lift
		prop.pivot.rotation = Vector3(.045,-.013,-.027)*lift
		match id:
			"nav_operators":
				at += Vector3(.06,.118,.015)*curve
				for i in layers.size():
					layers[i].rotation.y = -float(3-i)*(.044*lift+.22*curve)
			"nav_library":
				at += Vector3(-.003,.054,.035)*curve
				covers.rotation.z = .075*lift + 2.83*smoothstep(.04,.75,curve)
				for i in leaves.size():
					var k := (4-i)*.065
					leaves[i].rotation.z = .012*lift + 2.83*smoothstep(.27+k,.81+k,progress if selected else 0.0)
			"depart":
				var unfold := smoothstep(.22,.96,progress) if selected else 0.
				var bend := (.18*lift+.85*sin(PI*curve))*(1.-unfold)
				survey.set_blend_shape_value(0,bend)
				survey.set_blend_shape_value(1,unfold)
				survey_ink.set_shader_parameter("survey_open",smoothstep(.04,.76,unfold))
				at = at.lerp(Vector3(-.001,1.057,.008),curve)
				prop.pivot.rotation *= 1.-unfold
			"nav_recruit":
				var opening := smoothstep(.03,.48,progress) if selected else 0.0
				hinged_flap.rotation.x = -.10*lift-3.035*opening
				var pull := smoothstep(.41,.73,progress) if selected else 0.0
				note.position.z = -.136*pull
				note.position.y = .002+.009*pull
				note.rotation.y = .067*pull
				at.y += .048*opening
			"radio":
				dial.rotation.y = -.15*lift
				var tune := smoothstep(.53,.89,progress) if selected else 0.
				tuner.visible = tune > .78
				tuning_bar.position.x = .012+.128*tune
				at.y += .085*tune
				at.x -= .036*tune
				if selected:
					dial.rotation.y -= 3.6*tune - .45*smoothstep(.86,1.0,progress)
			"base","reports":
				at.z += .030*lift
				at.x += (.018 if id == "base" else -.008)*lift
		prop.pivot.position = at
		prop.shadow.position.x = at.x+.009+.023*lift
		prop.shadow.position.z = at.z+.011+.024*lift
		prop.shadow.scale = prop.pivot.scale
