class_name PixelUITheme
extends RefCounted

const MODERN_ROOT: String = "res://assets/sprites/ui/modern/"

# Modern Slate-Navy & Stadium Gold tipografi paleti
const INK_DARK: Color = Color(0.95, 0.94, 0.90, 1.0)     # Ana metin (yumuşak sıcak krem-beyaz)
const INK_MUTED: Color = Color(0.68, 0.76, 0.87, 1.0)    # İkincil bilgi (çelik gümüş)
const INK_PLAYER: Color = Color(0.42, 0.90, 1.0, 1.0)    # Oyuncu konuşmacı (parlak gök mavisi)
const INK_NPC: Color = Color(1.0, 0.82, 0.38, 1.0)       # NPC konuşmacı (stadyum altını)
const INK_TITLE: Color = Color(0.99, 0.85, 0.36, 1.0)    # Başlık (stadyum altını)
const BTN_TEXT_LIGHT: Color = Color(0.98, 0.99, 0.96, 1.0)
const BTN_TEXT_GOLD: Color = Color(1.0, 0.92, 0.56, 1.0)
const BTN_TEXT_DARK: Color = Color(0.95, 0.94, 0.90, 1.0)

static var _tex_cache: Dictionary[String, Texture2D] = {}
static var _crisp_font: Font = null
static var _slider_grabber_normal: ImageTexture = null
static var _slider_grabber_highlight: ImageTexture = null
static var _slider_grabber_disabled: ImageTexture = null

static func clear_cache() -> void:
	_tex_cache.clear()
	_crisp_font = null
	_slider_grabber_normal = null
	_slider_grabber_highlight = null
	_slider_grabber_disabled = null

static func get_crisp_ui_font() -> Font:
	if _crisp_font != null:
		return _crisp_font
	if ResourceLoader.exists("res://assets/fonts/crisp_ui_font.tres"):
		var res: Resource = load("res://assets/fonts/crisp_ui_font.tres")
		if res is FontVariation:
			var fv_res: FontVariation = res as FontVariation
			if fv_res.base_font is FontFile:
				var bf: FontFile = fv_res.base_font as FontFile
				bf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
				bf.hinting = TextServer.HINTING_NONE
				bf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
				bf.keep_rounding_remainders = true
			fv_res.spacing_space = 1
			_crisp_font = fv_res
			return _crisp_font
	var base: FontFile = load("res://assets/fonts/Gridwright-Story.ttf") as FontFile
	if base == null:
		base = load("res://assets/fonts/Gridwright-Micro.ttf") as FontFile
	if base == null:
		return null
	var f: FontFile = base.duplicate() as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	f.keep_rounding_remainders = true
	var fv := FontVariation.new()
	fv.base_font = f
	fv.spacing_space = 1
	_crisp_font = fv
	return _crisp_font

static func _make_pixel_grabber(border: Color, fill: Color, hi: Color, shade: Color) -> ImageTexture:
	var w: int = 6
	var h: int = 10
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(h):
		for x in range(w):
			var on_edge: bool = (x == 0 or x == w - 1 or y == 0 or y == h - 1)
			if on_edge:
				img.set_pixel(x, y, border)
			elif y == 1 or x == 1:
				img.set_pixel(x, y, hi)
			elif y == h - 2 or x == w - 2:
				img.set_pixel(x, y, shade)
			else:
				img.set_pixel(x, y, fill)
	return ImageTexture.create_from_image(img)

static func apply_pixel_slider(sl: HSlider) -> void:
	if sl == null:
		return
	if _slider_grabber_normal == null:
		_slider_grabber_normal = _make_pixel_grabber(
			Color(0.05, 0.08, 0.14, 1.0),
			Color(0.82, 0.89, 0.97, 1.0),
			Color(1.0, 1.0, 1.0, 1.0),
			Color(0.45, 0.56, 0.72, 1.0)
		)
	if _slider_grabber_highlight == null:
		_slider_grabber_highlight = _make_pixel_grabber(
			Color(0.07, 0.09, 0.14, 1.0),
			Color(1.0, 0.86, 0.34, 1.0),
			Color(1.0, 0.97, 0.76, 1.0),
			Color(0.76, 0.55, 0.14, 1.0)
		)
	if _slider_grabber_disabled == null:
		_slider_grabber_disabled = _make_pixel_grabber(
			Color(0.08, 0.10, 0.15, 0.9),
			Color(0.36, 0.42, 0.52, 0.9),
			Color(0.48, 0.54, 0.64, 0.9),
			Color(0.22, 0.27, 0.36, 0.9)
		)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.06, 0.09, 0.15, 0.98)
	track.border_color = Color(0.28, 0.42, 0.60, 0.94)
	track.set_border_width_all(1)
	track.set_corner_radius_all(0)
	track.content_margin_top = 2.0
	track.content_margin_bottom = 2.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.24, 0.68, 0.42, 0.98)
	fill.border_color = Color(0.52, 0.94, 0.64, 0.95)
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(0)
	fill.content_margin_top = 2.0
	fill.content_margin_bottom = 2.0
	var fill_hl := StyleBoxFlat.new()
	fill_hl.bg_color = Color(0.92, 0.75, 0.24, 1.0)
	fill_hl.border_color = Color(1.0, 0.95, 0.64, 1.0)
	fill_hl.set_border_width_all(1)
	fill_hl.set_corner_radius_all(0)
	fill_hl.content_margin_top = 2.0
	fill_hl.content_margin_bottom = 2.0
	sl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sl.add_theme_icon_override("grabber", _slider_grabber_normal)
	sl.add_theme_icon_override("grabber_highlight", _slider_grabber_highlight)
	sl.add_theme_icon_override("grabber_disabled", _slider_grabber_disabled)
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_hl)

