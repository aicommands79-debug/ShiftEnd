extends RefCounted

static var objective_percent := 100
static var subtitle_percent := 100

const DISPLAY := preload("res://ui/fonts/Anton-Regular.ttf")
const HEAD := preload("res://ui/fonts/BarlowCondensed-SemiBold.ttf")
const MONO := preload("res://ui/fonts/ShareTechMono-Regular.ttf")
const AMBER := Color("4e9a84")
const WHITE := Color("d8ddd6")
const FAINT := Color("a7b2b3")
const INK := Color("0d100f")
const COLORS := [Color("ffab3f"), Color("62e1ff"), Color("ff475a"), Color("41e09c")]
const TAGS := ["AMBER","CYAN","CRIMSON","EMERALD"]

static func box(parent: Node, rect: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

static func label(parent: Node, rect: Rect2, caption: String, font: Font = MONO, px: int = 18, color: Color = WHITE, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var c := Label.new()
	c.position = rect.position
	c.size = rect.size
	c.clip_text = true
	c.text = t(caption)
	c.add_theme_color_override("font_shadow_color",Color("000000ce"))
	c.add_theme_constant_override("shadow_offset_y",2)
	c.horizontal_alignment = alignment
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_theme_font_override("font", font)
	c.add_theme_font_size_override("font_size",px)
	c.add_theme_color_override("font_color",color)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

static func panel(color: Color, border: Color, thickness: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(thickness)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s

static func stripes(parent: Node, x: int, y: int, count: int = 3, color: Color = AMBER) -> void:
	for i: int in count:
		var line := Polygon2D.new()
		line.color = color
		line.polygon = PackedVector2Array([Vector2(0,14),Vector2(7,0),Vector2(15,0),Vector2(8,14)])
		line.position = Vector2(x+12*i,y)
		parent.add_child(line)

static func button(parent: Node, rect: Rect2, caption: String, action: Callable, primary: bool = false, px: int = 23) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = t(caption)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",HEAD)
	b.add_theme_font_size_override("font_size",px)
	for mode in ["normal","hover","pressed","focus","disabled"]:
		var active: bool = mode in ["hover","focus","pressed"]
		var style := panel(Color("4e9a8438") if active else Color("0d100f16"), WHITE if active else (AMBER if primary else Color("557269")),0)
		style.border_width_left = 5 if active or primary else 2
		b.add_theme_stylebox_override(mode,style)
	b.add_theme_color_override("font_color",WHITE)
	b.add_theme_color_override("font_hover_color",Color("effff5"))
	b.mouse_entered.connect(func(): S.ui(b,false))
	b.pressed.connect(func(): S.ui(b.get_tree().root,true))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

static func input(parent: Node, rect: Rect2, value: String, limit: int = 16) -> LineEdit:
	var c := LineEdit.new()
	c.position = rect.position
	c.size = rect.size
	c.max_length = limit
	c.text = value
	c.add_theme_font_override("font",MONO)
	c.add_theme_font_size_override("font_size",21)
	c.add_theme_stylebox_override("normal",panel(Color("151b1c"),Color("465051")))
	c.add_theme_stylebox_override("focus",panel(Color("20292a"),AMBER))
	c.add_theme_color_override("font_color",WHITE)
	c.add_theme_color_override("caret_color",AMBER)
	parent.add_child(c)
	return c

const S := preload("res://scripts/sound.gd")
const Lang := preload("res://ui/language.gd")
static func t(s: String) -> String:
	return Lang.t(s)

static func glass(parent: Control) -> ColorRect:
	var layer := box(parent,Rect2(0,0,1440,810),Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/phosphor.gdshader")
	layer.material = mat
	layer.z_index = 90
	return layer
