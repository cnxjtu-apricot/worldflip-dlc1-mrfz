extends Control
## The paper preview uses the same painted surface, ramp, post and obstacle
## coordinates as battle. It has no physics or independent collision proxy.
const Maps:=preload("res://battle/maps.gd")
const Blades:=preload("res://battle/host_paddles.gd")
const Surface:=preload("res://battle/field_surface.gd")
var level: Dictionary
var projection: Transform2D
var sketch: Control


func setup(index: int, edition: int) -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	level=Maps.layout(index,edition)
	if DisplayServer.get_name()=="headless": return
	var scale_factor:=minf(size.x/Maps.PAINT_RECT.size.x,size.y/Maps.PAINT_RECT.size.y)
	var paper_size:=Maps.PAINT_RECT.size*scale_factor
	var margin:=(size-paper_size)*.5
	var surface:=TextureRect.new()
	surface.name="Terrain"
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(surface)
	Surface.prepare(surface,level,scale_factor)
	surface.material.set_shader_parameter("paper_ink",true)
	surface.show_behind_parent=false
	surface.position=margin
	surface.size=paper_size
	projection=Transform2D(0.,Vector2.ONE*scale_factor*float(level.zoom),0.,margin-Maps.PAINT_RECT.position*scale_factor)
	sketch=Control.new()
	sketch.name="Field"
	sketch.mouse_filter=MOUSE_FILTER_IGNORE
	sketch.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sketch)
	sketch.draw.connect(_sketch)


func _sketch() -> void:
	preload("res://battle/field_hardware.gd").preview(sketch,level,projection)
	sketch.draw_set_transform_matrix(projection)
	preload("res://battle/highland.gd").draw(sketch,level)
	Maps.SkyRail.preview(sketch,level,projection)
	for side in 2:
		Blades.draw_blade(sketch,projection,side,level.hinges[side],0,Blades.WORLD_SCALE*2.,0)
