class_name TownMapModal
extends Control

signal closed()

const MAP_W: int = 258
const MAP_H: int = 116
const COZY_MAP_ICON_PATH: String = "res://assets/sprites/icons/ui_cozy/map.png"

# 5 bölgenin kuşbakışı haritadaki piksel dikdörtgenleri (+ şekli: Üst=Kuzey Bulvarı/Emlak, Sol=Mahalle, Orta=Meydan, Sağ=Kulüp, Alt=Sahil)
const ZONE_RECTS: Dictionary = {
	&"north_avenue": Rect2(76.0, 2.0, 106.0, 34.0),
	&"residential": Rect2(4.0, 40.0, 80.0, 38.0),
	&"square": Rect2(89.0, 40.0, 80.0, 38.0),
	&"club_campus": Rect2(174.0, 40.0, 80.0, 38.0),
	&"waterfront": Rect2(76.0, 82.0, 106.0, 32.0)
}

var _card: PanelContainer = null
var _title_lbl: Label = null
var _footer_lbl: Label = null
var _map_tex_rect: TextureRect = null
var _overlay_root: Control = null
var _player_pin: Control = null
var _pulse_pins: Array[Control] = []
var _landmarks: Array[Dictionary] = []
var _default_hint: String = ""
var _pulse_t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.64)
	add_child(dim)

	_card = PanelContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.offset_left = -144.0
	_card.offset_top = -87.0
	_card.offset_right = 144.0
	_card.offset_bottom = 87.0
	PixelUITheme.apply_modern_panel(_card)
	add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	_card.add_child(vbox)

	# Üst Başlık
	var hdr := HBoxContainer.new()
	hdr.name = "HeaderRow"
	hdr.add_theme_constant_override("separation", 4)
	vbox.add_child(hdr)

	if ResourceLoader.exists(COZY_MAP_ICON_PATH):
		var map_ic := TextureRect.new()
		map_ic.name = "HeaderIcon"
		map_ic.texture = load(COZY_MAP_ICON_PATH) as Texture2D
		map_ic.custom_minimum_size = Vector2(12.0, 12.0)
		map_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		map_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		map_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		map_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_child(map_ic)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.clip_text = true
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_lbl.add_theme_font_size_override("font_size", 6)
	_title_lbl.add_theme_color_override("font_color", PixelUITheme.INK_TITLE)
	_title_lbl.text = "KUSBAKISI HARITA"
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Kapat [M]"
	close_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(close_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	close_btn.pressed.connect(close_map)
	hdr.add_child(close_btn)

	# Kuşbakışı Piksel Harita Çerçevesi
	var map_frame := PanelContainer.new()
	PixelUITheme.apply_inset_panel(map_frame, Vector4(3.0, 3.0, 3.0, 3.0))
	vbox.add_child(map_frame)

	var map_holder := Control.new()
	map_holder.custom_minimum_size = Vector2(float(MAP_W), float(MAP_H))
	map_holder.size = Vector2(float(MAP_W), float(MAP_H))
	map_frame.add_child(map_holder)

	_map_tex_rect = TextureRect.new()
	_map_tex_rect.position = Vector2.ZERO
	_map_tex_rect.size = Vector2(float(MAP_W), float(MAP_H))
	_map_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP
	map_holder.add_child(_map_tex_rect)

	_overlay_root = Control.new()
	_overlay_root.position = Vector2.ZERO
	_overlay_root.size = Vector2(float(MAP_W), float(MAP_H))
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_overlay_root.gui_input.connect(_on_map_gui_input)
	map_holder.add_child(_overlay_root)

	# Alt Bilgi / Seçili Bina Açıklaması
	_footer_lbl = Label.new()
	_footer_lbl.add_theme_font_size_override("font_size", 5)
	_footer_lbl.add_theme_color_override("font_color", PixelUITheme.INK_MUTED)
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.text = ""
	vbox.add_child(_footer_lbl)

func open_map(current_zone: StringName, player_world_pos: Vector2 = Vector2.ZERO, inside_building_id: StringName = &"") -> void:
	SoundFX.play_text_advance()
	_rebuild_birdseye_map(current_zone, player_world_pos, inside_building_id)
	visible = true

func close_map() -> void:
	if not visible:
		return
	SoundFX.play_click()
	visible = false
	closed.emit()

func _rebuild_birdseye_map(current_zone: StringName, player_world_pos: Vector2, inside_building_id: StringName) -> void:
	for c in _overlay_root.get_children():
		c.queue_free()
	_pulse_pins.clear()
	_landmarks.clear()
	_player_pin = null

	var map_id: String = GameState.current_map_id
	var meta: Dictionary = GameState.get_current_map_meta()
	var is_city: bool = map_id.begins_with("city_")
	var wf_kind: String = str(meta.get("waterfront_kind", "beach"))
	var wf_title: String = str(meta.get("waterfront_title", "SAHIL"))
	var map_lbl: String = str(meta.get("short_label", "KASABA"))
	_title_lbl.text = "%s (%s) — %s" % [GameState.current_club_name.to_upper(), GameState.current_country_code, map_lbl.to_upper()]

	# 1. Kuşbakışı Piksel Arazi, Yol, Su, Çatı & Ağaç Çizimi (258x116 ImageTexture)
	var img := Image.create(MAP_W, MAP_H, false, Image.FORMAT_RGBA8)
	var bg_slate := Color(0.08, 0.12, 0.19, 1.0)
	img.fill(bg_slate)

	# Kuşbakışı arazi renk paleti (6 arketipe göre dinamik!)
	var grass_a := Color(0.38, 0.58, 0.32, 1.0)
	var grass_b := Color(0.32, 0.51, 0.27, 1.0)
	var road_col := Color(0.50, 0.48, 0.44, 1.0)
	var plaza_col := Color(0.68, 0.64, 0.56, 1.0)
	var tree_col := Color(0.18, 0.38, 0.17, 1.0)
	var tree_hi := Color(0.28, 0.50, 0.23, 1.0)

	if map_id == "town_inland":
		grass_a = Color(0.46, 0.54, 0.28, 1.0)
		grass_b = Color(0.40, 0.48, 0.24, 1.0)
		tree_col = Color(0.22, 0.34, 0.15, 1.0)
		tree_hi = Color(0.56, 0.42, 0.20, 1.0)
	elif is_city:
		grass_a = Color(0.34, 0.40, 0.38, 1.0) if map_id == "city_industrial" else Color(0.32, 0.49, 0.33, 1.0)
		grass_b = Color(0.28, 0.34, 0.33, 1.0) if map_id == "city_industrial" else Color(0.27, 0.43, 0.28, 1.0)
		road_col = Color(0.28, 0.31, 0.38, 1.0)
		plaza_col = Color(0.56, 0.58, 0.64, 1.0)

	# 5 Bölgeyi çiz + dış çerçeveler + aktif bölge altın/mavi vurgusu
	for zid_v in ZONE_RECTS.keys():
		var zid: StringName = zid_v as StringName
		var zr: Rect2 = ZONE_RECTS[zid] as Rect2
		_fill_rect_textured(img, zr, grass_a, grass_b)
		var border_c: Color = Color(0.98, 0.84, 0.34, 1.0) if zid == current_zone else Color(0.26, 0.36, 0.52, 1.0)
		_stroke_rect(img, zr, border_c)

	# Bölgeler arası birleştirici 4 ana kavşak yolu (+ şekli)
	_fill_rect(img, Rect2(124.0, 35.0, 10.0, 6.0), road_col)
	_fill_rect(img, Rect2(83.0, 56.0, 7.0, 7.0), road_col)
	_fill_rect(img, Rect2(168.0, 56.0, 7.0, 7.0), road_col)
	_fill_rect(img, Rect2(124.0, 77.0, 10.0, 6.0), road_col)

	# --- KUZEY BULVARI / EMLAK, BISTRO & VILLA (north_avenue) ---
	var r_na: Rect2 = ZONE_RECTS[&"north_avenue"] as Rect2
	_fill_rect(img, Rect2(r_na.position.x + 2, r_na.position.y + 13, r_na.size.x - 4, 4), road_col)
	_fill_rect(img, Rect2(r_na.position.x + 2, r_na.position.y + 28, r_na.size.x - 4, 3), road_col) # Alt Cadde!
	_fill_rect(img, Rect2(r_na.position.x + 48, r_na.position.y + 13, 10, 20), road_col)
	# Emlak Ofisi, Bulvar Bistro & Kafe, Luks Villa + Alt Caddede Santrfor & Orta Saha Evi
	_draw_mini_building(img, r_na.position + Vector2(6.0, 3.0), 22, 9, Color(0.16, 0.58, 0.38, 1.0), Color(0.95, 0.84, 0.42, 1.0))
	_draw_mini_building(img, r_na.position + Vector2(40.0, 3.0), 22, 9, Color(0.80, 0.34, 0.24, 1.0), Color(0.96, 0.90, 0.78, 1.0))
	_draw_mini_building(img, r_na.position + Vector2(74.0, 3.0), 24, 9, Color(0.86, 0.68, 0.24, 1.0), Color(0.96, 0.94, 0.86, 1.0))
	_draw_mini_building(img, r_na.position + Vector2(10.0, 19.0), 18, 8, Color(0.72, 0.42, 0.28, 1.0), Color(0.88, 0.82, 0.72, 1.0))
	_draw_mini_building(img, r_na.position + Vector2(78.0, 19.0), 18, 8, Color(0.42, 0.54, 0.68, 1.0), Color(0.86, 0.88, 0.90, 1.0))

	# --- MAHALLE (residential) ---
	var r_res: Rect2 = ZONE_RECTS[&"residential"] as Rect2
	_fill_rect(img, Rect2(r_res.position.x + 1, r_res.position.y + 15, r_res.size.x - 2, 5), road_col)
	_fill_rect(img, Rect2(r_res.position.x + 2, r_res.position.y + 32, r_res.size.x - 4, 4), road_col) # Alt Cadde!
	_fill_rect(img, Rect2(r_res.position.x + 36, r_res.position.y + 15, 8, 21), road_col) # Orta Baglanti
	# Ustte: Arkadas #1, Senin Evin, Satilik 2+1 Daire | Altta: Kaptan Evi, Satilik Bahceli Ev
	_draw_mini_building(img, r_res.position + Vector2(5.0, 4.0), 16, 9, Color(0.72, 0.44, 0.28, 1.0), Color(0.88, 0.82, 0.72, 1.0))
	_draw_mini_building(img, r_res.position + Vector2(27.0, 4.0), 18, 9, Color(0.82, 0.30, 0.24, 1.0), Color(0.94, 0.88, 0.74, 1.0))
	if GameState.has_item(&"sport_coupe"):
		_fill_rect(img, Rect2(r_res.position.x + 48, r_res.position.y + 11, 5, 3), Color(0.92, 0.18, 0.18, 1.0))
	_draw_mini_building(img, r_res.position + Vector2(56.0, 4.0), 18, 9, Color(0.34, 0.54, 0.78, 1.0), Color(0.92, 0.90, 0.82, 1.0))
	_draw_mini_building(img, r_res.position + Vector2(7.0, 22.0), 16, 9, Color(0.46, 0.52, 0.64, 1.0), Color(0.86, 0.86, 0.88, 1.0))
	_draw_mini_building(img, r_res.position + Vector2(56.0, 22.0), 17, 9, Color(0.24, 0.56, 0.34, 1.0), Color(0.92, 0.86, 0.72, 1.0))
	_draw_mini_tree(img, r_res.position + Vector2(27, 26), tree_col, tree_hi)
	_draw_mini_tree(img, r_res.position + Vector2(49, 26), tree_col, tree_hi)

	# --- MEYDAN (square) ---
	var r_sq: Rect2 = ZONE_RECTS[&"square"] as Rect2
	_fill_rect(img, Rect2(r_sq.position.x + 1, r_sq.position.y + 17, r_sq.size.x - 2, 6), road_col)
	_fill_rect(img, Rect2(r_sq.position.x + 35, r_sq.position.y + 1, 10, 36), road_col)
	_fill_rect(img, Rect2(r_sq.position.x + 8, r_sq.position.y + 25, 24, 10), plaza_col)
	_fill_rect(img, Rect2(r_sq.position.x + 48, r_sq.position.y + 25, 24, 10), plaza_col)
	_fill_rect(img, Rect2(r_sq.position.x + 16, r_sq.position.y + 28, 6, 4), Color(0.32, 0.72, 0.94, 1.0))
	_stroke_rect(img, Rect2(r_sq.position.x + 15, r_sq.position.y + 27, 8, 6), Color(0.86, 0.86, 0.88, 1.0))
	# Basın, Spor, Köşe Kahve + Şehir Hastanesi (kırmızı haçlı!)
	_draw_mini_building(img, r_sq.position + Vector2(4.0, 5.0), 14, 10, Color(0.34, 0.44, 0.56, 1.0), Color(0.84, 0.84, 0.88, 1.0))
	_draw_mini_building(img, r_sq.position + Vector2(20.0, 5.0), 14, 10, Color(0.20, 0.58, 0.38, 1.0), Color(0.86, 0.92, 0.84, 1.0))
	_draw_mini_building(img, r_sq.position + Vector2(47.0, 5.0), 14, 10, Color(0.68, 0.44, 0.24, 1.0), Color(0.88, 0.78, 0.64, 1.0))
	_draw_mini_building(img, r_sq.position + Vector2(63.0, 5.0), 13, 10, Color(0.94, 0.96, 0.98, 1.0), Color(0.88, 0.92, 0.96, 1.0))
	_fill_rect(img, Rect2(r_sq.position.x + 68.0, r_sq.position.y + 6.0, 3.0, 5.0), Color(0.92, 0.20, 0.22, 1.0))
	_fill_rect(img, Rect2(r_sq.position.x + 67.0, r_sq.position.y + 7.0, 5.0, 3.0), Color(0.92, 0.20, 0.22, 1.0))

	# --- KULUP, DURAK & HALISAHA ARENA (club_campus) ---
	var r_cl: Rect2 = ZONE_RECTS[&"club_campus"] as Rect2
	_fill_rect(img, Rect2(r_cl.position.x + 1, r_cl.position.y + 17, r_cl.size.x - 2, 6), road_col)
	_fill_rect(img, Rect2(r_cl.position.x + 42, r_cl.position.y + 12, 32, 11), Color(0.32, 0.35, 0.42, 1.0))
	_draw_mini_building(img, r_cl.position + Vector2(10.0, 5.0), 22, 11, Color(0.18, 0.38, 0.72, 1.0), Color(0.76, 0.84, 0.96, 1.0))
	_fill_rect(img, Rect2(r_cl.position.x + 50, r_cl.position.y + 15, 14, 5), Color(0.95, 0.76, 0.18, 1.0))
	_fill_rect(img, Rect2(r_cl.position.x + 52, r_cl.position.y + 16, 10, 2), Color(0.55, 0.84, 0.98, 1.0))
	# Halisaha Arena (parlak yapay cim + beyaz orta cizgi!)
	_fill_rect(img, Rect2(r_cl.position.x + 48, r_cl.position.y + 25, 24, 10), Color(0.18, 0.68, 0.30, 1.0))
	_stroke_rect(img, Rect2(r_cl.position.x + 48, r_cl.position.y + 25, 24, 10), Color(0.92, 0.98, 0.92, 1.0))
	_fill_rect(img, Rect2(r_cl.position.x + 60, r_cl.position.y + 26, 1, 8), Color(0.92, 0.98, 0.92, 0.85))
	for tp in [Vector2(10, 30), Vector2(30, 30), Vector2(70, 7)]:
		_draw_mini_tree(img, r_cl.position + tp, tree_col, tree_hi)

	# --- KORDON / SAHIL (waterfront) ---
	var r_wf: Rect2 = ZONE_RECTS[&"waterfront"] as Rect2
	_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 13, r_wf.size.x - 2, 4), plaza_col)
	_fill_rect(img, Rect2(r_wf.position.x + 48, r_wf.position.y + 1, 10, 12), road_col)
	match wf_kind:
		"beach":
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 17, r_wf.size.x - 2, 5), Color(0.90, 0.82, 0.56, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 22, r_wf.size.x - 2, 9), Color(0.18, 0.56, 0.82, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 22, r_wf.size.x - 2, 1), Color(0.76, 0.93, 0.98, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 48, r_wf.position.y + 19, 10, 11), Color(0.64, 0.44, 0.24, 1.0))
		"river":
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 18, r_wf.size.x - 2, 8), Color(0.20, 0.54, 0.78, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 22, r_wf.position.y + 17, 10, 10), Color(0.64, 0.44, 0.24, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 74, r_wf.position.y + 17, 10, 10), Color(0.64, 0.44, 0.24, 1.0))
		"docklands":
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 17, r_wf.size.x - 2, 5), Color(0.56, 0.40, 0.34, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 22, r_wf.size.x - 2, 9), Color(0.14, 0.28, 0.42, 1.0))
		"marina":
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 17, r_wf.size.x - 2, 5), Color(0.84, 0.78, 0.66, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 22, r_wf.size.x - 2, 9), Color(0.14, 0.62, 0.86, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 48, r_wf.position.y + 19, 10, 11), Color(0.72, 0.56, 0.36, 1.0))
		"neon_strip":
			_fill_rect(img, Rect2(r_wf.position.x + 1, r_wf.position.y + 17, r_wf.size.x - 2, 14), Color(0.20, 0.16, 0.30, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 10, r_wf.position.y + 19, 86, 2), Color(0.95, 0.34, 0.78, 1.0))
			_fill_rect(img, Rect2(r_wf.position.x + 10, r_wf.position.y + 27, 86, 2), Color(0.24, 0.88, 0.98, 1.0))
		_:
			_fill_rect(img, Rect2(r_wf.position.x + 8, r_wf.position.y + 18, 90, 11), Color(0.64, 0.58, 0.48, 1.0))

	_fill_rect(img, Rect2(r_wf.position.x + 6, r_wf.position.y + 3, 10, 9), Color(0.26, 0.28, 0.36, 1.0))
	_draw_mini_building(img, r_wf.position + Vector2(18.0, 2.0), 22, 10, Color(0.74, 0.44, 0.24, 1.0), Color(0.92, 0.84, 0.68, 1.0))
	_draw_mini_building(img, r_wf.position + Vector2(66.0, 2.0), 24, 10, Color(0.46, 0.18, 0.66, 1.0), Color(0.94, 0.36, 0.82, 1.0))
	_stroke_rect(img, r_wf, Color(0.98, 0.84, 0.34, 1.0) if current_zone == &"waterfront" else Color(0.26, 0.36, 0.52, 1.0))

	# Koyu Arduvaz Lejant Kutuları (Alt Sol & Alt Sağ)
	_fill_rect(img, Rect2(6.0, 82.0, 64.0, 31.0), Color(0.11, 0.16, 0.25, 1.0))
	_stroke_rect(img, Rect2(6.0, 82.0, 64.0, 31.0), Color(0.32, 0.46, 0.68, 1.0))
	_fill_rect(img, Rect2(188.0, 82.0, 64.0, 31.0), Color(0.11, 0.16, 0.25, 1.0))
	_stroke_rect(img, Rect2(188.0, 82.0, 64.0, 31.0), Color(0.32, 0.46, 0.68, 1.0))

	_map_tex_rect.texture = ImageTexture.create_from_image(img)

	# 2. Bölge Başlık Etiketleri & Lejantlar
	_add_zone_tag("KUZEY BULVARI", r_na.position + Vector2(2.0, -1.0))
	_add_zone_tag("MAHALLE", r_res.position + Vector2(2.0, -1.0))
	_add_zone_tag("MEYDAN", r_sq.position + Vector2(2.0, -1.0))
	_add_zone_tag("KULUP", r_cl.position + Vector2(2.0, -1.0))
	_add_zone_tag(wf_title.left(14), r_wf.position + Vector2(2.0, -1.0))

	var leg_l := Label.new()
	leg_l.position = Vector2(9.0, 84.0)
	leg_l.size = Vector2(58.0, 28.0)
	leg_l.add_theme_font_size_override("font_size", 4)
	leg_l.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
	leg_l.text = "MAVI: Sen\n[!] : Olay\nKuzey ^"
	_overlay_root.add_child(leg_l)

	var leg_r := Label.new()
	leg_r.position = Vector2(191.0, 84.0)
	leg_r.size = Vector2(58.0, 28.0)
	leg_r.add_theme_font_size_override("font_size", 4)
	leg_r.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
	leg_r.text = "%s\n%s\nF8: Muzik" % [GameState.get_time_string(), GameState.get_day_label().left(11)]
	_overlay_root.add_child(leg_r)

	# 3. Bina / Nokta Üstü Dinamik [!] Olay İşaretleri & Fare Üstü Bilgi Noktaları
	_register_landmark(&"real_estate", r_na.position + Vector2(17.0, 8.0), "EMLAK OFISI — Mahalle & Bulvar'da 3 Satilik Ev!", false)
	_register_landmark(&"bistro_cafe", r_na.position + Vector2(51.0, 8.0), "BULVAR BISTRO & KAFE — Espresso, kruvasan & sakin salon", QuestDirector.has_available_trigger_at("bistro_cafe"))
	var primary_home: StringName = GameState.get_primary_home_id()
	var has_home_story: bool = QuestDirector.has_available_trigger_at("home_interior")
	var villa_desc: String = "LUKS VILLAN — Somineli & Spa banyolu villan!" if GameState.has_item(&"home_upgrade_2") else "SATILIK: Luks Futbolcu Villasi (12.500 TL — Emlak Ofisi)"
	_register_landmark(&"home_villa", r_na.position + Vector2(86.0, 8.0), villa_desc, has_home_story and primary_home == &"home_villa")
	_register_landmark(&"friend_home_3", r_na.position + Vector2(19.0, 23.0), "SANTRFORUN EVI — Alt caddeden kapiyi cal", false)
	_register_landmark(&"friend_home_4", r_na.position + Vector2(87.0, 23.0), "ORTA SAHA ARKADASININ EVI — Alt caddeden kapiyi cal", false)

	var apt_desc: String = "MODERN 2+1 DAIREN — Mahallendeki yeni dairen!" if GameState.has_item(&"home_upgrade_1") else "SATILIK: Modern 2+1 Daire (4.500 TL — Emlak Ofisi)"
	var garden_desc: String = "BAHCELI MUSTAKIL EVIN — Alt caddedeki 3 odali evin!" if GameState.has_item(&"home_upgrade_garden") else "SATILIK: Bahceli Mustakil Ev (7.800 TL — Emlak Ofisi)"
	var flat_ev: bool = QuestDirector.has_available_trigger_at("student_flat") or QuestDirector.has_available_trigger_at("friend_home_1")
	_register_landmark(&"friend_home_1", r_res.position + Vector2(13.0, 9.0), "OGRENCI / ARKADAS EVI — Kapiyi calip ziyaret et", flat_ev)
	_register_landmark(&"home", r_res.position + Vector2(36.0, 9.0), "BASLANGIC EVIN — Yatak (Oto-Kayit), PC & Banyo", QuestDirector.has_available_trigger_at("home_pc_messages") or (has_home_story and primary_home == &"home"))
	_register_landmark(&"home_apt", r_res.position + Vector2(65.0, 9.0), apt_desc, has_home_story and primary_home == &"home_apt")
	_register_landmark(&"friend_home_2", r_res.position + Vector2(15.0, 26.0), "KAPTANIN EVI — Alt caddeden kapiyi cal", false)
	_register_landmark(&"home_garden", r_res.position + Vector2(64.0, 26.0), garden_desc, has_home_story and primary_home == &"home_garden")

	_register_landmark(&"press_center", r_sq.position + Vector2(11.0, 10.0), "BASIN MERKEZI — Fuaye & Canli Yayin Studyosu", QuestDirector.has_available_trigger_at("press_center"))
	_register_landmark(&"sport_shop", r_sq.position + Vector2(27.0, 10.0), "SPOR MAGAZASI — Krampon & deneme alani", QuestDirector.has_available_trigger_at("sport_shop"))
	var kahve_ev: bool = QuestDirector.has_available_trigger_at("corner_cafe") or QuestDirector.has_available_trigger_at("cafe_card_table")
	var kahve_desc: String = "THE PITCH & PINT PUB — Bira, 21 iskambil & TV" if GameState.current_country_code != "TR" else "KOSE KAHVE — Sicak cay, 21 iskambil & TV"
	_register_landmark(&"corner_cafe", r_sq.position + Vector2(54.0, 10.0), kahve_desc, kahve_ev)
	_register_landmark(&"hospital", r_sq.position + Vector2(69.0, 10.0), "SEHIR HASTANESI — Sakatlik fizik tedavisi & saglik kontrolu", GameState.is_injured())
	_register_landmark(&"clubhouse", r_cl.position + Vector2(21.0, 10.0), "KULUP EVI — Sekreterlik & Baskan Ofisi", QuestDirector.has_available_trigger_at("clubhouse"))
	_register_landmark(&"halisaha_arena", r_cl.position + Vector2(60.0, 30.0), "GECE HALISAHA ARENA — Halisaha maci & serbest sut calismasi", false)
	var bus_ev: bool = (
		QuestDirector.has_available_trigger_at("training_ground_exit")
		or QuestDirector.has_available_trigger_at("training_ground_nephew")
		or QuestDirector.has_available_trigger_at("locker_room_pre_match")
		or (GameState.is_match_day() and not GameState.match_played_today)
		or (GameState.is_training_day() and not GameState.trained_today and not GameState.is_injured())
	)
	_register_landmark(&"bus_stop", r_cl.position + Vector2(57.0, 21.0), "OTOBUS DURAGI — Antrenman & Stadyum", bus_ev)
	_register_landmark(&"cafe_back_alley", r_wf.position + Vector2(11.0, 8.0), "ARKA SOKAK — Gol Kafe'nin kuytu yani", QuestDirector.has_available_trigger_at("cafe_back_alley"))
	_register_landmark(&"gol_cafe", r_wf.position + Vector2(29.0, 7.0), "GOL KAFE — Kahve, kis bahcesi & hikaye", QuestDirector.has_available_trigger_at("cafe_interior"))
	_register_landmark(&"nightclub", r_wf.position + Vector2(78.0, 7.0), "NEON GECE KULUBU — Ana pist & VIP Lounge", QuestDirector.has_available_trigger_at("nightclub_interior"))
	var wf_npc_ev: bool = (
		QuestDirector.has_available_trigger_at("waterfront_baba")
		or QuestDirector.has_available_trigger_at("waterfront_old_friend")
		or QuestDirector.has_available_trigger_at("waterfront_uk")
	)
	_register_landmark(&"waterfront_promenade", r_wf.position + Vector2(53.0, 20.0), "SAHIL / KORDON — Aksam yuruyusu & karsilasmalar", wf_npc_ev)

	# 4. Canlı Oyuncu Konum Pimi (Dışarıda gerçek dünya koordinatından, içeride binanın çatısından!)
	var pin_pos: Vector2 = _compute_player_pin_pos(current_zone, player_world_pos, inside_building_id)
	_spawn_player_pin(pin_pos)

	# 5. Varsayılan Alt İpucu
	var hint: String = QuestDirector.get_active_quest_hint()
	if hint.is_empty():
		if GameState.is_match_day():
			hint = "BUGUN MAC GUNU! Dogudaki Otobus Duragi'ndan Stadyuma git!"
		elif GameState.is_training_day() and not GameState.trained_today:
			hint = "BUGUN IDMAN GUNU! Dogudaki Otobus Duragi'ndan Antrenmana git!"
		elif QuestDirector.has_available_trigger_at("cafe_interior"):
			hint = "[!] Gol Kafe'de yeni bir hikaye bekliyor! (Binalarin ustune gel)"
		else:
			hint = "Haritada binalarin ustune fareyle gelerek yerlerini gorebilirsin."
	_default_hint = hint
	_footer_lbl.text = _default_hint

