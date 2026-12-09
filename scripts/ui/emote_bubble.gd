class_name EmoteBubble
extends Node2D

const EMOTE_TEXTURES: Dictionary = {
	"!": "res://assets/sprites/ui/emotes/emote_exclaim.png",
	"!!": "res://assets/sprites/ui/emotes/emote_double_exclaim.png",
	"shock": "res://assets/sprites/ui/emotes/emote_double_exclaim.png",
	"?": "res://assets/sprites/ui/emotes/emote_question.png",
	"...": "res://assets/sprites/ui/emotes/emote_dots.png",
	"angry": "res://assets/sprites/ui/emotes/emote_angry.png",
	"mad": "res://assets/sprites/ui/emotes/emote_angry.png",
	"heart": "res://assets/sprites/ui/emotes/emote_heart.png",
	"love": "res://assets/sprites/ui/emotes/emote_heart.png",
	"sweat": "res://assets/sprites/ui/emotes/emote_sweat.png",
	"nervous": "res://assets/sprites/ui/emotes/emote_sweat.png",
	"awkward": "res://assets/sprites/ui/emotes/emote_sweat.png",
}

var _bg: PanelContainer = null
var _lbl: Label = null
var _spr: Sprite2D = null

static func spawn_on(target: Node2D, kind: String, duration: float = 0.95) -> EmoteBubble:
	if target == null or not is_instance_valid(target):
		return null
	var eb := EmoteBubble.new()
	eb.position = Vector2(0.0, -24.0)
	eb.z_as_relative = false
	eb.z_index = 35
	target.add_child(eb)
	eb._play(kind, duration)
	return eb

func _play(kind: String, duration: float) -> void:
	var key: String = kind.to_lower()
	var tex_path: String = str(EMOTE_TEXTURES.get(key, ""))
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path) as Texture2D
		if tex != null:
			_spr = Sprite2D.new()
			_spr.texture = tex
			_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_spr.position = Vector2(0.0, -4.0)
			add_child(_spr)
			_run_pop_tween(duration)
			return

	var is_heart: bool = false
	var txt: String = "!"
	var col: Color = Color(1.0, 0.72, 0.16, 1.0)
	match key:
		"!":
			txt = "!"
			col = Color(1.0, 0.72, 0.14, 1.0)
		"!!", "shock":
			txt = "!!"
			col = Color(1.0, 0.24, 0.24, 1.0)
		"?":
			txt = "?"
			col = Color(0.22, 0.72, 0.96, 1.0)
		"...":
			txt = "..."
			col = Color(0.38, 0.44, 0.56, 1.0)
		"heart", "love":
			is_heart = true
			col = Color(0.96, 0.24, 0.44, 1.0)
		"angry", "mad":
			txt = "#!"
			col = Color(0.94, 0.22, 0.20, 1.0)
		"sweat", "nervous", "awkward":
			txt = "';"
			col = Color(0.34, 0.76, 1.0, 1.0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.98, 0.95, 0.96)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.12, 0.14, 0.20, 0.96)
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_right = 3
	style.corner_radius_bottom_left = 3
	style.content_margin_left = 3.0
	style.content_margin_right = 3.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0

	_bg = PanelContainer.new()
	_bg.add_theme_stylebox_override("panel", style)
	_bg.position = Vector2(-9.0, -10.0)
	_bg.custom_minimum_size = Vector2(18.0, 13.0)
	add_child(_bg)

	# Minik piksel konuşma kuyruğu
	var tail := ColorRect.new()
	tail.color = Color(0.12, 0.14, 0.20, 0.96)
	tail.size = Vector2(3.0, 3.0)
	tail.position = Vector2(-1.5, 2.0)
	add_child(tail)

	var tail_in := ColorRect.new()
	tail_in.color = Color(0.98, 0.98, 0.95, 0.96)
	tail_in.size = Vector2(2.0, 2.0)
	tail_in.position = Vector2(-1.0, 1.0)
	add_child(tail_in)

	if is_heart:
		var tr := TextureRect.new()
		tr.texture = _build_pixel_heart(col)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tr.custom_minimum_size = Vector2(9.0, 8.0)
		_bg.add_child(tr)
	else:
		_lbl = Label.new()
		_lbl.text = txt
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.add_theme_font_size_override("font_size", 6)
		_lbl.add_theme_color_override("font_color", col)
		_bg.add_child(_lbl)

	_run_pop_tween(duration)

func _run_pop_tween(duration: float) -> void:
	scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "position:y", -28.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(duration - 0.35, 0.25))
	tw.tween_property(self, "modulate:a", 0.0, 0.20)
	tw.tween_callback(queue_free)

static func _build_pixel_heart(col: Color) -> ImageTexture:
	var rows: PackedStringArray = PackedStringArray([
		".##.##.",
		"#######",
		"#######",
		".#####.",
		"..###..",
		"...#..."
	])
	var img := Image.create(7, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var hi: Color = col.lightened(0.32)
	for y in range(rows.size()):
		var r: String = rows[y]
		for x in range(r.length()):
			if r[x] == "#":
				img.set_pixel(x, y, hi if (x == 1 and y == 1) else col)
	return ImageTexture.create_from_image(img)
