class_name WorldShadow
extends Node2D

const SHADER_PATH: String = "res://assets/shaders/shadow_silhouette.gdshader"
# Gridwright cloud_shadows_scattered ile birebir uyumlu yumuşak gölge tonu (42, 51, 70)
const SHADOW_RGB: Color = Color(0.165, 0.20, 0.275, 1.0)

var _mat: ShaderMaterial = null
var _silhouettes: Array[Dictionary] = []
var _buildings: Array[Dictionary] = []
var _ovals: Array[Dictionary] = []

func _ready() -> void:
	z_as_relative = false
	z_index = -2
	_ensure_material()

func _ensure_material() -> void:
	if _mat != null:
		return
	if ResourceLoader.exists(SHADER_PATH):
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER_PATH) as Shader
		_mat.set_shader_parameter("shadow_color", Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, 1.0))

func clear_all() -> void:
	for c in get_children():
		c.queue_free()
	_silhouettes.clear()
	_buildings.clear()
	_ovals.clear()

func add_silhouette(
	tex: Texture2D,
	base_pos: Vector2,
	oval_rx: float = 0.0,
	oval_ry: float = 0.0,
	stretch_mult: float = 1.0,
	front_rim_y_offset: float = 1.5
) -> void:
	if tex == null:
		return
	_ensure_material()

	var oval_poly: Polygon2D = null
	if oval_rx > 0.5 and oval_ry > 0.5:
		oval_poly = _make_oval_polygon(oval_rx, oval_ry)
		oval_poly.position = base_pos + Vector2(0.0, front_rim_y_offset)
		oval_poly.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, 0.20)
		add_child(oval_poly)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.offset = Vector2(-float(tex.get_width()) * 0.5, -float(tex.get_height()))
	spr.position = base_pos
	if _mat != null:
		spr.material = _mat
	spr.modulate = Color(1.0, 1.0, 1.0, 0.28)
	add_child(spr)

	_silhouettes.append({
		"sprite": spr,
		"oval": oval_poly,
		"base_pos": base_pos,
		"rim_y": front_rim_y_offset,
		"stretch": stretch_mult
	})

func add_building(base_center: Vector2, width: float, height: float) -> void:
	var hw: float = width * 0.5

	# 1. Ön cephe dibi ince temas gölgesi (binayı kaldırıma oturtur, gece hafifçe kalır)
	var contact := Polygon2D.new()
	contact.position = base_center
	contact.polygon = PackedVector2Array([
		Vector2(-hw, 0.0),
		Vector2(hw, 0.0),
		Vector2(hw + 1.0, 4.0),
		Vector2(-hw - 1.0, 4.0)
	])
	contact.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, 0.24)
	add_child(contact)

	# 2. Evin HEM ARKASINA (kuzey) HEM YANINA (sabah batı / akşam doğu) düşen tek parça kesintisiz gölge!
	var cast_poly := Polygon2D.new()
	cast_poly.position = base_center
	cast_poly.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, 0.26)
	add_child(cast_poly)

	_buildings.append({
		"contact": contact,
		"cast": cast_poly,
		"hw": hw,
		"height": height
	})

func add_contact_oval(center_pos: Vector2, rx: float, ry: float, shift_mult: float = 1.0) -> void:
	var poly := _make_oval_polygon(rx, ry)
	poly.position = center_pos
	poly.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, 0.24)
	add_child(poly)
	_ovals.append({
		"poly": poly,
		"base_pos": center_pos,
		"shift_mult": shift_mult
	})