func _compute_player_pin_pos(zone_id: StringName, world_pos: Vector2, inside_bid: StringName) -> Vector2:
	if inside_bid != &"":
		for lm in _landmarks:
			if (lm["id"] as StringName) == inside_bid:
				return lm["pos"] as Vector2
	var zr: Rect2 = ZONE_RECTS.get(zone_id, ZONE_RECTS[&"square"]) as Rect2
	var nx: float = clampf((world_pos.x - WorldZoneBuilder.ZONE_RECT.position.x) / WorldZoneBuilder.ZONE_RECT.size.x, 0.06, 0.94)
	var ny: float = clampf((world_pos.y - WorldZoneBuilder.ZONE_RECT.position.y) / WorldZoneBuilder.ZONE_RECT.size.y, 0.12, 0.88)
	return Vector2(zr.position.x + nx * zr.size.x, zr.position.y + ny * zr.size.y)

func _spawn_player_pin(pos: Vector2) -> void:
	var pin := Control.new()
	pin.position = pos
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(pin)

	var ring := ColorRect.new()
	ring.position = Vector2(-4.0, -4.0)
	ring.size = Vector2(8.0, 8.0)
	ring.color = Color(0.06, 0.14, 0.24, 0.95)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(ring)

	var core := ColorRect.new()
	core.position = Vector2(-3.0, -3.0)
	core.size = Vector2(6.0, 6.0)
	core.color = Color(0.24, 0.86, 1.0, 1.0)
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(core)

	var dot := ColorRect.new()
	dot.position = Vector2(-1.0, -1.0)
	dot.size = Vector2(2.0, 2.0)
	dot.color = Color(1.0, 1.0, 1.0, 1.0)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(dot)

	_player_pin = pin
	_pulse_pins.append(core)

