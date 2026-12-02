extends Node3D

## ダイストレイのサイズ
const TRAY_HALF_SIZE := 5.5
const WALL_HEIGHT := 12.0

## 通常モードの進行定数
const START_DICE_COUNT := 2
const TARGET_DICE_COUNT := 6

const TARGET_FACE: int = 6
const INTRO_ROLL_LIMIT: int = 4

enum GameState {
	PLAYING,
	GAME_CLEAR,
}

## ゲーム・進行状態
var game_state: int = GameState.PLAYING
var is_intro_mode: bool = true
var is_transitioning_intro: bool = false
var dice_list: Array[Dice3D] = []
var sim_dice_list: Array[Dice3D] = []
var dice_count: int = START_DICE_COUNT
var pending_dice_add: bool = false
var _saved_clear_dice_transforms: Array[Dictionary] = []

const DICE_VALUES: Array[float] = [0.10, 0.50, 1.00, 5.00, 10.00]
var points: float = 0.0
var point_multiplier: float = 1.0
var roll_count: int = 0
var zorome_count: int = 0
var _game_start_msec: int = 0

## 確率重み（各目1~6の重み、初期値100.0）
var face_weights: Dictionary = {1: 100.0, 2: 100.0, 3: 100.0, 4: 100.0, 5: 100.0, 6: 100.0}

## 強化レベル
var lv_fav_up: int = 0
var lv_speed_up: int = 0
var lv_match_bonus_up: int = 0
var lv_dice_value_up: int = 0
var debug_free_shop: bool = false
var is_debug_enabled: bool = false
var _debug_force_zorome: bool = false

## ロール・リプレイ制御
var is_rolling: bool = false
var is_presimulating: bool = false
var is_waiting_settle_delay: bool = false
var is_calculating_score: bool = false
var settle_delay_timer: float = 0.0
var replay_frame_float: float = 0.0
var replay_max_frames: int = 0
var planned_faces: Array[int] = []

## 物理・シムパラメータ
var bounce_value: float = 0.35
var throw_power: float = 1.0
var sim_speed_scale: float = 2.0

## 出目統計
var face_counts := {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}

## 効果音（プロシージャル生成）
var _sfx_tick: AudioStreamPlayer
var _sfx_heavy_tick: AudioStreamPlayer
var _sfx_charge: AudioStreamPlayer
var _sfx_impact: AudioStreamPlayer
var _sfx_heavy_impact_pool: Array[AudioStreamPlayer] = []
var _heavy_impact_idx: int = 0
var _sfx_sub_tap_pool: Array[AudioStreamPlayer] = []
var _sub_tap_idx: int = 0
var _sfx_bounce_pool: Array[AudioStreamPlayer] = []
var _bounce_pool_idx: int = 0
const BGM_VOLUME_DB := -4.5

var _bgm_player: AudioStreamPlayer
var _dice_icon_textures: Dictionary = {}
var _main_cam: Camera3D

## UI参照（メインHUD）
var _lbl_stat_roll: Label
var _lbl_stat_chance: Label
var _lbl_stat_speed: Label
var _lbl_stat_match: Label
var _lbl_stat_value: Label
var _lbl_points: Label
var _lbl_pt_gain: Label
var _panel_shop: Control
var _panel_stage: Control
var _panel_pts: Control
var _panel_score: Control
var _hbox_roll_faces: HBoxContainer
var _result_dice_icons: Array[TextureRect] = []
var _result_dice_wave_time: float = 0.0
var _vbox_calc_add: VBoxContainer
var _vbox_calc_mult: VBoxContainer
var _sep_calc_total: HSeparator
var _lbl_calc_total: Label
var _btn_roll: Button
var _btn_fav_up: Button
var _btn_speed_up: Button
var _btn_match_bonus_up: Button
var _btn_dice_value_up: Button
var _btn_debug_free: Button
var _btn_debug_clear: Button
var _btn_debug_title: Button
var _btn_debug_reset_save: Button

const SAVE_PATH := "user://save_data.json"

const START_CAM_POS := Vector3(0.0, 14.5, 13.15)
const START_CAM_LOOK := Vector3(0.0, 0.0, 1.15)
const TITLE_CAM_POS := Vector3(0.0, 7.8, 15.2)
const TITLE_CAM_LOOK := Vector3(0.0, 1.35, 0.0)
var _button_theme: Theme
var _dialogue_theme: Theme
var _jp_font: Font
var _narrator_shadow: TextureRect
var _narrator_vbox: Control
var _narrator_lines: Array[Label] = []
var _narrator_seq_id: int = 0
var _narrator_tween: Tween
var _is_narrator_busy: bool = false
var _last_narrator_pick: Dictionary = {}
var _played_narrator_keys: Dictionary = {}
var _near_miss_last_played_msec: int = -1
var _last_any_narrator_msec: int = -1
var _last_interact_msec: int = -1

## UI参照（ぞろ目演出オーバーレイ：最前面レイヤー）
var _zorome_layer: CanvasLayer
var _zorome_dim: ColorRect
var _zorome_flash: ColorRect
var _clear_halo_rect: ColorRect
var _clear_halo_mat: ShaderMaterial
var _zorome_viewport: SubViewport
var _zorome_cam: Camera3D
var _zorome_dice_root: Node3D
var _zorome_title_root: Node3D
var _zorome_title_chars: Array[MeshInstance3D] = []
var _zorome_title_mat: StandardMaterial3D
var _zorome_wave_time: float = 0.0
var _zorome_float_time: float = 0.0
var _zorome_float_blend: float = 1.0
var _zorome_float_dice: Array[Dictionary] = []
var _is_zorome_title_animating: bool = false
var _zorome_particles: CPUParticles3D
var _zorome_ring: MeshInstance3D
var _zorome_ring_mat: StandardMaterial3D
var _zorome_calc_box: Control
var _vbox_z_add: VBoxContainer
var _vbox_z_mult: VBoxContainer
var _sep_z_total: HSeparator
var _lbl_z_total: Label
var _zorome_gain_box: HBoxContainer
var _lbl_z_gain: Label
var _zorome_gain_svc: SubViewportContainer
var _zorome_gain_die: Dice3D
var _zorome_gain_ring: MeshInstance3D
var _zorome_gain_ring_mat: StandardMaterial3D
var _zorome_gain_particles: CPUParticles3D
var _clear_dialogue_vbox: VBoxContainer
var _btn_zorome_ok: Button

## UI参照（モーダル）
var _modal_clear: ColorRect
var _lbl_clear_summary: Label

## UI参照（タイトル・暗転フェード）
var _title_layer: CanvasLayer
var _title_screen: ColorRect
var _fade_rect: ColorRect
var _is_title_transitioning: bool = false


func _ready() -> void:
	randomize()
	GameTexts.init_translations("ja")
	get_tree().set_auto_accept_quit(false)
	_game_start_msec = Time.get_ticks_msec()
	_setup_audio()
	_setup_environment()
	_setup_tray()
	_setup_ui()
	_setup_zorome_overlay()
	_setup_title_and_fade()
	_setup_chromatic_aberration()
	if _fade_rect:
		_fade_rect.color.a = 1.0
	if not _load_game():
		_start_new_game()
	if _fade_rect:
		_fade_in_from_black()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save_game()


func _serialize_dice_list(list: Array[Dice3D]) -> Array:
	var arr: Array = []
	for d in list:
		if not is_instance_valid(d):
			continue
		var mesh_b := d._mesh_inst.transform.basis if d._mesh_inst else Basis.IDENTITY
		var q := (d.global_transform.basis * mesh_b).get_rotation_quaternion()
		arr.append({
			"pos": [d.global_position.x, d.global_position.y, d.global_position.z],
			"quat": [q.x, q.y, q.z, q.w],
			"tier": d.material_tier,
		})
	return arr


func _serialize_clear_transforms() -> Array:
	var arr: Array = []
	for item in _saved_clear_dice_transforms:
		var p: Vector3 = item["pos"]
		var q := (item["basis"] as Basis).get_rotation_quaternion()
		arr.append({
			"pos": [p.x, p.y, p.z],
			"quat": [q.x, q.y, q.z, q.w],
			"tier": int(item["tier"]),
		})
	return arr


func _deserialize_clear_transforms(raw: Array) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for entry in raw:
		if not (entry is Dictionary):
			continue
		var p: Array = entry.get("pos", [0.0, 0.61, 0.0])
		var q: Array = entry.get("quat", [0.0, 0.0, 0.0, 1.0])
		if p.size() < 3 or q.size() < 4:
			continue
		res.append({
			"pos": Vector3(float(p[0]), float(p[1]), float(p[2])),
			"basis": Basis(Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3]))),
			"tier": int(entry.get("tier", 0)),
		})
	return res


func _apply_saved_dice_transforms(raw: Array) -> void:
	if raw.size() != dice_list.size():
		return
	for i in range(dice_list.size()):
		var entry = raw[i]
		if not (entry is Dictionary):
			continue
		var p: Array = entry.get("pos", [])
		var q: Array = entry.get("quat", [])
		if p.size() < 3 or q.size() < 4:
			continue
		var d := dice_list[i]
		d.set_material_tier(int(entry.get("tier", lv_dice_value_up)))
		d.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		d.global_transform.basis = Basis(Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])))
		if d._mesh_inst:
			d._mesh_inst.transform.basis = Basis.IDENTITY


func _get_save_phase() -> String:
	if game_state == GameState.GAME_CLEAR or (_title_screen and _title_screen.visible):
		return "TITLE"
	if is_intro_mode:
		return "INTRO"
	return "PLAYING"


