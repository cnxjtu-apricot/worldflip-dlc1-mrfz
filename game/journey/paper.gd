extends RefCounted
## Reusable travel book components. Open a page only through the workspace
## controller so the physical back gesture and save error line follow it.
const Book=preload("res://journey/book.gd")
const Plate=preload("res://ui/ship_plate.gd")
const Short=preload("res://roster/shortlist.gd")
const Portrait=preload("res://roster/idle_portrait.gd")
const Field=preload("res://battle/battle.gd")
const Inset=preload("res://ui/field_inset.gd")
const Touch=preload("res://battle/touch_map.gd")
const Marks=preload("res://ui/interface_marks.gd")
const Ink=Plate.PEN
const Faint=Plate.PENCIL
const Green=Plate.CLOTH
const Red=Plate.RUST
var app
var bank: Dictionary={}
var epoch:=0
var search:=Short.new()


func attach(host) -> void:
	app=host
	bank={}
	for op: Dictionary in app.roster: bank[op.id]=op


func state() -> Dictionary:
	return Book.ledger(app.profile)


func leaf(page: String,title: String,back: Callable) -> void:
	epoch+=1
	app.begin_page(page)
	app.header(title,"",back)
	if back.is_valid(): app.screen.get_child(-3).name="TurnBack"


func words(text: String,box: Rect2,px:=24,color:=Ink,center:=false,right:=false,parent=null) -> Label:
	var note: Label=app.caption(text,box,px,color,center,parent)
	if right: note.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var font:=note.get_theme_font("font")
	while font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>box.size.x-2 and px>18: px-=1
	note.add_theme_font_size_override("font_size",px)
	note.clip_text=true
	note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return note


func lines(text: String,box: Rect2,px:=23,color:=Ink) -> Label:
	var note: Label=app.wrapped(text,box,px,color)
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	note.name="Passage"+str(note.get_index())
	return note


func rule(y: int,x:=63,width:=593) -> void:
	Plate.rule(app.screen,Vector2(x,y),width)


func hit(key: String,readout: String,rect: Rect2,cb: Callable,allowed:=true,parent=null) -> Button:
	var item:=Button.new()
	item.name=key
	item.accessibility_name=readout
	item.disabled=not allowed
	item.flat=true
	item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for mode in ["normal","pressed","disabled","hover","focus"]: item.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
	if cb.is_valid(): item.pressed.connect(_valid.bind(cb,epoch))
	app.place(item,rect,parent)
	return item


func _valid(cb: Callable,tag: int) -> void:
	if tag==epoch and cb.is_valid(): cb.call()


func button(key: String,title: String,rect: Rect2,cb: Callable,style: int=0,allowed:=true,px:=24,parent=null) -> Button:
	var action: Button=app.action(title,rect,_valid.bind(cb,epoch),Plate.GOLD if style==2 else (Red if style==1 else Green),allowed,parent)
	action.name=key
	action.accessibility_name=title
	if style==1: Plate.imprint(action,Red,true)
	action.add_theme_font_size_override("font_size",px)
	return action


func wrap_face(card: Dictionary,box: Rect2,parent=null) -> Control:
	var icon:=Portrait.new()
	icon.setup(card)
	app.place(icon,box,parent)
	return icon


func photo(c: int,rect: Rect2) -> void:
	Plate.photograph(app.screen,Book.atlas(c),rect)


func preview(map: int,edition: int,rect: Rect2) -> void:
	var sketch:=Inset.new()
	sketch.name="FieldPreview"
	app.place(sketch,rect)
	sketch.setup(map,edition)


func mark(icon: String,rect: Rect2,color:=Green) -> void:
	var art:=Control.new()
	app.place(art,rect)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.draw.connect(func(): Marks.paint(art,icon,Rect2(Vector2.ZERO,rect.size),color))


func launch(bundle: Dictionary,crew: Array,on_finish: Callable,on_exit: Callable,items: Array=[]) -> void:
	epoch+=1
	app.begin_page("battle")
	var board:=Field.new()
	app.stage=board
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.set_touch_mapping(Touch.normalize(app.profile.get("touch")))
	board.finished.connect(on_finish)
	board.back_requested.connect(on_exit)
	board.setup(bundle,crew,int(bundle.integrity),items)
	app.mount_field()