func _register_landmark(id: StringName, pos: Vector2, desc: String, has_event: bool) -> void:
	_landmarks.append({ "id": id, "pos": pos, "desc": desc })
	if has_event:
		var lbl := Label.new()
		lbl.text = "!"
		lbl.position = pos + Vector2(-5.0, -12.0)
		lbl.size = Vector2(10.0, 10.0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.14, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.32, 0.08, 0.04, 1.0))
		lbl.add_theme_constant_override("outline_size", 2)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay_root.add_child(lbl)
		_pulse_pins.append(lbl)

func _add_zone_tag(txt: String, pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 4)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.10, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(lbl)

func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mp: Vector2 = (event as InputEventMouseMotion).position
		var best_desc: String = _default_hint
		var best_d: float = 16.0
		for lm in _landmarks:
			var d: float = mp.distance_to(lm["pos"] as Vector2)
			if d < best_d:
				best_d = d
				best_desc = str(lm["desc"])
		_footer_lbl.text = best_desc

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_t += delta
	var a: float = 0.62 + 0.38 * sin(_pulse_t * 5.6)
	for nd in _pulse_pins:
		if is_instance_valid(nd):
			nd.modulate.a = a

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo():
			if ke.physical_keycode == KEY_M or ke.physical_keycode == KEY_TAB or ke.physical_keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				close_map()

