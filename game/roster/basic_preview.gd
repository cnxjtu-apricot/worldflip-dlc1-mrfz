extends Control
## A read-only example of the unbuffed basic attack. No combat RNG, reward,
## potential or skill state is consumed here. The actor uses the real cels.
const Mask := preload("res://battle/post_range.gd")
const Unit := preload("res://home/patrol_unit.gd")
const Effects := preload("res://home/patrol_effects.gd")
const BoardArt := preload("res://roster/gallery_demo.gd")
const Sheet := preload("res://assets/interface/directory/training_sheet.png")
const FOE := 5 # Sand cyclops. Keep its neutral cel until the actual strike.
const HitTile := Rect2(690,92,470,470)
const CareTile := Rect2(97,688,470,470)
const OriginTile := Rect2(690,688,470,470)
const Patients := ["char_123_fang","char_124_kroos","char_172_svrash","char_278_orchid"]
const BurstAt := .48

var attacker:=Unit.new()
var effects:=Effects.new()
var op: Dictionary
var kit: Dictionary
var attack_cells: Array[Vector2i]=[]
var targets: Array[Vector2]=[]
var target_cells: Array[Vector2i]=[]
var actors: Array[Unit]=[]
var contact:=false
var support:=false
var crowd:=false
var splash:=false
var still:=false
var chained:=false
var origin:=Vector2.ZERO
var pitch:=0.
var elapsed:=0.
var duration:=2.
var release:=-1.
var fired:=0
var struck:=0
var strikes:=1
var _target_size:=0.
var _height:=0.

static func rules(card: Dictionary) -> Dictionary:
	var params: Dictionary=card.get("kit",{})
	var treatment: bool=card.attack_module=="heal"
	var melee: bool=card.attack_module=="contact"
	var silent: bool=card.skill_kind=="gravity" or params.has("closed") or params.has("stop") or params.has("thunder")
	var area: bool=card.attack_module in ["splash","mortar"] or (params.has("r") and not params.has("n"))
	var cap:=int(params.get("chain",params.get("n",1)))
	if card.skill_kind=="enkephalin": cap=3
	if card.skill_kind=="water_push": cap=2
	var group: bool=area or params.has("song") or card.attack_module=="flame" or cap>=99
	var count:=0 if silent else (3 if group else cap)
	return {"melee":melee,"support":treatment,"silent":silent,"group":group and not silent,
		"area":area,"count":count,"chain":params.has("chain") or params.has("chainHeal")}

func setup(card: Dictionary) -> void:
	name="AttackPreview"
	clip_contents=true
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_LINEAR
	op=card
	kit=card.get("kit",{})
	var model:=rules(card)
	contact=model.melee
	support=model.support
	still=model.silent
	crowd=model.group
	splash=model.area
	chained=model.chain
	strikes=clampi(int(kit.get("hits",1)),1,3)
	duration=clampf(float(card.interval)+.84,1.95,3.3)
	if contact:
		_contact_positions(model.count)
	else:
		_grid_positions(model.count)
	var count_text: String="范围内全体" if crowd else "%d 名"%model.count
	if splash: count_text="目标和周围敌人"
	if still: count_text="待机时不攻击"
	var action: String="治疗" if support else "攻击"
	accessibility_name=card.basic_label+"，"+(count_text if still else action+count_text)
	attacker.name="Demonstrator"
	attacker.operator(card,_height)
	add_child(attacker)
	attacker.position=origin+Vector2.DOWN*_height*.47
	for i in targets.size():
		var actor:=Unit.new()
		if support:
			actor.operator({"id":Patients[i]},_target_size)
			actor.name="Patient"+str(i+1)
		else:
			actor.monster(FOE,false,_target_size,true)
			actor.name="Enemy"+str(i+1)
		add_child(actor)
		actors.append(actor)
		actor.position=targets[i]+Vector2.DOWN*_target_size*.5
	add_child(effects)
	queue_redraw()

func _contact_positions(count: int) -> void:
	pitch=93.
	_height=107.
	var floor_y:=roundf(size.y*.763)
	origin=Vector2(107 if count else size.x*.5,floor_y-_height*.47)
	_target_size=minf(97.,292./maxi(1,count))
	for i in count:
		var x:=minf(447.,size.x-56.-(count-.5)*_target_size)+i*_target_size
		targets.append(Vector2(x,floor_y-_target_size*.5))

func _cell_center(cell: Vector2i) -> Vector2:
	return origin+Vector2(cell)*pitch

