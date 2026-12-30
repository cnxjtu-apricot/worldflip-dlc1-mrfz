extends RefCounted

const Contour := preload("res://battle/field_contour.gd")
const Spur := preload("res://battle/field_spur.gd")
const SkyRail := preload("res://battle/sky_rail.gd")
const Biome := preload("res://battle/biome.gd")
const Blades := preload("res://battle/host_paddles.gd")
const Links := preload("res://battle/field_links.gd")

const Painted := preload("res://battle/painted_field.gd")

const WORLDS := Biome.WORLDS
const ROOT := "res://battle/art/host/"
static var worlds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/host_fields.json"))
const ACCENTS := [Color("#aac680"), Color("#edc987"), Color("#8fd2dc"), Color("#e2ae94"), Color("#97c6d1"),
	Color("#d9afbd"), Color("#abd5f4"), Color("#ffb075"), Color("#60ebd4"), Color("#e9c68d")]
const PAINT_RECT := Rect2(0,112,720,1016)
const DEPTHS := 5
static var boards: Dictionary = _depth_profiles()

# Each floor has the same camera and native paddle geometry in all ten
# worlds. Only use the measured lower returns from the old surveys.
static func _depth_profiles() -> Dictionary:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/field_boards.json"))
	var profiles: Array[Dictionary] = []
	for sample: Dictionary in [source.sea_ship[0],source.tree_forest[2],source.mecha_old_town[2],
			source.cyber_punk_highway[2],source.snow_plain[5]]:
		var profile := {}
		for key in ["zoom","hinges","mouth","shoulder_y"]:
			profile[key] = sample[key]
		profile.rim = sample.rim.filter(func(p): return p[1]>sample.shoulder_y+.1)
		profiles.append(profile)
	var result := {}
	for world in WORLDS: result[world] = profiles
	return result

# Shield damage and travel speeds belong to this defense scenario; the host
# supplies actor identity, HP relations, attack profiles and native poses.
const BUDGET := {
	"crawler": [46.0,81.0,1,2.0], "runner": [32.0,106.0,1,0.0],
	"thrower": [51.0,81.0,1,2.0], "heavy": [94.0,63.0,2,6.0],
	"boss": [152.0,20.0,5,6.0]
}

static func enemy(world: String, role: String) -> Dictionary:
	var profile: Dictionary = worlds[world].enemies[role]
	var settings: Array = BUDGET[role]
	var factor := 380.0 if profile.rank == "normal" else (3800.0 if profile.rank == "elite" else 8500.0)
	var spec := profile.duplicate()
	spec["source_id"] = profile.id
	spec["hp"] = settings[0] * clampf(float(profile.hp)/factor,0.85,1.15)
	spec["speed"] = settings[1]
	spec["armor"] = settings[3]
	spec["leak"] = settings[2]
	spec["radius"] = clampf(float(profile.radius),14,32)
	# The dedicated ranged slot stops and telegraphs; close-range host moves
	# still require contact. Rank alone never changes a slash into a projectile.
	spec["ranged"] = profile.move not in ["charge","sweep","swing","lunge"]
	spec["reach"] = (270.0 if role == "boss" else 210.0) if spec.ranged else 62.0
	spec["attack"] = clampf(float(profile.attack),8.0,30.0)
	spec["windup"] = clampf(float(profile.windup),0.40,1.50)
	spec["cooldown"] = clampf(float(profile.cooldown),1.60,3.80)
	return spec



