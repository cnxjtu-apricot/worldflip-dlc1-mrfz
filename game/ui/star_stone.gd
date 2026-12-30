extends RefCounted
## Native portrait wallet icon. See game/scripts/portrait/menu_chrome.gd.
const ART := preload("res://assets/interface/star_stone.png")


static func before_amount(amount: Label) -> void:
	var width := amount.get_theme_font("font").get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,amount.get_theme_font_size("font_size")).x
	var box := amount.get_rect()
	place(amount.get_parent(),Rect2(box.end.x-width-53,floorf(box.get_center().y)-20,40,40))


static func place(parent: Node, box: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "Guidestone"
	icon.accessibility_name = "星导石"
	icon.texture = ART
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = box.position
	icon.size = box.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon
