extends RefCounted
## Crop before mapping the UV strip. A neighbouring atlas cell must never
## bleed onto the outside edge, even on the smallest field or in the drawer.
static var cuts := {}
static var art := {}

static func piece(source: AtlasTexture, span: float, thickness := 0.) -> Texture2D:
	var area := Rect2i(source.region)
	var cell := [source.atlas.get_instance_id(),area]
	var width := mini(area.size.x,ceili(span/8.)*8)
	var height := mini(area.size.y,ceili(thickness))
	var key := [cell,width,height]
	if art.has(key): return art[key]
	if not cuts.has(cell):
		var image := source.get_image()
		if image.is_compressed(): image.decompress()
		if image.get_size()!=area.size: image = image.get_region(area)
		image.clear_mipmaps()
		cuts[cell] = image.get_region(image.get_used_rect())
	var image: Image = cuts[cell].duplicate()
	if height==0: height = maxi(1,roundi(float(image.get_height())*width/image.get_width()))
	image.resize(width,height,Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(image)
	art[key] = texture
	return texture

static func hub(canvas: Control, field: Transform2D, at: Vector2, angle: float, scale_px: float, bearing: Texture2D) -> void:
	# Keep the same local material as the bank, registered to the real shaft.
	if not bearing: return
	var size := Vector2(1.,clampf(float(bearing.get_height())/bearing.get_width(),.75,1.))*scale_px*7.3
	canvas.draw_set_transform_matrix(field*Transform2D(angle,at))
	canvas.draw_texture_rect(bearing,Rect2(-size*.5+Vector2.DOWN*scale_px*.78,size),false,Color("#271a1bd4"))
	canvas.draw_texture_rect(bearing,Rect2(-size*.50,size),false)
