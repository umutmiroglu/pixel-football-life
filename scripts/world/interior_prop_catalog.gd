class_name InteriorPropCatalog
extends RefCounted

# 32x32 yemek/icecek ve buyuk piksel prop'lari 16x16 karakter olcegine otomatik normalize eden merkezi katalog
const S3_DEFAULT_SCALES: Dictionary = {
	"food/tea.png": Vector2(0.28, 0.28),
	"food/coffee.png": Vector2(0.28, 0.28),
	"food/beer.png": Vector2(0.28, 0.28),
	"food/wine_bottle.png": Vector2(0.28, 0.28),
	"food/wine_glass.png": Vector2(0.28, 0.28),
	"food/soda_can.png": Vector2(0.26, 0.26),
	"food/plate.png": Vector2(0.36, 0.36),
	"food/pan": Vector2(0.38, 0.38),
	"food/pot": Vector2(0.38, 0.38),
	"food/steam": Vector2(0.42, 0.42),
	"cafe/cafe_table.png": Vector2(1.45, 1.30),
	"cafe/table_round.png": Vector2(1.40, 1.28),
	"town/cone.png": Vector2(0.62, 0.62)
}

const STORY_DEFAULT_SCALES: Dictionary = {
	"toothbrush_mug.png": Vector2(0.36, 0.36),
	"trophy_gold.png": Vector2(0.48, 0.48),
	"trophy_silver.png": Vector2(0.48, 0.48),
	"trophy_golden_ball.png": Vector2(0.48, 0.48),
	"trophy_star.png": Vector2(0.48, 0.48),
	"tin_trophy_taped.png": Vector2(0.44, 0.44),
	"contract_folder.png": Vector2(0.55, 0.55),
	"bakery_tray_croissant.png": Vector2(0.56, 0.56),
	"book_open.png": Vector2(0.54, 0.54),
	"flour_notebook.png": Vector2(0.54, 0.54),
	"cash_envelope.png": Vector2(0.54, 0.54),
	"medkit_bag.png": Vector2(0.66, 0.66)
}

# Gridwright Food & Cooking Icons (32x32) kategori bazli merkezi 16x16-dunya olcegi
const FOOD_EXTRA_CATEGORY_SCALES: Dictionary = {
	"anim": Vector2(0.32, 0.32),
	"bakery": Vector2(0.32, 0.32),
	"drinks": Vector2(0.30, 0.30),
	"meals": Vector2(0.34, 0.34),
	"kitchen": Vector2(0.38, 0.38)
}

static func resolve_s3_scale(rel_path: String, explicit_scale: Vector2) -> Vector2:
	if explicit_scale != Vector2.ONE:
		return explicit_scale
	if S3_DEFAULT_SCALES.has(rel_path):
		return S3_DEFAULT_SCALES[rel_path] as Vector2
	return explicit_scale

static func resolve_story_scale(tex_path: String, explicit_scale: Vector2) -> Vector2:
	if explicit_scale != Vector2.ONE:
		return explicit_scale
	var fname: String = tex_path.get_file()
	if STORY_DEFAULT_SCALES.has(fname):
		return STORY_DEFAULT_SCALES[fname] as Vector2
	return explicit_scale

static func resolve_food_extra_scale(rel_path: String, explicit_scale: Vector2 = Vector2.ONE) -> Vector2:
	if explicit_scale != Vector2.ONE:
		return explicit_scale
	var parts: PackedStringArray = rel_path.split("/", false)
	if parts.size() >= 2 and FOOD_EXTRA_CATEGORY_SCALES.has(parts[0]):
		return FOOD_EXTRA_CATEGORY_SCALES[parts[0]] as Vector2
	return Vector2(0.32, 0.32)

