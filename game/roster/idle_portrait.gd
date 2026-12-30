extends TextureRect
## Full-resolution front cels from the portrait sheet. During idle some
## hair and equipment extend three source pixels beyond the static 31×32.
const Pose := preload("res://battle/skill_pose.gd")
const CELL := Vector2(63,64)
const VIEW := Rect2(13,13,37,37)
const SHEET := "res://assets/actors/%s/large.png"
var clip: Dictionary = {}
var strip: AtlasTexture
var cycle := 0.
var index := -1


func setup(op: Dictionary) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip = Pose.clips(op.id).get("idle",{})
	set_process(not clip.is_empty())
	if clip.is_empty():
		texture = load(op.get("face",op.sprite))
		return
	strip = AtlasTexture.new()
	strip.atlas = load(SHEET%op.id)
	strip.filter_clip = true
	cycle = posmod(hash(op.id),int(clip.length))*.001
	_sample()
	texture = strip


func _sample() -> void:
	var next := Pose.idle_index(clip,cycle)
	if next==index: return
	index = next
	var tile := Vector2(index%Pose.COLUMNS,floori(float(index)/Pose.COLUMNS))
	strip.region = Rect2(tile*CELL+VIEW.position,VIEW.size)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	cycle = fmod(cycle+delta,float(clip.length)*.001)
	_sample()