func _save_game() -> void:
	var phase := _get_save_phase()
	var fc := {}
	for f in range(1, 7):
		fc[str(f)] = int(face_counts.get(f, 0))
	var data := {
		"version": 1,
		"phase": phase,
		"dice_count": dice_count,
		"pending_dice_add": pending_dice_add,
		"points": points,
		"roll_count": roll_count,
		"zorome_count": zorome_count,
		"elapsed_sec": maxf(0.0, float(Time.get_ticks_msec() - _game_start_msec) / 1000.0),
		"lv_fav_up": lv_fav_up,
		"lv_speed_up": lv_speed_up,
		"lv_match_bonus_up": lv_match_bonus_up,
		"lv_dice_value_up": lv_dice_value_up,
		"debug_free_shop": debug_free_shop,
		"face_counts": fc,
		"played_narrator_keys": _played_narrator_keys.keys(),
		"dice_transforms": _serialize_dice_list(dice_list),
		"clear_dice_transforms": _serialize_clear_transforms(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func _load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	var phase := String(data.get("phase", "INTRO"))

	if phase == "TITLE":
		_start_new_game(false, false)
		game_state = GameState.GAME_CLEAR
		_saved_clear_dice_transforms = _deserialize_clear_transforms(data.get("clear_dice_transforms", []))
		_set_title_camera_and_bg(_saved_clear_dice_transforms.size() == TARGET_DICE_COUNT)
		if _title_screen:
			_title_screen.modulate.a = 1.0
			_title_screen.visible = true
		return true

	if phase == "INTRO":
		_start_new_game(true, false)
		roll_count = mini(int(data.get("roll_count", 0)), INTRO_ROLL_LIMIT - 1)
		var elapsed_sec := float(data.get("elapsed_sec", 0.0))
		_game_start_msec = Time.get_ticks_msec() - int(elapsed_sec * 1000.0)
		var fc: Dictionary = data.get("face_counts", {})
		for k in range(1, 7):
			face_counts[k] = int(fc.get(str(k), 0))
		_apply_saved_dice_transforms(data.get("dice_transforms", []))
		_update_ui()
		return true

	# PLAYING（通常画面）
	_start_new_game(false, false)
	is_intro_mode = false
	is_transitioning_intro = false
	game_state = GameState.PLAYING
	dice_count = clampi(int(data.get("dice_count", START_DICE_COUNT)), START_DICE_COUNT, TARGET_DICE_COUNT)
	pending_dice_add = bool(data.get("pending_dice_add", false))
	points = float(data.get("points", 0.0))
	roll_count = int(data.get("roll_count", 0))
	zorome_count = int(data.get("zorome_count", 0))
	var elapsed_sec_p := float(data.get("elapsed_sec", 0.0))
	_game_start_msec = Time.get_ticks_msec() - int(elapsed_sec_p * 1000.0)
	lv_fav_up = int(data.get("lv_fav_up", 0))
	lv_speed_up = int(data.get("lv_speed_up", 0))
	lv_match_bonus_up = int(data.get("lv_match_bonus_up", 0))
	lv_dice_value_up = int(data.get("lv_dice_value_up", 0))
	debug_free_shop = bool(data.get("debug_free_shop", false))
	_recalc_face_weights()
	sim_speed_scale = 2.0 * pow(1.1, float(lv_speed_up))

	var fc_p: Dictionary = data.get("face_counts", {})
	for k in range(1, 7):
		face_counts[k] = int(fc_p.get(str(k), 0))
	for n_key in data.get("played_narrator_keys", []):
		_played_narrator_keys[String(n_key)] = true

	_rebuild_dice()
	_apply_saved_dice_transforms(data.get("dice_transforms", []))

	if _main_cam:
		_main_cam.global_position = START_CAM_POS
		_main_cam.look_at(START_CAM_LOOK, Vector3.UP)
		_main_cam.global_position.x = 2.2
	if _btn_roll:
		_btn_roll.anchor_left = 0.41
		_btn_roll.anchor_right = 0.41
		_btn_roll.visible = true
		_btn_roll.modulate.a = 1.0
	if _narrator_vbox:
		_narrator_vbox.anchor_left = 0.41
		_narrator_vbox.anchor_right = 0.41
	for p: Control in [_panel_shop, _panel_stage, _panel_pts]:
		if p:
			p.visible = true
			p.modulate.a = 1.0
	_last_any_narrator_msec = Time.get_ticks_msec()
	_last_interact_msec = Time.get_ticks_msec()
	_update_ui()
	return true


func _delete_save_and_reset() -> void:
	if is_rolling or is_presimulating or is_waiting_settle_delay or is_calculating_score or is_transitioning_intro or _is_title_transitioning:
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_saved_clear_dice_transforms.clear()
	_start_new_game(true, true)


func _fade_in_from_black() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(0.45).timeout
	if _fade_rect:
		var tw_start := create_tween()
		tw_start.tween_property(_fade_rect, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _setup_audio() -> void:
	_sfx_tick = AudioStreamPlayer.new()
	_sfx_tick.stream = _create_wood_tick_wav()
	_sfx_tick.volume_db = -4.0
	add_child(_sfx_tick)

	_sfx_heavy_tick = AudioStreamPlayer.new()
	_sfx_heavy_tick.stream = _create_heavy_tick_wav()
	_sfx_heavy_tick.volume_db = -2.0
	add_child(_sfx_heavy_tick)

	_sfx_charge = AudioStreamPlayer.new()
	_sfx_charge.stream = _create_charge_swell_wav()
	_sfx_charge.volume_db = 2.0
	add_child(_sfx_charge)

	_sfx_impact = AudioStreamPlayer.new()
	_sfx_impact.stream = _create_impact_wav()
	_sfx_impact.volume_db = 2.0
	add_child(_sfx_impact)

	var heavy_impact_wav := _create_heavy_impact_wav()
	for i in range(4):
		var hip := AudioStreamPlayer.new()
		hip.stream = heavy_impact_wav
		hip.volume_db = 3.0
		add_child(hip)
		_sfx_heavy_impact_pool.append(hip)

	var sub_tap_wav := _create_sub_tap_wav()
	for i in range(4):
		var stp := AudioStreamPlayer.new()
		stp.stream = sub_tap_wav
		stp.volume_db = 1.5
		add_child(stp)
		_sfx_sub_tap_pool.append(stp)

	var bounce_wav := _create_dice_bounce_wav()
	for i in range(8):
		var bp := AudioStreamPlayer.new()
		bp.stream = bounce_wav
		add_child(bp)
		_sfx_bounce_pool.append(bp)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = _create_minimal_bgm_wav()
	_bgm_player.volume_db = BGM_VOLUME_DB
	add_child(_bgm_player)
	_bgm_player.play()


func _create_minimal_bgm_wav() -> AudioStreamWAV:
	var rate := 22050
	var bar_dur := 2.8
	var num_bars := 24
	var dur := bar_dur * float(num_bars)
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)

	# 24小節(約67秒)のミニマル循環:
	# A (0~7):  Fmaj9 - Em7 - Dm9 - Cmaj9 - Fmaj9 - Em7 - Am9 - G6
	# B (8~15): Bbmaj7 - Am7 - Gm9 - C9sus4 - Fmaj9 - Dm7 - Gm7 - C13sus4
	# C (16~23): Dm9 - Am7 - Bbmaj7 - Fmaj9 - Gm9 - Am7 - Bbmaj7 - C13sus4（音数を抜いた静かな橋渡し）
	var chords := [
		# Aセクション (0~7)
		{"bass": 87.31, "pad": [174.61, 261.63, 329.63, 392.00], "arp": [349.23, 440.00, 523.25, 659.25, 523.25, 440.00, 392.00, 329.63]},
		{"bass": 82.41, "pad": [164.81, 246.94, 293.66, 392.00], "arp": [329.63, 392.00, 493.88, 587.33, 493.88, 392.00, 329.63, 293.66]},
		{"bass": 73.42, "pad": [146.83, 220.00, 261.63, 329.63], "arp": [293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 329.63, 261.63]},
		{"bass": 65.41, "pad": [130.81, 196.00, 246.94, 293.66], "arp": [261.63, 329.63, 392.00, 493.88, 392.00, 329.63, 293.66, 246.94]},
		{"bass": 87.31, "pad": [174.61, 261.63, 329.63, 392.00], "arp": [349.23, 440.00, 523.25, 659.25, 587.33, 523.25, 440.00, 392.00]},
		{"bass": 82.41, "pad": [164.81, 246.94, 293.66, 392.00], "arp": [329.63, 440.00, 493.88, 587.33, 493.88, 440.00, 392.00, 329.63]},
		{"bass": 110.00, "pad": [220.00, 261.63, 329.63, 493.88], "arp": [440.00, 523.25, 659.25, 783.99, 659.25, 523.25, 493.88, 440.00]},
		{"bass": 98.00, "pad": [196.00, 246.94, 293.66, 329.63], "arp": [392.00, 493.88, 587.33, 659.25, 587.33, 493.88, 440.00, 392.00]},
		# Bセクション (8~15)
		{"bass": 116.54, "pad": [174.61, 220.00, 261.63, 293.66], "arp": [466.16, 587.33, 698.46, 880.00, 698.46, 587.33, 523.25, 440.00]},
		{"bass": 110.00, "pad": [164.81, 196.00, 246.94, 329.63], "arp": [440.00, 523.25, 659.25, 783.99, 659.25, 523.25, 440.00, 392.00]},
		{"bass": 98.00, "pad": [146.83, 196.00, 233.08, 349.23], "arp": [392.00, 466.16, 587.33, 698.46, 587.33, 466.16, 440.00, 349.23]},
		{"bass": 65.41, "pad": [130.81, 196.00, 233.08, 293.66], "arp": [261.63, 349.23, 392.00, 466.16, 587.33, 466.16, 392.00, 349.23]},
		{"bass": 87.31, "pad": [174.61, 220.00, 261.63, 329.63], "arp": [349.23, 440.00, 523.25, 659.25, 523.25, 440.00, 392.00, 349.23]},
		{"bass": 73.42, "pad": [146.83, 220.00, 261.63, 349.23], "arp": [293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 329.63, 293.66]},
		{"bass": 98.00, "pad": [196.00, 233.08, 293.66, 349.23], "arp": [392.00, 466.16, 587.33, 698.46, 587.33, 466.16, 392.00, 349.23]},
		{"bass": 65.41, "pad": [130.81, 196.00, 233.08, 329.63], "arp": [261.63, 329.63, 392.00, 466.16, 440.00, 392.00, 329.63, 293.66]},
		# Cセクション (16~23): 静かなブレイク〜Aへの戻り
		{"bass": 73.42, "pad": [146.83, 220.00, 261.63, 329.63], "arp": [329.63, 440.00, 523.25, 659.25, 523.25, 440.00, 349.23, 293.66]},
		{"bass": 110.00, "pad": [164.81, 220.00, 261.63, 329.63], "arp": [329.63, 392.00, 493.88, 659.25, 523.25, 440.00, 392.00, 329.63]},
		{"bass": 116.54, "pad": [174.61, 220.00, 261.63, 293.66], "arp": [349.23, 440.00, 587.33, 698.46, 587.33, 523.25, 440.00, 349.23]},
		{"bass": 87.31, "pad": [174.61, 220.00, 261.63, 329.63], "arp": [349.23, 440.00, 523.25, 659.25, 587.33, 523.25, 440.00, 392.00]},
		{"bass": 98.00, "pad": [146.83, 196.00, 233.08, 349.23], "arp": [349.23, 466.16, 587.33, 698.46, 587.33, 466.16, 392.00, 349.23]},
		{"bass": 110.00, "pad": [164.81, 196.00, 246.94, 329.63], "arp": [392.00, 493.88, 659.25, 783.99, 659.25, 523.25, 440.00, 392.00]},
		{"bass": 116.54, "pad": [174.61, 220.00, 293.66, 349.23], "arp": [440.00, 523.25, 587.33, 698.46, 587.33, 523.25, 440.00, 349.23]},
		{"bass": 65.41, "pad": [130.81, 196.00, 233.08, 293.66], "arp": [293.66, 349.23, 392.00, 523.25, 466.16, 392.00, 349.23, 329.63]},
	]
	var step_dur := bar_dur / 8.0
	var half_dur := bar_dur * 0.5

	var lp_hat := 0.0
	var prev_noise := 0.0

	for i in range(samples):
		var t := float(i) / float(rate)
		var bar_idx := mini(int(t / bar_dur), num_bars - 1)
		var bar_t := t - float(bar_idx) * bar_dur
		var c: Dictionary = chords[bar_idx]
		var step_idx := mini(int(bar_t / step_dur), 7)
		var step_t := bar_t - float(step_idx) * step_dur
		var is_break := (bar_idx >= 16 and bar_idx <= 19)

		# 1. 揺らぎとリズムのある温かいコードパート（Cセクション前半は少し引いて余白を作る）
		var bar_edge := minf(clampf(bar_t / 0.06, 0.0, 1.0), clampf((bar_dur - bar_t) / 0.14, 0.0, 1.0))
		var pad_sum := 0.0
		var pad_freqs: Array = c["pad"]
		var comp_offset := bar_dur * (0.625 if (bar_idx % 2 == 0) else 0.5)
		var comp_t := bar_t - comp_offset
		for k in range(pad_freqs.size()):
			var pf: float = pad_freqs[k]
			var voice_order := k if (bar_idx % 2 == 0) else (pad_freqs.size() - 1 - k)
			var strum_t := maxf(0.0, bar_t - float(voice_order) * 0.038)
			var env_main := exp(-strum_t * 0.95) * clampf(strum_t / 0.045, 0.0, 1.0)
			var env_comp := 0.0
			if not is_break and comp_t > 0.0 and k >= 1:
				var comp_strum := maxf(0.0, comp_t - float(k - 1) * 0.030)
				env_comp = exp(-comp_strum * 1.85) * clampf(comp_strum / 0.025, 0.0, 1.0) * (0.42 if k >= 2 else 0.24)
			var env_voice := minf(1.0, env_main + env_comp)
			var shimmer := 0.5 + 0.5 * sin(TAU * 0.28 * t + float(k) * 1.1)
			var tone := sin(TAU * pf * bar_t) * 0.72 \
				+ sin(TAU * (pf * 1.0026) * bar_t) * 0.20 \
				+ sin(TAU * (pf * 2.0) * bar_t) * (0.06 + 0.08 * shimmer) * env_main
			pad_sum += tone * env_voice
		pad_sum = (pad_sum / 4.0) * bar_edge * (0.30 if is_break else 0.36)

		# 2. ベースのゆったりしたパルス（4小節末のターンアラウンド＆ブレイク中は1回のみ）
		var bass_f: float = c["bass"]
		var bass := 0.0
		if is_break:
			var b_env := exp(-bar_t * 1.4) * minf(1.0, bar_t / 0.004)
			bass = sin(TAU * bass_f * bar_t) * b_env * 0.28
		else:
			var half_idx := mini(int(bar_t / half_dur), 1)
			var half_t := bar_t - float(half_idx) * half_dur
			var bass_env := exp(-half_t * 1.9) * minf(1.0, half_t / 0.003)
			bass = sin(TAU * bass_f * bar_t) * bass_env * 0.34
			if (bar_idx % 4 == 3) and step_idx == 6:
				bass += sin(TAU * (bass_f * 1.5) * step_t) * exp(-step_t * 4.5) * minf(1.0, step_t / 0.003) * 0.16

		# 3. テクスチャ（セクションごとに疎密を変えた控えめな余韻音）
		var arp := 0.0
		var play_arp := false
		if bar_idx < 8:
			play_arp = (step_idx == 2 and bar_idx % 2 == 0) or (step_idx == 6 and bar_idx % 2 == 1)
		elif bar_idx < 16:
			play_arp = (step_idx == 2 and bar_idx % 2 == 0) or (step_idx == 5 and bar_idx % 2 == 1) or (step_idx == 7 and bar_idx % 4 == 3)
		else:
			play_arp = (step_idx == 1) or (step_idx == 4 and bar_idx % 2 == 0) or (step_idx == 6 and bar_idx % 2 == 1)
		if play_arp:
			var arp_freqs: Array = c["arp"]
			var arp_f: float = arp_freqs[step_idx]
			var arp_env := exp(-step_t * 4.8) * minf(1.0, step_t / 0.002)
			arp = sin(TAU * arp_f * step_t) * arp_env * (0.062 if bar_idx >= 16 else 0.055)

		# 4. ハーフタイムのミニマルドラム（ブレイク中は抜いて緩急をつける）
		var raw_noise := randf_range(-1.0, 1.0)
		var hp_noise := raw_noise - prev_noise
		prev_noise = raw_noise
		lp_hat = lerpf(lp_hat, raw_noise, 0.25)

		var drum := 0.0
		if step_idx == 0:
			var kick_freq := lerpf(98.0, 42.0, clampf(step_t / 0.06, 0.0, 1.0))
			drum += sin(TAU * kick_freq * step_t) * exp(-step_t * 20.0) * (0.20 if is_break else 0.27)
		elif not is_break and step_idx == 5:
			var kick_freq := lerpf(88.0, 42.0, clampf(step_t / 0.05, 0.0, 1.0))
			drum += sin(TAU * kick_freq * step_t) * exp(-step_t * 24.0) * 0.14
		elif not is_break and step_idx == 4:
			drum += lp_hat * exp(-step_t * 36.0) * 0.095

		if not is_break and (step_idx == 2 or step_idx == 6 or (bar_idx % 8 == 7 and step_idx == 7)):
			drum += hp_noise * exp(-step_t * 95.0) * (0.024 if step_idx == 7 else 0.035)

		# ループ端のゼロクロス保護
		var loop_edge := minf(clampf(t / 0.002, 0.0, 1.0), clampf((dur - t) / 0.002, 0.0, 1.0))
		var val := (pad_sum + bass + arp + drum) * 1.35 * loop_edge
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	return wav


func _create_wood_tick_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 0.055
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		var env := exp(-t * 75.0)
		var freq := lerpf(920.0, 520.0, clampf(t / 0.025, 0.0, 1.0))
		phase += TAU * freq / float(rate)
		var val := sin(phase) * env * 0.75
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_heavy_tick_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 0.13
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		var env := exp(-t * 28.0)
		var freq := lerpf(240.0, 95.0, clampf(t / 0.04, 0.0, 1.0))
		phase += TAU * freq / float(rate)
		var sub := sin(phase * 0.5) * 0.35
		var val := (sin(phase) * 0.65 + sub) * env
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_charge_swell_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 1.45
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var sub_phase := 0.0
	var lp1 := 0.0
	var lp2 := 0.0
	var prev_lp := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		var progress := t / dur
		# 序盤からしっかり聴こえ、末尾25msで滑らかに切る
		var head := clampf(t / 0.045, 0.0, 1.0)
		var tail := clampf((dur - t) / 0.025, 0.0, 1.0)
		var env := head * tail * (0.16 + 0.84 * pow(progress, 1.15))

		# 低いサブ圧のうねり（序盤から存在感を出す）
		var sub_f := lerpf(58.0, 86.0, pow(progress, 1.5))
		sub_phase += TAU * sub_f / float(rate)
		var sub := sin(sub_phase) * 0.52

		# 2段ローパスで序盤の音量落ち込みを抑えた「リバースシンバル／空気の吸い込み」
		var raw_noise := randf_range(-1.0, 1.0)
		var cutoff := 0.045 + 0.28 * pow(progress, 1.5)
		lp1 = lerpf(lp1, raw_noise, cutoff)
		lp2 = lerpf(lp2, lp1, cutoff)
		var air_whoosh := (lp2 - prev_lp * 0.45) * 1.55
		prev_lp = lp2

		# 定ピッチの共鳴（中盤〜終盤にかけて厚みを足す）
		var bloom := (sin(TAU * 174.61 * t) * 0.55 + sin(TAU * 261.63 * t) * 0.45) * pow(progress, 1.6) * 0.22

		var val := (sub + air_whoosh * 0.78 + bloom) * env * 0.96
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_impact_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 0.65
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var sub_phase := 0.0
	var punch_phase := 0.0
	var lp_noise := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		# 1. 重低音サブボディ
		var sub_freq := lerpf(98.0, 32.0, clampf(t / 0.16, 0.0, 1.0))
		sub_phase += TAU * sub_freq / float(rate)
		var sub := sin(sub_phase) * exp(-t * 5.8) * 0.85

		# 2. 中低域の「ゴン！」という鈍いパンチ
		var punch_freq := lerpf(240.0, 72.0, clampf(t / 0.07, 0.0, 1.0))
		punch_phase += TAU * punch_freq / float(rate)
		var punch := (sin(punch_phase) + sin(punch_phase * 1.5) * 0.3) * exp(-t * 18.0) * 0.75

		# 3. 衝撃の空気圧・破片ノイズバースト
		var raw_noise := randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.22)
		var burst := lp_noise * exp(-t * 14.0) * 0.65

		var raw := sub + punch + burst
		var val := tanh(raw * 1.35) * 0.96
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_sub_tap_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 0.24
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	var lp_noise := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		var atk := minf(1.0, t / 0.004)
		# 高音を削った 50〜80Hz 中心の質量感ある「ゴトッ…」
		var freq := lerpf(82.0, 42.0, clampf(t / 0.06, 0.0, 1.0))
		phase += TAU * freq / float(rate)
		var sub := sin(phase) * exp(-t * 16.0) * 0.90

		var raw_noise := randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.04)
		var thump := lp_noise * exp(-t * 28.0) * 0.25

		var val := tanh((sub + thump) * 1.15) * atk * 0.92
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_dice_bounce_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 0.08
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var ph_body := 0.0
	var ph_tap := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		# フェルトに落ちる柔らかく低めの音
		var f_tap := lerpf(580.0, 240.0, clampf(t / 0.018, 0.0, 1.0))
		var f_body := lerpf(210.0, 88.0, clampf(t / 0.032, 0.0, 1.0))
		ph_tap += TAU * f_tap / float(rate)
		ph_body += TAU * f_body / float(rate)
		var tap := sin(ph_tap) * exp(-t * 65.0) * 0.35
		var body := sin(ph_body) * exp(-t * 42.0) * 0.85
		var val := (tap + body) * 0.85
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _create_heavy_impact_wav() -> AudioStreamWAV:
	var rate := 44100
	var dur := 1.60
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var sub_phase := 0.0
	var punch_phase := 0.0
	var lp_noise := 0.0
	for i in range(samples):
		var t := float(i) / float(rate)
		# 1. さらに深い重低音ボディ（「ドォォン…！」の長い余韻）
		var sub_freq := lerpf(64.0, 22.0, clampf(t / 0.25, 0.0, 1.0))
		sub_phase += TAU * sub_freq / float(rate)
		var sub := sin(sub_phase) * exp(-t * 2.1) * 0.95

		# 2. 低域の太いアタックパンチ
		var punch_freq := lerpf(135.0, 40.0, clampf(t / 0.12, 0.0, 1.0))
		punch_phase += TAU * punch_freq / float(rate)
		var punch := (sin(punch_phase) + sin(punch_phase * 1.5) * 0.25) * exp(-t * 9.5) * 0.72

		# 3. 低い空気圧の衝撃音
		var raw_noise := randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_noise, 0.08)
		var burst := lp_noise * exp(-t * 5.5) * 0.58

		var raw := sub + punch + burst
		var val := tanh(raw * 1.45) * 0.96
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _play_dice_bounce(intensity: float) -> void:
	if _sfx_bounce_pool.is_empty():
		return
	var p := _sfx_bounce_pool[_bounce_pool_idx]
	_bounce_pool_idx = (_bounce_pool_idx + 1) % _sfx_bounce_pool.size()
	p.volume_db = lerpf(-10.0, 3.5, clampf(intensity, 0.0, 1.0))
	p.pitch_scale = randf_range(0.82, 1.06)
	p.play()


func _start_new_game(rebuild_dice: bool = true, auto_save: bool = true) -> void:
	game_state = GameState.PLAYING
	is_intro_mode = true
	is_transitioning_intro = false
	_debug_force_zorome = false
	dice_count = START_DICE_COUNT
	pending_dice_add = false
	is_calculating_score = false
	points = 0.0
	point_multiplier = 1.0
	sim_speed_scale = 2.0
	roll_count = 0
	zorome_count = 0
	_game_start_msec = Time.get_ticks_msec()
	lv_fav_up = 0
	lv_speed_up = 0
	lv_match_bonus_up = 0
	lv_dice_value_up = 0

	for f in range(1, 7):
		face_weights[f] = 100.0
		face_counts[f] = 0

	if rebuild_dice:
		_rebuild_dice()
	if _main_cam:
		_main_cam.global_position = Vector3(0.0, 14.5, 13.15)
		_main_cam.look_at(Vector3(0.0, 0.0, 1.15), Vector3.UP)
	if _btn_roll:
		_btn_roll.anchor_left = 0.5
		_btn_roll.anchor_right = 0.5
		_btn_roll.visible = true
		_btn_roll.modulate.a = 1.0
	for dbg_btn: Control in [_btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save]:
		if dbg_btn:
			dbg_btn.visible = is_debug_enabled
			dbg_btn.modulate.a = 1.0
	if _clear_dialogue_vbox:
		_clear_dialogue_vbox.visible = false
		_clear_container(_clear_dialogue_vbox)
	if _clear_halo_rect:
		_clear_halo_rect.visible = false
	if _clear_halo_mat:
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)
	if _bgm_player:
		_bgm_player.volume_db = BGM_VOLUME_DB
		if not _bgm_player.playing:
			_bgm_player.play()
	if _narrator_vbox:
		_narrator_vbox.anchor_left = 0.5
		_narrator_vbox.anchor_right = 0.5
		_narrator_vbox.visible = false
		_clear_container(_narrator_vbox)
	_narrator_lines.clear()
	if _narrator_shadow:
		_narrator_shadow.visible = false
		_narrator_shadow.modulate.a = 0.0
	_is_narrator_busy = false
	_last_narrator_pick.clear()
	_played_narrator_keys.clear()
	_near_miss_last_played_msec = -1
	_last_any_narrator_msec = -1
	_last_interact_msec = -1
	_narrator_seq_id += 1
	if _narrator_tween and _narrator_tween.is_valid():
		_narrator_tween.kill()
	for p: Control in [_panel_shop, _panel_stage, _panel_pts]:
		if p:
			p.visible = false
			p.modulate.a = 0.0
	_modal_clear.visible = false
	if _panel_score:
		_panel_score.visible = false
	if _zorome_layer:
		_zorome_layer.visible = false
	if _lbl_pt_gain:
		_lbl_pt_gain.visible = false
	_update_ui()
	if auto_save:
		_save_game()


func _setup_environment() -> void:
	# カメラ（イントロ中は中央配置、遷移後にX=2.2へスライドしてトレイを左寄せにする）
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	cam.global_position = Vector3(0.0, 14.5, 13.15)
	cam.look_at(Vector3(0.0, 0.0, 1.15), Vector3.UP)
	cam.current = true
	_main_cam = cam

	# 卓上スポットライト（トレイ中央だけを狭く照らす電球色の主光源）
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.85, 0.64)
	spot.light_energy = 5.4
	spot.spot_range = 20.0
	spot.spot_angle = 26.0
	spot.spot_attenuation = 1.4
	spot.spot_angle_attenuation = 2.4
	spot.shadow_enabled = false
	add_child(spot)
	spot.global_position = Vector3(1.6, 9.8, 2.0)
	spot.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)

	# スポットライトと同じ向きの影用主光源（枠を照らしすぎないよう弱めに抑える）
	var spot_shadow := DirectionalLight3D.new()
	spot_shadow.light_color = Color(1.0, 0.86, 0.66)
	spot_shadow.light_energy = 0.25
	spot_shadow.shadow_enabled = true
	spot_shadow.shadow_blur = 1.8
	spot_shadow.shadow_bias = 0.05
	spot_shadow.shadow_normal_bias = 1.5
	spot_shadow.directional_shadow_max_distance = 32.0
	add_child(spot_shadow)
	spot_shadow.global_position = Vector3(1.6, 9.8, 2.0)
	spot_shadow.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)

	# 奥からの控えめな寒色リムライト（枠には弱い光のみ）
	var rim_light := OmniLight3D.new()
	rim_light.light_color = Color(0.36, 0.54, 0.92)
	rim_light.light_energy = 0.90
	rim_light.omni_range = 18.0
	rim_light.omni_attenuation = 1.25
	rim_light.shadow_enabled = false
	add_child(rim_light)
	rim_light.global_position = Vector3(-6.0, 4.5, -5.5)

	# 夜間の環境シルエット用の微弱な平行光
	var moon_light := DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-38.0, -135.0, 0.0)
	moon_light.light_color = Color(0.45, 0.58, 0.88)
	moon_light.light_energy = 0.10
	moon_light.shadow_enabled = false
	add_child(moon_light)

	# 環境・ポストプロセス（暗い夜の室内＋ACESトーンマップ＋グロー）
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.014, 0.017, 0.026)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.25, 0.38)
	env.ambient_light_energy = 0.14
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.20
	env.glow_hdr_threshold = 0.90

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _setup_tray() -> void:
	var tray := StaticBody3D.new()
	var tray_mat := PhysicsMaterial.new()
	tray_mat.friction = 0.75
	tray_mat.bounce = 0.2
	tray.physics_material_override = tray_mat
	add_child(tray)

	# フェルト用の微細な法線マップをプロシージャル生成
	var felt_noise := FastNoiseLite.new()
	felt_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	felt_noise.frequency = 0.85
	var felt_norm_tex := NoiseTexture2D.new()
	felt_norm_tex.width = 256
	felt_norm_tex.height = 256
	felt_norm_tex.seamless = true
	felt_norm_tex.as_normal_map = true
	felt_norm_tex.bump_strength = 0.65
	felt_norm_tex.noise = felt_noise

	var felt_mat := StandardMaterial3D.new()
	felt_mat.albedo_color = Color(0.08, 0.30, 0.18)
	felt_mat.roughness = 0.95
	felt_mat.normal_enabled = true
	felt_mat.normal_texture = felt_norm_tex
	felt_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)

	# 床（緑のフェルト）
	_add_tray_box(
		tray,
		Vector3(0, -0.25, 0),
		Vector3(TRAY_HALF_SIZE * 2.0 + 1.0, 0.5, TRAY_HALF_SIZE * 2.0 + 1.0),
		Color.WHITE,
		true,
		felt_mat
	)

	# 木枠（見た目用の低い枠：ウォルナット調ツヤあり）+ 飛び出し防止の透明壁
	var wall_thick := 0.85
	var h := TRAY_HALF_SIZE + wall_thick * 0.5
	var span := TRAY_HALF_SIZE * 2.0 + wall_thick * 2.0

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.28, 0.15, 0.08)
	wood_mat.roughness = 0.38
	wood_mat.metallic = 0.05

	# 見た目の木枠
	_add_tray_box(tray, Vector3(0, 0.65, -h), Vector3(span, 1.55, wall_thick), Color.WHITE, true, wood_mat)
	_add_tray_box(tray, Vector3(0, 0.65, h), Vector3(span, 1.55, wall_thick), Color.WHITE, true, wood_mat)
	_add_tray_box(tray, Vector3(-h, 0.65, 0), Vector3(wall_thick, 1.55, span), Color.WHITE, true, wood_mat)
	_add_tray_box(tray, Vector3(h, 0.65, 0), Vector3(wall_thick, 1.55, span), Color.WHITE, true, wood_mat)

	# 高い透明壁（物理判定のみ）
	_add_tray_box(tray, Vector3(0, WALL_HEIGHT * 0.5, -h), Vector3(span, WALL_HEIGHT, wall_thick), Color.WHITE, false)
	_add_tray_box(tray, Vector3(0, WALL_HEIGHT * 0.5, h), Vector3(span, WALL_HEIGHT, wall_thick), Color.WHITE, false)
	_add_tray_box(tray, Vector3(-h, WALL_HEIGHT * 0.5, 0), Vector3(wall_thick, WALL_HEIGHT, span), Color.WHITE, false)
	_add_tray_box(tray, Vector3(h, WALL_HEIGHT * 0.5, 0), Vector3(wall_thick, WALL_HEIGHT, span), Color.WHITE, false)


