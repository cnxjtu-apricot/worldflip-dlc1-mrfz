extends RefCounted
## One immutable survey per painting. Every measured point is in the same
## 720 x 1280 coordinates as the route preview. Only world scale changes.
const Water := preload("res://battle/channel_profile.gd")
const Routes := preload("res://battle/ground_routes.gd")
const Contact := preload("res://battle/ground_solids.gd")
const Painted := preload("res://battle/painted_field.gd")
const Links := preload("res://battle/field_links.gd")
static var layouts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/battle_layouts.json"))

static func _pt(l: Dictionary, xy: Array) -> Vector2:
	return Vector2(xy[0],xy[1])/l.zoom

static func _points(l: Dictionary, coordinates: Array) -> PackedVector2Array:
	var result:=PackedVector2Array()
	for xy: Array in coordinates: result.append(_pt(l,xy))
	return result

static func _solid(l: Dictionary, key: String, kind: String, a: Vector2, b: Vector2, radius: float) -> Dictionary:
	var shape := {"id":key,"kind":kind,"a":a,"b":b,"radius":radius,"disabled":false}
	l.solids.append(shape)
	return shape

static func _curve(points: PackedVector2Array) -> Curve2D:
	var c:=Curve2D.new()
	c.bake_interval=3.
	for n in points.size():
		var a:=points[maxi(0,n-1)]
		var b:=points[mini(n+1,points.size()-1)]
		var axis:=a.direction_to(b)
		c.add_point(points[n],-axis*points[n].distance_to(a)*.28,axis*points[n].distance_to(b)*.28)
	return c

static func _rim_space(l: Dictionary,p: Vector2) -> float:
	var margin:=INF
	for j in range(1,l.rim.size()):
		margin=minf(margin,p.distance_to(Geometry2D.get_closest_point_to_segment(p,l.rim[j-1],l.rim[j])))
	return margin

static func _posts_extent(l: Dictionary) -> Vector2:
	return Vector2(55.,41.)*maxf(1.,.68/l.zoom)

static func temporary_room(board, p: Vector2) -> bool:
	var l:Dictionary=board.level
	var extent:=_posts_extent(l)
	if not _clear(l,p,extent.x*.5+1.): return false
	var end:=Vector2.RIGHT*(extent.x-extent.y)*.5
	var shape:={"a":p-end,"b":p+end,"radius":extent.y*.5}
	if board.Sortie.reserved(board,shape): return false
	for spawn:Vector2 in l.rallies:
		if spawn.distance_to(p)*l.zoom<36.+maxf(36.,35.*l.zoom): return false
	for current:Vector2 in l.ports:
		if current.distance_to(p*l.zoom)<maxf(17.,23.*l.zoom)+extent.x*.5*l.zoom+8.: return false
	if board.boss_controller and not board.boss.is_empty():
		if not Contact.clear({"solids":[shape]},board.boss.at,board.boss.radius): return false
		for at:Vector2 in board.boss_controller.anchors:
			if not Contact.clear({"solids":[shape]},at,board.boss.radius): return false
	for t:Dictionary in board.teams:
		if t.highland or t.members.is_empty() or t.recover>0.: continue
		if not Contact.clear({"solids":[shape]},t.at,board.Radius): return false
	for rail:Dictionary in l.skies+l.ground_routes:
		if rail.curve.get_closest_point(p).distance_to(p)<extent.x*.5+rail.width*.55: return false
	return true

static func sync_posts(l: Dictionary) -> void:
	if l.get("solid_post_count",-1)==l.posts.size(): return
	for i in range(l.solids.size()-1,-1,-1):
		if l.solids[i].kind=="post": l.solids.remove_at(i)
	var extent:=_posts_extent(l)
	var gap:=Vector2.RIGHT*(extent.x-extent.y)*.5
	for i in l.posts.size():
		var p:Vector2=l.posts[i]
		_solid(l,"post_%d"%i,"post",p-gap,p+gap,extent.y*.5)
	l.solid_post_count=l.posts.size()
	l.solid_revision+=1
	l.banks=l.solids.filter(func(shape): return shape.kind!="edge")

static func _clear(l: Dictionary,p: Vector2,room: float) -> bool:
	if not Contact.clear(l,p,room): return false
	for i in l.water.size():
		if Water.inside(l,i,p): return false
		var area:PackedVector2Array=l.water[i].outline
		for k in area.size():
			if p.distance_to(Contact._nearest(p,area[k-1],area[k]))<room: return false
	for crossing: Array in l.bridges:
		var deck := Rect2(crossing[0],crossing[1],crossing[2],crossing[3])
		if deck.grow(room*l.zoom).has_point(p*l.zoom): return false
	for i in range(1,l.cable.size()):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,l.cable[i-1],l.cable[i]))<room+6./l.zoom: return false
	if l.has("apron") and l.apron.grow(room).has_point(p): return false
	if l.has("heat_path") and p.distance_to(Geometry2D.get_closest_point_to_segment(p,l.heat_path[0],l.heat_path[1]))<room+28.*l.unit: return false
	if not Geometry2D.is_point_in_polygon(p,l.rim) or _rim_space(l,p)<room+6.: return false
	for v:Vector2 in l.gates+l.goals:
		if v.distance_to(p)<room+35.: return false
	for v:Dictionary in l.device.values():
		if v.at.distance_to(p)<room+v.radius+5.: return false
	return true