func update_sun(time_minutes: int) -> void:
	# 08:00 (480) sabah batıya uzun -> 12:30 (750) öğlen kısa/arka -> 17:30 (1050) doğuya uzun -> 19:15 gece sönük
	var sun_t: float = clampf((float(time_minutes) - 480.0) / 570.0, 0.0, 1.0)
	var sun_x: float = lerpf(-1.0, 1.0, sun_t)

	# Artık shader COLOR.a ile doğru çarpıldığı için gerçek saydam gölge (%26-%28)!
	var cast_alpha: float = 0.27
	if time_minutes >= 19 * 60 + 15:
		cast_alpha = 0.0
	elif time_minutes >= 16 * 60 + 45:
		var fade_t: float = float(time_minutes - (16 * 60 + 45)) / 150.0
		cast_alpha = lerpf(0.27, 0.0, clampf(fade_t, 0.0, 1.0))
	elif time_minutes < 9 * 60:
		cast_alpha = lerpf(0.22, 0.27, clampf(float(time_minutes - 480) / 60.0, 0.0, 1.0))

	var contact_alpha: float = 0.24 if cast_alpha > 0.04 else 0.15
	var skew_rad: float = sun_x * 0.68
	var base_scale_y: float = 0.44 + absf(sun_x) * 0.24

	for entry in _silhouettes:
		var spr: Sprite2D = entry["sprite"] as Sprite2D
		if is_instance_valid(spr):
			spr.visible = (cast_alpha > 0.01)
			spr.skew = skew_rad
			spr.scale = Vector2(1.0, base_scale_y * float(entry["stretch"]))
			spr.modulate.a = cast_alpha
		var oval: Polygon2D = entry["oval"] as Polygon2D
		if oval != null and is_instance_valid(oval):
			var bp: Vector2 = entry["base_pos"] as Vector2
			var rim_y: float = float(entry["rim_y"])
			var day_ratio: float = cast_alpha / 0.27 if cast_alpha > 0.01 else 0.0
			oval.position = bp + Vector2(sun_x * 2.5 * day_ratio, rim_y)
			oval.color.a = 0.18 if cast_alpha > 0.04 else 0.15

	for b in _buildings:
		var c_poly: Polygon2D = b["contact"] as Polygon2D
		var s_poly: Polygon2D = b["cast"] as Polygon2D
		var hw: float = float(b["hw"])
		var h: float = float(b["height"])
		if is_instance_valid(c_poly):
			c_poly.color.a = contact_alpha
		if is_instance_valid(s_poly):
			if cast_alpha <= 0.01:
				s_poly.visible = false
			else:
				s_poly.visible = true
				s_poly.color.a = cast_alpha
				var side_len: float = clampf(h * 0.28, 18.0, 28.0)
				var dx: float = sun_x * side_len
				var back_depth: float = 11.0 + absf(sun_x) * 8.0
				var dy_base: float = 4.0 + absf(sun_x) * 4.0
				if dx <= -1.5:
					# Sabah: evin HEM ARKASINA (-h - back_depth) HEM SOLUNA (-hw + dx) uzanan kesintisiz gölge!
					s_poly.polygon = PackedVector2Array([
						Vector2(-hw, 2.0),
						Vector2(-hw + dx, 2.0 - dy_base),
						Vector2(-hw + dx, -h - back_depth),
						Vector2(hw + dx, -h - back_depth),
						Vector2(hw, -h),
						Vector2(hw, 2.0)
					])
				elif dx >= 1.5:
					# Akşamüstü: evin HEM ARKASINA (-h - back_depth) HEM SAĞINA (+hw + dx) uzanan kesintisiz gölge!
					s_poly.polygon = PackedVector2Array([
						Vector2(-hw, 2.0),
						Vector2(-hw, -h),
						Vector2(-hw + dx, -h - back_depth),
						Vector2(hw + dx, -h - back_depth),
						Vector2(hw + dx, 2.0 - dy_base),
						Vector2(hw, 2.0)
					])
				else:
					# Öğlen: doğrudan evin arkasından taşan kısa gölge
					s_poly.polygon = PackedVector2Array([
						Vector2(-hw - 1.0, -h + 2.0),
						Vector2(-hw - 1.0, -h - back_depth),
						Vector2(hw + 1.0, -h - back_depth),
						Vector2(hw + 1.0, -h + 2.0)
					])

	for ov in _ovals:
		var p: Polygon2D = ov["poly"] as Polygon2D
		if is_instance_valid(p):
			var bp: Vector2 = ov["base_pos"] as Vector2
			var sm: float = float(ov["shift_mult"])
			var day_ratio: float = cast_alpha / 0.27 if cast_alpha > 0.01 else 0.0
			p.position = bp + Vector2(sun_x * 4.5 * sm * day_ratio, 0.0)
			p.scale = Vector2(1.0 + absf(sun_x) * 0.16 * day_ratio, 1.0)
			p.color.a = contact_alpha

static func _make_oval_polygon(rx: float, ry: float, segments: int = 12) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in segments:
		var ang: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
	poly.polygon = pts
	return poly