func _add_tray_box(
	parent: StaticBody3D,
	pos: Vector3,
	size: Vector3,
	col: Color,
	visible_mesh: bool,
	custom_mat: StandardMaterial3D = null
) -> void:
	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col_shape.shape = box
	col_shape.position = pos
	parent.add_child(col_shape)

	if visible_mesh:
		var mesh_inst := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_inst.mesh = box_mesh
		mesh_inst.position = pos
		if custom_mat != null:
			mesh_inst.material_override = custom_mat
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col
			mat.roughness = 0.85
			mesh_inst.material_override = mat
		parent.add_child(mesh_inst)


func _rebuild_dice() -> void:
	for d in dice_list:
		if is_instance_valid(d):
			d.queue_free()
	dice_list.clear()

	for sd in sim_dice_list:
		if is_instance_valid(sd):
			sd.queue_free()
	sim_dice_list.clear()

	for i in range(dice_count):
		var d := Dice3D.new()
		d.is_physics_only = false
		d.material_tier = lv_dice_value_up
		add_child(d)
		d.global_position = _get_grid_spawn_pos(i, dice_count, Dice3D.DICE_SIZE * 0.5)
		dice_list.append(d)

		var sd := Dice3D.new()
		sd.is_physics_only = true
		add_child(sd)
		sim_dice_list.append(sd)


func _get_grid_spawn_pos(idx: int, total: int, y_height: float) -> Vector3:
	var cols := ceili(sqrt(float(total)))
	var rows := ceili(float(total) / float(cols))
	var row := idx / cols
	var col := idx % cols
	var spacing := 1.95
	var x := (float(col) - float(cols - 1) * 0.5) * spacing
	var z := (float(row) - float(rows - 1) * 0.5) * spacing
	return Vector3(x, y_height, z)


func _get_total_weight() -> float:
	var total := 0.0
	for f in range(1, 7):
		total += float(face_weights[f])
	return total


func _get_face_probability(face: int) -> float:
	var total := _get_total_weight()
	if total <= 0.0:
		return 1.0 / 6.0
	return float(face_weights[face]) / total


func _sample_face_weighted() -> int:
	var total := _get_total_weight()
	var r := randf() * total
	var accum := 0.0
	for f in range(1, 7):
		accum += float(face_weights[f])
		if r <= accum:
			return f
	return 6


func _roll_all_dice() -> void:
	if game_state != GameState.PLAYING:
		return
	if is_rolling or is_presimulating or is_waiting_settle_delay or is_calculating_score or is_transitioning_intro:
		return

	if _panel_score:
		_panel_score.visible = false
	if _lbl_pt_gain:
		_lbl_pt_gain.visible = false

	if pending_dice_add:
		pending_dice_add = false
		dice_count = mini(dice_count + 1, TARGET_DICE_COUNT)
		_rebuild_dice()
	elif dice_list.size() != dice_count or sim_dice_list.size() != dice_count:
		_rebuild_dice()

	is_presimulating = true
	roll_count += 1

	# 1. ロールしたタイミングで重み付き確率に従って出目を抽選
	planned_faces.clear()
	if _debug_force_zorome:
		_debug_force_zorome = false
		for i in range(dice_list.size()):
			planned_faces.append(TARGET_FACE)
	else:
		for i in range(dice_list.size()):
			planned_faces.append(_sample_face_weighted())

	# イントロ区間：規定回数まではぞろ目を避け、最後のロールで必ず6のぞろ目を出す
	var is_intro_final_roll := is_intro_mode and (roll_count >= INTRO_ROLL_LIMIT)
	if is_intro_final_roll:
		for i in range(planned_faces.size()):
			planned_faces[i] = TARGET_FACE
	elif is_intro_mode and planned_faces.size() >= 2:
		var all_same := true
		for i in range(1, planned_faces.size()):
			if planned_faces[i] != planned_faces[0]:
				all_same = false
				break
		if all_same:
			planned_faces[1] = ((planned_faces[0] - 1 + randi_range(1, 5)) % 6) + 1

	# 2. 裏の物理専用ダイスで即座に3D物理シミュレーションを実行
	var prev_max_steps := Engine.max_physics_steps_per_frame
	var prev_ticks := Engine.physics_ticks_per_second
	const PRESIM_MULT := 40
	Engine.physics_ticks_per_second = prev_ticks * PRESIM_MULT
	Engine.max_physics_steps_per_frame = 400
	Engine.time_scale = float(PRESIM_MULT)

	var max_attempts := 4 if is_intro_final_roll else 1
	for attempt in range(max_attempts):
		for i in range(sim_dice_list.size()):
			var sd := sim_dice_list[i]
			var spawn_h := randf_range(6.0, 6.8) if is_intro_final_roll else randf_range(4.0, 5.0)
			var base_pos := _get_grid_spawn_pos(i, dice_count, spawn_h)
			base_pos.x += randf_range(-0.35, 0.35)
			base_pos.z += randf_range(-0.35, 0.35)

			var xz_range := 3.1 if is_intro_final_roll else 2.2
			var y_min := 5.8 if is_intro_final_roll else 4.2
			var y_max := 7.0 if is_intro_final_roll else 5.6
			var ang_range := 26.0 if is_intro_final_roll else 16.0
			var sim_bounce := 0.45 if is_intro_final_roll else bounce_value

			var throw_vel := Vector3(
				randf_range(-xz_range, xz_range) * throw_power,
				randf_range(y_min, y_max),
				randf_range(-xz_range, xz_range) * throw_power
			)
			var ang_vel := Vector3(
				randf_range(-ang_range, ang_range) * throw_power,
				randf_range(-ang_range, ang_range) * throw_power,
				randf_range(-ang_range, ang_range) * throw_power
			)
			sd.start_presimulation(base_pos, throw_vel, ang_vel, sim_bounce)

		var safety_frames := 0
		while safety_frames < 480:
			await get_tree().physics_frame
			safety_frames += 1
			var all_settled := true
			for sd in sim_dice_list:
				if not sd.is_settled:
					all_settled = false
					break
			if all_settled:
				break

		if not is_intro_final_roll:
			break
		var longest_sim := 0
		for sd in sim_dice_list:
			longest_sim = maxi(longest_sim, sd.recorded_transforms.size())
		if longest_sim >= 190:
			break

	Engine.physics_ticks_per_second = prev_ticks
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = prev_max_steps
	is_presimulating = false
	_trigger_narrator_for_roll(roll_count)

	# 3. 抽選した出目に応じて表示用メッシュを回転リマップし、リプレイ再生を開始
	replay_frame_float = 0.0
	replay_max_frames = 0
	for i in range(dice_list.size()):
		var d := dice_list[i]
		var sd := sim_dice_list[i]
		d.prepare_replay_from(planned_faces[i], sd)
		replay_max_frames = maxi(replay_max_frames, d.recorded_transforms.size())

	is_rolling = true
	_update_ui()


func _process(delta: float) -> void:
	if _is_zorome_title_animating and _zorome_layer and _zorome_layer.visible:
		_zorome_wave_time += delta * 1.8
		_zorome_float_time += delta
		if _zorome_title_root and _zorome_title_root.visible:
			for i in range(_zorome_title_chars.size()):
				var ch := _zorome_title_chars[i]
				if is_instance_valid(ch):
					ch.position.y = sin(_zorome_wave_time - float(i) * 0.5) * 0.045
		for item in _zorome_float_dice:
			var zd: Dice3D = item["node"]
			if not is_instance_valid(zd):
				continue
			var t_y := _zorome_float_time * float(item["freq_y"]) + float(item["phase_y"])
			var t_r := _zorome_float_time * float(item["freq_r"]) + float(item["phase_r"])
			var item_blend: float = float(item.get("blend", _zorome_float_blend))
			var base_pos: Vector3 = item["base_pos"]
			zd.global_position = base_pos + Vector3(0.0, sin(t_y) * 0.038 * item_blend, 0.0)
			var sway := Basis.from_euler(Vector3(
				sin(t_r) * 0.028 * item_blend,
				cos(t_r * 0.7) * 0.022 * item_blend,
				cos(t_y * 0.85) * 0.028 * item_blend
			))
			zd.global_transform.basis = sway * Basis(item["base_rot"])
	if _zorome_layer and _zorome_layer.visible and _zorome_gain_die and _zorome_gain_die.visible:
		_zorome_gain_die.rotate_y(delta * 1.8)
		_zorome_gain_die.rotate_x(delta * 1.05)

	if _panel_score and _panel_score.visible and not _result_dice_icons.is_empty():
		_result_dice_wave_time += delta
		var cycle_dur := 2.8
		var wave_dur := 0.50
		var stagger := 0.10
		var amp := 10.0
		for i in range(_result_dice_icons.size()):
			var icon := _result_dice_icons[i]
			if not is_instance_valid(icon):
				continue
			var t_i := _result_dice_wave_time - float(i) * stagger
			if t_i < 0.0:
				icon.position.y = 0.0
			else:
				var local_t := fmod(t_i, cycle_dur)
				if local_t < wave_dur:
					icon.position.y = -sin(PI * (local_t / wave_dur)) * amp
				else:
					icon.position.y = 0.0

	if game_state == GameState.PLAYING and not is_intro_mode and not is_transitioning_intro and not _is_narrator_busy:
		if not _zorome_layer or not _zorome_layer.visible:
			var now_msec := Time.get_ticks_msec()
			if not is_rolling and not is_presimulating and _last_interact_msec >= 0 and (now_msec - _last_interact_msec) >= 120_000:
				_try_play_narrator_keyed("idle_no_interact_2min", [
					GameTexts.t("INTRO_END"),
				])
			elif _last_any_narrator_msec >= 0 and (now_msec - _last_any_narrator_msec) >= 120_000:
				_trigger_narrator_idle()

	if game_state != GameState.PLAYING or is_presimulating or is_calculating_score:
		return

	var safe_delta := minf(delta, 0.05)

	if is_rolling:
		replay_frame_float += safe_delta * 60.0 * sim_speed_scale
		for d in dice_list:
			d.apply_replay_time(replay_frame_float)
			var imp := d.consume_impact_up_to(replay_frame_float)
			if imp > 0.05:
				_play_dice_bounce(imp)
		if replay_frame_float >= float(maxi(0, replay_max_frames - 1)):
			is_rolling = false
			is_waiting_settle_delay = true
			settle_delay_timer = 0.30
	elif is_waiting_settle_delay:
		settle_delay_timer -= safe_delta
		if settle_delay_timer <= 0.0:
			is_waiting_settle_delay = false
			_on_all_dice_settled()


func _input(event: InputEvent) -> void:
	if not is_intro_mode and not is_transitioning_intro and game_state == GameState.PLAYING:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
			_last_interact_msec = Time.get_ticks_msec()


func _sync_debug_buttons_visibility() -> void:
	var show_dbg := is_debug_enabled and (game_state == GameState.PLAYING) and (not _title_screen or not _title_screen.visible)
	for btn: Control in [_btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save]:
		if btn:
			btn.visible = show_dbg
			if show_dbg:
				btn.modulate.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12 or (event.keycode == KEY_D and event.ctrl_pressed and event.shift_pressed):
			is_debug_enabled = not is_debug_enabled
			if not is_debug_enabled and debug_free_shop:
				debug_free_shop = false
			_sync_debug_buttons_visibility()
			_update_ui()
			return
		if event.keycode == KEY_SPACE and game_state == GameState.PLAYING:
			_roll_all_dice()


func _on_all_dice_settled() -> void:
	is_rolling = false
	is_calculating_score = true
	_update_ui()

	var results: Array[int] = []
	var sum := 0
	for face in planned_faces:
		results.append(face)
		sum += face
		face_counts[face] += 1

	# イントロ区間：規定回数未満は金を入手せず次のロールへ
	if is_intro_mode and roll_count < INTRO_ROLL_LIMIT:
		is_calculating_score = false
		_update_ui()
		_save_game()
		return

	var was_intro_final := is_intro_mode and (roll_count >= INTRO_ROLL_LIMIT)
	if was_intro_final:
		await _hide_narrator_line()

	# ぞろ目・役判定（6以外でもぞろ目演出を行い、ゲームクリアのみ「6」の6個ぞろ目）
	var is_zorome := results.size() >= 2
	var first := results[0] if results.size() > 0 else 0
	for r in results:
		if r != first:
			is_zorome = false
			break

	var freq := {}
	var max_match := 1
	for r in results:
		freq[r] = freq.get(r, 0) + 1
		if freq[r] > max_match:
			max_match = freq[r]
	var all_unique := (max_match == 1 and results.size() >= 2)

	if is_zorome:
		zorome_count += 1

	# 筆算用の各項目を計算（ダイス価値 × 出目の合計(1+0.01n) × 個数ボーナス × 一致ボーナス × ゾロ目ボーナス）
	var dice_val := _get_dice_value()
	var sum_mult := 1.0 + float(sum) * 0.01

	var role_name := ""
	var role_mult := 1.0
	var match_bonus_base := 1.5 + float(lv_match_bonus_up) * 0.5
	if is_zorome:
		role_name = GameTexts.t("CALC_MATCH", {"count": max_match})
		role_mult = pow(match_bonus_base, float(max_match - 1))
	elif all_unique:
		role_name = GameTexts.t("CALC_ALL_DIFF")
		role_mult = 2.0
	elif max_match >= 2:
		role_name = GameTexts.t("CALC_MATCH", {"count": max_match})
		role_mult = pow(match_bonus_base, float(max_match - 1))

	var zorome_mult := float(dice_count) if is_zorome else 1.0
	var earned := snappedf(dice_val * sum_mult * float(dice_count) * role_mult * zorome_mult, 0.01)

	if is_zorome:
		if dice_count >= TARGET_DICE_COUNT:
			game_state = GameState.GAME_CLEAR
			points = snappedf(points + earned, 0.01)
			await _play_clear_showcase(first)
			is_calculating_score = false
			_update_ui()
			return
		await _play_zorome_showcase(dice_val, role_name, role_mult, earned, first)
	else:
		# 計算エリアを初期化して表示
		_clear_container(_hbox_roll_faces)
		_result_dice_icons.clear()
		_result_dice_wave_time = 0.0
		_clear_container(_vbox_calc_add)
		_clear_container(_vbox_calc_mult)
		_sep_calc_total.visible = false
		_lbl_calc_total.visible = false
		_panel_score.visible = true

		# 右詰めでダイスの目のアイコンを並べる（下端を基準に上下へ波打たせるためスロットで包む）
		for r in results:
			var slot := Control.new()
			slot.custom_minimum_size = Vector2(40, 40)
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hbox_roll_faces.add_child(slot)

			var icon := TextureRect.new()
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture = _get_mini_dice_texture(r)
			icon.custom_minimum_size = Vector2(40, 40)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(icon)
			icon.size = Vector2(40, 40)
			_result_dice_icons.append(icon)

		# 筆算の行リスト（[親コンテナ, 左ラベル, 右数値, 文字色]）
		var step_rows: Array = [
			[_vbox_calc_add, GameTexts.t("CALC_DICE_VALUE"), "$ %.2f" % dice_val, Color(0.92, 0.95, 1.0)],
			[_vbox_calc_mult, GameTexts.t("CALC_SUM", {"sum": sum}), _format_mult(sum_mult), Color(0.65, 0.88, 1.0)],
			[_vbox_calc_mult, GameTexts.t("CALC_COUNT_BONUS"), "x%d" % dice_count, Color(0.65, 0.88, 1.0)],
		]
		if role_name != "":
			step_rows.append([_vbox_calc_mult, role_name, _format_mult(role_mult), Color(0.65, 0.95, 0.78)])

		# 上から順に一定音程の「コッコッコッコッ」で表示
		for idx in range(step_rows.size()):
			var row_data: Array = step_rows[idx]
			var target_box: VBoxContainer = row_data[0]
			_add_calc_row(target_box, row_data[1], row_data[2], row_data[3])
			_play_tick(1.0)
			await get_tree().create_timer(0.13).timeout

		# 区切り線と合計結果を表示
		_sep_calc_total.visible = true
		_lbl_calc_total.text = "$ %.2f" % earned
		_lbl_calc_total.visible = true
		await get_tree().create_timer(0.12).timeout

	# 下のドル表示に +$○○ の表示と共に加算
	points = snappedf(points + earned, 0.01)
	_show_point_gain_popup(earned)

	if is_zorome:
		if dice_count >= TARGET_DICE_COUNT:
			game_state = GameState.GAME_CLEAR
			_show_game_clear_modal()
		else:
			pending_dice_add = true
			if was_intro_final:
				await _play_intro_to_game_transition()
			elif first == TARGET_FACE:
				_trigger_narrator_zorome_6()
			else:
				_trigger_narrator_zorome_other()
	else:
		var near_miss_played := false
		if dice_count >= 4 and max_match == dice_count - 1:
			near_miss_played = _trigger_narrator_near_miss()
		if not near_miss_played and (lv_fav_up + lv_speed_up + lv_match_bonus_up + lv_dice_value_up) == 0 and roll_count >= 100:
			_try_play_narrator_keyed("roll_no_buy_100", [
				GameTexts.t("NARRATOR_NO_UPGRADE"),
			])

	is_calculating_score = false
	_update_ui()
	_save_game()