# Named objects here are the scenery already visible in the illustration.
# Standalone symbols, offset sensors and a second collision pass are absent.
static func _scenery(l: Dictionary, records: Array) -> void:
	for spec: Dictionary in records:
		var i: int = l.hardware.size()
		var a := _pt(l,spec.a)
		var b := _pt(l,spec.b)
		var shape := _solid(l,"edge%d"%i,"edge",a,b,spec.r/l.zoom)
		var item := {"type":spec.get("response","block"),"art":spec.name,"a":a,"b":b,"radius":shape.radius,
			"token":"%d/%d/%d"%[l.site,l.edition,i],"flash_until":-1.}
		shape.reaction = item
		l.hardware.append(item)

static func _machinery(l: Dictionary,data: Dictionary) -> void:
	for def: Dictionary in data.bodies:
		var a := _pt(l,def.a)
		var b := _pt(l,def.b)
		var shape := _solid(l,def.id,def.kind,a,b,def.r/l.zoom)
		if def.has("open"): shape.disabled=def.open
		if def.has("foes_only"): shape.foes_only=def.foes_only
		if def.has("moving"): shape.moving=true
		if def.has("contact"): shape.contact=def.contact
		if not def.get("surface",false):
			l.device[def.id]={"at":a.lerp(b,.5),"radius":shape.radius,"flash":-1.}
	for def: Dictionary in data.get("sensors",[]):
		l.device[def.id]={"at":_pt(l,def.at),"radius":def.r/l.zoom,"flash":-1.}
		if def.has("polygon"):
			var ice:=_points(l,def.polygon)
			l.device[def.id].polygon=ice
			l.device[def.id].bounds=Rect2(ice[0],Vector2.ZERO)
			for p in ice: l.device[def.id].bounds=l.device[def.id].bounds.expand(p)
	for path: Array in data.get("channels",[]):
		l.channels.append(_curve(_points(l,path)))
	for pins: Array in data.get("water",[]):
		var lane: int = l.water.size()
		var banks: Array = []
		for shape: Dictionary in l.solids:
			if shape.id.begins_with("weir_%d_"%lane) or shape.id=="sill_%d"%lane: banks.append(shape)
		l.water.append(Water.pool(_points(l,pins),banks))
	if data.has("apron"):
		var a: Array = data.apron
		l.apron=Rect2(Vector2(a[0],a[1])/l.zoom,Vector2(a[2],a[3])/l.zoom)
	if data.has("thread"): l.thread=_points(l,data.thread)
	if data.has("heat_path"): l.heat_path=_points(l,data.heat_path)
	if data.has("ford"): l.ford = Vector2(data.ford[0],data.ford[1])/(l.zoom*l.unit)

static func _build_ramps(l: Dictionary, data: Dictionary) -> void:
	l.skies=[]
	for spec: Array in data.slopes:
		var pins:=_points(l,spec)
		var curve:=_curve(pins)
		var rail: Dictionary = {"id":l.skies.size(),"curve":curve,"length":curve.get_baked_length(),"entry":pins[0],
			"exit":pins[-1],"direction":pins[0].direction_to(curve.sample_baked(8.)),"width":34.*l.scale_px*.60}
		if data.has("conduits"): rail.conduit=int(data.conduits[rail.id])
		l.skies.append(rail)
	l.sky=l.skies.front()
	Routes.fit(l,data.approaches)
	for i in 2:
		var route: Dictionary = l.skies[i] if i<l.skies.size() else l.ground_routes[l.skies.size()]
		route.cell = i
		var seal := {"a":route.exit,"b":route.exit,"radius":18.*l.scale_px/l.zoom}
		Links.configure(seal,i,l.zoom)
		l.switches.append(seal)

static func fit(l: Dictionary) -> void:
	var data: Dictionary = layouts[l.site][l.edition]
	l.merge({"action":{},"device":{},"solids":[],"solid_revision":0,"unit":1.06/l.zoom,
		"pivot":_pt(l,data.pivot),"channels":[],"terrain":[],"posts":[],"hardware":[],"switches":[],
		"bridges":data.get("bridges",[]),"cable":_points(l,data.get("cable",[])),
		"water":[],"lower_crop":data.get("lower_crop",0.),"layout_name":data.name},true)
	Painted.contour(l,data.rim)
	l.gates=_points(l,data.gates)
	l.goals=_points(l,data.goals)
	l.tactic="分守两翼" if l.goals.size()>1 else "守住中继"
	if data.get("hinged",false): l.hinged=true
	if data.get("initial_right",false): l.action.gate_side=1
	_machinery(l,data)
	_scenery(l,data.features)
	_build_ramps(l,data)
	for at: Array in data.posts: l.posts.append(_pt(l,at))
	sync_posts(l)
	if data.has("boss"): l.boss_stations=_points(l,data.boss)
	l.rallies=_points(l,data.rallies)
	# FEVER uses screen anchors, unlike deployment and the collision table.
	l.ports=PackedVector2Array()
	for at: Array in data.ports: l.ports.append(Vector2(at[0],at[1]))
