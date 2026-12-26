class_name UI
## Paper-craft interface pieces.
const INK := Color("4a2f24")
const CREAM := Color("fff6e2")
const GOLD := Color("e8a92c")
const TEAL := Color("1f6f74")
const CORAL := Color("c94a3a")
const TITLE := preload("res://fonts/Marcellus-Regular.ttf")
const SERIF := preload("res://fonts/Newsreader-Variable.ttf")
static var _bold: FontVariation
static var _body: FontVariation
static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new(); _bold.base_font = SERIF; var t := TextServerManager.get_primary_interface(); _bold.variation_opentype = {t.name_to_tag("wght"): 760, t.name_to_tag("opsz"): 40}
	return _bold
static func body() -> Font:
	if _body == null:
		_body = FontVariation.new(); _body.base_font = SERIF; var t := TextServerManager.get_primary_interface(); _body.variation_opentype = {t.name_to_tag("wght"): 560, t.name_to_tag("opsz"): 24}
	return _body
static func tx(n: String) -> Texture2D: return load("res://assets/ui/%s.png" % n)

static func label(text: String, size: int, col := INK, font: Font = null, outline := 0, ocol := CREAM) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_override("font", font if font else body())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline); l.add_theme_color_override("font_outline_color", ocol)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func pic(t: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.size = size; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
static func icon(n: String, s: float) -> TextureRect: return pic(tx(n), Vector2(s, s))
static func panel(size: Vector2, tex := "panel") -> NinePatchRect:
	var p := NinePatchRect.new(); p.texture = tx(tex)
	for s in 4: p.set_patch_margin(s, 80)
	p.size = size; p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p
static func button(text: String, style: String, size: Vector2, cb: Callable, fs := 0, ic := "") -> PaperButton:
	var b := PaperButton.new(); b.make(text, style, size, fs if fs > 0 else int(size.y * .36), ic); b.pressed.connect(cb)
	return b
static func round_btn(ic: String, s: float, cb: Callable, tex := "round") -> PaperButton:
	var b := PaperButton.new(); b.make_round(ic, s, tex); b.pressed.connect(cb)
	return b
## Safe area in canvas units.
static func safe(vp: Viewport) -> Rect2:
	var full := vp.get_visible_rect().size
	var ws := Vector2(DisplayServer.window_get_size())
	var m := Vector2(28, 28)
	var r := Rect2(m, full - m * 2)
	if OS.has_feature("ios"):
		var sa := Rect2(DisplayServer.get_display_safe_area())
		var k := full.x / ws.x
		var a := (sa.position * k).max(m)
		var b := (full - sa.end * k).max(m)
		r = Rect2(a, full - a - b)
	elif OS.has_feature("editor") and full.y > full.x * 1.9: r = Rect2(28, 140, full.x - 56, full.y - 220)
	elif OS.has_feature("editor") and full.x > full.y * 1.9: r = Rect2(150, 28, full.x - 300, full.y - 84)
	return r
static func pop(n: Control, from := .5, t := .35, delay := 0.0) -> void:
	n.pivot_offset = n.size * .5; n.scale = Vector2.ONE * from
	var a := n.modulate.a; n.modulate.a = 0
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector2.ONE, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(n, "modulate:a", a, t * .5).set_delay(delay)
static func ribbon(text: String, w: float, fs := 0) -> Control:
	var h := w * 190 / 900.0
	var c := Control.new(); c.size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pic(tx("ribbon"), c.size))
	var l := label(text, fs if fs > 0 else int(h * .40), CREAM, bold())
	l.position.x = w * .12; c.add_child(l); fit(l, w * .74); l.size.x = w * .76; mid(l, h * .442)
	return c
## Put one line of text so that the eye sees it centred on cy. A Label centres the whole line box, which
## leaves these letters about a tenth of their size too high.
static func mid(l: Label, cy: float) -> void:
	var h: float = l.get_theme_font("font").get_height(l.get_theme_font_size("font_size"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.size.y = h; l.position.y = roundf(cy - eye(l, h))
## Where the eye sees the middle of a line that a Label has centred in a box of height h.
static func eye(l: Label, h: float) -> float:
	var f := l.get_theme_font("font"); var s := l.get_theme_font_size("font_size")
	var up := .335      # half a capital, or a little less when tails hang below
	for ch in "gjpqy,": if ch in l.text: up = .30
	return (h - f.get_height(s)) * .5 + f.get_ascent(s) - up * s
## A coin and a number that grows to the left, so it never reaches what stands to its right.
static func coins(par: Control, right: float, cy: float, n: int) -> Label:
	var l := label("", 60, CREAM, bold(), 18, INK); l.set_meta("at", Vector2(right, cy)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var c := icon("coin", 84); c.position.y = cy - 42; l.set_meta("coin", c); par.add_child(c); par.add_child(l); coin_set(l, n); return l
static func coin_set(l: Label, n: int) -> void:
	l.text = str(n); var at: Vector2 = l.get_meta("at"); var c: Control = l.get_meta("coin")
	var w := bold().get_string_size("0".repeat(l.text.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 6
	l.size.x = w; l.position.x = at.x - w; mid(l, at.y); c.position.x = at.x - w - 96
## Shrink a label until its text fits.
static func fit(l: Label, w: float) -> void:
	var f := l.get_theme_font("font"); var s := l.get_theme_font_size("font_size")
	while s > 14 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w: s -= 1
	l.add_theme_font_size_override("font_size", s)
