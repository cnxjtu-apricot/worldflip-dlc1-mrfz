extends Control
## A transparent range layer over the current layout, in the same coordinates
## as collision. No extra post, collider or attack range is introduced.
const Operators:=preload("res://battle/trial_operators.gd")
const PostRange:=preload("res://battle/post_range.gd")
const Highland:=preload("res://battle/highland.gd")
const Marks:=preload("res://ui/interface_marks.gd")
const HALO:=preload("res://battle/field_sprites.gd").HALO
var zoom:=1.
var drawer_open:=true
var world_bounds:=Rect2()
var sketch: Control
var stations: Dictionary
var operative: Dictionary
var gates: Array
var active_id: String
var skill:=false


func setup(model: Control,arranged: Dictionary,selected: Dictionary,entrances: Array,skill_reach: bool) -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	sketch=model
	zoom=model.level.zoom
	# Same inner field used in the battle renderer, in unscaled cells.
	world_bounds=Rect2(Vector2(39,152)/zoom,Vector2(642,943)/zoom)
	stations=arranged
	operative=selected.duplicate()
	active_id=operative.get("id","")
	gates=entrances
	skill=skill_reach
	model.add_child(self)
	size=model.size
	queue_redraw()


func _draw() -> void:
	if sketch==null: return
	var pose: Transform2D=sketch.projection
	var points: Array=[]
	for p: Vector2 in sketch.level.posts: points.append(pose*p)
	if stations.has(active_id):
		var slot: Array=stations[active_id]
		draw_set_transform_matrix(pose)
		var direction: Vector2=Highland.DIRECTIONS[slot[1]]
		PostRange.paint(self,operative,sketch.level.posts[slot[0]],direction,skill or operative.get("skill_kind")=="gravity")
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for entry in gates:
		var at: Vector2=pose*sketch.level.gates[entry]
		Marks.paint(self,"breach",Rect2(at.clamp(Vector2(17,19),size-Vector2(17,19))-Vector2(16,18),Vector2(32,36)))
	for i in points.size():
		var center: Vector2=points[i]
		var color:=Color("#61e4ffbc")
		for id in stations:
			if stations[id][0]==i: color=Color("#fbfff3") if id==active_id else Color("#6bce8bba")
		draw_texture_rect(HALO,Rect2(center-Vector2(25,19),Vector2(50,38)),false,color)
	for id in stations:
		var assignment: Array=stations[id]
		var axis: Vector2=Highland.DIRECTIONS[int(assignment[1])]
		var at: Vector2=points[assignment[0]]+axis*33.
		if axis==Vector2.UP: at.y-=12.
		draw_set_transform(at,axis.angle())
		Marks.paint(self,"forward",Rect2(-13,-10,26,20),Color.WHITE if id==active_id else Color("#97edd4"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