func _grid_positions(count: int) -> void:
	# Include the origin in layout bounds, never fill the gap to a min-range weapon.
	var lo:=Vector2i.ZERO
	var hi:=Vector2i.ZERO
	for v: Vector2i in Mask.cells_for(op.duplicate()):
		attack_cells.append(v)
		lo=lo.min(v)
		hi=hi.max(v)
	var extent:=hi-lo+Vector2i.ONE
	pitch=floorf(minf(110.,minf((size.x-96.)/extent.x,(size.y-49.)/extent.y)))
	origin=(size*.5-Vector2(lo+hi)*pitch*.5).round()
	_height=pitch*.9
	_target_size=pitch*(.74 if support else .7)
	var options:=attack_cells.duplicate()
	options.erase(Vector2i.ZERO)
	if not count or options.is_empty(): return
	var focus:=Vector2i(hi.x-1 if splash or chained else hi.x,0)
	if op.attack_module=="flame": focus=Vector2i(1,0)
	var occurrences: Dictionary={}
	for i in count:
		if options.is_empty(): options.assign(target_cells)
		var best: Vector2i=options[0]
		var score:=INF
		for cell: Vector2i in options:
			var anchor:=focus
			if chained and i>0: anchor=target_cells.back()
			elif op.attack_module=="flame": anchor=Vector2i(1+i*2,0)
			elif not splash and i>0: anchor=Vector2i(hi.x-(i%2),-1 if i==1 else 1)
			var d:=Vector2(cell-anchor).length_squared()
			if cell.x<=0: d+=6.
			if splash and i>0: d+=absf(float(cell.x-focus.x))*.2
			if d<score:
				score=d
				best=cell
		target_cells.append(best)
		occurrences[best]=occurrences.get(best,0)+1
		options.erase(best)
	for i in target_cells.size():
		var spot:=target_cells[i]
		var p:=_cell_center(spot)
		if occurrences[spot]>1:
			# A short water jet hits two enemies in the same grid square.
			_target_size=.46*pitch
			p+=Vector2(-.213,-.23)*pitch if i==0 else Vector2(.213,.23)*pitch
		targets.append(p)

func _draw() -> void:
	if contact:
		draw_texture_rect(BoardArt.STAGE,Rect2(Vector2.ZERO,size),false)
		return
	var tile_size:=Vector2.ONE*pitch
	for c in attack_cells:
		if c==Vector2i.ZERO: continue
		var viewport:=Rect2((_cell_center(c)-tile_size*.5).round(),tile_size)
		draw_texture_rect_region(Sheet,viewport,CareTile if support else HitTile,Color.WHITE if not still else Color(.76,.83,.87,.61))
	draw_texture_rect_region(Sheet,Rect2((origin-tile_size*.5).round(),tile_size),OriginTile)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed+=delta
	attacker.tick(delta,false)
	effects.tick(delta)
	if still or targets.is_empty(): return
	if elapsed>=duration:
		elapsed=fmod(elapsed,duration)
		fired=0
		struck=0
		release=-1.
	if elapsed>=BurstAt and release<0.:
		release=elapsed+attacker.attack(false)
	if contact:
		var travel:=smoothstep(.24,.64,elapsed)-smoothstep(.88,1.38,elapsed)
		attacker.position=origin+Vector2((targets.front().x-origin.x-66.)*travel,_height*.47-23.*sin(travel*PI))
	var age:=elapsed-release if release>=0. else -1.
	var delay:=.16 if chained else .0
	var flight:=0. if contact else (.16 if chained else .25)
	while fired<strikes and age>=.12*fired:
		if not contact:
			for i in targets.size():
				if chained and i>0 or splash and i>0: continue
				_launch(origin,targets[i],flight)
		fired+=1
	for i in targets.size():
		var point:=targets[i]
		var local:=age-flight-i*delay
		actors[i].tick(delta,false)
		if support:
			var patient:=actors[i]
			var pulse:=sin(clampf(local/.52,0.,1.)*PI)
			patient.modulate=Color(1.-.15*pulse,1.+pulse*.75,1.+pulse*.23)
			patient.position.y=point.y+_target_size*.50-pulse*5.
	if age>=flight:
		while struck<targets.size()*strikes:
			var index:=struck%targets.size()
			var at:=targets[index]
			if age<flight+delay*index+.12*(struck/targets.size()): break
			if not support: actors[index].hit()
			effects.add("charge" if support else ("slash" if contact else "hit"),at if support else at-Vector2(45,0),at,.36 if support else .23,_target_size*1.25,Effects.LIME if support else Color.WHITE)
			if chained and index+1<targets.size(): _launch(at,targets[index+1],flight)
			struck+=1

func _launch(a: Vector2, b: Vector2, time: float) -> void:
	var style: String="heal" if support else ("chain" if chained else "shots")
	if op.attack_module=="push_shot": style="spray"
	elif op.attack_module in ["arts","slow_cast","splash"] and not chained: style="line"
	elif op.attack_module=="flame": style="line"
	effects.add(style,a,b,time,pitch*.25,Effects.LIME if support else Effects.BLUE)

