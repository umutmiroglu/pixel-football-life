class_name FootballerStats
extends Resource

enum Position {
	CAM,  # 10 Numara / Ofansif Orta Saha
	ST,   # Santrfor / Bitirici
	WING  # Kanat (LW / RW)
}

@export var position: Position = Position.CAM
@export_range(1, 100) var speed: int = 65
@export_range(1, 100) var dribbling: int = 68
@export_range(1, 100) var passing: int = 66
@export_range(1, 100) var vision: int = 65
@export_range(1, 100) var positioning: int = 68
@export_range(1, 100) var shooting: int = 66
@export_range(1, 100) var curve: int = 68
@export_range(1, 100) var physical: int = 62
@export_range(1, 100) var stamina: int = 72
@export_range(1, 100) var marking: int = 62
@export_range(1, 100) var tackling: int = 62
@export_range(1, 100) var team_trust: int = 58
@export var is_physical_anomaly: bool = false

func get_position_code() -> String:
	match position:
		Position.CAM:
			return "CAM (10)"
		Position.ST:
			return "ST (9)"
		Position.WING:
			return "WING (11)"
	return "CAM"

func get_effective_speed() -> float:
	# GDD 2.4 Fizik-Hız Dengesi: Physical > 75 hızda hafif düşüş yaratır (Physical Anomaly hariç!)
	var penalty: float = 0.0
	if not is_physical_anomaly and physical > 75:
		penalty = float(physical - 75) * 0.45
	return clampf(float(speed) - penalty, 15.0, 100.0)

func _norm_stat(val: float) -> float:
	# 40..100 gercek futbolcu bandini tam oynanis araligina yayar — her +5 artis sahada bariz hissedilir!
	return clampf((val - 40.0) / 60.0, 0.0, 1.0)

func get_move_speed() -> float:
	var t: float = _norm_stat(get_effective_speed())
	return lerpf(58.0, 118.0, pow(t, 1.15))

func get_dribble_speed() -> float:
	var t: float = _norm_stat(get_effective_speed() * 0.50 + float(dribbling) * 0.50)
	return lerpf(50.0, 108.0, pow(t, 1.15))

func get_max_kick_speed() -> float:
	var t: float = _norm_stat(float(shooting))
	return lerpf(250.0, 540.0, pow(t, 1.18))

func get_max_spin() -> float:
	var t: float = _norm_stat(float(curve))
	return lerpf(0.45, 2.35, pow(t, 1.25))

func get_stamina_drain_multiplier() -> float:
	var t: float = _norm_stat(float(stamina))
	return lerpf(1.50, 0.52, t)

func get_pass_error_radians() -> float:
	var t: float = _norm_stat(float(passing))
	return lerpf(0.22, 0.004, pow(t, 1.10))

func get_vision_zoom_multiplier() -> float:
	# Görüş (Vision) arttıkça kamera sahaya daha yüksekten/genişten bakar (daha küçük zoom = daha geniş görüş!)
	return lerpf(1.08, 0.78, _norm_stat(float(vision)))

func get_vision_pass_lane_range() -> float:
	return lerpf(155.0, 385.0, _norm_stat(float(vision)))

func get_sweet_spot_width(fatigue_mult: float = 1.0, on_fire: bool = false) -> float:
	# Şut statı yükseldikçe salınan güç barındaki yeşil tatlı nokta belirgin büyür!
	var base_w: float = lerpf(0.08, 0.28, _norm_stat(float(shooting)))
	var bonus: float = 0.07 if on_fire else 0.0
	return clampf(base_w * clampf(fatigue_mult, 0.62, 1.0) + bonus, 0.07, 0.36)

func get_power_bar_speed() -> float:
	# Şut statı yüksek oyuncu güç barını daha sakin/kontrollü okur
	return lerpf(1.82, 1.08, _norm_stat(float(shooting)))

func get_nss_safe_radius(on_fire: bool = false) -> float:
	# Büyük NSS topunda (1.0 birim yarıçap) kırmızı ıska kenarının başladığı güvenli çember
	var base_r: float = lerpf(0.66, 0.92, _norm_stat(float(curve)))
	return clampf(base_r + (0.05 if on_fire else 0.0), 0.64, 0.96)

func get_nss_pressure_duration(nearest_def_dist: float) -> float:
	# Yalnızca savunmacı yakındayken (<= 78px) baskı halkası devreye girer; fizik statı süreyi uzatır!
	var base_sec: float = lerpf(1.30, 2.55, _norm_stat(float(physical)))
	var dist_mult: float = clampf(nearest_def_dist / 48.0, 0.78, 1.48)
	return clampf(base_sec * dist_mult, 1.18, 3.4)

func get_volley_window_sec() -> float:
	# Pozisyon alma yükseldikçe tek dokunuş vole / kafa zamanlama penceresi genişler
	return lerpf(0.20, 0.48, _norm_stat(float(positioning)))

func get_feint_cooldown_sec() -> float:
	# Top sürme yükseldikçe çalım bekleme süresi bariz kısalır
	return lerpf(1.75, 0.72, _norm_stat(float(dribbling)))

static func create_preset(
	p_speed: int,
	p_dribbling: int,
	p_passing: int,
	p_vision: int,
	p_positioning: int,
	p_shooting: int,
	p_curve: int,
	p_marking: int,
	p_tackling: int,
	p_trust: int,
	p_pos: Position = Position.CAM,
	p_physical: int = 64,
	p_stamina: int = 74
) -> FootballerStats:
	var s := FootballerStats.new()
	s.position = p_pos
	s.speed = clampi(p_speed, 1, 100)
	s.dribbling = clampi(p_dribbling, 1, 100)
	s.passing = clampi(p_passing, 1, 100)
	s.vision = clampi(p_vision, 1, 100)
	s.positioning = clampi(p_positioning, 1, 100)
	s.shooting = clampi(p_shooting, 1, 100)
	s.curve = clampi(p_curve, 1, 100)
	s.physical = clampi(p_physical, 1, 100)
	s.stamina = clampi(p_stamina, 1, 100)
	s.marking = clampi(p_marking, 1, 100)
	s.tackling = clampi(p_tackling, 1, 100)
	s.team_trust = clampi(p_trust, 1, 100)
	return s