static func build_restroom_enclosure(
	host: Node2D,
	rect: Rect2,
	is_dark_club: bool = false
) -> void:
	# Gercek WC kabini: fayans zemin + arka duvar + yan paravan duvarlari + kapi acikligi + WC tabelasi!
	var tile_bg := ColorRect.new()
	tile_bg.position = rect.position
	tile_bg.size = rect.size
	tile_bg.color = Color(0.14, 0.16, 0.24, 0.96) if is_dark_club else Color(0.76, 0.82, 0.86, 0.96)
	tile_bg.z_as_relative = false
	tile_bg.z_index = -4
	host.add_child(tile_bg)

	# Ince fayans cizgileri
	var grid_col: Color = Color(0.24, 0.28, 0.40, 0.55) if is_dark_club else Color(0.56, 0.66, 0.74, 0.55)
	var gx: float = rect.position.x + 8.0
	while gx < rect.end.x - 1.0:
		var vl := ColorRect.new()
		vl.position = Vector2(gx, rect.position.y + 10.0)
		vl.size = Vector2(1.0, rect.size.y - 10.0)
		vl.color = grid_col
		vl.z_as_relative = false
		vl.z_index = -4
		host.add_child(vl)
		gx += 8.0
	var gy: float = rect.position.y + 18.0
	while gy < rect.end.y - 1.0:
		var hl := ColorRect.new()
		hl.position = Vector2(rect.position.x, gy)
		hl.size = Vector2(rect.size.x, 1.0)
		hl.color = grid_col
		hl.z_as_relative = false
		hl.z_index = -4
		host.add_child(hl)
		gy += 8.0

	# Arka fayans duvar seridi + koyu paravan cercevesi (alt ortada kapi boslugu!)
	var wall_col: Color = Color(0.22, 0.16, 0.34, 1.0) if is_dark_club else Color(0.22, 0.28, 0.36, 1.0)
	var trim_col: Color = Color(0.68, 0.32, 0.88, 0.95) if is_dark_club else Color(0.45, 0.62, 0.74, 0.95)

	var back_wall := ColorRect.new()
	back_wall.position = rect.position
	back_wall.size = Vector2(rect.size.x, 10.0)
	back_wall.color = wall_col
	back_wall.z_as_relative = false
	back_wall.z_index = -3
	host.add_child(back_wall)

	var back_trim := ColorRect.new()
	back_trim.position = Vector2(rect.position.x, rect.position.y + 9.0)
	back_trim.size = Vector2(rect.size.x, 1.5)
	back_trim.color = trim_col
	back_trim.z_as_relative = false
	back_trim.z_index = -3
	host.add_child(back_trim)

	# Sol ve sag paravan duvarlari
	for sx in [rect.position.x, rect.end.x - 3.0]:
		var side_w := ColorRect.new()
		side_w.position = Vector2(sx, rect.position.y)
		side_w.size = Vector2(3.0, rect.size.y)
		side_w.color = wall_col
		side_w.z_as_relative = false
		side_w.z_index = -3
		host.add_child(side_w)

	# Alt on duvar (ortada 18px kapi acikligi)
	var door_w: float = minf(18.0, rect.size.x - 10.0)
	var wing_w: float = maxf((rect.size.x - door_w) * 0.5, 3.0)
	var bot_l := ColorRect.new()
	bot_l.position = Vector2(rect.position.x, rect.end.y - 3.0)
	bot_l.size = Vector2(wing_w, 3.0)
	bot_l.color = wall_col
	bot_l.z_as_relative = false
	bot_l.z_index = -3
	host.add_child(bot_l)

	var bot_r := ColorRect.new()
	bot_r.position = Vector2(rect.end.x - wing_w, rect.end.y - 3.0)
	bot_r.size = Vector2(wing_w, 3.0)
	bot_r.color = wall_col
	bot_r.z_as_relative = false
	bot_r.z_index = -3
	host.add_child(bot_r)

	# Okunakli konturlu WC tabelasi
	var wc_lbl := Label.new()
	wc_lbl.text = "WC"
	wc_lbl.position = Vector2(rect.position.x + rect.size.x * 0.5 - 7.0, rect.position.y + 1.0)
	wc_lbl.add_theme_font_size_override("font_size", 5)
	wc_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0, 1.0))
	wc_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.96))
	wc_lbl.add_theme_constant_override("outline_size", 2)
	wc_lbl.z_as_relative = false
	wc_lbl.z_index = 4
	host.add_child(wc_lbl)

static func build_hospital_architecture(host: Node2D, wx0: float, wy0: float, w: float, h: float, div_x: float) -> void:
	# Klinik fayans zemini, duvar seridi ve oda bolme duvari (hastanenin duz gri kutu gorunmesini engeller!)
	var tile_col := Color(0.76, 0.84, 0.88, 0.65)
	var gx: float = wx0 + 16.0
	while gx < wx0 + w:
		var vl := ColorRect.new()
		vl.position = Vector2(gx, wy0 + 32.0)
		vl.size = Vector2(1.0, h - 32.0)
		vl.color = tile_col
		vl.z_as_relative = false
		vl.z_index = -4
		host.add_child(vl)
		gx += 16.0
	var gy: float = wy0 + 48.0
	while gy < wy0 + h:
		var hl := ColorRect.new()
		hl.position = Vector2(wx0, gy)
		hl.size = Vector2(w, 1.0)
		hl.color = tile_col
		hl.z_as_relative = false
		hl.z_index = -4
		host.add_child(hl)
		gy += 16.0

	# Ust duvar mavi klinik borduru + koyu supurgelik
	var trim := ColorRect.new()
	trim.position = Vector2(wx0, wy0 + 28.0)
	trim.size = Vector2(w, 4.0)
	trim.color = Color(0.32, 0.56, 0.72, 1.0)
	trim.z_as_relative = false
	trim.z_index = -4
	host.add_child(trim)

	# Dis cerceve duvarlari
	var border_col := Color(0.18, 0.26, 0.34, 1.0)
	for r_rect in [
		Rect2(wx0, wy0, w, 4.0),
		Rect2(wx0, wy0 + h - 4.0, w, 4.0),
		Rect2(wx0, wy0, 4.0, h),
		Rect2(wx0 + w - 4.0, wy0, 4.0, h)
	]:
		var b := ColorRect.new()
		b.position = r_rect.position
		b.size = r_rect.size
		b.color = border_col
		b.z_as_relative = false
		b.z_index = -3
		host.add_child(b)

	# Bekleme salonu ile ortopedi odasi arasindaki gorsel bolme duvari (y=-10..38 kapi acikligi)
	var div_top := ColorRect.new()
	div_top.position = Vector2(div_x - 4.0, wy0)
	div_top.size = Vector2(8.0, 68.0)
	div_top.color = border_col
	div_top.z_as_relative = false
	div_top.z_index = -3
	host.add_child(div_top)

	var div_bot := ColorRect.new()
	div_bot.position = Vector2(div_x - 4.0, wy0 + 116.0)
	div_bot.size = Vector2(8.0, h - 116.0)
	div_bot.color = border_col
	div_bot.z_as_relative = false
	div_bot.z_index = -3
	host.add_child(div_bot)

	# Bekleme salonu yumusak mavi hali
	var rug := ColorRect.new()
	rug.position = Vector2(-28.0, -4.0)
	rug.size = Vector2(104.0, 48.0)
	rug.color = Color(0.62, 0.76, 0.86, 0.55)
	rug.z_as_relative = false
	rug.z_index = -4
	host.add_child(rug)