# --- Kuşbakışı Piksel Çizim Yardımcıları ---
static func _fill_rect(img: Image, r: Rect2, col: Color) -> void:
	var x0: int = clampi(int(r.position.x), 0, img.get_width() - 1)
	var y0: int = clampi(int(r.position.y), 0, img.get_height() - 1)
	var x1: int = clampi(int(r.end.x), 0, img.get_width())
	var y1: int = clampi(int(r.end.y), 0, img.get_height())
	var blend_alpha: bool = (col.a < 0.999)
	for y in range(y0, y1):
		for x in range(x0, x1):
			if blend_alpha:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(col))
			else:
				img.set_pixel(x, y, col)

static func _fill_rect_textured(img: Image, r: Rect2, col_a: Color, col_b: Color) -> void:
	var x0: int = clampi(int(r.position.x), 0, img.get_width() - 1)
	var y0: int = clampi(int(r.position.y), 0, img.get_height() - 1)
	var x1: int = clampi(int(r.end.x), 0, img.get_width())
	var y1: int = clampi(int(r.end.y), 0, img.get_height())
	for y in range(y0, y1):
		for x in range(x0, x1):
			var pick_b: bool = (((x * 7 + y * 13) % 11) == 0)
			img.set_pixel(x, y, col_b if pick_b else col_a)