func _get_mini_dice_texture(face: int) -> ImageTexture:
	if _dice_icon_textures.has(face):
		return _dice_icon_textures[face]

	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var bg_col := Color(0.96, 0.94, 0.89, 1.0)
	var border_col := Color(0.75, 0.72, 0.66, 1.0)
	var corner_r := 10.0
	for y in range(size):
		for x in range(size):
			var dx := maxf(0.0, maxf(corner_r - float(x), float(x) - (float(size - 1) - corner_r)))
			var dy := maxf(0.0, maxf(corner_r - float(y), float(y) - (float(size - 1) - corner_r)))
			var d := sqrt(dx * dx + dy * dy)
			if d <= corner_r - 1.5:
				img.set_pixel(x, y, bg_col)
			elif d <= corner_r:
				img.set_pixel(x, y, border_col)

	var pip_col := Color(0.82, 0.13, 0.15, 1.0) if face == 1 else Color(0.11, 0.13, 0.18, 1.0)
	var radius := 7.0 if face == 1 else 5.2
	var center_offset := size * 0.5
	var spread := size * 0.48
	var coords: Array = Dice3D.PIP_LAYOUTS[face]
	for p: Vector2 in coords:
		var cx := center_offset + p.x * spread
		var cy := center_offset + p.y * spread
		Dice3D._draw_smooth_circle(img, cx, cy, radius, pip_col)

	var tex := ImageTexture.create_from_image(img)
	_dice_icon_textures[face] = tex
	return tex


func _clear_container(node: Control) -> void:
	for child in node.get_children():
		child.queue_free()


func _format_mult(m: float) -> String:
	if is_equal_approx(m, round(m)):
		return "x%d" % int(round(m))
	if is_equal_approx(m * 10.0, round(m * 10.0)):
		return "x%.1f" % m
	return "x%.2f" % m


func _add_calc_row(parent_box: VBoxContainer, left_text: String, right_text: String, col: Color, font_size: int = 21) -> void:
	var h := HBoxContainer.new()
	var l_lbl := Label.new()
	l_lbl.text = left_text
	l_lbl.add_theme_font_size_override("font_size", font_size)
	l_lbl.modulate = col
	h.add_child(l_lbl)

	var r_lbl := Label.new()
	r_lbl.text = right_text
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r_lbl.add_theme_font_size_override("font_size", font_size)
	r_lbl.modulate = col
	h.add_child(r_lbl)
	parent_box.add_child(h)


func _play_heavy_impact(pitch: float = 1.0, vol_db: float = 3.0) -> void:
	if _sfx_heavy_impact_pool.is_empty():
		return
	var p := _sfx_heavy_impact_pool[_heavy_impact_idx]
	_heavy_impact_idx = (_heavy_impact_idx + 1) % _sfx_heavy_impact_pool.size()
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.play()


func _play_sub_tap() -> void:
	if _sfx_sub_tap_pool.is_empty():
		return
	var p := _sfx_sub_tap_pool[_sub_tap_idx]
	_sub_tap_idx = (_sub_tap_idx + 1) % _sfx_sub_tap_pool.size()
	p.play()


func _play_tick(pitch: float) -> void:
	if _sfx_heavy_tick:
		_sfx_heavy_tick.pitch_scale = pitch
		_sfx_heavy_tick.play()


func _setup_zorome_overlay() -> void:
	_zorome_layer = CanvasLayer.new()
	_zorome_layer.layer = 10
	_zorome_layer.visible = false
	add_child(_zorome_layer)

	# 背景グレーアウト
	_zorome_dim = ColorRect.new()
	_zorome_dim.color = Color(0.03, 0.04, 0.06, 0.0)
	_zorome_dim.anchor_right = 1.0
	_zorome_dim.anchor_bottom = 1.0
	_zorome_layer.add_child(_zorome_dim)

	# クリア時専用：ダイス背後の後光（柔らかな放射光＋ゆっくり回る光芒）
	var halo_shader := Shader.new()
	halo_shader.code = """
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5, 0.34);
	p.x *= 1.7777778;
	float dist = length(p);
	float sdist = sqrt(dist * dist + 0.012);
	float angle = atan(p.y, p.x);

	float core = exp(-dist * dist * 11.0);
	float outer = exp(-sdist * 1.55) * 0.30;
	float ray1 = 0.5 + 0.5 * sin(angle * 8.0 + TIME * 0.55);
	float ray2 = 0.5 + 0.5 * sin(angle * 14.0 - TIME * 0.35);
	float ray_mask = smoothstep(0.04, 0.28, dist);
	float pulse_wave = 0.86 + 0.14 * sin(sdist * 5.5 - TIME * 1.35);
	float rays = pow(ray1 * 0.62 + ray2 * 0.38, 2.4) * exp(-sdist * 1.55) * 0.75 * pulse_wave * ray_mask;
	float breath = 0.90 + 0.10 * sin(TIME * 1.25);

	float alpha = clamp((core * 0.36 + outer + rays) * breath * intensity, 0.0, 0.75);
	vec3 col = mix(vec3(1.0, 0.80, 0.35), vec3(1.0, 0.96, 0.82), clamp(core * 1.3, 0.0, 1.0));
	COLOR = vec4(col, alpha);
}
"""
	_clear_halo_mat = ShaderMaterial.new()
	_clear_halo_mat.shader = halo_shader
	_clear_halo_mat.set_shader_parameter("intensity", 0.0)

	_clear_halo_rect = ColorRect.new()
	_clear_halo_rect.anchor_right = 1.0
	_clear_halo_rect.anchor_bottom = 1.0
	_clear_halo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear_halo_rect.material = _clear_halo_mat
	_clear_halo_rect.visible = false
	_zorome_layer.add_child(_clear_halo_rect)

	# 3Dから引っ張ってきたダイスを最前面に表示する透明SubViewport
	var svc := SubViewportContainer.new()
	svc.anchor_right = 1.0
	svc.anchor_bottom = 1.0
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zorome_layer.add_child(svc)

	_zorome_viewport = SubViewport.new()
	_zorome_viewport.transparent_bg = true
	_zorome_viewport.own_world_3d = true
	_zorome_viewport.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_zorome_viewport)

	_zorome_cam = Camera3D.new()
	_zorome_cam.fov = 40.0
	_zorome_viewport.add_child(_zorome_cam)
	_zorome_cam.global_position = Vector3(0.0, 0.0, 10.0)
	_zorome_cam.look_at(Vector3.ZERO, Vector3.UP)
	_zorome_cam.current = true

	var z_light := DirectionalLight3D.new()
	z_light.rotation_degrees = Vector3(-25.0, 20.0, 0.0)
	z_light.light_color = Color(1.0, 0.94, 0.82)
	z_light.light_energy = 1.35
	_zorome_viewport.add_child(z_light)

	var z_rim := DirectionalLight3D.new()
	z_rim.rotation_degrees = Vector3(20.0, -150.0, 0.0)
	z_rim.light_color = Color(0.55, 0.72, 1.0)
	z_rim.light_energy = 0.5
	_zorome_viewport.add_child(z_rim)

	var z_env := Environment.new()
	z_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	z_env.ambient_light_color = Color(0.45, 0.50, 0.60)
	z_env.ambient_light_energy = 0.5
	z_env.glow_enabled = true
	z_env.glow_intensity = 0.7
	z_env.glow_bloom = 0.25
	var z_we := WorldEnvironment.new()
	z_we.environment = z_env
	_zorome_viewport.add_child(z_we)

	_zorome_dice_root = Node3D.new()
	_zorome_viewport.add_child(_zorome_dice_root)

	# 1. 上部：N of a Kind（1文字ずつ独立して上下する3D立体文字のルート）
	_zorome_title_mat = StandardMaterial3D.new()
	_zorome_title_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_zorome_title_mat.roughness = 0.24
	_zorome_title_mat.metallic = 0.12

	_zorome_title_root = Node3D.new()
	_zorome_title_root.visible = false
	_zorome_viewport.add_child(_zorome_title_root)
	_zorome_title_root.global_position = Vector3(0.0, 2.15, 2.2)

	# 1b. インパクト時の破片パーティクル（中央から外周へ飛散）
	var frag_mesh := BoxMesh.new()
	frag_mesh.size = Vector3(0.16, 0.08, 0.05)
	var frag_mat := StandardMaterial3D.new()
	frag_mat.vertex_color_use_as_albedo = true
	frag_mat.roughness = 0.2
	frag_mat.emission_enabled = true
	frag_mat.emission = Color(1.0, 0.90, 0.62)
	frag_mat.emission_energy_multiplier = 1.8
	frag_mesh.material = frag_mat

	var frag_grad := Gradient.new()
	frag_grad.set_color(0, Color(1.0, 0.98, 0.88, 1.0))
	frag_grad.add_point(0.55, Color(1.0, 0.85, 0.42, 0.95))
	frag_grad.set_color(1, Color(1.0, 0.75, 0.25, 0.0))

	_zorome_particles = CPUParticles3D.new()
	_zorome_particles.mesh = frag_mesh
	_zorome_particles.emitting = false
	_zorome_particles.one_shot = true
	_zorome_particles.explosiveness = 0.96
	_zorome_particles.amount = 52
	_zorome_particles.lifetime = 0.85
	_zorome_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_zorome_particles.emission_sphere_radius = 0.4
	_zorome_particles.direction = Vector3(0.0, 0.0, 0.0)
	_zorome_particles.spread = 180.0
	_zorome_particles.initial_velocity_min = 6.5
	_zorome_particles.initial_velocity_max = 15.0
	_zorome_particles.angular_velocity_min = -400.0
	_zorome_particles.angular_velocity_max = 400.0
	_zorome_particles.gravity = Vector3(0.0, -3.5, 0.0)
	_zorome_particles.scale_amount_min = 0.6
	_zorome_particles.scale_amount_max = 1.5
	_zorome_particles.color_ramp = frag_grad
	_zorome_viewport.add_child(_zorome_particles)
	_zorome_particles.global_position = Vector3(0.0, 0.95, 0.4)

	# 1c. インパクト時の光の発散（円管状のサークル／トーラスリング）
	var torus := TorusMesh.new()
	torus.inner_radius = 0.90
	torus.outer_radius = 1.0
	torus.rings = 64
	torus.ring_segments = 16

	_zorome_ring_mat = StandardMaterial3D.new()
	_zorome_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_zorome_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_zorome_ring_mat.albedo_color = Color(1.0, 0.95, 0.78, 0.0)
	_zorome_ring_mat.emission_enabled = true
	_zorome_ring_mat.emission = Color(1.0, 0.90, 0.60)
	_zorome_ring_mat.emission_energy_multiplier = 3.0

	_zorome_ring = MeshInstance3D.new()
	_zorome_ring.mesh = torus
	_zorome_ring.material_override = _zorome_ring_mat
	_zorome_ring.visible = false
	_zorome_viewport.add_child(_zorome_ring)
	_zorome_ring.global_position = Vector3(0.0, 0.95, 0.25)
	_zorome_ring.rotate_x(PI * 0.5)

	# 2. 下部：得点計算（サイコロの下・上端位置を完全固定）
	_zorome_calc_box = MarginContainer.new()
	_zorome_calc_box.anchor_left = 0.5
	_zorome_calc_box.anchor_right = 0.5
	_zorome_calc_box.anchor_top = 0.52
	_zorome_calc_box.anchor_bottom = 0.52
	_zorome_calc_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_zorome_calc_box.grow_vertical = Control.GROW_DIRECTION_END
	_zorome_calc_box.custom_minimum_size = Vector2(520, 0)
	_zorome_calc_box.visible = false
	_zorome_layer.add_child(_zorome_calc_box)

	var z_calc_vbox := VBoxContainer.new()
	z_calc_vbox.add_theme_constant_override("separation", 6)
	_zorome_calc_box.add_child(z_calc_vbox)

	_vbox_z_add = VBoxContainer.new()
	_vbox_z_add.add_theme_constant_override("separation", 4)
	z_calc_vbox.add_child(_vbox_z_add)

	var z_sp := Control.new()
	z_sp.custom_minimum_size = Vector2(0, 6)
	z_calc_vbox.add_child(z_sp)

	_vbox_z_mult = VBoxContainer.new()
	_vbox_z_mult.add_theme_constant_override("separation", 4)
	z_calc_vbox.add_child(_vbox_z_mult)

	_sep_z_total = HSeparator.new()
	_sep_z_total.visible = false
	z_calc_vbox.add_child(_sep_z_total)

	_lbl_z_total = Label.new()
	_lbl_z_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_z_total.add_theme_font_size_override("font_size", 34)
	_lbl_z_total.modulate = Color(1.0, 0.88, 0.32)
	_lbl_z_total.visible = false
	z_calc_vbox.add_child(_lbl_z_total)

	# 2b. ダイス1つ獲得表示（テキスト＋回転する3Dダイス＋光収束/爆発エフェクト）
	_zorome_gain_box = HBoxContainer.new()
	_zorome_gain_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_zorome_gain_box.add_theme_constant_override("separation", 16)
	_zorome_gain_box.visible = false
	z_calc_vbox.add_child(_zorome_gain_box)

	_lbl_z_gain = Label.new()
	_lbl_z_gain.text = GameTexts.t("UI_GAIN_DIE_TEXT")
	_lbl_z_gain.add_theme_font_size_override("font_size", 30)
	_lbl_z_gain.modulate = Color(1.0, 0.92, 0.55)
	_lbl_z_gain.visible = false
	_zorome_gain_box.add_child(_lbl_z_gain)

	var gain_die_slot := Control.new()
	gain_die_slot.custom_minimum_size = Vector2(104, 104)
	gain_die_slot.clip_contents = false
	gain_die_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zorome_gain_box.add_child(gain_die_slot)

	_zorome_gain_svc = SubViewportContainer.new()
	_zorome_gain_svc.anchor_left = 0.5
	_zorome_gain_svc.anchor_top = 0.5
	_zorome_gain_svc.anchor_right = 0.5
	_zorome_gain_svc.anchor_bottom = 0.5
	_zorome_gain_svc.offset_left = -140
	_zorome_gain_svc.offset_top = -140
	_zorome_gain_svc.offset_right = 140
	_zorome_gain_svc.offset_bottom = 140
	_zorome_gain_svc.custom_minimum_size = Vector2(280, 280)
	_zorome_gain_svc.stretch = true
	_zorome_gain_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain_die_slot.add_child(_zorome_gain_svc)

	var gain_vp := SubViewport.new()
	gain_vp.transparent_bg = true
	gain_vp.own_world_3d = true
	gain_vp.msaa_3d = Viewport.MSAA_4X
	_zorome_gain_svc.add_child(gain_vp)

	var gain_cam := Camera3D.new()
	gain_cam.fov = 38.0
	gain_vp.add_child(gain_cam)
	gain_cam.global_position = Vector3(0.0, 0.90, 8.8)
	gain_cam.look_at(Vector3.ZERO, Vector3.UP)
	gain_cam.current = true

	var gain_light := DirectionalLight3D.new()
	gain_light.rotation_degrees = Vector3(-28.0, 22.0, 0.0)
	gain_light.light_color = Color(1.0, 0.94, 0.84)
	gain_light.light_energy = 1.4
	gain_vp.add_child(gain_light)

	var gain_env := Environment.new()
	gain_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	gain_env.ambient_light_color = Color(0.50, 0.54, 0.62)
	gain_env.ambient_light_energy = 0.55
	gain_env.glow_enabled = true
	gain_env.glow_intensity = 0.8
	var gain_we := WorldEnvironment.new()
	gain_we.environment = gain_env
	gain_vp.add_child(gain_we)

	_zorome_gain_die = Dice3D.new()
	_zorome_gain_die.is_physics_only = false
	_zorome_gain_die.visible = false
	gain_vp.add_child(_zorome_gain_die)

	var g_torus := TorusMesh.new()
	g_torus.inner_radius = 0.84
	g_torus.outer_radius = 1.0
	g_torus.rings = 48
	g_torus.ring_segments = 12
	_zorome_gain_ring_mat = StandardMaterial3D.new()
	_zorome_gain_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_zorome_gain_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_zorome_gain_ring_mat.albedo_color = Color(1.0, 0.95, 0.78, 0.0)
	_zorome_gain_ring_mat.emission_enabled = true
	_zorome_gain_ring_mat.emission = Color(1.0, 0.90, 0.55)
	_zorome_gain_ring_mat.emission_energy_multiplier = 3.2
	_zorome_gain_ring = MeshInstance3D.new()
	_zorome_gain_ring.mesh = g_torus
	_zorome_gain_ring.material_override = _zorome_gain_ring_mat
	_zorome_gain_ring.visible = false
	_zorome_gain_ring.rotate_x(PI * 0.5)
	gain_vp.add_child(_zorome_gain_ring)

	var g_frag := BoxMesh.new()
	g_frag.size = Vector3(0.09, 0.09, 0.09)
	var g_frag_mat := StandardMaterial3D.new()
	g_frag_mat.vertex_color_use_as_albedo = true
	g_frag_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g_frag_mat.emission_enabled = true
	g_frag_mat.emission = Color(1.0, 0.92, 0.65)
	g_frag_mat.emission_energy_multiplier = 2.2
	g_frag.material = g_frag_mat
	var g_grad := Gradient.new()
	g_grad.set_color(0, Color(1.0, 0.98, 0.88, 1.0))
	g_grad.set_color(1, Color(1.0, 0.82, 0.35, 0.0))
	_zorome_gain_particles = CPUParticles3D.new()
	_zorome_gain_particles.mesh = g_frag
	_zorome_gain_particles.emitting = false
	_zorome_gain_particles.one_shot = true
	_zorome_gain_particles.explosiveness = 0.96
	_zorome_gain_particles.amount = 28
	_zorome_gain_particles.lifetime = 0.65
	_zorome_gain_particles.spread = 180.0
	_zorome_gain_particles.initial_velocity_min = 3.2
	_zorome_gain_particles.initial_velocity_max = 6.8
	_zorome_gain_particles.gravity = Vector3.ZERO
	_zorome_gain_particles.color_ramp = g_grad
	gain_vp.add_child(_zorome_gain_particles)

	var ok_sp := Control.new()
	ok_sp.custom_minimum_size = Vector2(0, 8)
	z_calc_vbox.add_child(ok_sp)

	_btn_zorome_ok = Button.new()
	_btn_zorome_ok.text = GameTexts.t("UI_OK_BUTTON")
	_btn_zorome_ok.custom_minimum_size = Vector2(180, 52)
	_btn_zorome_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_zorome_ok.add_theme_font_size_override("font_size", 22)
	_btn_zorome_ok.theme = _get_button_theme()
	_btn_zorome_ok.visible = false
	z_calc_vbox.add_child(_btn_zorome_ok)

	# 2c. クリア時専用セリフ表示（6つのダイスのすぐ下から下方向へ順に出現）
	_clear_dialogue_vbox = VBoxContainer.new()
	_clear_dialogue_vbox.theme = _get_dialogue_theme()
	_clear_dialogue_vbox.anchor_left = 0.5
	_clear_dialogue_vbox.anchor_right = 0.5
	_clear_dialogue_vbox.anchor_top = 0.52
	_clear_dialogue_vbox.anchor_bottom = 0.52
	_clear_dialogue_vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clear_dialogue_vbox.grow_vertical = Control.GROW_DIRECTION_END
	_clear_dialogue_vbox.custom_minimum_size = Vector2(980, 0)
	_clear_dialogue_vbox.add_theme_constant_override("separation", 5)
	_clear_dialogue_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear_dialogue_vbox.visible = false
	_zorome_layer.add_child(_clear_dialogue_vbox)

	# 画面発光用フラッシュ
	_zorome_flash = ColorRect.new()
	_zorome_flash.color = Color(1.0, 0.96, 0.82, 0.0)
	_zorome_flash.anchor_right = 1.0
	_zorome_flash.anchor_bottom = 1.0
	_zorome_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zorome_layer.add_child(_zorome_flash)