static func layout(index: int, variant: int = 0) -> Dictionary:
	var choice := posmod(index, WORLDS.size())
	var world: String = WORLDS[choice]
	var edition := clampi(variant,0,DEPTHS-1)
	var drawing: Dictionary = boards[world][edition]
	var zoom: float = drawing.zoom
	var rim := PackedVector2Array()
	for p: Array in drawing.rim:
		rim.append(Vector2(p[0],p[1])/zoom)
	var hinges := PackedVector2Array()
	for p: Array in drawing.hinges:
		hinges.append(Vector2(p[0],p[1])/zoom)
	var mouth: Array = drawing.mouth
	var drain_center := Vector2((float(mouth[0])+float(mouth[2]))*.5,mouth[1])/zoom
	var half_width := (float(mouth[2])-float(mouth[0]))*.5/zoom
	var shoulder := float(drawing.shoulder_y)/zoom
	var take_in := _fit_paddles(rim,hinges,shoulder,drain_center,half_width,zoom)
	var level := {"world":world,"edition":edition,"zoom":zoom,"rim":rim,
		"accent":ACCENTS[choice],"hinges":hinges,"paddle_center":hinges[0].lerp(hinges[1],.5),
		"drain_center":drain_center,"drain_half_width":Blades.DRAIN_WIDTH*.5,
		"shoulder_y":shoulder,"return_shift":take_in}
	Painted.fit(level,choice,boards[world].front().zoom,boards[world].back().zoom)
	preload("res://battle/live_field.gd").fit(level)
	return level

# At each shoulder start with a vertical tangent, then turn gradually
# towards the native paddle axle. Keep the lower lip and drain calibration.
static func _fit_paddles(rim: PackedVector2Array, hinges: PackedVector2Array, shoulder: float, mouth: Vector2, half_width: float, zoom: float) -> Vector2:
	var shift := Vector2((hinges[1].x-hinges[0].x-Blades.SHAFT_SPAN)*.5,half_width-Blades.DRAIN_WIDTH*.5)
	hinges[0].x += shift.x
	hinges[1].x -= shift.x
	var axis := hinges[0].y
	for i in rim.size():
		var p := rim[i]
		if p.y<=shoulder: continue
		var side := signf(p.x-mouth.x)
		if p.y<=axis+.01:
			var u := clampf(inverse_lerp(shoulder,axis,p.y),0.,1.)
			var edge := (Painted.SIDE_PX if side<0. else Painted.SIZE.x-Painted.SIDE_PX)/zoom
			rim[i].x = lerpf(edge,hinges[0 if side<0. else 1].x,pow(u,1.84))
			continue
		var dx := lerpf(shift.x,shift.y,smoothstep(axis,mouth.y,p.y))
		rim[i].x = mouth.x+side*Blades.DRAIN_WIDTH*.5 if p.y>=mouth.y-.01 else p.x-side*dx
	return shift



static func schedule(floor: int, boss: bool, level: Dictionary, expedition := false, urgent := false) -> Array[Dictionary]:
	# A wave reserves mouths, never a walking path or a destination.
	var plan: Array[Dictionary] = []
	var mouths: int = level.gates.size()
	for wave in (7 if boss else 3):
		var start := 1.8+wave*10.8 if boss else .65+wave*13.5
		var groups := 1 if floor==1 and not urgent else mini(3,1+floor/2+int(urgent))
		if mouths>2: groups = mouths
		if boss: groups = 2 if expedition else 1
		for g in groups:
			var gate: int = (wave+g+level.site)%mouths
			var offset := (g%mouths)*(.48 if wave>0 else 1.25)+(g/mouths)*4.3
			# The two low entrances open after the first engagement so a
			# deployed defender can retaliate before both flanks are at risk.
			if mouths>2 and not boss:
				offset = (g%2)*1.36 + (4.9 if g>=2 else 0.)
			var n := (2 if boss or mouths==4 else 3)+int(expedition and floor>=3 and g==0)
			var captain: String = ["thrower","runner","heavy"][(g+wave)%3]
			if gate>=2 and not boss:
				# Lateral entrances harass the back row. The heavy attackers
				# still have to cross the field from the original gates.
				captain = "runner" if (wave+gate)%2==0 else "thrower"
			var lead := wave==2 and g==0
			for i in n+1:
				var soldier := i!=(0 if lead else n)
				plan.append({"time":start+offset+i*.81,"wave":wave+1,"floor":floor,"gate":gate,
					"kind":"crawler" if soldier else captain,"pack":soldier,"enhance":urgent and not soldier and g==0})
		if urgent:
			plan.append({"time":start+(7.6 if boss else 9.62),"wave":wave+1,"kind":"runner","gate":(wave+1+(level.site if boss else 0))%mouths,
				"enhance":false,"floor":floor})
	plan.sort_custom(func(a,b): return a.time<b.time)
	return plan
