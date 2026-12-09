extends CanvasLayer

const SHADER_PATH: String = "res://assets/shaders/transition_mask.gdshader"
const MASKS_DIR: String = "res://assets/sprites/transitions/"
const TOAST_BG_PATH: String = "res://assets/sprites/icons/achievements/toast_dark_blank.png"
const ACH_DIR: String = "res://assets/sprites/icons/achievements/"

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _busy: bool = false
var _mask_cache: Dictionary[String, Texture2D] = {}

# Global 176x36 Gridwright Achievement Toast (sahne değişiminde bile akıcı kalır)
var _toast_root: Control = null
var _toast_badge: TextureRect = null
var _toast_title: Label = null
var _toast_sub: Label = null
var _toast_queue: Array[Dictionary] = []
var _toast_showing: bool = false

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_transition_rect()
	_build_achievement_toast()

func _build_transition_rect() -> void:
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	_rect.color = Color.WHITE

	if ResourceLoader.exists(SHADER_PATH):
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER_PATH) as Shader
		_mat.set_shader_parameter("progress", 0.0)
		_mat.set_shader_parameter("smoothness", 0.0)
		_mat.set_shader_parameter("fill_color", Color(0.02, 0.03, 0.06, 1.0))
		_mat.set_shader_parameter("invert", false)
		_rect.material = _mat
	add_child(_rect)

func _build_achievement_toast() -> void:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)

	_toast_root = Control.new()
	_toast_root.custom_minimum_size = Vector2(176.0, 36.0)
	_toast_root.size = Vector2(176.0, 36.0)
	_toast_root.position = Vector2(72.0, -44.0)
	_toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_root.visible = false
	holder.add_child(_toast_root)

	var bg := TextureRect.new()
	bg.size = Vector2(176.0, 36.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TOAST_BG_PATH):
		bg.texture = load(TOAST_BG_PATH) as Texture2D
	_toast_root.add_child(bg)

	_toast_badge = TextureRect.new()
	_toast_badge.position = Vector2(2.0, 2.0)
	_toast_badge.size = Vector2(32.0, 32.0)
	_toast_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_root.add_child(_toast_badge)

	_toast_title = Label.new()
	_toast_title.position = Vector2(40.0, 5.0)
	_toast_title.size = Vector2(130.0, 12.0)
	_toast_title.add_theme_font_size_override("font_size", 5)
	_toast_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34, 1.0))
	_toast_title.text = "BASARIM ACILDI!"
	_toast_root.add_child(_toast_title)

	_toast_sub = Label.new()
	_toast_sub.position = Vector2(40.0, 18.0)
	_toast_sub.size = Vector2(130.0, 14.0)
	_toast_sub.add_theme_font_size_override("font_size", 6)
	_toast_sub.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	_toast_sub.text = ""
	_toast_root.add_child(_toast_sub)

func is_transitioning() -> bool:
	return _busy

func _release_active_ui_focus() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.gui_release_focus()

func change_scene(
	target_path: String,
	mask_name: String = "circles_centre",
	half_duration: float = 0.26,
	fill_col: Color = Color(0.02, 0.03, 0.06, 1.0)
) -> void:
	if _busy:
		return
	if _mat == null or not ResourceLoader.exists(target_path):
		_release_active_ui_focus()
		get_tree().change_scene_to_file.call_deferred(target_path)
		return
	_run_transition(target_path, false, mask_name, half_duration, fill_col)

func reload_scene(
	mask_name: String = "diamonds_diagonal",
	half_duration: float = 0.28,
	fill_col: Color = Color(0.02, 0.03, 0.06, 1.0)
) -> void:
	if _busy:
		return
	if _mat == null:
		_release_active_ui_focus()
		get_tree().reload_current_scene.call_deferred()
		return
	_run_transition("", true, mask_name, half_duration, fill_col)

func _run_transition(target_path: String, is_reload: bool, mask_name: String, half_dur: float, fill_col: Color) -> void:
	_busy = true
	Engine.time_scale = 1.0
	_release_active_ui_focus()
	var mask_tex: Texture2D = _get_mask(mask_name)
	if mask_tex != null and _mat != null:
		_mat.set_shader_parameter("mask_pixel", mask_tex)
	if _mat != null:
		_mat.set_shader_parameter("fill_color", fill_col)
		_mat.set_shader_parameter("invert", false)
		_mat.set_shader_parameter("progress", 0.0)
	if is_instance_valid(_rect):
		_rect.visible = true
		_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var tw_in := create_tween()
	tw_in.tween_method(_set_progress, 0.0, 1.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_in.finished
	if not is_inside_tree():
		_busy = false
		return

	_release_active_ui_focus()
	if is_reload:
		get_tree().reload_current_scene.call_deferred()
	else:
		get_tree().change_scene_to_file.call_deferred(target_path)

	await get_tree().process_frame
	if not is_inside_tree():
		_busy = false
		return
	await get_tree().process_frame
	if not is_inside_tree():
		_busy = false
		return

	var keep_center_open: bool = (mask_name == "doors_horizontal" or mask_name == "eyelids")
	if _mat != null:
		_mat.set_shader_parameter("invert", not keep_center_open)

	var tw_out := create_tween()
	tw_out.tween_method(_set_progress, 1.0, 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_out.finished
	if not is_inside_tree():
		_busy = false
		return

	if is_instance_valid(_rect):
		_rect.visible = false
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func _set_progress(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("progress", v)

func _get_mask(mask_name: String) -> Texture2D:
	if _mask_cache.has(mask_name):
		return _mask_cache[mask_name]
	var path: String = "%s%s.png" % [MASKS_DIR, mask_name]
	if not ResourceLoader.exists(path):
		path = MASKS_DIR + "circles_centre.png"
	var tex := load(path) as Texture2D
	if tex != null:
		_mask_cache[mask_name] = tex
	return tex

func enqueue_achievement_toast(ach_id: String, title_txt: String) -> void:
	_toast_queue.append({ "id": ach_id, "title": title_txt })
	if not _toast_showing:
		_play_next_toast()

func _play_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_showing = false
		return
	_toast_showing = true
	var item: Dictionary = _toast_queue.pop_front() as Dictionary
	var aid: String = str(item.get("id", "first_goal"))
	var b_path: String = "%s%s_unlocked.png" % [ACH_DIR, aid]
	if ResourceLoader.exists(b_path):
		_toast_badge.texture = load(b_path) as Texture2D
	_toast_title.text = "BASARIM ACILDI!"
	_toast_sub.text = str(item.get("title", "Basarim"))
	_toast_root.position = Vector2(72.0, -42.0)
	_toast_root.visible = true

	SoundFX.play_achievement()

	var tw := create_tween()
	tw.tween_property(_toast_root, "position:y", 6.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(_toast_root, "position:y", -42.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	_toast_root.visible = false
	_play_next_toast()
