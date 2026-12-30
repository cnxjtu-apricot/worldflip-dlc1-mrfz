extends RefCounted
## Printed materials shared by the tabletop views.
const PRINT := preload("res://ui/desk_materials.png")
const REGIONS := {
	# Clear stock below the paper clip. Keep the printed pleats on the desk only.
	"map":Rect2(598,176,391,423), "record":Rect2(586,12,411,603),
	"book":Rect2(29,658,527,667), "pass":Rect2(610,635,365,660),
	"stamp":Rect2(12,1352,489,158), "paper":Rect2(514,1350,501,162),
}
static var textures := {}

static func art(id: String) -> Texture2D:
	if not textures.has(id):
		var sheet := AtlasTexture.new()
		sheet.atlas = PRINT
		sheet.region = REGIONS[id]
		sheet.filter_clip = true
		textures[id] = sheet
	return textures[id]

static func paint(canvas: CanvasItem, id: String, rect: Rect2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect(art(id),rect,false,tint)

static func place(parent: Control, id: String, rect: Rect2, tint := Color.WHITE) -> TextureRect:
	var sheet := TextureRect.new()
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode = TextureRect.STRETCH_SCALE
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.texture = art(id)
	sheet.position = rect.position
	sheet.size = rect.size
	sheet.self_modulate = tint
	parent.add_child(sheet)
	return sheet