static func _stroke_rect(img: Image, r: Rect2, col: Color) -> void:
	var x0: int = clampi(int(r.position.x), 0, img.get_width() - 1)
	var y0: int = clampi(int(r.position.y), 0, img.get_height() - 1)
	var x1: int = clampi(int(r.end.x) - 1, 0, img.get_width() - 1)
	var y1: int = clampi(int(r.end.y) - 1, 0, img.get_height() - 1)
	for x in range(x0, x1 + 1):
		img.set_pixel(x, y0, col)
		img.set_pixel(x, y1, col)
	for y in range(y0, y1 + 1):
		img.set_pixel(x0, y, col)
		img.set_pixel(x1, y, col)

static func _draw_mini_building(img: Image, pos: Vector2, w: int, h: int, roof_col: Color, wall_col: Color) -> void:
	var x: int = int(pos.x)
	var y: int = int(pos.y)
	# Minik çatı gölgesi
	_fill_rect(img, Rect2(x + 2, y + 2, w, h), Color(0.14, 0.16, 0.22, 0.45))
	# Çatı üstü + alt cephe + kapı
	var roof_h: int = maxi(h - 4, 4)
	_fill_rect(img, Rect2(x, y, w, roof_h), roof_col)
	_fill_rect(img, Rect2(x + 1, y + 1, w - 2, 2), roof_col.lightened(0.18))
	_fill_rect(img, Rect2(x, y + roof_h, w, h - roof_h), wall_col)
	_fill_rect(img, Rect2(x + w / 2 - 1, y + h - 3, 3, 3), Color(0.24, 0.16, 0.10, 1.0))
	_stroke_rect(img, Rect2(x, y, w, h), Color(0.16, 0.14, 0.16, 1.0))

static func _draw_mini_tree(img: Image, pos: Vector2, dark_c: Color, hi_c: Color) -> void:
	var x: int = int(pos.x)
	var y: int = int(pos.y)
	_fill_rect(img, Rect2(x - 1, y + 1, 4, 2), Color(0.12, 0.16, 0.18, 0.35))
	_fill_rect(img, Rect2(x - 2, y - 2, 5, 4), dark_c)
	_fill_rect(img, Rect2(x - 1, y - 3, 3, 2), hi_c)
