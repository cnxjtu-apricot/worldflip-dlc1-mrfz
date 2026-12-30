extends RefCounted
## A post sees exactly the highlighted cells. Local X points forward, local
## Y to the right of the operator. The centre cell is always the feet.
## Normal and skill masks are already in operator-sized cells.


static func _profile(member: Dictionary, skill: bool) -> Dictionary:
	var key := "_skill_cells" if skill else "_attack_cells"
	if member.has(key): return member[key]
	var mask: Array = member.get("skill_mask",[]) if skill else []
	if mask.is_empty(): mask = member.get("range_mask",[])
	var source := {}
	var lo := Vector2i.ZERO
	var hi := Vector2i.ZERO
	for coord in mask:
		var value := Vector2i(int(coord[0]),int(coord[1]))
		source[value] = true
		lo = lo.min(value)
		hi = hi.max(value)
	if source.is_empty():
		match str(member.get("attack_module","")):
			"push_shot": hi = Vector2i(2 if skill else 1,0)
			"slow_cast": lo.y = -1; hi = Vector2i(2,1)
			_: lo.y = -1; hi = Vector2i(3,1)
	var cells := {}
	var rows: Array[Rect2] = []
	var far := 0.
	for y in range(lo.y,hi.y+1):
		var start := lo.x
		for x in range(lo.x,hi.x+2):
			var sample := Vector2i(x,y)
			if x>hi.x or (not source.is_empty() and not source.has(sample)):
				if x>start: rows.append(Rect2(start-.5,y-.5,x-start,1.))
				start = x+1
				continue
			cells[sample] = true
			far = maxf(far,Vector2(absi(x)+.5,absi(y)+.5).length())
	var profile := {"cells":cells,"rows":rows,"reach":far}
	member[key] = profile
	return profile


static func cells_for(member: Dictionary, skill := false) -> Array:
	return _profile(member,skill).cells.keys()


static func reach(board, member: Dictionary, skill := false) -> float:
	return _profile(member,skill).reach * board.Operators.cell(board)


static func contains(board, member: Dictionary, origin: Vector2, point: Vector2, radius := 0., skill := false) -> bool:
	var axis: Vector2 = member.get("facing",Vector2.UP)
	var step: float = board.Operators.cell(board)
	var delta := (point-origin)/step
	var local := Vector2(delta.dot(axis),axis.cross(delta))
	var profile := _profile(member,skill)
	if profile.cells.has(Vector2i((local+Vector2(.5,.5)).floor())): return true
	if radius<=0.: return false
	var r2 := (radius/step)**2
	# Boss bodies may straddle a boundary. Test distance to each real row
	# instead of inflating the profile to a circle or a bounding box.
	for strip: Rect2 in profile.rows:
		if local.distance_squared_to(local.clamp(strip.position,strip.end))<=r2: return true
	return false


static func paint(board, member: Dictionary, origin: Vector2, axis: Vector2, skill := false, placing := true) -> void:
	if not board.drawer_open: return
	var step: float = board.Operators.cell(board)
	var tint := Color("#7ff4de") if member.get("attack_module")=="heal" else Color("#80d8ff")
	var fill := Color(tint,.24 if placing else .105)
	var edge := Color(tint,.58 if placing else .28)
	var side := Vector2(-axis.y,axis.x)
	var field: Rect2 = board.world_bounds
	var cells: Dictionary = _profile(member,skill).cells
	var size := Vector2.ONE*step
	for cell: Vector2i in cells:
		var center := origin+(axis*cell.x+side*cell.y)*step
		var tile := field.intersection(Rect2(center-size*.5,size))
		if tile.size.x<5. or tile.size.y<5.: continue
		# Only the focused post gets a fill. Other stations retain their
		# perimeter so three intersecting arcs cannot obscure the field.
		if placing: board.draw_rect(tile.grow(-1./board.zoom),fill)
		for direction: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			if cells.has(cell+direction): continue
			var normal := axis*direction.x+side*direction.y
			var half := Vector2(-normal.y,normal.x)*step*.5
			var mid := center+normal*step*.5
			var start := (mid-half).clamp(field.position,field.end)
			var finish := (mid+half).clamp(field.position,field.end)
			board.draw_line(start,finish,edge,2./board.zoom)
