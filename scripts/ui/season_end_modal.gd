class_name SeasonEndModal
extends PanelContainer

signal negotiate_requested()
signal next_season_requested()

@onready var title_label: Label = %SeasonEndTitle
@onready var summary_label: Label = %SeasonEndSummary
@onready var negotiate_btn: Button = %SeasonNegotiateBtn
@onready var next_season_btn: Button = %SeasonContinueBtn

var _trophy_row: HBoxContainer = null
var _stats_panel: PanelContainer = null
var _stats_rtl: RichTextLabel = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	visible = false
	offset_left = -148.0
	offset_top = -80.0
	offset_right = 148.0
	offset_bottom = 80.0
	PixelUITheme.apply_modern_panel(self, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	PixelUITheme.apply_secondary_button(negotiate_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_primary_button(next_season_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	negotiate_btn.pressed.connect(_on_negotiate_pressed)
	next_season_btn.pressed.connect(_on_next_season_pressed)
	_build_showcase_widgets()

func _build_showcase_widgets() -> void:
	var vb: VBoxContainer = $VBox as VBoxContainer
	if vb == null:
		return
	vb.add_theme_constant_override("separation", 3)
	title_label.add_theme_font_size_override("font_size", 7)
	summary_label.visible = false

	_trophy_row = HBoxContainer.new()
	_trophy_row.name = "TrophyShowcaseRow"
	_trophy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_trophy_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_trophy_row.add_theme_constant_override("separation", 4)
	vb.add_child(_trophy_row)
	vb.move_child(_trophy_row, 1)

	_stats_panel = PanelContainer.new()
	_stats_panel.name = "SeasonStatsPanel"
	PixelUITheme.apply_inset_panel(_stats_panel, Vector4(5.0, 3.0, 5.0, 3.0))
	vb.add_child(_stats_panel)
	vb.move_child(_stats_panel, 2)

	_stats_rtl = RichTextLabel.new()
	_stats_rtl.bbcode_enabled = true
	_stats_rtl.fit_content = true
	_stats_rtl.scroll_active = false
	_stats_rtl.add_theme_font_size_override("normal_font_size", 5)
	_stats_rtl.add_theme_font_size_override("bold_font_size", 5)
	_stats_panel.add_child(_stats_rtl)

	negotiate_btn.add_theme_font_size_override("font_size", 6)
	next_season_btn.add_theme_font_size_override("font_size", 5)

func open_season_end() -> void:
	visible = true
	var awards: Dictionary = GameState.evaluate_season_awards()
	var rank: int = int(awards.get("rank", GameState.get_player_league_rank()))
	var total_prize: int = int(awards.get("total_prize", 400))
	var won_awards: Array = awards.get("won_awards", []) as Array
	var is_city: bool = str(awards.get("tier", GameState.current_club_tier)) == "city"

	if not won_awards.is_empty():
		MusicManager.play_jingle(&"victory")

	if is_city:
		title_label.text = "SEZON %d — RESMI ODUL GALASI VITRINI" % GameState.season
		title_label.modulate = Color(1.0, 0.90, 0.30, 1.0)
	elif not won_awards.is_empty():
		title_label.text = "SEZON %d — KASABA KUPA TORENI" % GameState.season
		title_label.modulate = Color(1.0, 0.90, 0.30, 1.0)
	else:
		title_label.text = "SEZON %d — SEZON SONU MUHASEBESI" % GameState.season
		title_label.modulate = Color(0.62, 0.92, 1.0, 1.0)

	for c in _trophy_row.get_children():
		c.queue_free()

	if won_awards.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		PixelUITheme.apply_inset_panel(empty_card, Vector4(6.0, 5.0, 6.0, 5.0))
		var empty_lbl := Label.new()
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 5)
		empty_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96, 1.0))
		empty_lbl.text = (
			"Bu sezon vitrine kupa girmedi (%d. sira).\n"
			+ "Ligin Gol Krali: %s (%s — %d Gol)\n"
			+ "Katilim ve Lig Primi: +%d TL"
		) % [
			rank,
			str(awards.get("top_scorer_name", "-")),
			str(awards.get("top_scorer_club", "-")),
			int(awards.get("top_scorer_goals", 0)),
			total_prize
		]
		empty_card.add_child(empty_lbl)
		_trophy_row.add_child(empty_card)
	else:
		var delay_idx: int = 0
		for aw_v in won_awards:
			var aw: Dictionary = aw_v as Dictionary
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			PixelUITheme.apply_inset_panel(card, Vector4(4.0, 3.0, 4.0, 3.0))
			var cvb := VBoxContainer.new()
			cvb.alignment = BoxContainer.ALIGNMENT_CENTER
			cvb.add_theme_constant_override("separation", 2)
			card.add_child(cvb)

			var spr_path: String = str(aw.get("sprite", ""))
			if ResourceLoader.exists(spr_path):
				var ico := TextureRect.new()
				ico.texture = load(spr_path) as Texture2D
				ico.custom_minimum_size = Vector2(24.0, 24.0)
				ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				cvb.add_child(ico)

			var aw_title := Label.new()
			aw_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			aw_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			aw_title.add_theme_font_size_override("font_size", 5)
			aw_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34, 1.0))
			aw_title.text = str(aw.get("title", "Kupa"))
			cvb.add_child(aw_title)

			var aw_sub := Label.new()
			aw_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			aw_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			aw_sub.add_theme_font_size_override("font_size", 4)
			aw_sub.add_theme_color_override("font_color", Color(0.76, 0.96, 0.80, 1.0))
			aw_sub.text = "%s\n+%d TL" % [str(aw.get("subtitle", "")), int(aw.get("prize", 0))]
			cvb.add_child(aw_sub)

			card.modulate.a = 0.0
			_trophy_row.add_child(card)
			var tw := create_tween()
			tw.tween_interval(0.14 * float(delay_idx))
			tw.tween_property(card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			delay_idx += 1

	var perf: Dictionary = GameState.get_recent_season_performance_tier()
	var city_open: bool = bool(perf.get("qualified_for_city", false))
	var transfer_hint: String = "[color=#5cff7a]Transfer Piyasasi: Buyuk Sehir kulupleri kapida![/color]" if city_open else "[color=#ffb86c]Transfer Piyasasi: Sadece Kasaba kulupleri ilgili (Sehir icin daha iyi sezon lazim).[/color]"
	_stats_rtl.text = (
		"[center][b]%s (%s)[/b] — Lig: [color=#ffe66d]#%d[/color] | Prim: [color=#5cff7a]+%d TL[/color]\n"
		+ "Mac: %d | Gol: %d | Asist: %d | Ort: %.1f | MVP: %d | Nakit: %d TL\n"
		+ "%s[/center]"
	) % [
		GameState.current_club_name, GameState.current_country_code, rank, total_prize,
		GameState.season_matches, GameState.season_goals, GameState.season_assists,
		float(awards.get("avg_rating", GameState.get_season_average_rating())),
		int(awards.get("mvps", GameState.season_mvp_count)),
		GameState.cash,
		transfer_hint
	]

	negotiate_btn.text = "Sozlesme / Transfer Masasi (Pazarlik Gucu x%.2f)" % float(perf.get("leverage_mult", 1.0))
	next_season_btn.grab_focus()

func _on_negotiate_pressed() -> void:
	visible = false
	negotiate_requested.emit()

func _on_next_season_pressed() -> void:
	visible = false
	next_season_requested.emit()