func _setup_title_and_fade() -> void:
	_title_layer = CanvasLayer.new()
	_title_layer.layer = 30
	add_child(_title_layer)

	_title_screen = ColorRect.new()
	_title_screen.color = Color(0.0, 0.0, 0.0, 0.0)
	_title_screen.anchor_right = 1.0
	_title_screen.anchor_bottom = 1.0
	_title_screen.visible = false
	_title_layer.add_child(_title_screen)

	var title_box := VBoxContainer.new()
	title_box.anchor_left = 0.5
	title_box.anchor_right = 0.5
	title_box.anchor_top = 0.065
	title_box.anchor_bottom = 0.065
	title_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_box.grow_vertical = Control.GROW_DIRECTION_END
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 12)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_screen.add_child(title_box)

	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "Yu Mincho", "Noto Serif"])
	var title_font := FontVariation.new()
	title_font.base_font = sys_font
	title_font.spacing_glyph = 10

	var title_lbl := Label.new()
	title_lbl.text = GameTexts.t("TITLE_TEXT")
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", title_font)
	title_lbl.add_theme_font_size_override("font_size", 104)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.89))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	title_box.add_child(title_lbl)

	# タイトル下の控えめな装飾ライン＋サイコロの「6」アイコン
	var deco_row := HBoxContainer.new()
	deco_row.alignment = BoxContainer.ALIGNMENT_CENTER
	deco_row.add_theme_constant_override("separation", 18)
	deco_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(deco_row)

	for _side in range(2):
		if _side == 1:
			var pip_icon := TextureRect.new()
			pip_icon.texture = _get_mini_dice_texture(TARGET_FACE)
			pip_icon.custom_minimum_size = Vector2(22, 22)
			pip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pip_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pip_icon.modulate = Color(0.96, 0.94, 0.89, 0.72)
			pip_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			deco_row.add_child(pip_icon)
		var line_rect := ColorRect.new()
		line_rect.custom_minimum_size = Vector2(180, 1)
		line_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line_rect.color = Color(0.96, 0.94, 0.89, 0.35)
		line_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deco_row.add_child(line_rect)

	var start_btn := Button.new()
	start_btn.text = GameTexts.t("TITLE_START_BTN")
	start_btn.anchor_left = 0.5
	start_btn.anchor_right = 0.5
	start_btn.anchor_top = 0.83
	start_btn.anchor_bottom = 0.83
	start_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	start_btn.grow_vertical = Control.GROW_DIRECTION_BOTH
	start_btn.custom_minimum_size = Vector2(260, 56)
	start_btn.add_theme_font_size_override("font_size", 22)
	start_btn.theme = _get_button_theme()
	start_btn.pressed.connect(_on_title_start_pressed)
	_title_screen.add_child(start_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_bottom = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(_fade_rect)


func _set_title_camera_and_bg(use_clear_layout: bool = true) -> void:
	dice_count = TARGET_DICE_COUNT
	_rebuild_dice()

	var rest_y := Dice3D.DICE_SIZE * 0.5
	if use_clear_layout and _saved_clear_dice_transforms.size() == TARGET_DICE_COUNT:
		for i in range(dice_list.size()):
			var info: Dictionary = _saved_clear_dice_transforms[i]
			var d := dice_list[i]
			d.set_material_tier(int(info["tier"]))
			d.global_position = info["pos"]
			d.global_transform.basis = info["basis"]
			if d._mesh_inst:
				d._mesh_inst.transform.basis = Basis.IDENTITY
	else:
		var placed_pos: Array[Vector3] = []
		var face_six_up := Basis(Vector3.RIGHT, PI)
		for i in range(dice_list.size()):
			var pos := _get_grid_spawn_pos(i, TARGET_DICE_COUNT, rest_y)
			for _attempt in range(50):
				var cand := Vector3(randf_range(-3.6, 3.6), rest_y, randf_range(-3.6, 3.6))
				var ok := true
				for prev in placed_pos:
					if cand.distance_to(prev) < 1.80:
						ok = false
						break
				if ok:
					pos = cand
					break
			placed_pos.append(pos)
			var d := dice_list[i]
			d.set_material_tier(0)
			d.global_position = pos
			d.global_transform.basis = Basis(Vector3.UP, randf_range(0.0, TAU)) * face_six_up
			if d._mesh_inst:
				d._mesh_inst.transform.basis = Basis.IDENTITY

	if _main_cam:
		_main_cam.global_position = TITLE_CAM_POS
		_main_cam.look_at(TITLE_CAM_LOOK, Vector3.UP)
	for p: Control in [_panel_shop, _panel_stage, _panel_pts, _panel_score, _lbl_pt_gain, _btn_roll, _btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save, _narrator_vbox, _narrator_shadow]:
		if p:
			p.visible = false


func _debug_go_to_title() -> void:
	if is_rolling or is_presimulating or is_waiting_settle_delay or is_calculating_score or is_transitioning_intro or _is_title_transitioning:
		return
	game_state = GameState.GAME_CLEAR
	_hide_narrator_line()
	_set_title_camera_and_bg(false)
	_title_screen.modulate.a = 1.0
	_title_screen.visible = true
	_save_game()
	_save_game()


func _transition_to_title_screen() -> void:
	if _fade_rect == null or _title_screen == null:
		return
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_rect.color.a = 0.0

	var tw_out := create_tween()
	tw_out.tween_property(_fade_rect, "color:a", 1.0, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw_out.finished

	_is_zorome_title_animating = false
	_zorome_float_dice.clear()
	if _zorome_dice_root:
		for child in _zorome_dice_root.get_children():
			child.queue_free()
	if _zorome_particles:
		_zorome_particles.emitting = false
	if _zorome_title_root:
		_zorome_title_root.visible = false
	if _zorome_ring:
		_zorome_ring.visible = false
	if _clear_halo_rect:
		_clear_halo_rect.visible = false
	if _clear_halo_mat:
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)
	if _clear_dialogue_vbox:
		_clear_container(_clear_dialogue_vbox)
		_clear_dialogue_vbox.visible = false
	if _zorome_layer:
		_zorome_layer.visible = false

	# 3D背景をタイトル用の水平寄りの目線・クリア時6個ゾロ目配置にする
	_set_title_camera_and_bg(true)

	_title_screen.visible = true
	_save_game()
	await get_tree().create_timer(0.5).timeout

	var tw_in := create_tween()
	tw_in.tween_property(_fade_rect, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_title_start_pressed() -> void:
	if _is_title_transitioning:
		return
	_is_title_transitioning = true
	_title_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in _title_screen.get_children():
		if c is Button:
			c.disabled = true

	# 1. タイトルUIをフェードアウトさせつつ、残る2つは実物理シミュレーションで通常のロールと同様に転がし、
	#    残り4つはエリア外へ飛んでゆっくり自由落下して消える
	var sorted_idx: Array[int] = []
	for i in range(dice_list.size()):
		sorted_idx.append(i)
	sorted_idx.sort_custom(func(a: int, b: int) -> bool:
		return dice_list[a].global_position.length_squared() < dice_list[b].global_position.length_squared()
	)

	var keep_set := {}
	var kept_visuals: Array[Dice3D] = []
	for k in range(mini(START_DICE_COUNT, sorted_idx.size())):
		var idx := sorted_idx[k]
		keep_set[idx] = true
		kept_visuals.append(dice_list[idx])

	# 残る2つのダイスをその場の位置・姿勢から実物理シミュレーションで弾き飛ばす
	var prev_max_steps := Engine.max_physics_steps_per_frame
	var prev_ticks := Engine.physics_ticks_per_second
	const TITLE_PRESIM_MULT := 40
	Engine.physics_ticks_per_second = prev_ticks * TITLE_PRESIM_MULT
	Engine.max_physics_steps_per_frame = 400
	Engine.time_scale = float(TITLE_PRESIM_MULT)

	# 使わない4つの物理用ダイスを退避・停止させて、残る2つと衝突しないようにする
	for k in range(kept_visuals.size(), sim_dice_list.size()):
		var unused_sd := sim_dice_list[k]
		if is_instance_valid(unused_sd):
			unused_sd.freeze = true
			unused_sd.collision_layer = 0
			unused_sd.collision_mask = 0
			unused_sd.global_position = Vector3(0.0, -100.0, 0.0)

	var sim_kept: Array[Dice3D] = []
	for k in range(kept_visuals.size()):
		sim_kept.append(sim_dice_list[k])

	for _sim_attempt in range(6):
		for k in range(kept_visuals.size()):
			var kd := kept_visuals[k]
			var sd := sim_kept[k]
			var throw_vel := Vector3(
				randf_range(-2.2, 2.2),
				randf_range(10.5, 12.8),
				randf_range(-2.2, 2.2)
			)
			var ang_vel := Vector3(
				randf_range(-16.0, 16.0),
				randf_range(-16.0, 16.0),
				randf_range(-16.0, 16.0)
			)
			sd.start_presimulation(kd.global_position + Vector3(0.0, 0.02, 0.0), throw_vel, ang_vel, bounce_value, kd.global_transform.basis, true)

		var safety_frames := 0
		while safety_frames < 480:
			await get_tree().physics_frame
			safety_frames += 1
			var all_settled := true
			for sd in sim_kept:
				if not sd.is_settled:
					all_settled = false
					break
			if all_settled:
				break

		if sim_kept.size() < 2 or sim_kept[0].get_top_face() != sim_kept[1].get_top_face():
			break

	Engine.physics_ticks_per_second = prev_ticks
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = prev_max_steps

	var keep_max_frames := 0
	for k in range(kept_visuals.size()):
		var kd := kept_visuals[k]
		var sd := sim_kept[k]
		kd.recorded_transforms = sd.recorded_transforms.duplicate()
		kd.recorded_impacts = sd.recorded_impacts.duplicate()
		if kd._mesh_inst:
			kd._mesh_inst.transform.basis = Basis.IDENTITY
		keep_max_frames = maxi(keep_max_frames, kd.recorded_transforms.size())

	# 消える4つのダイスの放物線・自由落下パラメータ（通常ロールに合うようゆったりした速度）
	var fly_items: Array[Dictionary] = []
	for i in range(dice_list.size()):
		if keep_set.has(i):
			continue
		var d := dice_list[i]
		var out_dir := Vector3(d.global_position.x, 0.0, d.global_position.z)
		if out_dir.length_squared() < 0.05:
			out_dir = Vector3(1.0 if (i % 2 == 0) else -1.0, 0.0, randf_range(-0.7, 0.7))
		out_dir = out_dir.normalized().rotated(Vector3.UP, randf_range(-0.35, 0.35))
		var spin_axis := Vector3(-out_dir.z, randf_range(-0.35, 0.35), out_dir.x).normalized()
		fly_items.append({
			"node": d,
			"start_pos": d.global_position,
			"start_basis": d.global_transform.basis,
			"horiz_vel": out_dir * randf_range(6.8, 9.2),
			"vy": randf_range(13.5, 16.5),
			"axis": spin_axis,
			"spin_speed": randf_range(6.5, 9.5),
		})

	var replay_spd := 1.45
	var keep_dur := float(maxi(1, keep_max_frames - 1)) / (60.0 * replay_spd)
	var fly_dur := 2.35
	var total_dur := maxf(keep_dur, fly_dur)
	var gravity := 16.0
	var sfx_state := {"last_frame": -1}
	_play_dice_bounce(0.75)

	# 2. ロール演出と画面遷移（タイトルフェードアウト・カメラ上昇・「ダイスを振る」フェードイン）を同時に実行
	if _btn_roll:
		_btn_roll.anchor_left = 0.5
		_btn_roll.anchor_right = 0.5
		_btn_roll.visible = true
		_btn_roll.modulate.a = 0.0
		_btn_roll.disabled = true
	for dbg_btn: Control in [_btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save]:
		if dbg_btn:
			dbg_btn.visible = is_debug_enabled
			dbg_btn.modulate.a = 0.0

	var tw_all := create_tween()
	tw_all.set_parallel(true)
	tw_all.tween_property(_title_screen, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _main_cam:
		tw_all.tween_method(func(t: float):
			_main_cam.global_position = TITLE_CAM_POS.lerp(START_CAM_POS, t)
			_main_cam.look_at(TITLE_CAM_LOOK.lerp(START_CAM_LOOK, t), Vector3.UP)
		, 0.0, 1.0, 1.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for btn: Control in [_btn_roll, _btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save]:
		if btn and btn.visible:
			tw_all.tween_property(btn, "modulate:a", 1.0, 0.70).set_delay(0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tw_all.tween_method(func(elapsed: float):
		# 残る2つ：実物理リプレイを通常より少しゆっくり再生（バウンド音も物理衝突と同期）
		var f_float := elapsed * 60.0 * replay_spd
		var idx := mini(int(f_float), maxi(0, keep_max_frames - 1))
		var next_idx := mini(idx + 1, maxi(0, keep_max_frames - 1))
		var alpha := clampf(f_float - float(idx), 0.0, 1.0)
		var prev_f: int = int(sfx_state["last_frame"])
		if idx > prev_f:
			for f_step in range(prev_f + 1, idx + 1):
				for kd in kept_visuals:
					if f_step < kd.recorded_impacts.size() and kd.recorded_impacts[f_step] > 0.0:
						_play_dice_bounce(kd.recorded_impacts[f_step])
			sfx_state["last_frame"] = idx
		for kd in kept_visuals:
			if not is_instance_valid(kd) or kd.recorded_transforms.is_empty():
				continue
			var i0 := mini(idx, kd.recorded_transforms.size() - 1)
			var i1 := mini(next_idx, kd.recorded_transforms.size() - 1)
			kd.global_transform = kd.recorded_transforms[i0].interpolate_with(kd.recorded_transforms[i1], alpha)

		# 消える4つ：エリア外へ飛んで重力で自由落下して画面外へ消える
		for item in fly_items:
			var d: Dice3D = item["node"]
			if not is_instance_valid(d):
				continue
			var sp: Vector3 = item["start_pos"]
			var hv: Vector3 = item["horiz_vel"]
			var vy: float = float(item["vy"])
			var y_pos := sp.y + vy * elapsed - 0.5 * gravity * elapsed * elapsed
			d.global_position = Vector3(sp.x + hv.x * elapsed, y_pos, sp.z + hv.z * elapsed)
			var axis: Vector3 = item["axis"]
			var sb: Basis = item["start_basis"]
			d.global_transform.basis = Basis(axis, float(item["spin_speed"]) * elapsed) * sb
	, 0.0, total_dur, total_dur).set_trans(Tween.TRANS_LINEAR)
	await tw_all.finished

	# 3. 残った2つのダイスだけを引き継ぎ、初期ゲーム状態へリセット
	var kept_dice: Array[Dice3D] = []
	for i in range(dice_list.size()):
		var d := dice_list[i]
		if keep_set.has(i):
			d.set_material_tier(0)
			kept_dice.append(d)
		elif is_instance_valid(d):
			d.queue_free()
	dice_list = kept_dice

	for sd in sim_dice_list:
		if is_instance_valid(sd):
			sd.queue_free()
	sim_dice_list.clear()
	for _i in range(START_DICE_COUNT):
		var sd := Dice3D.new()
		sd.is_physics_only = true
		add_child(sd)
		sim_dice_list.append(sd)

	_start_new_game(false)
	_title_screen.visible = false
	_title_screen.modulate.a = 1.0
	_title_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	for c in _title_screen.get_children():
		if c is Button:
			c.disabled = false
	_is_title_transitioning = false
	_update_ui()


func _setup_chromatic_aberration() -> void:
	var ca_layer := CanvasLayer.new()
	ca_layer.layer = 50
	add_child(ca_layer)

	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 0.02) = 0.0024;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.15;
uniform float grille_strength : hint_range(0.0, 0.4) = 0.12;

void fragment() {
	vec2 uv = SCREEN_UV;

	// 色収差（放射状 ＋ ブラウン管のわずかなRGBコンバージェンスずれ）
	vec2 dir = uv - vec2(0.5);
	float dist = length(dir);
	vec2 ca_offset = dir * dist * strength + vec2(0.0006, 0.0);

	float r = texture(SCREEN_TEXTURE, clamp(uv + ca_offset, vec2(0.0), vec2(1.0))).r;
	float g = texture(SCREEN_TEXTURE, uv).g;
	float b = texture(SCREEN_TEXTURE, clamp(uv - ca_offset, vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// 走査線（スキャンライン）
	float screen_h = 1.0 / max(SCREEN_PIXEL_SIZE.y, 0.0001);
	float scan = sin(uv.y * screen_h * 1.5707963);
	col *= 1.0 - scanline_strength * (0.5 - 0.5 * scan);

	// RGBアパーチャグリル（蛍光体マスク）
	float px = uv.x / max(SCREEN_PIXEL_SIZE.x, 0.0001);
	float sub = mod(floor(px), 3.0);
	vec3 mask = vec3(
		sub < 0.5 ? 1.0 : 1.0 - grille_strength,
		(sub >= 0.5 && sub < 1.5) ? 1.0 : 1.0 - grille_strength,
		sub >= 1.5 ? 1.0 : 1.0 - grille_strength
	);
	col *= mask;

	// 走査線・アパーチャグリル分の輝度補正（ビネットなし）
	col *= 1.13;

	COLOR = vec4(col, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader

	var rect := ColorRect.new()
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	ca_layer.add_child(rect)


func _get_zorome_name(count: int) -> String:
	return GameTexts.zorome_name(count)


func _get_face_to_camera_basis(face: int) -> Basis:
	var from_n: Vector3 = Dice3D.FACE_NORMALS[face]
	var to_n := Vector3.BACK
	if from_n.is_equal_approx(to_n):
		return Basis.IDENTITY
	elif from_n.is_equal_approx(-to_n):
		return Basis(Vector3.UP, PI)
	else:
		var axis := from_n.cross(to_n).normalized()
		return Basis(axis, PI * 0.5)


func _build_zorome_title_3d(title_text: String) -> void:
	for child in _zorome_title_root.get_children():
		child.queue_free()
	_zorome_title_chars.clear()

	var char_entries: Array = []
	var total_w := 0.0
	var kerning := 0.045
	var space_w := 0.34

	var title_font := FontVariation.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "Yu Mincho", "Noto Serif"])
	title_font.base_font = sys_font

	for i in range(title_text.length()):
		var ch := title_text.substr(i, 1)
		if ch == " ":
			char_entries.append([null, space_w])
			total_w += space_w
		else:
			var tm := TextMesh.new()
			tm.font = title_font
			tm.text = ch
			tm.font_size = 128
			tm.pixel_size = 0.0085
			tm.depth = 0.24
			tm.curve_step = 0.5
			tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tm.material = _zorome_title_mat
			var w := maxf(0.16, tm.get_aabb().size.x)
			char_entries.append([tm, w])
			total_w += w + kerning

	if char_entries.size() > 0:
		total_w -= kerning

	var cursor_x := -total_w * 0.5
	for entry: Array in char_entries:
		var w: float = entry[1]
		if entry[0] == null:
			cursor_x += w
		else:
			var tm: TextMesh = entry[0]
			var inst := MeshInstance3D.new()
			inst.mesh = tm
			inst.position = Vector3(cursor_x + w * 0.5, 0.0, 0.0)
			_zorome_title_root.add_child(inst)
			_zorome_title_chars.append(inst)
			cursor_x += w + kerning


func _play_zorome_showcase(dice_val: float, role_name: String, role_mult: float, earned: float, face_val: int) -> void:
	_clear_container(_vbox_z_add)
	_clear_container(_vbox_z_mult)
	_sep_z_total.visible = false
	_lbl_z_total.visible = false
	_zorome_gain_box.visible = false
	_lbl_z_gain.visible = false
	_lbl_z_gain.modulate.a = 0.0
	_zorome_gain_die.visible = false
	_zorome_gain_ring.visible = false
	_zorome_gain_particles.emitting = false
	_btn_zorome_ok.visible = false
	_btn_zorome_ok.modulate.a = 0.0
	_zorome_calc_box.visible = false
	_zorome_title_root.visible = false
	_zorome_ring.visible = false
	_zorome_particles.emitting = false
	_is_zorome_title_animating = false
	_zorome_wave_time = 0.0
	_zorome_float_time = 0.0
	_zorome_float_dice.clear()
	_zorome_dim.color.a = 0.0
	_zorome_flash.color.a = 0.0
	if _clear_halo_rect:
		_clear_halo_rect.visible = false
	if _clear_halo_mat:
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)
	_zorome_layer.offset = Vector2.ZERO
	_zorome_layer.visible = true

	for child in _zorome_dice_root.get_children():
		child.queue_free()

	# 3Dトレイ上のダイス位置から前方へ引っ張ってくる準備
	var count := dice_list.size()
	var z_dice: Array[Dice3D] = []
	var start_positions: Array[Vector3] = []
	var end_positions: Array[Vector3] = []
	var start_quats: Array[Quaternion] = []
	var end_quat := _get_face_to_camera_basis(face_val).get_rotation_quaternion()

	var spacing := 1.62
	for i in range(count):
		var src := dice_list[i]
		var screen_p := _main_cam.unproject_position(src.global_position)
		var sp := _zorome_cam.project_position(screen_p, 11.5)
		var ep := Vector3((float(i) - float(count - 1) * 0.5) * spacing, 0.95, 0.48)

		var mesh_basis := src._mesh_inst.transform.basis if src._mesh_inst else Basis.IDENTITY
		var world_b := src.global_transform.basis * mesh_basis
		var sb := _zorome_cam.global_transform.basis * (_main_cam.global_transform.basis.inverse() * world_b)

		var zd := Dice3D.new()
		zd.is_physics_only = false
		zd.material_tier = lv_dice_value_up
		_zorome_dice_root.add_child(zd)
		zd.global_position = sp
		zd.global_transform.basis = sb

		z_dice.append(zd)
		start_positions.append(sp)
		end_positions.append(ep)
		start_quats.append(sb.get_rotation_quaternion())
		src.visible = false

	# 1. 背景グレーアウト＋ダイスがぞろ目の目を正面に向けつつ前方へ移動（集約音）
	if _sfx_charge:
		_sfx_charge.volume_db = 2.0
		_sfx_charge.pitch_scale = 1.0
		_sfx_charge.play()
	var tw_move := create_tween()
	tw_move.set_parallel(true)
	tw_move.tween_property(_zorome_dim, "color:a", 0.84, 1.10)
	tw_move.tween_method(func(t: float):
		for i in range(z_dice.size()):
			z_dice[i].global_position = start_positions[i].lerp(end_positions[i], t)
			z_dice[i].global_transform.basis = Basis(start_quats[i].slerp(end_quat, t))
	, 0.0, 1.0, 1.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_move.finished
	if _sfx_charge and _sfx_charge.playing:
		_sfx_charge.stop()
	# フラッシュ＆インパクト直前の一瞬の静寂（溜め → 無音 → 爆発）
	await get_tree().create_timer(0.14).timeout

	# 2. 移動しきったら：3D立体 N of a Kind 表示＋画面発光＋強めの振動＋破片飛散＋光サークル＋重厚インパクト音
	_build_zorome_title_3d(_get_zorome_name(count))
	_zorome_title_root.scale = Vector3(1.25, 1.25, 1.25)
	_zorome_title_root.visible = true
	_zorome_float_dice.clear()
	_zorome_float_blend = 0.0
	for i in range(z_dice.size()):
		_zorome_float_dice.append({
			"node": z_dice[i],
			"base_pos": end_positions[i],
			"base_rot": end_quat,
			"phase_y": randf_range(0.0, TAU),
			"phase_r": randf_range(0.0, TAU),
			"freq_y": randf_range(1.2, 1.8),
			"freq_r": randf_range(0.9, 1.4),
		})
	_is_zorome_title_animating = true
	create_tween().tween_property(self, "_zorome_float_blend", 1.0, 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_zorome_particles.restart()
	_zorome_particles.emitting = true

	_zorome_ring.scale = Vector3(0.15, 0.15, 0.15)
	_zorome_ring_mat.albedo_color.a = 0.95
	_zorome_ring.visible = true

	_play_heavy_impact(0.92, 4.0)

	var tier_step := float(clampi(count - 2, 0, 3))
	var halo_target := 0.14 + tier_step * 0.08
	var ring_target := 6.5 + tier_step * 1.0
	var flash_alpha := 0.40 + tier_step * 0.08
	var shake_amp := 22.0 + tier_step * 5.0

	if _clear_halo_rect and _clear_halo_mat:
		_clear_halo_rect.visible = true
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)

	var tw_fx := create_tween()
	tw_fx.set_parallel(true)
	tw_fx.tween_property(_zorome_title_root, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_fx.tween_property(_zorome_ring, "scale", Vector3(ring_target, ring_target, ring_target), 0.52).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw_fx.tween_property(_zorome_ring_mat, "albedo_color:a", 0.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _clear_halo_mat:
		tw_fx.tween_method(func(v: float):
			_clear_halo_mat.set_shader_parameter("intensity", v)
		, 0.0, halo_target, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_zorome_flash.color.a = flash_alpha
	tw_fx.tween_property(_zorome_flash, "color:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_fx.tween_method(func(progress: float):
		var amp := shake_amp * pow(1.0 - progress, 1.4)
		_zorome_layer.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	, 0.0, 1.0, 0.42)
	await tw_fx.finished
	_zorome_layer.offset = Vector2.ZERO
	_zorome_ring.visible = false

	await get_tree().create_timer(0.18).timeout

	# 3. 得点計算を、よりゆっくり、より重厚な音で行う（上端固定）
	_zorome_calc_box.visible = true
	var sum := face_val * dice_count
	var sum_mult := 1.0 + float(sum) * 0.01
	var step_rows: Array = [
		[_vbox_z_add, GameTexts.t("CALC_DICE_VALUE"), "$ %.2f" % dice_val, Color(0.95, 0.96, 1.0)],
		[_vbox_z_mult, GameTexts.t("CALC_SUM", {"sum": sum}), _format_mult(sum_mult), Color(0.65, 0.88, 1.0)],
		[_vbox_z_mult, GameTexts.t("CALC_COUNT_BONUS"), "x%d" % dice_count, Color(0.65, 0.88, 1.0)],
	]
	if role_name != "":
		step_rows.append([_vbox_z_mult, role_name, _format_mult(role_mult), Color(0.65, 0.95, 0.78)])
	step_rows.append([_vbox_z_mult, GameTexts.t("CALC_ZOROME", {"count": dice_count}), "x%d" % dice_count, Color(1.0, 0.85, 0.35)])

	for row_data: Array in step_rows:
		var target_box: VBoxContainer = row_data[0]
		_add_calc_row(target_box, row_data[1], row_data[2], row_data[3], 25)
		if _sfx_heavy_tick:
			_sfx_heavy_tick.play()
		await get_tree().create_timer(0.28).timeout

	_sep_z_total.visible = true
	_lbl_z_total.text = "$ %.2f" % earned
	_lbl_z_total.visible = true
	if _sfx_heavy_tick:
		_sfx_heavy_tick.play()

	# 4. ダイス増加時：「ダイスを一つ獲得」テキスト → 光集約・爆発＋回転3Dダイス出現 → OKフェードイン
	if dice_count < TARGET_DICE_COUNT:
		await get_tree().create_timer(0.45).timeout

		_zorome_gain_box.visible = true
		_lbl_z_gain.visible = true
		_lbl_z_gain.modulate.a = 0.0
		_zorome_gain_die.visible = false
		var tw_txt := create_tween()
		tw_txt.tween_property(_lbl_z_gain, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw_txt.finished

		await get_tree().create_timer(0.20).timeout

		# 光が集まる演出＋逆再生風チャージ音
		_zorome_gain_ring.visible = true
		_zorome_gain_ring.scale = Vector3(2.4, 2.4, 2.4)
		_zorome_gain_ring_mat.albedo_color.a = 0.0
		if _sfx_charge:
			_sfx_charge.volume_db = -26.0
			_sfx_charge.pitch_scale = 1.25
			_sfx_charge.play()
		var tw_charge := create_tween()
		tw_charge.set_parallel(true)
		if _sfx_charge:
			tw_charge.tween_property(_sfx_charge, "volume_db", -4.5, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_charge.tween_property(_zorome_gain_ring, "scale", Vector3(0.22, 0.22, 0.22), 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_charge.tween_property(_zorome_gain_ring_mat, "albedo_color:a", 0.95, 1.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw_charge.finished
		if _sfx_charge:
			_sfx_charge.pitch_scale = 1.0
			_sfx_charge.volume_db = 2.0

		# 光の爆発＋効果音＋現在のダイス価値に応じた3Dダイス出現
		if _sfx_impact:
			_sfx_impact.play()
		_zorome_gain_particles.restart()
		_zorome_gain_particles.emitting = true
		_zorome_gain_die.set_material_tier(lv_dice_value_up)
		_zorome_gain_die.scale = Vector3(0.01, 0.01, 0.01)
		_zorome_gain_die.visible = true

		var tw_pop := create_tween()
		tw_pop.set_parallel(true)
		tw_pop.tween_property(_zorome_gain_die, "scale", Vector3.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_pop.tween_property(_zorome_gain_ring, "scale", Vector3(2.8, 2.8, 2.8), 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_pop.tween_property(_zorome_gain_ring_mat, "albedo_color:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw_pop.finished
		_zorome_gain_ring.visible = false

		await get_tree().create_timer(0.45).timeout
	else:
		await get_tree().create_timer(0.35).timeout

	_btn_zorome_ok.visible = true
	_btn_zorome_ok.modulate.a = 0.0
	var tw_ok := create_tween()
	tw_ok.tween_property(_btn_zorome_ok, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_ok.finished
	_btn_zorome_ok.grab_focus()
	await _btn_zorome_ok.pressed

	# 演出終了：元のダイスを表示に戻してオーバーレイを閉じる
	_is_zorome_title_animating = false
	_zorome_float_dice.clear()
	if _clear_halo_rect:
		_clear_halo_rect.visible = false
	if _clear_halo_mat:
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)
	for src in dice_list:
		src.visible = true
	for child in _zorome_dice_root.get_children():
		child.queue_free()
	_zorome_layer.visible = false


func _play_clear_showcase(face_val: int) -> void:
	# 既存セリフや計算表示を整理
	await _hide_narrator_line()
	if _panel_score:
		_panel_score.visible = false
	if _lbl_pt_gain:
		_lbl_pt_gain.visible = false

	# 1. 左右UIが消えつつ、ロールボタンと3Dカメラが中央へスライド（同時にBGMも静かにフェードアウト）
	if _bgm_player and _bgm_player.playing:
		var tw_bgm := create_tween()
		tw_bgm.tween_property(_bgm_player, "volume_db", -45.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_bgm.finished.connect(func():
			if game_state == GameState.GAME_CLEAR and _bgm_player:
				_bgm_player.stop()
		)
	var tw_slide := create_tween()
	tw_slide.set_parallel(true)
	for p: Control in [_panel_shop, _panel_stage, _panel_pts, _btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save]:
		if p and p.visible:
			tw_slide.tween_property(p, "modulate:a", 0.0, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _main_cam:
		tw_slide.tween_property(_main_cam, "global_position:x", 0.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _btn_roll:
		tw_slide.tween_property(_btn_roll, "anchor_left", 0.5, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_slide.tween_property(_btn_roll, "anchor_right", 0.5, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_slide.tween_property(_btn_roll, "modulate:a", 0.0, 0.45).set_delay(0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_slide.finished

	for p: Control in [_panel_shop, _panel_stage, _panel_pts, _btn_debug_free, _btn_debug_clear, _btn_debug_title, _btn_debug_reset_save, _btn_roll]:
		if p:
			p.visible = false

	# 2. 6つのダイスを1つずつ重なりながら前面へ移動させる（左から順にスタッガード移動）
	_zorome_calc_box.visible = false
	_zorome_title_root.visible = false
	_zorome_ring.visible = false
	_zorome_particles.emitting = false
	_is_zorome_title_animating = false
	_zorome_float_dice.clear()
	_zorome_dim.color.a = 0.0
	_zorome_flash.color.a = 0.0
	if _clear_halo_rect:
		_clear_halo_rect.visible = false
	if _clear_halo_mat:
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)
	_zorome_layer.offset = Vector2.ZERO
	_zorome_layer.visible = true
	_clear_container(_clear_dialogue_vbox)
	_clear_dialogue_vbox.visible = true

	for child in _zorome_dice_root.get_children():
		child.queue_free()

	_saved_clear_dice_transforms.clear()
	for src in dice_list:
		var mesh_b := src._mesh_inst.transform.basis if src._mesh_inst else Basis.IDENTITY
		_saved_clear_dice_transforms.append({
			"pos": src.global_position,
			"basis": src.global_transform.basis * mesh_b,
			"tier": lv_dice_value_up,
		})
	_save_game()

	var sorted_src: Array[Dice3D] = dice_list.duplicate()
	sorted_src.sort_custom(func(a: Dice3D, b: Dice3D) -> bool:
		return _main_cam.unproject_position(a.global_position).x < _main_cam.unproject_position(b.global_position).x
	)

	var count := sorted_src.size()
	var z_dice: Array[Dice3D] = []
	var start_positions: Array[Vector3] = []
	var end_positions: Array[Vector3] = []
	var start_quats: Array[Quaternion] = []
	var end_quat := _get_face_to_camera_basis(face_val).get_rotation_quaternion()

	var spacing := 1.62
	var fov_ratio := tan(deg_to_rad(_main_cam.fov * 0.5)) / tan(deg_to_rad(_zorome_cam.fov * 0.5))
	for i in range(count):
		var src := sorted_src[i]
		var screen_p := _main_cam.unproject_position(src.global_position)
		var main_dist := _main_cam.global_position.distance_to(src.global_position)
		var sp := _zorome_cam.project_position(screen_p, main_dist * fov_ratio)
		var ep := Vector3((float(i) - float(count - 1) * 0.5) * spacing, 0.95, 0.55)

		var mesh_basis := src._mesh_inst.transform.basis if src._mesh_inst else Basis.IDENTITY
		var world_b := src.global_transform.basis * mesh_basis
		var sb := _zorome_cam.global_transform.basis * (_main_cam.global_transform.basis.inverse() * world_b)

		var zd := Dice3D.new()
		zd.is_physics_only = false
		zd.material_tier = lv_dice_value_up
		_zorome_dice_root.add_child(zd)
		zd.global_position = sp
		zd.global_transform.basis = sb

		z_dice.append(zd)
		start_positions.append(sp)
		end_positions.append(ep)
		start_quats.append(sb.get_rotation_quaternion())
		src.visible = false

	_zorome_wave_time = 0.0
	_zorome_float_time = 0.0
	_zorome_float_blend = 0.0
	_zorome_float_dice.clear()
	_is_zorome_title_animating = false

	var tw_dice := create_tween()
	tw_dice.set_parallel(true)
	tw_dice.tween_property(_zorome_dim, "color:a", 0.88, 2.35)
	tw_dice.tween_method(func(t: float):
		for i in range(z_dice.size()):
			z_dice[i].global_position = start_positions[i].lerp(end_positions[i], t)
			z_dice[i].global_transform.basis = Basis(start_quats[i].slerp(end_quat, t))
	, 0.0, 1.0, 2.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw_dice.finished

	for i in range(z_dice.size()):
		_zorome_float_dice.append({
			"node": z_dice[i],
			"base_pos": end_positions[i],
			"base_rot": end_quat,
			"phase_y": randf_range(0.0, TAU),
			"phase_r": randf_range(0.0, TAU),
			"freq_y": randf_range(1.2, 1.8),
			"freq_r": randf_range(0.9, 1.4),
		})
	_is_zorome_title_animating = true
	create_tween().tween_property(self, "_zorome_float_blend", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 2b. すべて揃ったら、静寂の一拍 → ゆっくり画面が明るくなる集約演出＋重厚な低音インパクトで「Six of a Kind」出現
	await get_tree().create_timer(0.35).timeout
	_zorome_flash.color.a = 0.0
	if _sfx_charge:
		_sfx_charge.volume_db = 2.0
		_sfx_charge.pitch_scale = 0.65
		_sfx_charge.play()
	var tw_gather := create_tween()
	tw_gather.tween_property(_zorome_flash, "color:a", 1.0, 2.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw_gather.finished
	if _sfx_charge:
		if _sfx_charge.playing:
			_sfx_charge.stop()
		_sfx_charge.pitch_scale = 1.0
	# フラッシュ＆インパクト直前の一瞬の静寂（溜め → 一瞬の白光・無音 → 爆発）
	await get_tree().create_timer(0.06).timeout

	_build_zorome_title_3d(_get_zorome_name(TARGET_DICE_COUNT))
	_zorome_title_root.scale = Vector3(1.65, 1.65, 1.65)
	_zorome_title_root.visible = true

	_zorome_particles.restart()
	_zorome_particles.emitting = true

	_zorome_ring.scale = Vector3(0.15, 0.15, 0.15)
	_zorome_ring_mat.albedo_color.a = 1.0
	_zorome_ring.visible = true

	_play_heavy_impact(0.92, 4.0)
	if _bgm_player:
		_bgm_player.volume_db = -45.0
		_bgm_player.play()
		create_tween().tween_property(_bgm_player, "volume_db", BGM_VOLUME_DB, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if _clear_halo_rect and _clear_halo_mat:
		_clear_halo_rect.visible = true
		_clear_halo_mat.set_shader_parameter("intensity", 0.0)

	var tw_fx := create_tween()
	tw_fx.set_parallel(true)
	if _clear_halo_mat:
		tw_fx.tween_method(func(v: float):
			_clear_halo_mat.set_shader_parameter("intensity", v)
		, 0.0, 0.50, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_fx.tween_property(_zorome_title_root, "scale", Vector3(1.08, 1.08, 1.08), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_fx.tween_property(_zorome_ring, "scale", Vector3(11.5, 11.5, 11.5), 0.68).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw_fx.tween_property(_zorome_ring_mat, "albedo_color:a", 0.0, 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_zorome_flash.color.a = 1.0
	tw_fx.tween_property(_zorome_flash, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw_fx.tween_method(func(progress: float):
		var amp := 46.0 * pow(1.0 - progress, 1.35)
		_zorome_layer.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	, 0.0, 1.0, 0.56)
	await tw_fx.finished
	_zorome_layer.offset = Vector2.ZERO
	_zorome_ring.visible = false
	if _sfx_impact:
		_sfx_impact.pitch_scale = 1.0

	# 3. すべてが前面に揃って少し間を置いてから、ダイス直下から下方向へ順にセリフを出現（仮テキスト）
	await get_tree().create_timer(3.2).timeout

	var elapsed_sec := float(Time.get_ticks_msec() - _game_start_msec) / 1000.0
	var elapsed_min := maxi(1, int(round(elapsed_sec / 60.0)))
	for line_str in GameTexts.lines("CLEAR_MONOLOGUE", {"min": elapsed_min, "rolls": roll_count}):
		if line_str == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(980, 12)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_clear_dialogue_vbox.add_child(gap)
			await get_tree().create_timer(0.45).timeout
			continue

		var slot := Control.new()
		slot.custom_minimum_size = Vector2(980, 34)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clear_dialogue_vbox.add_child(slot)

		var lbl := Label.new()
		lbl.text = line_str
		lbl.position = Vector2(0.0, -12.0)
		lbl.size = Vector2(980, 34)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 27)
		lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 0.93))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.modulate.a = 0.0
		slot.add_child(lbl)

		var tw_line := create_tween()
		tw_line.set_parallel(true)
		tw_line.tween_property(lbl, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_line.tween_property(lbl, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tw_line.finished
		var wait_dur := clampf(2.0 + float(line_str.length()) * 0.15, 3.4, 7.5)
		await get_tree().create_timer(wait_dur).timeout

	await get_tree().create_timer(1.2).timeout

	var ok_gap := Control.new()
	ok_gap.custom_minimum_size = Vector2(980, 14)
	ok_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear_dialogue_vbox.add_child(ok_gap)

	var ok_btn := Button.new()
	ok_btn.text = GameTexts.t("UI_OK_BUTTON")
	ok_btn.custom_minimum_size = Vector2(180, 50)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.add_theme_font_size_override("font_size", 22)
	ok_btn.theme = _get_button_theme()
	ok_btn.modulate.a = 0.0
	ok_btn.disabled = true
	_clear_dialogue_vbox.add_child(ok_btn)

	var tw_ok := create_tween()
	tw_ok.tween_property(ok_btn, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_ok.finished
	ok_btn.disabled = false
	await ok_btn.pressed
	ok_btn.disabled = true
	await _transition_to_title_screen()


func _show_point_gain_popup(amount: float) -> void:
	if _lbl_pt_gain == null:
		return
	_lbl_pt_gain.text = "+$ %.2f" % amount
	_lbl_pt_gain.visible = true
	_lbl_pt_gain.modulate = Color(0.55, 1.0, 0.65, 1.0)
	_lbl_pt_gain.offset_top = -152
	_lbl_pt_gain.offset_bottom = -114
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_lbl_pt_gain, "offset_top", -186.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lbl_pt_gain, "offset_bottom", -148.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lbl_pt_gain, "modulate:a", 0.0, 0.85).set_delay(0.25)


func _show_game_clear_modal() -> void:
	var fav_pct := _get_face_probability(TARGET_FACE) * 100.0
	_lbl_clear_summary.text = (
		"おめでとうございます！\n"
		+ "6つのサイコロでぞろ目を達成しました！\n\n"
		+ "総ロール回数: %d 回\n" % roll_count
		+ "6の最終出現率: %.1f%%\n" % fav_pct
		+ "最終ダイス価値: $ %.2f\n" % _get_dice_value()
		+ "残り所持金: $ %.2f" % points
	)
	_modal_clear.visible = true


const FAV_PROB_STEP := 0.05

## --- ショップ強化ロジック ---
func _recalc_face_weights() -> void:
	var p_fav := minf(1.0, (1.0 / 6.0) + float(lv_fav_up) * FAV_PROB_STEP)
	var p_other := (1.0 - p_fav) / 5.0
	for f in range(1, 7):
		face_weights[f] = (p_fav if f == TARGET_FACE else p_other) * 600.0


func _is_fav_prob_max() -> bool:
	return (1.0 / 6.0) + float(lv_fav_up) * FAV_PROB_STEP >= 1.0 - 0.0001


func _get_dice_value() -> float:
	return DICE_VALUES[clampi(lv_dice_value_up, 0, DICE_VALUES.size() - 1)]


func _is_dice_value_max() -> bool:
	return lv_dice_value_up >= DICE_VALUES.size() - 1


func _cost_fav_up() -> float:
	if debug_free_shop:
		return 0.0
	return snappedf(5.00 * pow(10.0, float(lv_fav_up)), 0.01)


func _cost_speed_up() -> float:
	if debug_free_shop:
		return 0.0
	return snappedf(5.00 * pow(10.0, float(lv_speed_up)), 0.01)


func _cost_match_bonus_up() -> float:
	if debug_free_shop:
		return 0.0
	return snappedf(5.00 * pow(10.0, float(lv_match_bonus_up)), 0.01)


func _cost_dice_value_up() -> float:
	if debug_free_shop:
		return 0.0
	return snappedf(10.00 * pow(10.0, float(lv_dice_value_up)), 0.01)


func _on_buy_fav_up() -> void:
	if _is_fav_prob_max():
		return
	var cost := _cost_fav_up()
	if points + 0.0001 >= cost and game_state == GameState.PLAYING:
		points = maxf(0.0, snappedf(points - cost, 0.01))
		lv_fav_up += 1
		_recalc_face_weights()
		_update_ui()
		_save_game()
		_on_shop_purchased_narrator("fav")


func _on_buy_speed_up() -> void:
	var cost := _cost_speed_up()
	if points + 0.0001 >= cost and game_state == GameState.PLAYING:
		points = maxf(0.0, snappedf(points - cost, 0.01))
		lv_speed_up += 1
		sim_speed_scale = 2.0 * pow(1.1, float(lv_speed_up))
		_update_ui()
		_save_game()
		_on_shop_purchased_narrator("speed")


func _on_buy_match_bonus_up() -> void:
	var cost := _cost_match_bonus_up()
	if points + 0.0001 >= cost and game_state == GameState.PLAYING:
		points = maxf(0.0, snappedf(points - cost, 0.01))
		lv_match_bonus_up += 1
		_update_ui()
		_save_game()
		_on_shop_purchased_narrator("match")


func _on_buy_dice_value_up() -> void:
	if _is_dice_value_max():
		return
	var cost := _cost_dice_value_up()
	if points + 0.0001 >= cost and game_state == GameState.PLAYING:
		points = maxf(0.0, snappedf(points - cost, 0.01))
		lv_dice_value_up += 1
		for d in dice_list:
			if is_instance_valid(d):
				d.set_material_tier(lv_dice_value_up)
		_update_ui()
		_save_game()
		_on_shop_purchased_narrator("value")


func _setup_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	# 0. セリフ可読性向上用の画面下部グラデーション影（UIの背面に配置）
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.94),
		Color(0.0, 0.0, 0.0, 0.68),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 16
	grad_tex.height = 256
	grad_tex.fill_from = Vector2(0.0, 1.0)
	grad_tex.fill_to = Vector2(0.0, 0.0)

	_narrator_shadow = TextureRect.new()
	_narrator_shadow.texture = grad_tex
	_narrator_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_narrator_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_narrator_shadow.anchor_left = 0.0
	_narrator_shadow.anchor_right = 1.0
	_narrator_shadow.anchor_top = 1.0
	_narrator_shadow.anchor_bottom = 1.0
	_narrator_shadow.offset_top = -390
	_narrator_shadow.offset_bottom = 0
	_narrator_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrator_shadow.visible = false
	_narrator_shadow.modulate.a = 0.0
	canvas.add_child(_narrator_shadow)

	# 1. 右上：ショップ（背景なし・縦方向に大きく）
	_panel_shop = MarginContainer.new()
	_panel_shop.anchor_left = 1.0
	_panel_shop.anchor_right = 1.0
	_panel_shop.offset_left = -424
	_panel_shop.offset_top = 24
	_panel_shop.offset_right = -24
	_panel_shop.custom_minimum_size = Vector2(400, 480)
	_panel_shop.visible = false
	_panel_shop.modulate.a = 0.0
	canvas.add_child(_panel_shop)

	var margin_r := MarginContainer.new()
	margin_r.add_theme_constant_override("margin_left", 18)
	margin_r.add_theme_constant_override("margin_right", 18)
	margin_r.add_theme_constant_override("margin_top", 16)
	margin_r.add_theme_constant_override("margin_bottom", 16)
	_panel_shop.add_child(margin_r)

	var vbox_r := VBoxContainer.new()
	vbox_r.add_theme_constant_override("separation", 12)
	margin_r.add_child(vbox_r)

	var shop_title := Label.new()
	shop_title.text = GameTexts.t("UI_SHOP_TITLE")
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.add_theme_font_size_override("font_size", 26)
	vbox_r.add_child(shop_title)

	vbox_r.add_child(HSeparator.new())

	_btn_fav_up = _make_shop_button(vbox_r, _on_buy_fav_up)
	_btn_speed_up = _make_shop_button(vbox_r, _on_buy_speed_up)
	_btn_match_bonus_up = _make_shop_button(vbox_r, _on_buy_match_bonus_up)
	_btn_dice_value_up = _make_shop_button(vbox_r, _on_buy_dice_value_up)

	# 2. 左上：各種ステータス表示（背景なし・常時表示）
	_panel_stage = MarginContainer.new()
	_panel_stage.position = Vector2(24, 24)
	_panel_stage.custom_minimum_size = Vector2(300, 0)
	_panel_stage.visible = false
	_panel_stage.modulate.a = 0.0
	canvas.add_child(_panel_stage)

	var margin_st := MarginContainer.new()
	margin_st.add_theme_constant_override("margin_left", 18)
	margin_st.add_theme_constant_override("margin_right", 18)
	margin_st.add_theme_constant_override("margin_top", 14)
	margin_st.add_theme_constant_override("margin_bottom", 14)
	_panel_stage.add_child(margin_st)

	var vbox_st := VBoxContainer.new()
	vbox_st.add_theme_constant_override("separation", 6)
	margin_st.add_child(vbox_st)

	_lbl_stat_roll = _make_stat_label(vbox_st)
	_lbl_stat_chance = _make_stat_label(vbox_st)
	_lbl_stat_speed = _make_stat_label(vbox_st)
	_lbl_stat_match = _make_stat_label(vbox_st)
	_lbl_stat_value = _make_stat_label(vbox_st, Color(1.0, 0.86, 0.30))

	# 3. ショップの真下：筆算風ポイント計算エリア（通常時は非表示）
	_panel_score = MarginContainer.new()
	_panel_score.anchor_left = 1.0
	_panel_score.anchor_right = 1.0
	_panel_score.offset_left = -424
	_panel_score.offset_top = 524
	_panel_score.offset_right = -24
	_panel_score.custom_minimum_size = Vector2(400, 0)
	_panel_score.add_theme_constant_override("margin_left", 16)
	_panel_score.add_theme_constant_override("margin_right", 16)
	_panel_score.add_theme_constant_override("margin_top", 8)
	_panel_score.add_theme_constant_override("margin_bottom", 8)
	_panel_score.visible = false
	canvas.add_child(_panel_score)

	var vbox_l := VBoxContainer.new()
	vbox_l.add_theme_constant_override("separation", 8)
	_panel_score.add_child(vbox_l)

	_hbox_roll_faces = HBoxContainer.new()
	_hbox_roll_faces.alignment = BoxContainer.ALIGNMENT_END
	_hbox_roll_faces.add_theme_constant_override("separation", 8)
	vbox_l.add_child(_hbox_roll_faces)

	vbox_l.add_child(HSeparator.new())

	_vbox_calc_add = VBoxContainer.new()
	_vbox_calc_add.add_theme_constant_override("separation", 4)
	vbox_l.add_child(_vbox_calc_add)

	var calc_spacer := Control.new()
	calc_spacer.custom_minimum_size = Vector2(0, 6)
	vbox_l.add_child(calc_spacer)

	_vbox_calc_mult = VBoxContainer.new()
	_vbox_calc_mult.add_theme_constant_override("separation", 4)
	vbox_l.add_child(_vbox_calc_mult)

	_sep_calc_total = HSeparator.new()
	_sep_calc_total.visible = false
	vbox_l.add_child(_sep_calc_total)

	_lbl_calc_total = Label.new()
	_lbl_calc_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_calc_total.add_theme_font_size_override("font_size", 28)
	_lbl_calc_total.modulate = Color(1.0, 0.86, 0.30)
	_lbl_calc_total.visible = false
	vbox_l.add_child(_lbl_calc_total)

	# 4. 右下：所持Pt（ポイントのみを大きく表記）＋ +Ptポップアップ
	_lbl_pt_gain = Label.new()
	_lbl_pt_gain.anchor_left = 1.0
	_lbl_pt_gain.anchor_top = 1.0
	_lbl_pt_gain.anchor_right = 1.0
	_lbl_pt_gain.anchor_bottom = 1.0
	_lbl_pt_gain.offset_left = -360
	_lbl_pt_gain.offset_top = -152
	_lbl_pt_gain.offset_right = -36
	_lbl_pt_gain.offset_bottom = -114
	_lbl_pt_gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_pt_gain.add_theme_font_size_override("font_size", 28)
	_lbl_pt_gain.visible = false
	canvas.add_child(_lbl_pt_gain)

	_panel_pts = PanelContainer.new()
	_panel_pts.anchor_left = 1.0
	_panel_pts.anchor_top = 1.0
	_panel_pts.anchor_right = 1.0
	_panel_pts.anchor_bottom = 1.0
	_panel_pts.offset_left = -360
	_panel_pts.offset_top = -114
	_panel_pts.offset_right = -24
	_panel_pts.offset_bottom = -24
	_panel_pts.visible = false
	_panel_pts.modulate.a = 0.0
	canvas.add_child(_panel_pts)

	var margin_pts := MarginContainer.new()
	margin_pts.add_theme_constant_override("margin_left", 24)
	margin_pts.add_theme_constant_override("margin_right", 24)
	margin_pts.add_theme_constant_override("margin_top", 12)
	margin_pts.add_theme_constant_override("margin_bottom", 12)
	_panel_pts.add_child(margin_pts)

	_lbl_points = Label.new()
	_lbl_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_points.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_points.add_theme_font_size_override("font_size", 46)
	_lbl_points.modulate = Color(1.0, 0.86, 0.30)
	margin_pts.add_child(_lbl_points)

	# 4. 下部（イントロ中は中央0.5、遷移後はトレイ下0.41）：ロールボタン
	_btn_roll = Button.new()
	_btn_roll.text = GameTexts.t("UI_ROLL_BUTTON")
	_btn_roll.anchor_left = 0.5
	_btn_roll.anchor_right = 0.5
	_btn_roll.anchor_top = 1.0
	_btn_roll.anchor_bottom = 1.0
	_btn_roll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_btn_roll.offset_top = -96
	_btn_roll.offset_bottom = -24
	_btn_roll.custom_minimum_size = Vector2(300, 68)
	_btn_roll.add_theme_font_size_override("font_size", 21)
	_btn_roll.theme = _get_button_theme()
	_btn_roll.pressed.connect(_roll_all_dice)
	canvas.add_child(_btn_roll)

	# 4.5. 語り掛けセリフ表示（最大2行・下から出現して上へ滑らかに押し出し、遷移後は0.41へ移動）
	_narrator_vbox = Control.new()
	_narrator_vbox.theme = _get_dialogue_theme()
	_narrator_vbox.clip_contents = false
	_narrator_vbox.anchor_left = 0.5
	_narrator_vbox.anchor_right = 0.5
	_narrator_vbox.anchor_top = 1.0
	_narrator_vbox.anchor_bottom = 1.0
	_narrator_vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_narrator_vbox.offset_top = -274
	_narrator_vbox.offset_bottom = -118
	_narrator_vbox.custom_minimum_size = Vector2(1220, 148)
	_narrator_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrator_vbox.visible = false
	canvas.add_child(_narrator_vbox)

	# 5. 左下：テスト用デバッグボタン
	_btn_debug_reset_save = Button.new()
	_btn_debug_reset_save.text = "DEBUG: セーブ削除"
	_btn_debug_reset_save.anchor_left = 0.0
	_btn_debug_reset_save.anchor_top = 1.0
	_btn_debug_reset_save.anchor_right = 0.0
	_btn_debug_reset_save.anchor_bottom = 1.0
	_btn_debug_reset_save.offset_left = 24
	_btn_debug_reset_save.offset_top = -248
	_btn_debug_reset_save.offset_right = 224
	_btn_debug_reset_save.offset_bottom = -198
	_btn_debug_reset_save.add_theme_font_size_override("font_size", 15)
	_btn_debug_reset_save.theme = _get_button_theme()
	_btn_debug_reset_save.visible = false
	_btn_debug_reset_save.pressed.connect(_delete_save_and_reset)
	canvas.add_child(_btn_debug_reset_save)

	_btn_debug_title = Button.new()
	_btn_debug_title.text = "DEBUG: タイトルへ"
	_btn_debug_title.anchor_left = 0.0
	_btn_debug_title.anchor_top = 1.0
	_btn_debug_title.anchor_right = 0.0
	_btn_debug_title.anchor_bottom = 1.0
	_btn_debug_title.offset_left = 24
	_btn_debug_title.offset_top = -190
	_btn_debug_title.offset_right = 224
	_btn_debug_title.offset_bottom = -140
	_btn_debug_title.add_theme_font_size_override("font_size", 15)
	_btn_debug_title.theme = _get_button_theme()
	_btn_debug_title.visible = false
	_btn_debug_title.pressed.connect(_debug_go_to_title)
	canvas.add_child(_btn_debug_title)

	_btn_debug_clear = Button.new()
	_btn_debug_clear.text = "DEBUG: 6個ゾロ目"
	_btn_debug_clear.anchor_left = 0.0
	_btn_debug_clear.anchor_top = 1.0
	_btn_debug_clear.anchor_right = 0.0
	_btn_debug_clear.anchor_bottom = 1.0
	_btn_debug_clear.offset_left = 24
	_btn_debug_clear.offset_top = -132
	_btn_debug_clear.offset_right = 224
	_btn_debug_clear.offset_bottom = -82
	_btn_debug_clear.add_theme_font_size_override("font_size", 15)
	_btn_debug_clear.theme = _get_button_theme()
	_btn_debug_clear.visible = false
	_btn_debug_clear.pressed.connect(_debug_trigger_six_zorome)
	canvas.add_child(_btn_debug_clear)

	_btn_debug_free = Button.new()
	_btn_debug_free.text = "DEBUG: コスト0 [OFF]"
	_btn_debug_free.anchor_left = 0.0
	_btn_debug_free.anchor_top = 1.0
	_btn_debug_free.anchor_right = 0.0
	_btn_debug_free.anchor_bottom = 1.0
	_btn_debug_free.offset_left = 24
	_btn_debug_free.offset_top = -74
	_btn_debug_free.offset_right = 224
	_btn_debug_free.offset_bottom = -24
	_btn_debug_free.add_theme_font_size_override("font_size", 15)
	_btn_debug_free.theme = _get_button_theme()
	_btn_debug_free.visible = false
	_btn_debug_free.pressed.connect(func():
		debug_free_shop = not debug_free_shop
		_update_ui()
	)
	canvas.add_child(_btn_debug_free)

	# モーダル：ゲームクリア画面
	_modal_clear = _create_overlay_modal(canvas)
	_modal_clear.visible = false
	var clr_panel := PanelContainer.new()
	clr_panel.custom_minimum_size = Vector2(480, 0)
	_modal_clear.add_child(clr_panel)
	_center_control(clr_panel)

	var clr_margin := MarginContainer.new()
	clr_margin.add_theme_constant_override("margin_left", 24)
	clr_margin.add_theme_constant_override("margin_right", 24)
	clr_margin.add_theme_constant_override("margin_top", 24)
	clr_margin.add_theme_constant_override("margin_bottom", 24)
	clr_panel.add_child(clr_margin)

	var clr_vbox := VBoxContainer.new()
	clr_vbox.add_theme_constant_override("separation", 16)
	clr_margin.add_child(clr_vbox)

	var clr_title := Label.new()
	clr_title.text = "★ GAME CLEAR ★"
	clr_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clr_title.add_theme_font_size_override("font_size", 30)
	clr_title.modulate = Color(1.0, 0.85, 0.25)
	clr_vbox.add_child(clr_title)

	_lbl_clear_summary = Label.new()
	_lbl_clear_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_clear_summary.add_theme_font_size_override("font_size", 16)
	clr_vbox.add_child(_lbl_clear_summary)

	var btn_again := Button.new()
	btn_again.text = "もう一度遊ぶ"
	btn_again.custom_minimum_size = Vector2(0, 48)
	btn_again.add_theme_font_size_override("font_size", 18)
	btn_again.theme = _get_button_theme()
	btn_again.pressed.connect(_start_new_game)
	clr_vbox.add_child(btn_again)


func _create_overlay_modal(parent: Node) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	parent.add_child(bg)
	return bg


func _center_control(ctrl: Control) -> void:
	ctrl.anchor_left = 0.5
	ctrl.anchor_top = 0.5
	ctrl.anchor_right = 0.5
	ctrl.anchor_bottom = 0.5
	ctrl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ctrl.grow_vertical = Control.GROW_DIRECTION_BOTH


func _make_stat_label(parent: Control, col: Color = Color(0.92, 0.95, 1.0)) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.modulate = col
	parent.add_child(lbl)
	return lbl


func _make_flat_style(bg: Color, border: Color, border_w: int = 2, radius: int = 0, shadow: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
	return sb


func _get_jp_font() -> Font:
	if _jp_font != null:
		return _jp_font
	var dir := DirAccess.open("res://fonts")
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var low := fname.to_lower()
				if low.ends_with(".ttf") or low.ends_with(".otf") or low.ends_with(".ttc"):
					var path := "res://fonts/" + fname
					var loaded := ResourceLoader.load(path)
					if loaded == null:
						var ff := FontFile.new()
						if ff.load_dynamic_font(path) == OK:
							loaded = ff
					if loaded is Font:
						var fv_file := FontVariation.new()
						fv_file.base_font = loaded
						fv_file.spacing_glyph = 1
						_jp_font = fv_file
						return _jp_font
			fname = dir.get_next()
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Cinecaption", "しねきゃぷしょん", "BIZ UDMincho", "Yu Mincho", "Noto Serif JP", "UD Digi Kyokasho N-R"])
	var fv := FontVariation.new()
	fv.base_font = sys
	fv.spacing_glyph = 1
	_jp_font = fv
	return _jp_font


func _get_dialogue_theme() -> Theme:
	if _dialogue_theme != null:
		return _dialogue_theme
	var t := Theme.new()
	t.default_font = _get_jp_font()
	_dialogue_theme = t
	return _dialogue_theme


func _get_button_theme() -> Theme:
	if _button_theme != null:
		return _button_theme
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.set_stylebox("normal", "Button", _make_flat_style(Color(0.32, 0.34, 0.39, 0.96), Color(0.68, 0.71, 0.77, 0.92), 4, 0, false))
	t.set_stylebox("hover", "Button", _make_flat_style(Color(0.41, 0.43, 0.49, 0.98), Color(0.95, 0.84, 0.46, 0.98), 4, 0, false))
	t.set_stylebox("pressed", "Button", _make_flat_style(Color(0.24, 0.26, 0.30, 0.98), Color(1.0, 0.86, 0.35, 1.0), 4, 0, false))
	t.set_stylebox("disabled", "Button", _make_flat_style(Color(0.20, 0.22, 0.25, 0.80), Color(0.40, 0.42, 0.47, 0.60), 3, 0, false))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.96, 0.97, 0.99))
	t.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.88, 0.42))
	t.set_color("font_disabled_color", "Button", Color(0.65, 0.67, 0.70, 0.65))
	_button_theme = t
	return _button_theme


func _make_shop_button(parent: Control, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 86)
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.theme = _get_button_theme()
	btn.pressed.connect(on_pressed)
	parent.add_child(btn)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(title_lbl)

	var price_lbl := Label.new()
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_lbl.add_theme_font_size_override("font_size", 20)
	price_lbl.modulate = Color(1.0, 0.86, 0.30)
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(price_lbl)

	btn.set_meta("title_lbl", title_lbl)
	btn.set_meta("price_lbl", price_lbl)
	return btn


func _set_shop_button_state(btn: Button, title_text: String, price_text: String, can_buy: bool) -> void:
	btn.disabled = not can_buy
	var alpha := 1.0 if can_buy else 0.45
	var title_lbl: Label = btn.get_meta("title_lbl")
	var price_lbl: Label = btn.get_meta("price_lbl")
	title_lbl.text = title_text
	title_lbl.modulate = Color(1.0, 1.0, 1.0, alpha)
	price_lbl.text = price_text
	price_lbl.modulate = Color(1.0, 0.86, 0.30, alpha)


const NARRATOR_ROW_BOTTOM_Y := 100.0
const NARRATOR_ROW_UPPER_Y := 52.0
const NARRATOR_ROW_ENTER_Y := 148.0
const NARRATOR_ROW_EXIT_Y := 4.0


func _create_narrator_line_label(line_text: String) -> Label:
	var lbl := Label.new()
	lbl.text = line_text
	lbl.position = Vector2(0.0, NARRATOR_ROW_ENTER_Y)
	lbl.size = Vector2(1220, 42)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 27)
	lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 0.93))
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.modulate.a = 0.0
	return lbl


func _push_narrator_line_animated(line_text: String, dur: float = 0.42) -> Tween:
	_narrator_vbox.visible = true
	_narrator_shadow.visible = true

	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)

	while _narrator_lines.size() >= 2:
		var oldest: Label = _narrator_lines.pop_front()
		if is_instance_valid(oldest):
			tw.tween_property(oldest, "position:y", NARRATOR_ROW_EXIT_Y, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(oldest, "modulate:a", 0.0, dur * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.finished.connect(func():
				if is_instance_valid(oldest):
					oldest.queue_free()
			)

	for existing in _narrator_lines:
		if is_instance_valid(existing):
			tw.tween_property(existing, "position:y", NARRATOR_ROW_UPPER_Y, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var lbl := _create_narrator_line_label(line_text)
	_narrator_vbox.add_child(lbl)
	_narrator_lines.append(lbl)

	tw.tween_property(lbl, "position:y", NARRATOR_ROW_BOTTOM_Y, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_narrator_shadow, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_narrator_tween = tw
	return tw


func _fade_out_narrator_all(dur: float = 0.30) -> Tween:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	for lbl in _narrator_lines:
		if is_instance_valid(lbl):
			tw.tween_property(lbl, "position:y", lbl.position.y - 18.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(lbl, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_narrator_shadow, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_narrator_tween = tw
	return tw


func _trigger_narrator_for_roll(r_count: int) -> void:
	if not is_intro_mode:
		return
	if r_count >= 1 and r_count <= INTRO_ROLL_LIMIT:
		var hold := -1.0 if r_count < INTRO_ROLL_LIMIT else 4.0
		_show_narrator_line(GameTexts.t("INTRO_ROLL_%d" % r_count), hold)


func _trigger_narrator_zorome_6() -> void:
	_try_play_narrator_pool("zorome_6", GameTexts.NARRATOR_ZOROME_6_POOL)


func _trigger_narrator_zorome_other() -> void:
	var filtered: Array = []
	for entry in GameTexts.NARRATOR_ZOROME_OTHER_POOL:
		if dice_count >= int(entry.get("min_dice", 0)):
			filtered.append(entry)
	_try_play_narrator_pool("zorome_other", filtered)


func _trigger_narrator_near_miss() -> bool:
	if is_intro_mode or is_transitioning_intro or _is_narrator_busy:
		return false
	if roll_count < 50:
		return false
	var dice_key := "near_miss_dice_%d" % dice_count
	if _played_narrator_keys.has(dice_key):
		return false
	const NEAR_MISS_COOLDOWN_MSEC := 300_000
	if _near_miss_last_played_msec >= 0 and (Time.get_ticks_msec() - _near_miss_last_played_msec) < NEAR_MISS_COOLDOWN_MSEC:
		return false

	var candidates: Array = []
	for entry in GameTexts.NARRATOR_NEAR_MISS_POOL:
		if dice_count >= int(entry["min_dice"]) and not _played_narrator_keys.has(entry["key"]):
			candidates.append(entry)
	if candidates.is_empty():
		return false

	var chosen: Dictionary = candidates[randi() % candidates.size()]
	if _try_play_narrator_keyed(chosen["key"], GameTexts.lines(chosen["key"])):
		_played_narrator_keys[dice_key] = true
		_near_miss_last_played_msec = Time.get_ticks_msec()
		return true
	return false


func _trigger_narrator_idle() -> void:
	var filtered: Array = []
	for entry in GameTexts.NARRATOR_IDLE_POOL:
		if dice_count >= int(entry.get("min_dice", 0)):
			filtered.append(entry)
	_try_play_narrator_pool("idle_3min", filtered)


func _on_shop_purchased_narrator(bought_kind: String) -> void:
	if is_intro_mode or is_transitioning_intro or _is_narrator_busy:
		return

	if bought_kind == "fav" and lv_fav_up == 1:
		if _try_play_narrator_keyed("NARRATOR_SHOP_FAV_FIRST", GameTexts.lines("NARRATOR_SHOP_FAV_FIRST")):
			return

	if bought_kind == "value" and lv_dice_value_up == 1:
		if _try_play_narrator_keyed("NARRATOR_SHOP_WOOD_DIE", GameTexts.lines("NARRATOR_SHOP_WOOD_DIE")):
			return

	if bought_kind == "speed" and lv_speed_up >= 3:
		if _try_play_narrator_keyed("NARRATOR_SHOP_SPEED_3PLUS", GameTexts.lines("NARRATOR_SHOP_SPEED_3PLUS")):
			return

	if lv_fav_up == 0 and lv_speed_up >= 2 and lv_match_bonus_up >= 2:
		if _try_play_narrator_keyed("NARRATOR_SHOP_NO_FAV_2PLUS", GameTexts.lines("NARRATOR_SHOP_NO_FAV_2PLUS")):
			return

	if bought_kind == "match" and lv_match_bonus_up >= 2:
		if _try_play_narrator_keyed("NARRATOR_SHOP_MATCH_BONUS", GameTexts.lines("NARRATOR_SHOP_MATCH_BONUS")):
			return


func _try_play_narrator_keyed(key: String, lines: Array) -> bool:
	if is_intro_mode or is_transitioning_intro or _is_narrator_busy:
		return false
	if _played_narrator_keys.has(key):
		return false
	_played_narrator_keys[key] = true
	_try_play_narrator_sequence(lines)
	return true


func _try_play_narrator_pool(pool_id: String, pool: Array) -> void:
	if is_intro_mode or is_transitioning_intro or _is_narrator_busy:
		return
	var candidates: Array = []
	for entry in pool:
		if not _played_narrator_keys.has(entry["key"]):
			candidates.append(entry)
	if candidates.is_empty():
		return
	var idx := randi() % candidates.size()
	var chosen: Dictionary = candidates[idx]
	_last_narrator_pick[pool_id] = idx
	_try_play_narrator_keyed(chosen["key"], GameTexts.lines(chosen["key"]))


func _try_play_narrator_sequence(lines: Array) -> void:
	if _narrator_vbox == null or _narrator_shadow == null:
		return
	if _is_narrator_busy or lines.is_empty():
		return

	_is_narrator_busy = true
	_last_any_narrator_msec = Time.get_ticks_msec()
	_narrator_seq_id += 1
	var my_seq := _narrator_seq_id
	if _narrator_tween and _narrator_tween.is_valid():
		_narrator_tween.kill()

	_clear_container(_narrator_vbox)
	_narrator_lines.clear()
	await get_tree().create_timer(0.55, true, false, true).timeout
	if _narrator_seq_id != my_seq:
		return

	for i in range(lines.size()):
		if _narrator_seq_id != my_seq:
			return
		var line_str := str(lines[i])
		var tw_in := _push_narrator_line_animated(line_str, 0.42)
		await tw_in.finished
		if _narrator_seq_id != my_seq:
			return

		var line_dur := clampf(1.8 + float(line_str.length()) * 0.10, 3.0, 7.0)
		if i == lines.size() - 1:
			line_dur = maxf(line_dur, 3.8)
		await get_tree().create_timer(line_dur, true, false, true).timeout
		if _narrator_seq_id != my_seq:
			return

	# 全行表示終了後、上へフェードアウト
	var fade_out := _fade_out_narrator_all(0.35)
	await fade_out.finished

	if _narrator_seq_id != my_seq:
		return
	_clear_container(_narrator_vbox)
	_narrator_lines.clear()
	_narrator_vbox.visible = false
	_narrator_shadow.visible = false
	_is_narrator_busy = false
	_last_any_narrator_msec = Time.get_ticks_msec()


func _hide_narrator_line() -> void:
	if _narrator_vbox == null or _narrator_shadow == null:
		return
	if not _narrator_vbox.visible and not _narrator_shadow.visible:
		return
	_narrator_seq_id += 1
	var my_seq := _narrator_seq_id
	if _narrator_tween and _narrator_tween.is_valid():
		_narrator_tween.kill()
	var fade_out := _fade_out_narrator_all(0.18)
	await fade_out.finished
	if _narrator_seq_id != my_seq:
		return
	_clear_container(_narrator_vbox)
	_narrator_lines.clear()
	_narrator_vbox.visible = false
	_narrator_shadow.visible = false
	_is_narrator_busy = false
	_last_any_narrator_msec = Time.get_ticks_msec()


func _show_narrator_line(line_text: String, hold_sec: float = 6.5) -> void:
	if _narrator_vbox == null or _narrator_shadow == null:
		return
	_narrator_seq_id += 1
	var my_seq := _narrator_seq_id
	if _narrator_tween and _narrator_tween.is_valid():
		_narrator_tween.kill()

	var fade_in := _push_narrator_line_animated(line_text, 0.45)
	await fade_in.finished
	if _narrator_seq_id != my_seq:
		return

	if hold_sec < 0.0:
		return

	await get_tree().create_timer(hold_sec, true, false, true).timeout
	if _narrator_seq_id != my_seq:
		return

	var fade_out := _fade_out_narrator_all(0.22)
	await fade_out.finished

	if _narrator_seq_id != my_seq:
		return
	_clear_container(_narrator_vbox)
	_narrator_lines.clear()
	_narrator_vbox.visible = false
	_narrator_shadow.visible = false


func _debug_trigger_six_zorome() -> void:
	if game_state != GameState.PLAYING:
		return
	if is_rolling or is_presimulating or is_waiting_settle_delay or is_calculating_score or is_transitioning_intro:
		return

	if is_intro_mode:
		is_intro_mode = false
		_hide_narrator_line()
		if _main_cam:
			_main_cam.global_position.x = 2.2
		if _btn_roll:
			_btn_roll.anchor_left = 0.41
			_btn_roll.anchor_right = 0.41
		if _narrator_vbox:
			_narrator_vbox.anchor_left = 0.41
			_narrator_vbox.anchor_right = 0.41
		for p: Control in [_panel_shop, _panel_stage, _panel_pts]:
			if p:
				p.visible = true
				p.modulate.a = 1.0
		_last_any_narrator_msec = Time.get_ticks_msec()
		_last_interact_msec = Time.get_ticks_msec()

	pending_dice_add = false
	dice_count = TARGET_DICE_COUNT
	_rebuild_dice()
	_debug_force_zorome = true
	_roll_all_dice()


func _play_intro_to_game_transition() -> void:
	is_transitioning_intro = true
	_update_ui()
	while _narrator_vbox and _narrator_vbox.visible:
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout

	for p: Control in [_panel_shop, _panel_stage, _panel_pts]:
		if p:
			p.visible = true
			p.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	if _main_cam:
		tw.tween_property(_main_cam, "global_position:x", 2.2, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _btn_roll:
		tw.tween_property(_btn_roll, "anchor_left", 0.41, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_btn_roll, "anchor_right", 0.41, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _narrator_vbox:
		tw.tween_property(_narrator_vbox, "anchor_left", 0.41, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_narrator_vbox, "anchor_right", 0.41, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for p: Control in [_panel_shop, _panel_stage, _panel_pts]:
		if p:
			tw.tween_property(p, "modulate:a", 1.0, 0.70).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished

	is_intro_mode = false
	is_transitioning_intro = false
	_last_any_narrator_msec = Time.get_ticks_msec()
	_last_interact_msec = Time.get_ticks_msec()
	_update_ui()
	_save_game()


func _update_ui() -> void:
	var fav_pct := _get_face_probability(TARGET_FACE) * 100.0
	var roll_spd_mult := pow(1.1, float(lv_speed_up))
	var match_mult_base := 1.5 + float(lv_match_bonus_up) * 0.5
	var cur_dv := _get_dice_value()

	_lbl_stat_roll.text = "roll: %d" % roll_count
	_lbl_stat_chance.text = "6 chance: %.1f%%" % fav_pct
	_lbl_stat_speed.text = "roll speed: x%.2f" % roll_spd_mult
	_lbl_stat_match.text = "match mult: x%.1f" % match_mult_base
	_lbl_stat_value.text = "dice value: $ %.2f" % cur_dv

	_lbl_points.text = "$ %.2f" % points

	var can_act := (game_state == GameState.PLAYING) and not is_rolling and not is_presimulating and not is_waiting_settle_delay and not is_calculating_score and not is_transitioning_intro
	_btn_roll.disabled = not can_act
	if _btn_debug_free:
		_btn_debug_free.text = "DEBUG: コスト0 [ON]" if debug_free_shop else "DEBUG: コスト0 [OFF]"

	# ショップボタン更新
	var c_fav := _cost_fav_up()
	var max_price := GameTexts.t("UI_SHOP_MAX_PRICE")
	if _is_fav_prob_max():
		_set_shop_button_state(_btn_fav_up, GameTexts.t("SHOP_FAV", {"lvl": lv_fav_up}), max_price, false)
	else:
		_set_shop_button_state(
			_btn_fav_up,
			GameTexts.t("SHOP_FAV", {"lvl": lv_fav_up}),
			"$ %.2f" % c_fav,
			(game_state == GameState.PLAYING) and (points + 0.0001 >= c_fav)
		)

	var c_spd := _cost_speed_up()
	_set_shop_button_state(
		_btn_speed_up,
		GameTexts.t("SHOP_SPEED", {"lvl": lv_speed_up}),
		"$ %.2f" % c_spd,
		(game_state == GameState.PLAYING) and (points + 0.0001 >= c_spd)
	)

	var c_mb := _cost_match_bonus_up()
	_set_shop_button_state(
		_btn_match_bonus_up,
		GameTexts.t("SHOP_MATCH", {"lvl": lv_match_bonus_up}),
		"$ %.2f" % c_mb,
		(game_state == GameState.PLAYING) and (points + 0.0001 >= c_mb)
	)

	if _is_dice_value_max():
		_set_shop_button_state(
			_btn_dice_value_up,
			GameTexts.t("SHOP_VALUE_MAX", {"cur": "%.2f" % cur_dv, "lvl": lv_dice_value_up}),
			max_price,
			false
		)
	else:
		var next_dv: float = DICE_VALUES[lv_dice_value_up + 1]
		var c_dv := _cost_dice_value_up()
		_set_shop_button_state(
			_btn_dice_value_up,
			GameTexts.t("SHOP_VALUE_UP", {"cur": "%.2f" % cur_dv, "next": "%.2f" % next_dv, "lvl": lv_dice_value_up}),
			"$ %.2f" % c_dv,
			(game_state == GameState.PLAYING) and (points + 0.0001 >= c_dv)
		)
