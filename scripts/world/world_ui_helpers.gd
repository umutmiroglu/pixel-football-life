class_name WorldUIHelpers
extends RefCounted

# Ic mekan ve kasaba sahnelerinde ortak kullanilan okunakli toast bildirimi (uzunluga gore dinamik sure!)
static func show_toast(
	host: Node,
	toast_label: Label,
	prev_tween: Tween,
	msg: String,
	col: Color
) -> Tween:
	if toast_label == null:
		return prev_tween
	toast_label.text = msg
	toast_label.modulate = col
	toast_label.modulate.a = 1.0
	toast_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.95))
	toast_label.add_theme_constant_override("outline_size", 2)
	if prev_tween != null and prev_tween.is_valid():
		prev_tween.kill()
	var hold_sec: float = clampf(2.6 + float(msg.length()) * 0.045, 4.2, 7.8)
	var tw: Tween = host.create_tween()
	tw.tween_interval(hold_sec)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.55)
	return tw

# Ortalanmis pixel-panel modal kutusu (export .pck anchor guvenligiyle!)
static func create_centered_modal(
	parent_root: Control,
	node_name: String,
	half_size: Vector2,
	padding: Vector4 = Vector4(8.0, 6.0, 8.0, 6.0)
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	PixelUITheme.apply_modern_panel(panel, "panel", padding)
	parent_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = -half_size.x
	panel.offset_top = -half_size.y
	panel.offset_right = half_size.x
	panel.offset_bottom = half_size.y
	return panel
