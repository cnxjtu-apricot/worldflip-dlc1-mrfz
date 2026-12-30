extends CanvasLayer
## Base game's tall-screen artwork, behind the fixed 720 x 1280 board.
## The artwork has no input area and never extends the combat space.
var top := TextureRect.new()
var bottom := TextureRect.new()

func _ready() -> void:
	layer = -1
	var background := ColorRect.new()
	background.color = Color("0b0b0b")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.texture = load("res://ui/letterbox_top.png")
	bottom.texture = load("res://ui/letterbox_bottom.png")
	for band in [top,bottom]:
		band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		band.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(band)

func fit(content: Rect2) -> void:
	var factor := content.size.x / 1080.
	var x := content.position.x - 69. * factor
	for band in [top,bottom]:
		band.size = band.texture.get_size() * (.96 * factor)
	top.position = Vector2(x,content.position.y - top.size.y)
	bottom.position = Vector2(x,content.end.y)
