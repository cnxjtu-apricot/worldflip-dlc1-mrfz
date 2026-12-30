extends Control
## The WF roster poses stand five native pixels into the top of a 25 × 18 plinth.
## Shape, colour and the enamel badge indicate profession across all recruit tiers.

const BASE_DIR := "res://assets/stands/"
const Pose := preload("res://battle/skill_pose.gd")
const PLINTHS := {"近卫": "red_4_half", "术师": "black_5_half", "狙击": "green_4_half"}
const ACCENTS := {"近卫": Color("#ffae73"), "术师": Color("#c8b3ff"), "狙击": Color("#abd582")}
const BADGES := {
	"近卫": [".....XX", "....XXX", "...XXX.", "X.XXX..", ".XXX...", "..XX...", ".X..X.."],
	"术师": ["...X...", "..X.X..", ".X...X.", "..X.X..", "...X...", "...X...", "..XXX.."],
	"狙击": ["...X...", ".XX.XX.", ".X...X.", "X..X..X", ".X...X.", ".XX.XX.", "...X..."],
}
const ACTOR_TO_PLINTH := 1.62

var profession := ""
var body_scale := ACTOR_TO_PLINTH
var pixel_pose := false
var plinth: Texture2D
var pose: Texture2D
var walk: Array[Texture2D] = []
var foot := Vector2.ZERO
var cycle := 0.0
var frame := 0
var idle: Dictionary = {}
var sheet: Texture2D


static func accent(job: String) -> Color:
	return ACCENTS.get(job, Color("#b5c3c8"))


func setup(operator: Dictionary, animated := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	profession = str(operator.get("class", ""))
	pixel_pose = operator.get("trial_operator",false)
	body_scale = float(operator.get("stand_scale", ACTOR_TO_PLINTH))
	plinth = load(BASE_DIR + str(PLINTHS.get(profession, "plain_half")) + ".png")
	pose = load(str(operator.sprite))
	var source_foot: Array = operator.get("sprite_foot", [pose.get_width() * 0.5, pose.get_height() - 1.0])
	foot = Vector2(float(source_foot[0]) + 0.5, float(source_foot[1]) + 1.0)
	walk.clear()
	idle = {}
	sheet = null
	frame = 0
	cycle = 0.0
	if animated and pixel_pose:
		idle = Pose.clips(operator.id).get("idle",{})
		if not idle.is_empty():
			sheet = Pose.sheet(operator.id)
			cycle = posmod(hash(operator.id),int(idle.length))*.001
			frame = Pose.idle_index(idle,cycle)
	elif animated:
		for path in operator.get("walk_front", []):
			walk.append(load(path))
	set_process(sheet!=null or walk.size()>1)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var next: int
	if sheet:
		cycle = fmod(cycle+delta,float(idle.length)*.001)
		next = Pose.idle_index(idle,cycle)
	elif not walk.is_empty():
		cycle = fmod(cycle + delta, walk.size() * 0.10)
		next = int(cycle / 0.10) % walk.size()
	else: return
	if next != frame:
		frame = next
		queue_redraw()


func _draw() -> void:
	if not pose or not plinth:
		return
	var image := pose if walk.is_empty() else walk[frame]
	var body_height := foot.y * body_scale
	var below := plinth.get_height() - 5.0
	var factor := minf(size.x / maxf(plinth.get_width() + 6.0, image.get_width() * body_scale), size.y / (body_height + below + 2))
	if factor <= 0.0:
		return
	var base := Vector2(size.x * 0.5, (size.y + (body_height - below) * factor) * 0.5).round()
	var stone_size := plinth.get_size() * factor
	draw_texture_rect(plinth, Rect2((base - Vector2(stone_size.x * 0.5, 5 * factor)).round(), stone_size.round()), false)
	var actor_scale := factor * body_scale
	if pixel_pose and actor_scale >= 1.0:
		actor_scale = floorf(actor_scale)
	if sheet:
		var margin := (Pose.CELL-image.get_size())*.5
		var origin := (base-(foot+margin)*actor_scale).round()
		draw_texture_rect_region(sheet,Rect2(origin,Pose.CELL*actor_scale),Pose._region(frame))
	else:
		draw_texture_rect(image,Rect2((base-foot*actor_scale).round(),(image.get_size()*actor_scale).round()),false)
	if not pixel_pose and BADGES.has(profession):
		var cell := maxf(1.0, floorf(factor * 0.66))
		var corner := (base + Vector2(5.8, 2.3) * factor).round()
		draw_rect(Rect2(corner, Vector2.ONE * 11 * cell), Color("#101927"))
		draw_rect(Rect2(corner + Vector2.ONE * cell, Vector2.ONE * 9 * cell), Color("#35434c"))
		var mark: Array = BADGES[profession]
		for y in mark.size():
			for x in mark[y].length():
				if mark[y][x] == "X":
					draw_rect(Rect2(corner + Vector2(2 + x, 2 + y) * cell, Vector2.ONE * cell), accent(profession))