static func apply_pixel_line_edit(le: LineEdit, cm: Vector4 = Vector4(5.0, 2.0, 5.0, 2.0)) -> void:
	if le == null:
		return
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.055, 0.085, 0.145, 0.98)
	norm.border_color = Color(0.32, 0.50, 0.72, 0.95)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(0)
	norm.content_margin_left = cm.x
	norm.content_margin_top = cm.y
	norm.content_margin_right = cm.z
	norm.content_margin_bottom = cm.w
	var foc := norm.duplicate() as StyleBoxFlat
	foc.bg_color = Color(0.085, 0.13, 0.22, 1.0)
	foc.border_color = Color(1.0, 0.86, 0.36, 1.0)
	var ro := norm.duplicate() as StyleBoxFlat
	ro.bg_color = Color(0.04, 0.06, 0.10, 0.90)
	ro.border_color = Color(0.22, 0.32, 0.45, 0.75)
	le.add_theme_stylebox_override("normal", norm)
	le.add_theme_stylebox_override("focus", foc)
	le.add_theme_stylebox_override("read_only", ro)
	le.add_theme_color_override("font_color", INK_DARK)
	le.add_theme_color_override("caret_color", INK_TITLE)
	le.add_theme_color_override("selection_color", Color(0.28, 0.52, 0.78, 0.65))

static func apply_compact_pixel_button(btn: Button, cm: Vector4 = Vector4(4.0, 1.0, 4.0, 1.0)) -> void:
	if btn == null:
		return
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.11, 0.17, 0.27, 0.98)
	norm.border_color = Color(0.35, 0.54, 0.76, 0.94)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(0)
	norm.content_margin_left = cm.x
	norm.content_margin_top = cm.y
	norm.content_margin_right = cm.z
	norm.content_margin_bottom = cm.w
	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.17, 0.27, 0.42, 1.0)
	hov.border_color = Color(1.0, 0.86, 0.36, 1.0)
	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(0.07, 0.12, 0.20, 1.0)
	prs.border_color = Color(1.0, 0.94, 0.58, 1.0)
	var dis := norm.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.07, 0.10, 0.16, 0.80)
	dis.border_color = Color(0.22, 0.30, 0.42, 0.65)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", INK_DARK)
	btn.add_theme_color_override("font_hover_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.62, 0.80))

static func apply_pixel_progress_bar(pb: ProgressBar, fill_col: Color) -> void:
	if pb == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.09, 0.15, 0.96)
	bg.border_color = Color(0.28, 0.38, 0.52, 0.90)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.28)
	fg.set_border_width_all(1)
	fg.set_corner_radius_all(0)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	pb.modulate = Color.WHITE

static func _load_tex(rel_path: String) -> Texture2D:
	var full: String = MODERN_ROOT + rel_path
	if _tex_cache.has(full):
		return _tex_cache[full]
	if not ResourceLoader.exists(full):
		return null
	var t: Texture2D = load(full) as Texture2D
	if t != null:
		_tex_cache[full] = t
	return t

static func make_box(
	rel_path: String,
	tex_margins: Vector4,
	content_margins: Vector4,
	mod_col: Color = Color.WHITE
) -> StyleBoxTexture:
	var clean_rel: String = rel_path
	if clean_rel.begins_with("cottage/"):
		clean_rel = clean_rel.trim_prefix("cottage/")
	elif clean_rel.begins_with("paper/"):
		clean_rel = clean_rel.trim_prefix("paper/")
	var tex: Texture2D = _load_tex(clean_rel)
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = tex_margins.x
	sb.texture_margin_top = tex_margins.y
	sb.texture_margin_right = tex_margins.z
	sb.texture_margin_bottom = tex_margins.w
	sb.content_margin_left = content_margins.x
	sb.content_margin_top = content_margins.y
	sb.content_margin_right = content_margins.z
	sb.content_margin_bottom = content_margins.w
	sb.modulate_color = mod_col
	return sb

static func apply_dialogue_frame(panel: PanelContainer, portrait_frame: PanelContainer = null) -> void:
	var dlg_box: StyleBoxTexture = make_box("dialogue.png", Vector4(8.0, 8.0, 8.0, 8.0), Vector4(9.0, 7.0, 9.0, 7.0))
	if dlg_box != null:
		panel.add_theme_stylebox_override("panel", dlg_box)
	if portrait_frame != null:
		var pf_box: StyleBoxTexture = make_box("portrait_frame.png", Vector4(7.0, 7.0, 7.0, 7.0), Vector4(4.0, 4.0, 4.0, 4.0))
		if pf_box != null:
			portrait_frame.add_theme_stylebox_override("panel", pf_box)

static func apply_modern_panel(
	panel: PanelContainer,
	variant: String = "panel",
	content_margins: Vector4 = Vector4(8.0, 7.0, 8.0, 7.0)
) -> void:
	var tm: Vector4 = Vector4(6.0, 6.0, 6.0, 6.0) if variant == "panel_inset" or variant == "shop_row" else Vector4(8.0, 8.0, 8.0, 8.0)
	var sb: StyleBoxTexture = make_box("%s.png" % variant, tm, content_margins)
	if sb != null:
		panel.add_theme_stylebox_override("panel", sb)

static func apply_inset_panel(panel: PanelContainer, content_margins: Vector4 = Vector4(4.0, 4.0, 4.0, 4.0)) -> void:
	apply_modern_panel(panel, "panel_inset", content_margins)

static func apply_cozy_panel(panel: PanelContainer, _theme_name: String = "modern", variant: String = "panel", _mod_col: Color = Color.WHITE) -> void:
	apply_modern_panel(panel, variant)

static func apply_primary_button(btn: Button, cm: Vector4 = Vector4(7.0, 3.0, 7.0, 3.0)) -> void:
	var n_sb: StyleBoxTexture = make_box("button_normal.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var h_sb: StyleBoxTexture = make_box("button_hover.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var p_sb: StyleBoxTexture = make_box("button_pressed.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var d_sb: StyleBoxTexture = make_box("button_disabled.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	if n_sb != null:
		btn.add_theme_stylebox_override("normal", n_sb)
		btn.add_theme_stylebox_override("focus", h_sb if h_sb != null else n_sb)
	if h_sb != null:
		btn.add_theme_stylebox_override("hover", h_sb)
	if p_sb != null:
		btn.add_theme_stylebox_override("pressed", p_sb)
	if d_sb != null:
		btn.add_theme_stylebox_override("disabled", d_sb)
	btn.add_theme_color_override("font_color", BTN_TEXT_LIGHT)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.84, 1.0))
	btn.add_theme_color_override("font_pressed_color", BTN_TEXT_LIGHT)
	btn.add_theme_color_override("font_focus_color", BTN_TEXT_LIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.54, 0.60, 0.70, 0.85))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.14, 0.08, 0.85))
	btn.add_theme_constant_override("outline_size", 1)

static func apply_secondary_button(btn: Button, cm: Vector4 = Vector4(6.0, 3.0, 6.0, 3.0)) -> void:
	var n_sb: StyleBoxTexture = make_box("choice_normal.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var h_sb: StyleBoxTexture = make_box("choice_hover.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var p_sb: StyleBoxTexture = make_box("choice_pressed.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	var d_sb: StyleBoxTexture = make_box("button_disabled.png", Vector4(8.0, 4.0, 8.0, 4.0), cm)
	if n_sb != null:
		btn.add_theme_stylebox_override("normal", n_sb)
		btn.add_theme_stylebox_override("focus", h_sb if h_sb != null else n_sb)
	if h_sb != null:
		btn.add_theme_stylebox_override("hover", h_sb)
	if p_sb != null:
		btn.add_theme_stylebox_override("pressed", p_sb)
	if d_sb != null:
		btn.add_theme_stylebox_override("disabled", d_sb)
	btn.add_theme_color_override("font_color", INK_DARK)
	btn.add_theme_color_override("font_hover_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.56, 0.66, 0.85))
	btn.add_theme_constant_override("outline_size", 0)

static func apply_tab_button(btn: Button, is_active: bool) -> void:
	var fn: String = "tab_active.png" if is_active else "tab_inactive.png"
	var h_fn: String = "tab_active.png"
	var n_sb: StyleBoxTexture = make_box(fn, Vector4(6.0, 4.0, 6.0, 4.0), Vector4(6.0, 2.0, 6.0, 2.0))
	var h_sb: StyleBoxTexture = make_box(h_fn, Vector4(6.0, 4.0, 6.0, 4.0), Vector4(6.0, 2.0, 6.0, 2.0))
	if n_sb != null:
		btn.add_theme_stylebox_override("normal", n_sb)
		btn.add_theme_stylebox_override("focus", h_sb if h_sb != null else n_sb)
	if h_sb != null:
		btn.add_theme_stylebox_override("hover", h_sb)
		btn.add_theme_stylebox_override("pressed", h_sb)
	var col: Color = BTN_TEXT_GOLD if is_active else INK_MUTED
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", BTN_TEXT_GOLD)
	btn.add_theme_constant_override("outline_size", 0)

static func apply_cozy_button(btn: Button, _theme_name: String = "modern") -> void:
	apply_primary_button(btn)

static func apply_choice_button(btn: Button) -> void:
	apply_secondary_button(btn)
