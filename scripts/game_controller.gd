class_name GameController
extends Node3D

const PuzzleCore = preload("res://scripts/puzzle_core.gd")
const CubeMeshBuilder = preload("res://scripts/cube_mesh_builder.gd")
const WebBridge = preload("res://scripts/web_bridge.gd")
const DailyStoryNarratives = preload("res://scripts/data/daily_story_narratives.gd")

@onready var maze_pivot: Node3D = $MazePivot
@onready var mesh_builder: CubeMeshBuilder = $MazePivot/CubeMeshBuilder
@onready var hero_avatar: Node3D = $MazePivot/HeroAvatar
@onready var shadow_avatar: Node3D = $MazePivot/ShadowAvatar
@onready var camera: Camera3D = $Camera3D
@onready var web_bridge: WebBridge = $WebBridge

# TopBar UI Elements (Declarative 2-row layout with zero overlap)
@onready var top_bar_vbox: VBoxContainer = $UI/TopBar/VBox
@onready var lbl_title: Label = $UI/TopBar/VBox/HBoxTop/LblTitle
@onready var btn_back: Button = $UI/TopBar/VBox/HBoxTop/BtnBack
@onready var btn_settings: Button = $UI/TopBar/VBox/HBoxTop/BtnSettings

@onready var btn_prev_day: Button = $UI/TopBar/VBox/HBoxSub/BtnPrevDay
@onready var btn_next_day: Button = $UI/TopBar/VBox/HBoxSub/BtnNextDay
@onready var btn_refresh_day: Button = $UI/TopBar/VBox/HBoxSub/BtnRefreshDay
@onready var btn_story_pill: Button = $UI/TopBar/VBox/HBoxSub/BtnStoryPill
@onready var btn_roadmap: Button = $UI/TopBar/VBox/HBoxSub/BtnRoadmap
@onready var lbl_stats: Label = $UI/TopBar/VBox/HBoxSub/LblStats

# BottomBar UI Elements
@onready var lbl_feedback: Label = $UI/BottomBar/HBox/LblFeedback
@onready var btn_undo: Button = $UI/BottomBar/HBox/BtnUndo
@onready var btn_restart: Button = $UI/BottomBar/HBox/BtnRestart
@onready var btn_rot_l: Button = $UI/BottomBar/HBox/BtnRotL
@onready var btn_rot_r: Button = $UI/BottomBar/HBox/BtnRotR
var btn_auto_solve: Button = null

# RightColumn & AbilityPanel UI Elements
var btn_active_skill: Button = null
var lbl_skill_tip: Label = null
var current_required_ability: String = "void_swap"

var btn_skill: Button = null
var current_daily_mechanics: Array[Dictionary] = []

# Victory Panel
@onready var victory_panel: Panel = $UI/VictoryPanel
@onready var lbl_victory_details: Label = $UI/VictoryPanel/VBox/LblVictoryDetails
@onready var btn_victory_replay: Button = $UI/VictoryPanel/VBox/BtnRow/BtnReplay
@onready var btn_victory_next: Button = $UI/VictoryPanel/VBox/BtnRow/BtnNextDay
@onready var btn_share: Button = $UI/VictoryPanel/VBox/BtnShare

# Core Puzzle State
var current_state: PuzzleCore.State
var initial_state: PuzzleCore.State
var undo_stack: Array[PuzzleCore.State] = []
var event_history: Array[String] = []
var _player_move_history: Array[String] = []
var current_solution_path: Array = []
var optimal_cost: int = 0
var move_count: int = 0
var actual_undo_count: int = 0
var is_animating: bool = false
var is_auto_playing: bool = false
var is_assisted: bool = false
var is_victory: bool = false

# Catalog & Level History
var catalog_map: Dictionary = {}
var catalog_dates: Array[String] = []
var current_day_idx: int = 0
var current_day_id: String = ""
var unlocked_days: Array[String] = []
var completed_days: Dictionary = {}
var current_narrative: Dictionary = {}
var is_warmup_mode: bool = false
var is_archive_practice: bool = false
var _resolved_today_id: String = ""
var _manual_day_switched: bool = false

# Camera Orbiting & Controls
var _target_yaw: float = 0.0
var _target_pitch: float = 0.35
var _user_cam_interacted_time: float = -999.0
var _cam_dist: float = 15.5
var _target_cam_dist: float = 15.5
var _is_mouse_dragging: bool = false
var _drag_start_pos: Vector2

# Official Character 24 high-res normalized textures & avatars
var hero_sprites: Dictionary = {}
var shadow_sprites: Dictionary = {}
var hero_sprite_node: Sprite3D
var shadow_sprite_node: Sprite3D
var hero_ground_ring: MeshInstance3D
var shadow_ground_ring: MeshInstance3D

var _hero_facing: String = "S"
var _shadow_facing: String = "S"
var _facing_history: Array[Dictionary] = []
var _idle_time: float = 0.0

# 模块一与模块三状态机变量
var _hero_idle_timer: float = 0.0
var _shadow_idle_timer: float = 0.0
var _hero_next_blink: float = 2.6
var _last_squash_time: float = -999.0

# DAS / ARR 键盘连续巡航移动机制
var _das_raw_dir := Vector2i.ZERO
var _das_dir: String = ""
var _das_held_timer: float = 0.0
var _arr_step_timer: float = 0.0
var _is_das_active: bool = false
const DAS_DELAY: float = 0.18 # 180ms
const ARR_RATE: float = 0.09 # 90ms
var btn_postcard: Button = null
var btn_reddit_comment: Button = null
var btn_victory_archive: Button = null
var btn_victory_replay_ref: Button = null
var btn_ghost_toggle: Button = null
var btn_ugc_open: Button = null
var _warmup_banner: PanelContainer = null
var _warmup_banner_lbl: Label = null
var _warmup_skip_btn: Button = null
var _warmup_toast: PanelContainer = null
var _warmup_toast_lbl: Label = null

# 社区统计与回放幽灵 / UGC / 新手引导状态
var _last_community_stats: Dictionary = {}
var _community_summary_lbl: Label = null
var _beat_pct_lbl: Label = null
var _histogram_box: HBoxContainer = null
var _ghost_enabled: bool = false
var _ghost_hero_sprite: Sprite3D = null
var _ghost_shadow_sprite: Sprite3D = null
var _ghost_states: Array = []
var _ghost_step_idx: int = 0
var _ghost_timer: float = 0.0
var ugc_backdrop: ColorRect = null
var ugc_modal: PanelContainer = null
var ugc_export_edit: LineEdit = null
var ugc_import_edit: LineEdit = null
var ugc_status_lbl: Label = null
var onboard_overlay: Control = null

# 移动端竖屏手势隔离、前 3 步预兆、30 秒卡关单步微光提示与 Subreddit Flair 成就
var _touch_points: Dictionary = {}
var _touch_pinch_prev_dist: float = 0.0
var _host_daily_ghost: Dictionary = {}
var _community_ugc_shelf: Array = []
var _active_ugc_shelf_id: String = ""
var _settings_scroll: ScrollContainer = null
var _story_scroll: ScrollContainer = null
var _roadmap_scroll: ScrollContainer = null
var _ugc_scroll: ScrollContainer = null
var _victory_scroll: ScrollContainer = null
var _btn_ugc_publish: Button = null
var _premonition_hero_ring: MeshInstance3D = null
var _premonition_shadow_ring: MeshInstance3D = null
var _stall_timer: float = 0.0
var _first_wallrub_info: Dictionary = {}
var _wallrub_hint_shown: bool = false
var _wallrub_hint_dismissed: bool = false
var _hint_3d_ring: MeshInstance3D = null
var _hint_bubble_panel: PanelContainer = null
var _hint_bubble_lbl: Label = null
var _ach_badge_lbl: Label = null
var _boot_first_frame_reported: bool = false

# Psychological Story & Guidance Modal
var modal_backdrop: ColorRect
var story_modal: PanelContainer
var story_title_lbl: Label
var story_tag_lbl: Label
var story_body_lbl: Label
var guide_body_lbl: Label
var nav_guide_lbl: Label

# Daily Stage Roadmap Modal
var roadmap_backdrop: ColorRect
var roadmap_modal: PanelContainer
var roadmap_list_box: VBoxContainer

# Settings Modal (Multi-language & Audio & Voice Control)
var settings_backdrop: ColorRect
var settings_modal: PanelContainer
var btn_lang_zh: Button
var btn_lang_en: Button
var btn_lang_ja: Button
var slider_master_vol: HSlider
var slider_bgm_vol: HSlider
var slider_sfx_vol: HSlider
var chk_voice_control: CheckBox
var lbl_voice_hud: Label

# Visual Environment Elements
var _cosmic_shards: Array[Node3D] = []
var _sky_material: ShaderMaterial = null
var _shards_root: Node3D = null
var _meteor_particles: CPUParticles3D = null

func _get_bgm() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/AmbientBGM")

func _get_i18n() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/I18n")

func _tr(key: String, fallback: String = "") -> String:
	var i = _get_i18n()
	if i:
		return i.t(key, fallback)
	return fallback if not fallback.is_empty() else key

func _fmt(key: String, args: Array, fallback: String = "") -> String:
	var i = _get_i18n()
	if i:
		return i.format(key, args, fallback)
	var templ := _tr(key, fallback)
	if "%" in templ:
		return templ % args
	return "%s: %s" % [key, str(args)]

func _play_sfx(sfx_name: String) -> void:
	var b = _get_bgm()
	if b:
		b.play_sfx(sfx_name)

func _play_daily_bgm(day_id: String) -> void:
	var b = _get_bgm()
	if b:
		b.play_daily_bgm(day_id, current_narrative)

func _ensure_bgm_playing(force_restart: bool = false) -> void:
	var b = _get_bgm()
	if b and b.has_method("ensure_bgm_playing"):
		b.ensure_bgm_playing(force_restart)

func _ready() -> void:
	var vp := get_viewport()
	if vp:
		# Web/WASM 移动端关闭 MSAA 4x 多重采样，显著降低 WebGL2 着色器编译耗时与首帧卡顿
		vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_8X
		vp.use_debanding = true

	_setup_camera()
	_setup_avatar_sprites()
	_load_catalog_index()
	_build_extended_modals()
	_wire_signals()

	var i18n_node = _get_i18n()
	if i18n_node:
		i18n_node.language_changed.connect(func(_new_lang): _apply_i18n())

	_resolved_today_id = _resolve_target_day_id("")
	if is_instance_valid(web_bridge):
		web_bridge.init_context_received.connect(_on_host_init_context)

	_build_warmup_ui()
	_build_stall_hint_bubble()

	if _has_seen_warmup():
		is_archive_practice = false
		load_daily_level(_resolved_today_id)
	else:
		_start_warmup_level()

	_apply_i18n()
	if get_viewport():
		get_viewport().size_changed.connect(_update_responsive_mobile_layout)
	_update_responsive_mobile_layout()

func _resolve_target_day_id(host_day_id: String = "") -> String:
	# 优先级：1. URL ?dayId= -> 2. Devvit INIT.dayId -> 3. 系统 UTC 日期 -> 4. 目录首日
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var win = JavaScriptBridge.get_interface("window")
		if win:
			var url_day = win.__INNERSELF_DAY_ID__
			if url_day != null:
				var uds := str(url_day).strip_edges()
				if not uds.is_empty() and uds != "<null>" and catalog_map.has(uds):
					return uds
	if not host_day_id.is_empty() and catalog_map.has(host_day_id):
		return host_day_id
	var sys_utc_day: String = Time.get_date_string_from_system(true)
	if not sys_utc_day.is_empty() and catalog_map.has(sys_utc_day):
		return sys_utc_day
	if catalog_map.has("2026-12-08"):
		return "2026-12-08"
	if not catalog_dates.is_empty():
		return catalog_dates[0]
	return "2026-11-24"

func _on_host_init_context(ctx: Dictionary) -> void:
	var host_day := str(ctx.get("dayId", "")).strip_edges()
	var resolved := _resolve_target_day_id(host_day)
	if not resolved.is_empty():
		_resolved_today_id = resolved
	if is_warmup_mode:
		return
	if not _manual_day_switched and not is_archive_practice and not _resolved_today_id.is_empty() and _resolved_today_id != current_day_id and catalog_map.has(_resolved_today_id):
		load_daily_level(_resolved_today_id)

func _has_seen_warmup() -> bool:
	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd and (bool(sd.data.get("warmup_seen", false)) or bool(sd.data.get("onboard_seen", false))):
		return true
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var win = JavaScriptBridge.get_interface("window")
		if win and win.innerSelfGetWarmupSeen and bool(win.innerSelfGetWarmupSeen()):
			return true
	return false

func _mark_warmup_seen() -> void:
	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		sd.data["warmup_seen"] = true
		sd.data["onboard_seen"] = true
		if sd.has_method("save_progress"):
			sd.save_progress()
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var win = JavaScriptBridge.get_interface("window")
		if win and win.innerSelfMarkWarmupSeen:
			win.innerSelfMarkWarmupSeen()

func _setup_camera() -> void:
	camera.position = Vector3(0.0, 0.0, _cam_dist)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	maze_pivot.rotation_order = EulerOrder.EULER_ORDER_XYZ
	maze_pivot.rotation = Vector3(_target_pitch, _target_yaw, 0.0)

func _setup_avatar_sprites() -> void:
	# Load all 24 normalized official illustrated sprites
	hero_sprites["N"] = preload("res://assets/sprites/hero_back.png")
	hero_sprites["S"] = preload("res://assets/sprites/hero_front.png")
	hero_sprites["W"] = preload("res://assets/sprites/hero_left.png")
	hero_sprites["E"] = preload("res://assets/sprites/hero_right.png")
	for i in range(8):
		hero_sprites["walk_%d" % i] = load("res://assets/sprites/hero_walk_%d.png" % i)

	shadow_sprites["N"] = preload("res://assets/sprites/shadow_back.png")
	shadow_sprites["S"] = preload("res://assets/sprites/shadow_front.png")
	shadow_sprites["W"] = preload("res://assets/sprites/shadow_left.png")
	shadow_sprites["E"] = preload("res://assets/sprites/shadow_right.png")
	for i in range(8):
		shadow_sprites["walk_%d" % i] = load("res://assets/sprites/shadow_walk_%d.png" % i)

	for c in hero_avatar.get_children(): c.queue_free()
	for c in shadow_avatar.get_children(): c.queue_free()

	# 1. Hero Sprite3D (Full billboard: always faces camera smoothly without clipping geometry!)
	hero_sprite_node = Sprite3D.new()
	hero_sprite_node.texture = hero_sprites["S"]
	hero_sprite_node.pixel_size = 0.0032
	hero_sprite_node.offset = Vector2.ZERO
	hero_sprite_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hero_sprite_node.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	hero_sprite_node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero_sprite_node.render_priority = 25
	hero_sprite_node.sorting_offset = 0.5
	hero_sprite_node.position = Vector3(0, 0.42, 0)
	hero_avatar.add_child(hero_sprite_node)

	# Hero Ground Contact Ring (Delicate cyan halo flush on tile surface)
	hero_ground_ring = MeshInstance3D.new()
	var h_torus := TorusMesh.new()
	h_torus.inner_radius = 0.24
	h_torus.outer_radius = 0.28
	h_torus.rings = 24
	h_torus.ring_segments = 12
	hero_ground_ring.mesh = h_torus
	hero_ground_ring.position = Vector3(0, 0.005, 0)
	var h_gmat := StandardMaterial3D.new()
	h_gmat.albedo_color = Color(0.35, 0.75, 1.0, 0.45)
	h_gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	h_gmat.emission_enabled = true
	h_gmat.emission = Color(0.35, 0.75, 1.0)
	h_gmat.emission_energy_multiplier = 0.5
	h_gmat.render_priority = 5
	hero_ground_ring.material_override = h_gmat
	hero_avatar.add_child(hero_ground_ring)
	SvgIcons.attach_colorblind_sigil(hero_avatar, false, Color("#7dd3fc"), 0.015, 0.72)

	# 2. Shadow Sprite3D (Full billboard)
	shadow_sprite_node = Sprite3D.new()
	shadow_sprite_node.texture = shadow_sprites["S"]
	shadow_sprite_node.pixel_size = 0.0032
	shadow_sprite_node.offset = Vector2.ZERO
	shadow_sprite_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shadow_sprite_node.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	shadow_sprite_node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow_sprite_node.render_priority = 25
	shadow_sprite_node.sorting_offset = 0.5
	shadow_sprite_node.position = Vector3(0, 0.42, 0)
	shadow_avatar.add_child(shadow_sprite_node)

	# Shadow Ground Contact Ring (Delicate purple halo flush on tile surface)
	shadow_ground_ring = MeshInstance3D.new()
	var s_torus := TorusMesh.new()
	s_torus.inner_radius = 0.24
	s_torus.outer_radius = 0.28
	s_torus.rings = 24
	s_torus.ring_segments = 12
	shadow_ground_ring.mesh = s_torus
	shadow_ground_ring.position = Vector3(0, 0.005, 0)
	var s_gmat := StandardMaterial3D.new()
	s_gmat.albedo_color = Color(0.75, 0.45, 1.0, 0.45)
	s_gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_gmat.emission_enabled = true
	s_gmat.emission = Color(0.75, 0.45, 1.0)
	s_gmat.emission_energy_multiplier = 0.5
	s_gmat.render_priority = 5
	shadow_ground_ring.material_override = s_gmat
	shadow_avatar.add_child(shadow_ground_ring)
	SvgIcons.attach_colorblind_sigil(shadow_avatar, true, Color("#c084fc"), 0.015, 0.72)

func _load_catalog_index() -> void:
	var f := FileAccess.open("res://data/daily_365_catalog.json", FileAccess.READ)
	if f:
		var text := f.get_as_text()
		var json = JSON.parse_string(text)
		if json and json.has("catalog"):
			catalog_map = json["catalog"]
			var keys: Array = catalog_map.keys()
			keys.sort()
			catalog_dates.clear()
			for k in keys:
				catalog_dates.append(str(k))

	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		var saved_days: Array = sd.data.get("daily_unlocked_days", [])
		if saved_days.is_empty() and not catalog_dates.is_empty():
			unlocked_days = [catalog_dates[0]]
		else:
			unlocked_days.clear()
			for d in saved_days:
				unlocked_days.append(str(d))
		completed_days = sd.data.get("daily_completed_days", {})
	else:
		if not catalog_dates.is_empty():
			unlocked_days = [catalog_dates[0]]

func _save_progress() -> void:
	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		sd.data["daily_unlocked_days"] = unlocked_days
		sd.data["daily_completed_days"] = completed_days
		if sd.has_method("save_progress"):
			sd.save_progress()

func _wire_signals() -> void:
	btn_back.pressed.connect(_on_back_to_menu)
	btn_settings.pressed.connect(_toggle_settings_modal)
	btn_prev_day.pressed.connect(_on_prev_day_pressed)
	btn_next_day.pressed.connect(_on_next_day_pressed)
	btn_refresh_day.pressed.connect(refresh_to_next_day)
	btn_story_pill.pressed.connect(_toggle_story_modal)
	btn_roadmap.pressed.connect(_toggle_roadmap_modal)

	btn_undo.pressed.connect(_on_undo_pressed)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_rot_l.pressed.connect(func(): rotate_view_step(-90.0))
	btn_rot_r.pressed.connect(func(): rotate_view_step(90.0))
	btn_share.pressed.connect(_on_share_pressed)
	btn_victory_replay.pressed.connect(_on_restart_pressed)
	btn_victory_next.pressed.connect(_on_next_day_pressed)

	var v_box := get_node_or_null("UI/VictoryPanel/VBox") as VBoxContainer
	if victory_panel and v_box and _victory_scroll == null:
		victory_panel.set_anchors_preset(Control.PRESET_CENTER)
		victory_panel.offset_left = -280.0
		victory_panel.offset_right = 280.0
		victory_panel.offset_top = -270.0
		victory_panel.offset_bottom = 270.0
		_victory_scroll = ScrollContainer.new()
		_victory_scroll.name = "VictoryScroll"
		_victory_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
		_victory_scroll.offset_left = 14.0
		_victory_scroll.offset_top = 12.0
		_victory_scroll.offset_right = -14.0
		_victory_scroll.offset_bottom = -12.0
		_victory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		victory_panel.add_child(_victory_scroll)
		v_box.reparent(_victory_scroll)
		v_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v_box and btn_postcard == null:
		# 社区统计与 Wordle 步数直方图容器
		_beat_pct_lbl = Label.new()
		_beat_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_beat_pct_lbl.add_theme_font_size_override("font_size", 14)
		_beat_pct_lbl.add_theme_color_override("font_color", Color("#4ade80"))
		v_box.add_child(_beat_pct_lbl)
		v_box.move_child(_beat_pct_lbl, 2)

		_community_summary_lbl = Label.new()
		_community_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_community_summary_lbl.add_theme_font_size_override("font_size", 12)
		_community_summary_lbl.add_theme_color_override("font_color", Color("#93c5fd"))
		v_box.add_child(_community_summary_lbl)
		v_box.move_child(_community_summary_lbl, 3)

		_ach_badge_lbl = Label.new()
		_ach_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ach_badge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ach_badge_lbl.add_theme_font_size_override("font_size", 11)
		_ach_badge_lbl.add_theme_color_override("font_color", Color("#fde68a"))
		v_box.add_child(_ach_badge_lbl)
		v_box.move_child(_ach_badge_lbl, 4)

		var hist_wrap := PanelContainer.new()
		hist_wrap.name = "HistWrap"
		var st_hw := StyleBoxFlat.new()
		st_hw.bg_color = Color(0.04, 0.07, 0.14, 0.72)
		st_hw.set_corner_radius_all(10)
		st_hw.set_content_margin_all(8)
		hist_wrap.add_theme_stylebox_override("panel", st_hw)
		var hw_vb := VBoxContainer.new()
		hw_vb.name = "HistVBox"
		hw_vb.add_theme_constant_override("separation", 4)
		hist_wrap.add_child(hw_vb)
		var hw_title := Label.new()
		hw_title.name = "HistTitle"
		hw_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hw_title.add_theme_font_size_override("font_size", 11)
		hw_title.add_theme_color_override("font_color", Color("#cbd5e1"))
		hw_vb.add_child(hw_title)
		_histogram_box = HBoxContainer.new()
		_histogram_box.custom_minimum_size = Vector2(0, 62)
		_histogram_box.alignment = BoxContainer.ALIGNMENT_CENTER
		_histogram_box.add_theme_constant_override("separation", 10)
		hw_vb.add_child(_histogram_box)
		v_box.add_child(hist_wrap)
		v_box.move_child(hist_wrap, 4)

		btn_postcard = Button.new()
		btn_postcard.name = "BtnPostcard"
		btn_postcard.text = _tr("victory_btn_postcard")
		btn_postcard.custom_minimum_size = Vector2(0, 38)
		btn_postcard.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_postcard.add_theme_font_size_override("font_size", 13)
		btn_postcard.add_theme_color_override("font_color", Color("0f172a"))
		btn_postcard.add_theme_color_override("font_hover_color", Color.BLACK)
		var st_gold := StyleBoxFlat.new()
		st_gold.bg_color = Color(0.96, 0.74, 0.20, 0.95)
		st_gold.border_color = Color(1.0, 0.94, 0.68, 1.0)
		st_gold.set_border_width_all(2)
		st_gold.set_corner_radius_all(10)
		st_gold.shadow_color = Color(0.96, 0.75, 0.20, 0.45)
		st_gold.shadow_size = 8
		btn_postcard.add_theme_stylebox_override("normal", st_gold)
		btn_postcard.add_theme_stylebox_override("hover", st_gold)
		btn_postcard.pressed.connect(_on_export_postcard_pressed)
		v_box.add_child(btn_postcard)
		if is_instance_valid(btn_share):
			v_box.move_child(btn_postcard, btn_share.get_index())

		btn_reddit_comment = Button.new()
		btn_reddit_comment.name = "BtnRedditComment"
		btn_reddit_comment.text = _tr("victory_btn_reddit")
		btn_reddit_comment.custom_minimum_size = Vector2(0, 36)
		btn_reddit_comment.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_reddit_comment.add_theme_font_size_override("font_size", 13)
		btn_reddit_comment.add_theme_color_override("font_color", Color("#ffedd5"))
		var st_red := StyleBoxFlat.new()
		st_red.bg_color = Color(0.88, 0.28, 0.08, 0.92)
		st_red.border_color = Color(1.0, 0.52, 0.30, 0.95)
		st_red.set_border_width_all(1)
		st_red.set_corner_radius_all(10)
		btn_reddit_comment.add_theme_stylebox_override("normal", st_red)
		btn_reddit_comment.add_theme_stylebox_override("hover", st_red)
		btn_reddit_comment.pressed.connect(_on_post_reddit_comment_pressed)
		v_box.add_child(btn_reddit_comment)

		btn_victory_archive = Button.new()
		btn_victory_archive.name = "BtnVictoryArchive"
		btn_victory_archive.text = _tr("victory_btn_archive")
		btn_victory_archive.custom_minimum_size = Vector2(0, 34)
		btn_victory_archive.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_victory_archive.add_theme_font_size_override("font_size", 12)
		btn_victory_archive.add_theme_color_override("font_color", Color("#bae6fd"))
		var st_arc := StyleBoxFlat.new()
		st_arc.bg_color = Color(0.11, 0.20, 0.36, 0.90)
		st_arc.border_color = Color(0.38, 0.72, 0.98, 0.65)
		st_arc.set_border_width_all(1)
		st_arc.set_corner_radius_all(10)
		btn_victory_archive.add_theme_stylebox_override("normal", st_arc)
		btn_victory_archive.add_theme_stylebox_override("hover", st_arc)
		btn_victory_archive.pressed.connect(func():
			if is_instance_valid(victory_panel):
				victory_panel.visible = false
			if not is_instance_valid(roadmap_modal) or not roadmap_modal.visible:
				_toggle_roadmap_modal()
		)
		v_box.add_child(btn_victory_archive)

		# 竖屏 390×844 首屏高优先级排序：战绩超越% -> 5柱直方图 -> 均值统计 -> Reddit 发帖 -> 拍立得日签 -> 再来一关 -> 次级操作
		var v_title := v_box.get_node_or_null("Title")
		var v_btn_row := v_box.get_node_or_null("BtnRow")
		var ordered_victory_nodes: Array = [
			v_title,
			lbl_victory_details,
			_beat_pct_lbl,
			hist_wrap,
			_community_summary_lbl,
			btn_reddit_comment,
			btn_postcard,
			btn_victory_archive,
			v_btn_row,
			btn_share,
			_ach_badge_lbl,
		]
		var v_idx: int = 0
		for vnd in ordered_victory_nodes:
			if is_instance_valid(vnd) and vnd.get_parent() == v_box:
				v_box.move_child(vnd, v_idx)
				v_idx += 1

	# 在右侧工具栏挂载「回放幽灵」与「UGC 挑战码」按钮（不撑爆底栏）
	var right_col := get_node_or_null("UI/RightColumn") as VBoxContainer
	if right_col and btn_ghost_toggle == null:
		btn_ghost_toggle = Button.new()
		btn_ghost_toggle.name = "BtnGhostToggle"
		btn_ghost_toggle.custom_minimum_size = Vector2(0, 36)
		btn_ghost_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_ghost_toggle.add_theme_font_size_override("font_size", 12)
		btn_ghost_toggle.add_theme_color_override("font_color", Color("#bae6fd"))
		var st_p := StyleBoxFlat.new()
		st_p.bg_color = Color(0.10, 0.16, 0.30, 0.88)
		st_p.border_color = Color(0.38, 0.65, 0.98, 0.55)
		st_p.set_border_width_all(1)
		st_p.set_corner_radius_all(10)
		btn_ghost_toggle.add_theme_stylebox_override("normal", st_p)
		btn_ghost_toggle.add_theme_stylebox_override("hover", st_p)
		btn_ghost_toggle.pressed.connect(_on_ghost_toggle_pressed)
		right_col.add_child(btn_ghost_toggle)

		btn_ugc_open = Button.new()
		btn_ugc_open.name = "BtnUgcShare"
		btn_ugc_open.custom_minimum_size = Vector2(0, 36)
		btn_ugc_open.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_ugc_open.add_theme_font_size_override("font_size", 12)
		btn_ugc_open.add_theme_color_override("font_color", Color("#e9d5ff"))
		btn_ugc_open.add_theme_stylebox_override("normal", st_p)
		btn_ugc_open.add_theme_stylebox_override("hover", st_p)
		btn_ugc_open.pressed.connect(_toggle_ugc_modal)
		right_col.add_child(btn_ugc_open)

	if is_instance_valid(web_bridge):
		web_bridge.stats_received.connect(func(st: Dictionary):
			_last_community_stats = st
			if is_victory:
				_render_community_stats_ui(st)
		)
		web_bridge.comment_posted.connect(func(res: Dictionary):
			var posted_ok := bool(res.get("ok", true))
			if is_instance_valid(btn_reddit_comment):
				btn_reddit_comment.disabled = false
			if not posted_ok:
				DisplayServer.clipboard_set(generate_wordle_share())
				var fallback_msg := str(res.get("message", "")).strip_edges()
				if fallback_msg.is_empty():
					fallback_msg = _tr("victory_reddit_fallback")
				lbl_feedback.text = fallback_msg
				if is_instance_valid(btn_reddit_comment):
					btn_reddit_comment.text = _tr("victory_reddit_fallback")
			else:
				lbl_feedback.text = _tr("victory_reddit_posted")
				if is_instance_valid(btn_reddit_comment):
					btn_reddit_comment.text = "✓ " + _tr("victory_reddit_posted")
		)
		web_bridge.command_received.connect(func(action: String):
			match action:
				"RESET": _on_restart_pressed()
				"UNDO": _on_undo_pressed()
				"AUTO_SOLVE": _on_auto_solve_pressed()
				"MOVE_UP", "UP": _execute_move(_map_screen_dir_to_logical(Vector2i.UP))
				"MOVE_DOWN", "DOWN": _execute_move(_map_screen_dir_to_logical(Vector2i.DOWN))
				"MOVE_LEFT", "LEFT": _execute_move(_map_screen_dir_to_logical(Vector2i.LEFT))
				"MOVE_RIGHT", "RIGHT": _execute_move(_map_screen_dir_to_logical(Vector2i.RIGHT))
		)
		web_bridge.ugc_received.connect(func(payload: Dictionary):
			var c := str(payload.get("code", ""))
			if not c.is_empty():
				_import_ugc_code(c)
		)
		web_bridge.flair_granted.connect(func(payload: Dictionary):
			var ft: String = str(payload.get("flairText", ""))
			if not ft.is_empty() and is_instance_valid(lbl_feedback):
				lbl_feedback.text = _fmt("ach_flair_unlocked", [ft])
		)
		web_bridge.ghost_received.connect(func(gh: Dictionary):
			_host_daily_ghost = gh
			if _ghost_enabled:
				_rebuild_ghost_states()
		)
		web_bridge.ugc_shelf_received.connect(func(items: Array):
			_community_ugc_shelf = items
			if is_instance_valid(roadmap_modal) and roadmap_modal.visible:
				_refresh_roadmap_items()
		)
		web_bridge.audio_unlocked.connect(func():
			_ensure_bgm_playing(true)
		)

	btn_auto_solve = get_node_or_null("UI/RightColumn/BtnAutoSolveRight")
	if btn_auto_solve == null:
		btn_auto_solve = get_node_or_null("UI/BottomBar/HBox/BtnAutoSolve")
	if is_instance_valid(btn_auto_solve):
		btn_auto_solve.pressed.connect(_on_auto_solve_pressed)

	var btn_u = get_node_or_null("UI/DPad/BtnUp") as Button
	var btn_d = get_node_or_null("UI/DPad/BtnDown") as Button
	var btn_l = get_node_or_null("UI/DPad/BtnLeft") as Button
	var btn_r = get_node_or_null("UI/DPad/BtnRight") as Button
	if is_instance_valid(btn_u):
		btn_u.focus_mode = Control.FOCUS_NONE
		btn_u.pressed.connect(func():
			if is_auto_playing: is_auto_playing = false
			_execute_move(_map_screen_dir_to_logical(Vector2i.UP))
		)
	if is_instance_valid(btn_d):
		btn_d.focus_mode = Control.FOCUS_NONE
		btn_d.pressed.connect(func():
			if is_auto_playing: is_auto_playing = false
			_execute_move(_map_screen_dir_to_logical(Vector2i.DOWN))
		)
	if is_instance_valid(btn_l):
		btn_l.focus_mode = Control.FOCUS_NONE
		btn_l.pressed.connect(func():
			if is_auto_playing: is_auto_playing = false
			_execute_move(_map_screen_dir_to_logical(Vector2i.LEFT))
		)
	if is_instance_valid(btn_r):
		btn_r.focus_mode = Control.FOCUS_NONE
		btn_r.pressed.connect(func():
			if is_auto_playing: is_auto_playing = false
			_execute_move(_map_screen_dir_to_logical(Vector2i.RIGHT))
		)

func _build_extended_modals() -> void:
	# 1. Psychological Story & Multi-tier Navigation Modal
	modal_backdrop = ColorRect.new()
	modal_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	modal_backdrop.color = Color(0, 0, 0, 0.70)
	modal_backdrop.visible = false
	modal_backdrop.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_toggle_story_modal()
	)
	$UI.add_child(modal_backdrop)

	story_modal = PanelContainer.new()
	story_modal.set_anchors_preset(Control.PRESET_CENTER)
	story_modal.custom_minimum_size = Vector2(560, 400)
	story_modal.offset_left = -280.0
	story_modal.offset_right = 280.0
	story_modal.offset_top = -200.0
	story_modal.offset_bottom = 200.0
	story_modal.visible = false

	var m_box := StyleBoxFlat.new()
	m_box.bg_color = Color(0.05, 0.08, 0.18, 0.98)
	m_box.set_border_width_all(2)
	m_box.border_color = Color(0.38, 0.65, 0.98, 0.8)
	m_box.set_corner_radius_all(18)
	m_box.set_content_margin_all(18)
	story_modal.add_theme_stylebox_override("panel", m_box)

	var s_vbox := VBoxContainer.new()
	s_vbox.add_theme_constant_override("separation", 10)
	story_modal.add_child(s_vbox)

	var head_hbox := HBoxContainer.new()
	story_title_lbl = Label.new()
	story_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_title_lbl.clip_text = true
	story_title_lbl.add_theme_font_size_override("font_size", 16)
	story_title_lbl.add_theme_color_override("font_color", Color("fef08a"))
	head_hbox.add_child(story_title_lbl)

	var close_btn := Button.new()
	close_btn.text = " ✕ "
	close_btn.pressed.connect(_toggle_story_modal)
	head_hbox.add_child(close_btn)
	s_vbox.add_child(head_hbox)

	story_tag_lbl = Label.new()
	story_tag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_tag_lbl.add_theme_font_size_override("font_size", 12)
	story_tag_lbl.add_theme_color_override("font_color", Color("93c5fd"))
	s_vbox.add_child(story_tag_lbl)

	_story_scroll = ScrollContainer.new()
	_story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_story_scroll.custom_minimum_size = Vector2(260, 220)
	_story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inner_vb := VBoxContainer.new()
	inner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner_vb.add_theme_constant_override("separation", 12)

	story_body_lbl = Label.new()
	story_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_body_lbl.add_theme_font_size_override("font_size", 13)
	story_body_lbl.add_theme_color_override("font_color", Color("e0f2fe"))
	inner_vb.add_child(story_body_lbl)

	guide_body_lbl = Label.new()
	guide_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_body_lbl.add_theme_font_size_override("font_size", 13)
	guide_body_lbl.add_theme_color_override("font_color", Color("a7f3d0"))
	inner_vb.add_child(guide_body_lbl)

	nav_guide_lbl = Label.new()
	nav_guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nav_guide_lbl.add_theme_font_size_override("font_size", 12)
	nav_guide_lbl.add_theme_color_override("font_color", Color("fde047"))
	inner_vb.add_child(nav_guide_lbl)

	_story_scroll.add_child(inner_vb)
	s_vbox.add_child(_story_scroll)
	$UI.add_child(story_modal)

	# 2. Roadmap Modal
	roadmap_backdrop = ColorRect.new()
	roadmap_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	roadmap_backdrop.color = Color(0, 0, 0, 0.70)
	roadmap_backdrop.visible = false
	roadmap_backdrop.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_toggle_roadmap_modal()
	)
	$UI.add_child(roadmap_backdrop)

	roadmap_modal = PanelContainer.new()
	roadmap_modal.set_anchors_preset(Control.PRESET_CENTER)
	roadmap_modal.custom_minimum_size = Vector2(560, 400)
	roadmap_modal.offset_left = -280.0
	roadmap_modal.offset_right = 280.0
	roadmap_modal.offset_top = -200.0
	roadmap_modal.offset_bottom = 200.0
	roadmap_modal.visible = false
	roadmap_modal.add_theme_stylebox_override("panel", m_box)

	var rm_vbox := VBoxContainer.new()
	rm_vbox.add_theme_constant_override("separation", 10)
	roadmap_modal.add_child(rm_vbox)

	var rm_head := HBoxContainer.new()
	var rm_title := Label.new()
	rm_title.name = "RmTitle"
	rm_title.text = _tr("archive_modal_title")
	rm_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rm_title.clip_text = true
	rm_title.add_theme_font_size_override("font_size", 16)
	rm_title.add_theme_color_override("font_color", Color("93c5fd"))
	rm_head.add_child(rm_title)

	var rm_close := Button.new()
	rm_close.text = " ✕ "
	rm_close.pressed.connect(_toggle_roadmap_modal)
	rm_head.add_child(rm_close)
	rm_vbox.add_child(rm_head)

	_roadmap_scroll = ScrollContainer.new()
	_roadmap_scroll.custom_minimum_size = Vector2(260, 220)
	_roadmap_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roadmap_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roadmap_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roadmap_list_box = VBoxContainer.new()
	roadmap_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roadmap_list_box.add_theme_constant_override("separation", 8)
	_roadmap_scroll.add_child(roadmap_list_box)
	rm_vbox.add_child(_roadmap_scroll)
	$UI.add_child(roadmap_modal)

	# 3. Settings Modal (Language & Volumes & Voice Control)
	_build_settings_modal()
	# 4. UGC Share/Import Modal & 15s First-Time Onboarding
	_build_ugc_modal()

func _build_settings_modal() -> void:
	settings_backdrop = ColorRect.new()
	settings_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	settings_backdrop.color = Color(0, 0, 0, 0.70)
	settings_backdrop.visible = false
	settings_backdrop.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_toggle_settings_modal()
	)
	$UI.add_child(settings_backdrop)

	settings_modal = PanelContainer.new()
	settings_modal.set_anchors_preset(Control.PRESET_CENTER)
	settings_modal.custom_minimum_size = Vector2(500, 380)
	settings_modal.offset_left = -250.0
	settings_modal.offset_right = 250.0
	settings_modal.offset_top = -190.0
	settings_modal.offset_bottom = 190.0
	settings_modal.visible = false

	var set_box := StyleBoxFlat.new()
	set_box.bg_color = Color(0.06, 0.09, 0.19, 0.98)
	set_box.set_border_width_all(2)
	set_box.border_color = Color(0.95, 0.82, 0.45, 0.85)
	set_box.set_corner_radius_all(18)
	set_box.set_content_margin_all(18)
	settings_modal.add_theme_stylebox_override("panel", set_box)

	var s_outer := VBoxContainer.new()
	s_outer.name = "OuterBox"
	s_outer.add_theme_constant_override("separation", 10)
	settings_modal.add_child(s_outer)

	# Title & Close
	var s_head := HBoxContainer.new()
	s_head.name = "HeadRow"
	var s_title := Label.new()
	s_title.text = _tr("settings_title")
	s_title.name = "Title"
	s_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_title.clip_text = true
	s_title.add_theme_font_size_override("font_size", 16)
	s_title.add_theme_color_override("font_color", Color("fef08a"))
	s_head.add_child(s_title)

	var s_close := Button.new()
	s_close.text = " ✕ "
	s_close.pressed.connect(_toggle_settings_modal)
	s_head.add_child(s_close)
	s_outer.add_child(s_head)

	_settings_scroll = ScrollContainer.new()
	_settings_scroll.name = "SettingsScroll"
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_outer.add_child(_settings_scroll)

	var s_vb := VBoxContainer.new()
	s_vb.name = "SettingsVBox"
	s_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_vb.add_theme_constant_override("separation", 12)
	_settings_scroll.add_child(s_vb)

	# Section 1: Multi-language
	var lang_title := Label.new()
	lang_title.text = _tr("settings_language")
	lang_title.name = "LangTitle"
	lang_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lang_title.add_theme_font_size_override("font_size", 13)
	lang_title.add_theme_color_override("font_color", Color("93c5fd"))
	s_vb.add_child(lang_title)

	var lang_hbox := HBoxContainer.new()
	lang_hbox.add_theme_constant_override("separation", 8)

	btn_lang_zh = Button.new()
	btn_lang_zh.text = "中文"
	btn_lang_zh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_lang_zh.pressed.connect(func(): var i = _get_i18n(); if i: i.set_language("zh"))
	lang_hbox.add_child(btn_lang_zh)

	btn_lang_en = Button.new()
	btn_lang_en.text = "English"
	btn_lang_en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_lang_en.pressed.connect(func(): var i = _get_i18n(); if i: i.set_language("en"))
	lang_hbox.add_child(btn_lang_en)

	btn_lang_ja = Button.new()
	btn_lang_ja.text = "日本語"
	btn_lang_ja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_lang_ja.pressed.connect(func(): var i = _get_i18n(); if i: i.set_language("ja"))
	lang_hbox.add_child(btn_lang_ja)

	s_vb.add_child(lang_hbox)

	# Section 2: Audio Volume
	var vol_title := Label.new()
	vol_title.text = "⚙ Audio & Volume"
	vol_title.name = "VolTitle"
	vol_title.add_theme_font_size_override("font_size", 13)
	vol_title.add_theme_color_override("font_color", Color("93c5fd"))
	s_vb.add_child(vol_title)

	# Master
	var bgm_node = _get_bgm()
	var m_row := HBoxContainer.new()
	m_row.name = "MasterRow"
	var m_lbl := Label.new()
	m_lbl.name = "MasterLbl"
	m_lbl.text = _tr("settings_master_vol") + ":"
	m_lbl.custom_minimum_size = Vector2(142, 0)
	m_lbl.clip_text = true
	m_row.add_child(m_lbl)
	slider_master_vol = HSlider.new()
	slider_master_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_master_vol.min_value = 0.0
	slider_master_vol.max_value = 1.0
	slider_master_vol.step = 0.05
	slider_master_vol.value = bgm_node.master_volume if bgm_node else 1.0
	slider_master_vol.value_changed.connect(func(v): var b = _get_bgm(); if b: b.set_master_volume(v))
	m_row.add_child(slider_master_vol)
	s_vb.add_child(m_row)

	# BGM
	var bgm_row := HBoxContainer.new()
	bgm_row.name = "BgmRow"
	var bgm_lbl := Label.new()
	bgm_lbl.name = "BgmLbl"
	bgm_lbl.text = _tr("settings_bgm_vol") + ":"
	bgm_lbl.custom_minimum_size = Vector2(142, 0)
	bgm_lbl.clip_text = true
	bgm_row.add_child(bgm_lbl)
	slider_bgm_vol = HSlider.new()
	slider_bgm_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_bgm_vol.min_value = 0.0
	slider_bgm_vol.max_value = 1.0
	slider_bgm_vol.step = 0.05
	slider_bgm_vol.value = bgm_node.bgm_volume if bgm_node else 0.8
	slider_bgm_vol.value_changed.connect(func(v): var b = _get_bgm(); if b: b.set_bgm_volume(v))
	bgm_row.add_child(slider_bgm_vol)
	s_vb.add_child(bgm_row)

	# SFX
	var sfx_row := HBoxContainer.new()
	sfx_row.name = "SfxRow"
	var sfx_lbl := Label.new()
	sfx_lbl.name = "SfxLbl"
	sfx_lbl.text = _tr("settings_sfx_vol") + ":"
	sfx_lbl.custom_minimum_size = Vector2(142, 0)
	sfx_lbl.clip_text = true
	sfx_row.add_child(sfx_lbl)
	slider_sfx_vol = HSlider.new()
	slider_sfx_vol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_sfx_vol.min_value = 0.0
	slider_sfx_vol.max_value = 1.0
	slider_sfx_vol.step = 0.05
	slider_sfx_vol.value = bgm_node.sfx_volume if bgm_node else 0.85
	slider_sfx_vol.value_changed.connect(func(v):
		var b = _get_bgm()
		if b:
			b.set_sfx_volume(v)
			b.play_sfx("click")
	)
	sfx_row.add_child(slider_sfx_vol)
	s_vb.add_child(sfx_row)

	# Section 3: Voice Control & Haptics
	var vc_title := Label.new()
	vc_title.text = _tr("settings_voice_control")
	vc_title.name = "VoiceTitle"
	vc_title.add_theme_font_size_override("font_size", 13)
	vc_title.add_theme_color_override("font_color", Color("93c5fd"))
	s_vb.add_child(vc_title)

	chk_voice_control = CheckBox.new()
	chk_voice_control.text = _tr("settings_voice_desc")
	chk_voice_control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chk_voice_control.toggled.connect(func(toggled):
		var sd = get_node_or_null("/root/SaveData")
		if sd and "data" in sd:
			sd.data["voice_control_enabled"] = toggled
			if sd.has_method("save_progress"):
				sd.save_progress()
		if lbl_voice_hud:
			lbl_voice_hud.visible = toggled
	)
	s_vb.add_child(chk_voice_control)

	var chk_haptics := CheckBox.new()
	chk_haptics.name = "ChkHaptics"
	chk_haptics.text = _tr("settings_haptics")
	chk_haptics.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sd_hap = get_node_or_null("/root/SaveData")
	chk_haptics.button_pressed = bool(sd_hap.data.get("haptics_enabled", true)) if (sd_hap and "data" in sd_hap) else true
	chk_haptics.toggled.connect(func(on: bool):
		var sd2 = get_node_or_null("/root/SaveData")
		if sd2 and "data" in sd2:
			sd2.data["haptics_enabled"] = on
			if sd2.has_method("save_progress"):
				sd2.save_progress()
	)
	s_vb.add_child(chk_haptics)

	$UI.add_child(settings_modal)

	# Non-intrusive floating Voice HUD pill at bottom-right
	lbl_voice_hud = Label.new()
	lbl_voice_hud.anchors_preset = Control.PRESET_BOTTOM_RIGHT
	lbl_voice_hud.position = Vector2(980, 715)
	lbl_voice_hud.text = _tr("settings_voice_active_hud")
	lbl_voice_hud.add_theme_color_override("font_color", Color("34d399"))
	lbl_voice_hud.add_theme_font_size_override("font_size", 12)
	lbl_voice_hud.visible = false
	$UI.add_child(lbl_voice_hud)

func _toggle_story_modal() -> void:
	var next_vis: bool = not story_modal.visible
	story_modal.visible = next_vis
	modal_backdrop.visible = next_vis
	if next_vis and roadmap_modal.visible:
		_toggle_roadmap_modal()
	if next_vis and settings_modal.visible:
		_toggle_settings_modal()

func _toggle_roadmap_modal() -> void:
	var next_vis: bool = not roadmap_modal.visible
	roadmap_modal.visible = next_vis
	roadmap_backdrop.visible = next_vis
	if next_vis:
		_refresh_roadmap_items()
	if next_vis and story_modal.visible:
		_toggle_story_modal()
	if next_vis and settings_modal.visible:
		_toggle_settings_modal()

func _toggle_settings_modal() -> void:
	var next_vis: bool = not settings_modal.visible
	settings_modal.visible = next_vis
	settings_backdrop.visible = next_vis
	if next_vis and story_modal.visible:
		_toggle_story_modal()
	if next_vis and roadmap_modal.visible:
		_toggle_roadmap_modal()

func _refresh_roadmap_items() -> void:
	for c in roadmap_list_box.get_children():
		c.queue_free()

	if is_instance_valid(roadmap_modal) and roadmap_modal.get_child_count() > 0:
		var rm_t := roadmap_modal.get_child(0).find_child("RmTitle", true, false) as Label
		if rm_t:
			rm_t.text = _tr("archive_modal_title")

	# 汇总当前通关统计
	var total_count: int = catalog_dates.size()
	var cleared_count: int = completed_days.size()
	var summary_lbl := Label.new()
	summary_lbl.text = "✦ %s ✦" % _fmt("archive_summary_fmt", [total_count, cleared_count])
	summary_lbl.add_theme_color_override("font_color", Color("38bdf8"))
	summary_lbl.add_theme_font_size_override("font_size", 13)
	roadmap_list_box.add_child(summary_lbl)

	# 返回今日官方每日关卡快捷按钮（当前在热身或档案练习时尤其关键）
	if not _resolved_today_id.is_empty() and (current_day_id != _resolved_today_id or is_archive_practice or is_warmup_mode):
		var today_btn := Button.new()
		today_btn.custom_minimum_size = Vector2(0, 40)
		today_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		today_btn.clip_text = true
		today_btn.text = "▶ %s (%s)" % [_tr("victory_btn_today"), _resolved_today_id]
		var st_td := StyleBoxFlat.new()
		st_td.bg_color = Color(0.09, 0.30, 0.24, 0.95)
		st_td.border_color = Color("#34d399")
		st_td.set_border_width_all(2)
		st_td.set_corner_radius_all(8)
		st_td.set_content_margin_all(8)
		today_btn.add_theme_stylebox_override("normal", st_td)
		today_btn.pressed.connect(func():
			_toggle_roadmap_modal()
			is_archive_practice = false
			_manual_day_switched = false
			_active_ugc_shelf_id = ""
			load_daily_level(_resolved_today_id)
		)
		roadmap_list_box.add_child(today_btn)

	# 社区免复制 UGC 挑战架（1-Tap Play）
	var shelf_hdr := Label.new()
	shelf_hdr.text = _tr("archive_shelf_title")
	shelf_hdr.add_theme_color_override("font_color", Color("#e9d5ff"))
	shelf_hdr.add_theme_font_size_override("font_size", 13)
	roadmap_list_box.add_child(shelf_hdr)

	var shelf_items: Array = _community_ugc_shelf
	if shelf_items.is_empty() and is_instance_valid(web_bridge) and not web_bridge.last_ugc_shelf.is_empty():
		shelf_items = web_bridge.last_ugc_shelf
	if shelf_items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = _tr("archive_shelf_empty")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
		empty_lbl.add_theme_font_size_override("font_size", 11)
		roadmap_list_box.add_child(empty_lbl)
	else:
		for item in shelf_items:
			if not (item is Dictionary):
				continue
			var u_code: String = str(item.get("code", ""))
			if u_code.is_empty():
				continue
			var u_id: String = str(item.get("id", ""))
			var raw_author: String = str(item.get("author", "Explorer")).strip_edges()
			var low_author := raw_author.to_lower()
			var u_tag: String = "Explorer" if (raw_author.is_empty() or low_author in ["undefined", "null", "anon", "explorer", "redditexplorer", "<null>"]) else ("u/" + raw_author)
			var u_topo: String = str(item.get("topology", "Cube")).replace("_", " ")
			var u_par: int = maxi(1, int(item.get("par", 8)))
			var u_att: int = maxi(0, int(item.get("attempts", 0)))
			var u_clr: int = maxi(0, int(item.get("clears", 0)))
			var sbtn := Button.new()
			sbtn.custom_minimum_size = Vector2(0, 38)
			sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sbtn.clip_text = true
			sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			sbtn.text = "❖ %s · %s · Par %d (%d/%d)" % [u_tag, u_topo, u_par, u_clr, u_att]
			var sst := StyleBoxFlat.new()
			sst.bg_color = Color(0.18, 0.12, 0.34, 0.92)
			sst.border_color = Color("#c084fc")
			sst.border_width_left = 4
			sst.set_corner_radius_all(8)
			sst.set_content_margin_all(8)
			sbtn.add_theme_stylebox_override("normal", sst)
			sbtn.pressed.connect(func():
				_toggle_roadmap_modal()
				if _import_ugc_code(u_code):
					_active_ugc_shelf_id = u_id
					if is_instance_valid(web_bridge) and not u_id.is_empty():
						web_bridge.report_ugc_attempt(u_id, false)
			)
			roadmap_list_box.add_child(sbtn)

	# 置顶高光推荐：多形态 + 全套机关代表关（明确作为练习关运行，绝不改写今日排行榜）
	var feat_hdr := Label.new()
	feat_hdr.text = _tr("archive_featured_title")
	feat_hdr.add_theme_color_override("font_color", Color("#fde047"))
	feat_hdr.add_theme_font_size_override("font_size", 13)
	roadmap_list_box.add_child(feat_hdr)

	var featured_picks := [
		{"day": "2026-12-08", "badge": "Cube 3x3 · Plate & Gate"},
		{"day": "2026-12-10", "badge": "Cube 4x4 · Push Crate"},
		{"day": "2026-12-11", "badge": "Tower 3x3x5 · Gold Switch"},
		{"day": "2026-12-15", "badge": "Cuboid 2x4x6 · Crate & Gate"}
	]
	for fp in featured_picks:
		var fd: String = fp["day"]
		if not catalog_map.has(fd):
			continue
		var fe: Dictionary = catalog_map[fd]
		var fpar := int(fe.get("optimalCost", 10))
		var fbtn := Button.new()
		fbtn.custom_minimum_size = Vector2(0, 38)
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.clip_text = true
		fbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		fbtn.text = "★ %s · %s (Par %d)" % [fd, fp["badge"], fpar]
		var fst := StyleBoxFlat.new()
		fst.bg_color = Color(0.16, 0.22, 0.42, 0.94)
		fst.border_color = Color("#fbbf24")
		fst.border_width_left = 4
		fst.set_corner_radius_all(8)
		fst.set_content_margin_all(8)
		fbtn.add_theme_stylebox_override("normal", fst)
		var fd_copy := fd
		fbtn.pressed.connect(func():
			_toggle_roadmap_modal()
			_manual_day_switched = true
			is_archive_practice = true
			load_daily_level(fd_copy)
		)
		roadmap_list_box.add_child(fbtn)

	# 完整遍历收录的 365 日心境关卡
	for d in catalog_dates:
		var entry = catalog_map.get(d, {})
		var topo = str(entry.get("topologyType", "Cube_5x5")).replace("_", " ")
		var par = int(entry.get("optimalCost", 20))
		var is_cleared = completed_days.has(d)
		var is_current = (d == current_day_id and not is_warmup_mode)

		var item_btn := Button.new()
		item_btn.custom_minimum_size = Vector2(0, 38)
		item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_btn.clip_text = true
		item_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var narr = DailyStoryNarratives.get_narrative(d, par, true)
		var title_str = narr.get("title", "")

		var prefix = "✦ %s" % _tr("archive_tag_curr") if is_current else ("★ %s" % _tr("archive_tag_done") if is_cleared else "◈ %s" % _tr("archive_tag_pick"))
		item_btn.text = "%s %s · %s (%s | Par %d)" % [prefix, d, title_str, topo, par]

		var st_box := StyleBoxFlat.new()
		st_box.bg_color = Color(0.14, 0.26, 0.48, 0.95) if is_current else (Color(0.08, 0.20, 0.32, 0.85) if is_cleared else Color(0.05, 0.09, 0.18, 0.75))
		st_box.set_corner_radius_all(8)
		st_box.set_content_margin_all(8)
		if is_current:
			st_box.border_width_left = 3
			st_box.border_color = Color("38bdf8")
		item_btn.add_theme_stylebox_override("normal", st_box)

		var d_copy = d
		item_btn.pressed.connect(func():
			_toggle_roadmap_modal()
			_manual_day_switched = true
			is_archive_practice = (d_copy != _resolved_today_id)
			load_daily_level(d_copy)
		)
		roadmap_list_box.add_child(item_btn)

func refresh_to_next_day() -> void:
	if is_animating or is_auto_playing or catalog_dates.is_empty():
		return

	_manual_day_switched = true
	current_day_idx = (current_day_idx + 1) % catalog_dates.size()
	var next_date: String = catalog_dates[current_day_idx]
	is_archive_practice = (next_date != _resolved_today_id)
	if not unlocked_days.has(next_date):
		unlocked_days.append(next_date)
	_save_progress()

	load_daily_level(next_date)
	_play_sfx("click")
	lbl_feedback.text = "✦ %s" % _fmt("new_day_unlocked", [next_date, current_narrative.get("title", "")])

func _on_prev_day_pressed() -> void:
	if is_animating or is_auto_playing or current_day_idx <= 0:
		return
	_manual_day_switched = true
	var target_d := catalog_dates[current_day_idx - 1]
	is_archive_practice = (target_d != _resolved_today_id)
	load_daily_level(target_d)
	_play_sfx("click")

func _on_next_day_pressed() -> void:
	if is_animating or is_auto_playing:
		return
	if current_day_idx + 1 < catalog_dates.size():
		_manual_day_switched = true
		var target_d := catalog_dates[current_day_idx + 1]
		is_archive_practice = (target_d != _resolved_today_id)
		load_daily_level(target_d)
		_play_sfx("click")

func _process(delta: float) -> void:
	if not _boot_first_frame_reported and is_instance_valid(mesh_builder) and current_state != null:
		_boot_first_frame_reported = true
		if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
			var win_boot = JavaScriptBridge.get_interface("window")
			if win_boot and win_boot.innerSelfMarkFirstFrame:
				win_boot.innerSelfMarkFirstFrame()
	if not is_instance_valid(camera) or not is_instance_valid(maze_pivot):
		return
	# Smooth orbital pivot interpolation
	maze_pivot.rotation.y = lerp_angle(maze_pivot.rotation.y, _target_yaw, clampf(delta * 12.0, 0.0, 1.0))
	maze_pivot.rotation.x = lerp_angle(maze_pivot.rotation.x, _target_pitch, clampf(delta * 12.0, 0.0, 1.0))

	# Smooth camera zoom
	_cam_dist = lerpf(_cam_dist, _target_cam_dist, clampf(delta * 8.0, 0.0, 1.0))
	camera.position = Vector3(0.0, 0.0, _cam_dist)

	# 社区最优解法回放幽灵更新
	if _ghost_enabled:
		_update_ghost_preview(delta)

	# 30 秒卡关单步关键蹭墙提示计时与地面预兆环律动
	if not is_victory and not is_auto_playing and current_state != null:
		if not _wallrub_hint_shown and not _wallrub_hint_dismissed and not _first_wallrub_info.is_empty():
			_stall_timer += delta
			if _stall_timer >= 30.0:
				_show_wallrub_hint_bubble()
	_pulse_guide_rings()

	# Parallax rotation for background floating crystal shards
	for shard in _cosmic_shards:
		if is_instance_valid(shard):
			var r_speed: Vector3 = shard.get_meta("rot_speed", Vector3(0.1, 0.2, 0.05))
			shard.rotate_x(r_speed.x * delta)
			shard.rotate_y(r_speed.y * delta)
			shard.rotate_z(r_speed.z * delta)

	# 模块 3.1：键盘长按连续巡航移动 (DAS / ARR 机制)
	if not _das_dir.is_empty() and not is_animating and not is_victory and not is_auto_playing and current_state != null:
		if not _is_das_active:
			_das_held_timer += delta
			if _das_held_timer >= DAS_DELAY:
				_is_das_active = true
				_arr_step_timer = 0.0
				_execute_move(_das_dir)
		else:
			_arr_step_timer += delta
			if _arr_step_timer >= ARR_RATE:
				_arr_step_timer = 0.0
				_execute_move(_das_dir)

	# 模块 1.1：精细角色待机微动效与情绪呼吸状态机 (零突变平滑插值)
	if not is_animating and not is_victory:
		_idle_time += delta
		_hero_idle_timer += delta
		_shadow_idle_timer += delta

		var h_breath: float = sin(_idle_time * 2.8)
		var s_breath: float = sin(_idle_time * 2.2 + 0.7)

		# 1. 真我待机微动作：实时微呼吸 + 好奇摆头 + 光环呼吸 + 周期眨眼电光闪烁
		if hero_sprite_node and is_instance_valid(hero_sprite_node):
			hero_sprite_node.position.y = 0.42 + h_breath * 0.012
			if _hero_idle_timer >= 0.35 and absf(hero_sprite_node.scale.y - 1.0) < 0.08:
				hero_sprite_node.scale = Vector3(1.0 - h_breath * 0.018, 1.0 + h_breath * 0.022, 1.0)
			if _hero_idle_timer >= 2.0:
				hero_sprite_node.rotation.z = sin(_idle_time * 1.35) * 0.045

		if hero_ground_ring and is_instance_valid(hero_ground_ring):
			var ring_pulse := 1.0 + h_breath * 0.06
			hero_ground_ring.scale = Vector3(ring_pulse, 1.0, ring_pulse)

		if _hero_idle_timer >= _hero_next_blink:
			_hero_next_blink = _hero_idle_timer + randf_range(3.2, 5.2)
			if hero_sprite_node and is_instance_valid(hero_sprite_node):
				var tw_blink := create_tween()
				tw_blink.tween_property(hero_sprite_node, "scale:y", 0.08, 0.055).set_trans(Tween.TRANS_SINE)
				tw_blink.tween_property(hero_sprite_node, "scale:y", 1.06, 0.055).set_trans(Tween.TRANS_SINE)
				tw_blink.tween_property(hero_sprite_node, "scale:y", 1.0, 0.05)

				var tw_flash := create_tween()
				tw_flash.tween_property(hero_sprite_node, "modulate", Color(1.9, 1.9, 2.2), 0.07)
				tw_flash.tween_property(hero_sprite_node, "modulate", Color.WHITE, 0.07)
				tw_flash.tween_property(hero_sprite_node, "modulate", Color(1.9, 1.9, 2.2), 0.05)
				tw_flash.tween_property(hero_sprite_node, "modulate", Color.WHITE, 0.09)

				var tw_jolt := create_tween()
				tw_jolt.tween_property(hero_sprite_node, "rotation:z", randf_range(-0.05, 0.05), 0.07)
				tw_jolt.tween_property(hero_sprite_node, "rotation:z", 0.0, 0.14).set_trans(Tween.TRANS_SINE)

		# 2. 心影待机微姿态：平滑混合漂浮系数 float_blend，绝无高度突变瞬移
		if shadow_sprite_node and is_instance_valid(shadow_sprite_node):
			var float_blend: float = clampf((_shadow_idle_timer - 1.2) / 1.8, 0.0, 1.0)
			var s_bob: float = sin(_idle_time * 2.2) * (0.012 + 0.048 * float_blend) + 0.055 * float_blend
			shadow_sprite_node.position.y = 0.42 + s_bob
			shadow_sprite_node.rotation.x = lerp_angle(shadow_sprite_node.rotation.x, 0.08 * float_blend, clampf(delta * 3.5, 0.0, 1.0))
			shadow_sprite_node.rotation.z = cos(_idle_time * 1.6) * 0.04 * float_blend
			if absf(shadow_sprite_node.scale.y - 1.0) < 0.08:
				shadow_sprite_node.scale = Vector3(1.0 - s_breath * 0.015, 1.0 + s_breath * 0.020, 1.0)
		if shadow_ground_ring and is_instance_valid(shadow_ground_ring):
			var s_ring := 1.0 - s_breath * 0.05
			shadow_ground_ring.scale = Vector3(s_ring, 1.0, s_ring)

func _setup_daily_cosmic_environment(day_id: String, topo_type: String) -> void:
	var seed_val: int = abs(day_id.hash())

	# Update MeshBuilder world palette to match cosmic realm
	if is_instance_valid(mesh_builder):
		mesh_builder.set_world_seed(seed_val)

	var env_node = get_node_or_null("WorldEnvironment")
	if env_node and env_node.environment:
		var env: Environment = env_node.environment
		env.background_mode = Environment.BG_SKY
		if not env.sky:
			env.sky = Sky.new()
		if not _sky_material:
			_sky_material = ShaderMaterial.new()
			_sky_material.shader = preload("res://shaders/daily_mind_sky.gdshader")

		_sky_material.set_shader_parameter("day_seed", float(seed_val & 0xFFFF))
		_sky_material.set_shader_parameter("nebula_gain", 0.65)
		_sky_material.set_shader_parameter("motion_scale", 1.0)

		# Varying nebula hues based on world index
		var world_idx := seed_val % 5
		match world_idx:
			0:
				_sky_material.set_shader_parameter("mist_a", Color(0.12, 0.22, 0.48))
				_sky_material.set_shader_parameter("mist_b", Color(0.25, 0.14, 0.42))
			1:
				_sky_material.set_shader_parameter("mist_a", Color(0.24, 0.12, 0.45))
				_sky_material.set_shader_parameter("mist_b", Color(0.38, 0.16, 0.32))
			2:
				_sky_material.set_shader_parameter("mist_a", Color(0.08, 0.28, 0.32))
				_sky_material.set_shader_parameter("mist_b", Color(0.18, 0.36, 0.26))
			3:
				_sky_material.set_shader_parameter("mist_a", Color(0.35, 0.18, 0.12))
				_sky_material.set_shader_parameter("mist_b", Color(0.42, 0.28, 0.16))
			4:
				_sky_material.set_shader_parameter("mist_a", Color(0.15, 0.25, 0.38))
				_sky_material.set_shader_parameter("mist_b", Color(0.22, 0.18, 0.35))
		env.sky.sky_material = _sky_material

	# Floating crystal shards
	if not _shards_root:
		_shards_root = Node3D.new()
		_shards_root.name = "CosmicShards"
		add_child(_shards_root)

		var crystal_mat := StandardMaterial3D.new()
		crystal_mat.albedo_color = Color(0.32, 0.48, 0.72, 0.48)
		crystal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		crystal_mat.roughness = 0.25
		crystal_mat.metallic = 0.2
		crystal_mat.emission_enabled = true
		crystal_mat.emission = Color(0.2, 0.38, 0.68)
		crystal_mat.emission_energy_multiplier = 0.35

		for i in range(16):
			var shard_mesh := MeshInstance3D.new()
			var prism := PrismMesh.new()
			var sz := randf_range(0.35, 0.85)
			prism.size = Vector3(sz * 0.7, sz * 1.8, sz * 0.5)
			shard_mesh.mesh = prism
			shard_mesh.material_override = crystal_mat

			var angle := (float(i) / 16.0) * TAU + randf_range(-0.15, 0.15)
			var dist := randf_range(13.0, 24.0)
			var y_pos := randf_range(-8.0, 9.0)
			shard_mesh.position = Vector3(cos(angle) * dist, y_pos, sin(angle) * dist)
			shard_mesh.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
			shard_mesh.set_meta("rot_speed", Vector3(randf_range(-0.2, 0.2), randf_range(-0.4, 0.4), randf_range(-0.2, 0.2)))
			_shards_root.add_child(shard_mesh)
			_cosmic_shards.append(shard_mesh)

	# Streaking Meteors / Shooting Stars
	if not _meteor_particles:
		_meteor_particles = CPUParticles3D.new()
		_meteor_particles.amount = 8
		_meteor_particles.lifetime = 4.0
		_meteor_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_meteor_particles.emission_box_extents = Vector3(22.0, 15.0, 22.0)
		_meteor_particles.direction = Vector3(-1.0, -0.6, -0.5)
		_meteor_particles.spread = 15.0
		_meteor_particles.initial_velocity_min = 18.0
		_meteor_particles.initial_velocity_max = 28.0

		var m_box := BoxMesh.new()
		m_box.size = Vector3(0.04, 0.04, 0.8)
		_meteor_particles.mesh = m_box

		var m_mat := StandardMaterial3D.new()
		m_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.8)
		m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_mat.emission_enabled = true
		m_mat.emission = Color(0.8, 0.9, 1.0)
		m_mat.emission_energy_multiplier = 3.0
		_meteor_particles.material_override = m_mat
		add_child(_meteor_particles)

func rotate_view_step(deg: float) -> void:
	_target_yaw += deg_to_rad(deg)
	_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
	_play_sfx("click")

func _on_back_to_menu() -> void:
	_play_sfx("click")
	_start_warmup_level()

func _build_warmup_ui() -> void:
	if is_instance_valid(_warmup_banner):
		return
	_warmup_banner = PanelContainer.new()
	_warmup_banner.name = "WarmupBanner"
	_warmup_banner.visible = false
	_warmup_banner.anchor_left = 0.5
	_warmup_banner.anchor_right = 0.5
	_warmup_banner.anchor_top = 0.0
	_warmup_banner.anchor_bottom = 0.0
	_warmup_banner.offset_left = -290.0
	_warmup_banner.offset_right = 290.0
	_warmup_banner.offset_top = 96.0
	_warmup_banner.offset_bottom = 136.0
	var st_wb := StyleBoxFlat.new()
	st_wb.bg_color = Color(0.06, 0.14, 0.30, 0.92)
	st_wb.border_color = Color("#38bdf8")
	st_wb.set_border_width_all(1)
	st_wb.set_corner_radius_all(12)
	st_wb.set_content_margin_all(8)
	_warmup_banner.add_theme_stylebox_override("panel", st_wb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_warmup_banner.add_child(hb)

	_warmup_banner_lbl = Label.new()
	_warmup_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warmup_banner_lbl.add_theme_font_size_override("font_size", 12)
	_warmup_banner_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	hb.add_child(_warmup_banner_lbl)

	_warmup_skip_btn = Button.new()
	_warmup_skip_btn.name = "BtnSkipWarmup"
	_warmup_skip_btn.text = _tr("warmup_skip")
	_warmup_skip_btn.focus_mode = Control.FOCUS_NONE
	_warmup_skip_btn.add_theme_font_size_override("font_size", 12)
	_warmup_skip_btn.add_theme_color_override("font_color", Color("#bae6fd"))
	_warmup_skip_btn.pressed.connect(func():
		_mark_warmup_seen()
		is_warmup_mode = false
		if is_instance_valid(_warmup_banner):
			_warmup_banner.visible = false
		var tgt := _resolved_today_id if not _resolved_today_id.is_empty() else _resolve_target_day_id("")
		is_archive_practice = false
		load_daily_level(tgt)
	)
	hb.add_child(_warmup_skip_btn)
	$UI.add_child(_warmup_banner)

	_warmup_toast = PanelContainer.new()
	_warmup_toast.name = "WarmupToast"
	_warmup_toast.visible = false
	_warmup_toast.anchors_preset = Control.PRESET_CENTER
	_warmup_toast.offset_left = -210.0
	_warmup_toast.offset_right = 210.0
	_warmup_toast.offset_top = -34.0
	_warmup_toast.offset_bottom = 34.0
	var st_wt := StyleBoxFlat.new()
	st_wt.bg_color = Color(0.05, 0.22, 0.18, 0.96)
	st_wt.border_color = Color("#4ade80")
	st_wt.set_border_width_all(2)
	st_wt.set_corner_radius_all(14)
	st_wt.set_content_margin_all(12)
	_warmup_toast.add_theme_stylebox_override("panel", st_wt)
	_warmup_toast_lbl = Label.new()
	_warmup_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warmup_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warmup_toast_lbl.add_theme_font_size_override("font_size", 16)
	_warmup_toast_lbl.add_theme_color_override("font_color", Color("#bbf7d0"))
	_warmup_toast.add_child(_warmup_toast_lbl)
	$UI.add_child(_warmup_toast)

func _start_warmup_level() -> void:
	is_warmup_mode = true
	is_archive_practice = false
	var topo := PuzzleCore.create_topology_by_type("Cube_3x3")
	var s := PuzzleCore.State.new("WARMUP", topo)
	s.hero_pos = "f0_1_2"
	s.hero_dir = "S"
	s.shadow_pos = "f0_1_1"
	s.shadow_dir = "S"
	s.hero_goal = "f0_2_1"
	s.shadow_goal = "f0_1_0"
	s.walls["f0_0_2"] = true
	s.walls["f0_2_0"] = true
	current_solution_path = ["W", "E", "N"]
	optimal_cost = 3

	_setup_daily_cosmic_environment("2026-12-08", "Cube_3x3")
	_target_cam_dist = 12.0
	_cam_dist = 12.0
	if is_instance_valid(camera):
		camera.position = Vector3(0.0, 0.0, _cam_dist)

	current_narrative = {
		"title": _tr("warmup_title"),
		"date": "WARM-UP",
		"tag": "Tutorial",
		"par": 3,
		"story": "True Self (Blue) and Shadow Self (Purple) mirror horizontally across faces. Press Left [A / ←] first: True Self rests against the wall while Shadow Self steps right — then reunite on both golden sanctuaries in 3 moves!",
		"guide": "[3-Move Micro Warm-Up] 1. Press Left [A/←] to rub the wall and shift phase. 2. Press Right [D/→]. 3. Press Up [W/↑] to sync!",
		"has_phase_shift": true
	}
	if is_instance_valid(mesh_builder):
		mesh_builder.set_story_narrative(current_narrative)
	_update_story_guide_ui()
	set_level_state(s, _tr("warmup_title"))
	if is_instance_valid(_warmup_banner):
		_warmup_banner.visible = true
	if is_instance_valid(_warmup_banner_lbl):
		_warmup_banner_lbl.text = _fmt("warmup_banner", [0])
	if is_instance_valid(_warmup_toast):
		_warmup_toast.visible = false
	_update_responsive_mobile_layout()
	# 首关热身阶段即预起播今日曲目，保证刚进游戏就有 BGM 且 0.8s 切入正题时不切歌卡顿
	var warm_bgm_day := _resolved_today_id if not _resolved_today_id.is_empty() else "2026-12-08"
	_play_daily_bgm(warm_bgm_day)

func load_daily_level(date_str: String = "") -> void:
	if date_str.is_empty():
		date_str = _resolved_today_id if not _resolved_today_id.is_empty() else "2026-12-08"

	is_warmup_mode = false
	_active_ugc_shelf_id = ""
	if is_instance_valid(_warmup_banner):
		_warmup_banner.visible = false
	if is_instance_valid(_warmup_toast):
		_warmup_toast.visible = false
	_update_responsive_mobile_layout()

	current_day_id = date_str
	current_day_idx = catalog_dates.find(date_str)
	if current_day_idx == -1:
		current_day_idx = 0

	var entry = catalog_map.get(date_str)
	if entry == null:
		return

	_load_catalog_entry(entry)

	# Play unique procedural BGM for this daily puzzle!
	_play_daily_bgm(current_day_id)

func _load_catalog_entry(entry: Dictionary) -> void:
	var day_id: String = current_day_id
	var topo_type: String = str(entry.get("topologyType", "Cube_5x5"))
	var init_data: Dictionary = entry.get("initialState", {})
	current_solution_path = entry.get("solutionPath", [])
	optimal_cost = int(entry.get("optimalCost", current_solution_path.size()))

	var topo: PuzzleCore.Topology = PuzzleCore.create_topology_by_type(topo_type)
	var s := PuzzleCore.State.new(day_id, topo)

	s.hero_pos = str(init_data.get("heroPos", init_data.get("hero", "f0_1_1")))
	s.hero_dir = "S"
	s.shadow_pos = str(init_data.get("shadowPos", init_data.get("shadow", "f0_3_1")))
	s.shadow_dir = "S"
	s.hero_goal = str(init_data.get("heroGoal", "f0_1_3"))
	s.shadow_goal = str(init_data.get("shadowGoal", "f0_1_4"))

	for w in init_data.get("walls", []):
		s.walls[str(w)] = true

	# 解封并同步加载 3D 机关组件：激光闸门、重力踏板、金色自锁开关与单关可推箱子
	s.doors.clear()
	var doors_raw = init_data.get("doors", [])
	if doors_raw is Array:
		for dk in doors_raw:
			s.doors[str(dk)] = false
	elif doors_raw is Dictionary:
		for dk in doors_raw.keys():
			s.doors[str(dk)] = bool(doors_raw[dk])

	s.plates.clear()
	var plates_raw = init_data.get("plates", {})
	if plates_raw is Dictionary:
		for pk in plates_raw.keys():
			s.plates[str(pk)] = str(plates_raw[pk])

	s.latched_plates.clear()
	var latches_raw = init_data.get("latchedPlates", [])
	if latches_raw is Array:
		for lk in latches_raw:
			s.latched_plates[str(lk)] = true
	elif latches_raw is Dictionary:
		for lk in latches_raw.keys():
			s.latched_plates[str(lk)] = true

	s.boxes.clear()
	var boxes_raw = init_data.get("boxes", [])
	if boxes_raw is Array:
		for bk in boxes_raw:
			s.boxes[str(bk)] = true
	elif boxes_raw is Dictionary:
		for bk in boxes_raw.keys():
			s.boxes[str(bk)] = true

	s.ice.clear()
	s.fissures.clear()
	PuzzleCore.update_mechanics(s)

	# Set up dynamic procedural cosmic environment with shards, sky & world palette
	_setup_daily_cosmic_environment(day_id, topo_type)

	# Dynamically frame camera based on topology bounding dimensions
	if topo_type.begins_with("Tower"):
		var th := 9.0
		var parts := topo_type.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3 and dim_parts[2].is_valid_int():
				th = float(dim_parts[2])
		_target_cam_dist = clampf(th * 1.85, 14.0, 22.0)
	elif topo_type.begins_with("Cuboid"):
		var ch := 6.0
		var parts := topo_type.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3 and dim_parts[2].is_valid_int():
				ch = float(dim_parts[2])
		_target_cam_dist = clampf(ch * 2.2, 13.5, 18.5)
	elif topo_type.begins_with("Ring") or topo_type.begins_with("Hollow"):
		_target_cam_dist = 16.5
	elif topo_type.begins_with("Step") or topo_type.begins_with("Pyramid"):
		_target_cam_dist = 15.5
	else:
		var c_sz := 5.0
		var parts := topo_type.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 1 and dim_parts[0].is_valid_int():
				c_sz = float(dim_parts[0])
		_target_cam_dist = clampf(c_sz * 2.8, 12.0, 18.0)
	_cam_dist = _target_cam_dist
	if is_instance_valid(camera):
		camera.position = Vector3(0.0, 0.0, _cam_dist)

	# Fetch deep psychological story & tailored multi-tier guidance
	current_narrative = DailyStoryNarratives.get_narrative(day_id, optimal_cost, entry.get("hasPhaseShift", true))
	if is_instance_valid(mesh_builder):
		mesh_builder.set_story_narrative(current_narrative)

	current_daily_mechanics.clear()
	if is_instance_valid(btn_skill):
		btn_skill.visible = false

	_update_story_guide_ui()

	set_level_state(s, "Daily Mind Maze: " + day_id + " · " + current_narrative.get("title", ""))

func _determine_daily_mechanics(day_id: String, topo_type: String) -> Array[Dictionary]:
	var mechanics: Array[Dictionary] = []

	mechanics.append({
		"name": "Mirror Plates & Gates",
		"ch": 1,
		"tag": "Ch. 01 · Awakening",
		"desc": "Step on pressure plates or push crates onto switches to unlock sealed laser gates."
	})

	mechanics.append({
		"name": "Memory Crates",
		"ch": 9,
		"tag": "Ch. 09 · Resonance",
		"desc": "Push heavy crates to block corridors or hold down momentary pressure plates."
	})

	mechanics.append({
		"name": "Wall-Rub Phase Shift",
		"ch": 7,
		"tag": "Ch. 07 · Desync",
		"desc": "Hold one self against a wall or closed gate while the twin steps ahead to align."
	})

	if topo_type.begins_with("Hollow") or topo_type.begins_with("Ring") or topo_type.begins_with("Double"):
		mechanics.append({
			"name": "Courtyard Bridges",
			"ch": 8,
			"tag": "Ch. 08 · Courtyard",
			"desc": "Traverse multi-tier bridges and parallel rings seamlessly."
		})
	else:
		mechanics.append({
			"name": "6-Face Cube Folding",
			"ch": 10,
			"tag": "Ch. 10 · Whole",
			"desc": "Wrap smoothly across cube, cuboid, and tower edges to reunite on twin sanctuaries."
		})

	return mechanics

func cast_active_ability(ability_id: String = "void_swap") -> void:
	if is_animating or is_victory or current_state == null:
		return
	if is_auto_playing:
		return

	undo_stack.append(current_state.clone())
	_facing_history.append({"hero": _hero_facing, "shadow": _shadow_facing})
	move_count += 1

	match ability_id:
		"ice_blue":
			current_state.ice.clear()
			current_state.fissures.clear()
			_play_sfx("freeze")
			mesh_builder.update_scene_state(current_state)
			lbl_feedback.text = "✦ Frost Pulse: Surface frozen smooth."
		"emerald":
			var n1 = current_state.topology.get_neighbor(current_state.hero_pos, _hero_facing)
			var hopped: bool = false
			if n1 != null:
				var n2 = current_state.topology.get_neighbor(n1[0], n1[1])
				if n2 != null and not current_state.walls.has(n2[0]) and not (current_state.doors.has(n2[0]) and not current_state.doors[n2[0]]):
					current_state.hero_pos = n2[0]
					current_state.hero_dir = n2[1]
					_play_sfx("warp")
					hopped = true
					lbl_feedback.text = "✦ Vine Grapple: Leaped across the gap!"
			if not hopped:
				lbl_feedback.text = "✦ No safe landing tile ahead."
		"molten_gold":
			var n_front = current_state.topology.get_neighbor(current_state.hero_pos, _hero_facing)
			var melted: bool = false
			if n_front != null and (current_state.walls.has(n_front[0]) or current_state.ice.has(n_front[0])):
				current_state.walls.erase(n_front[0])
				current_state.ice.erase(n_front[0])
				melted = true
			if not current_state.ice.is_empty():
				current_state.ice.clear()
				melted = true
			_play_sfx("melt")
			if melted:
				lbl_feedback.text = "✦ Molten Pulse: Cleared ice obstacles!"
			else:
				lbl_feedback.text = "✦ No ice obstacles to melt here."
		"void_swap":
			var tmp: String = current_state.hero_pos
			current_state.hero_pos = current_state.shadow_pos
			current_state.shadow_pos = tmp
			_play_sfx("warp")
			lbl_feedback.text = "✦ Void Swap: Traded positions!"
		"core_dive":
			var parts = current_state.hero_pos.split("_")
			if parts.size() >= 3:
				var f_idx = int(parts[0].replace("f", ""))
				var opp_f = (f_idx + 2) % 6
				if f_idx >= 4:
					opp_f = 5 if f_idx == 4 else 4
				var target_cid = "f%d_%s_%s" % [opp_f, parts[1], parts[2]]
				if current_state.topology.cells.has(target_cid) and not current_state.walls.has(target_cid):
					current_state.hero_pos = target_cid
					_orient_camera_to_cell(target_cid)
					_play_sfx("warp")
					lbl_feedback.text = "✦ Core Dive: Warped to opposite face!"
				else:
					lbl_feedback.text = "✦ Opposite tile is blocked."
			else:
				lbl_feedback.text = "✦ Opposite warp unavailable on this topology."
		"slice_rotate":
			rotate_view_step(90.0)
			_play_sfx("rotate")
			lbl_feedback.text = "✦ Slice rotated 90°."

	PuzzleCore.update_mechanics(current_state)
	mesh_builder.update_scene_state(current_state)
	_snap_avatars_to_current(true)
	_update_ui()
	if current_state.is_victory():
		_trigger_victory()

func _update_story_guide_ui() -> void:
	if not is_instance_valid(btn_story_pill) or not is_instance_valid(story_title_lbl):
		return
	var title_text: String = str(current_narrative.get("title", ""))
	var date_text: String = str(current_narrative.get("date", current_day_id))
	var par_val: int = int(current_narrative.get("par", optimal_cost))

	# 规范书名号
	var clean_title := title_text
	if clean_title.begins_with("《") and clean_title.ends_with("》"):
		clean_title = clean_title.substr(1, clean_title.length() - 2)

	var lang: String = str(_get_i18n().get_language()) if _get_i18n() else "en"
	var tag_text: String = str(current_narrative.get("tag", "Mindfulness" if lang == "en" else ("マインド" if lang == "ja" else "心境课题")))
	var vp_s := get_viewport()
	var is_port_pill: bool = (vp_s != null and vp_s.size.y > vp_s.size.x)
	var short_prefix: String = clean_title.split(" · ")[0].strip_edges() if not clean_title.is_empty() else date_text
	if lang == "en":
		btn_story_pill.text = ("%s · Guide" % short_prefix) if is_port_pill else ("%s · %s (Par: %d)" % [clean_title, tag_text, par_val])
		story_title_lbl.text = "✦ %s · %s ✦" % [date_text, clean_title]
		story_tag_lbl.text = "Theme: %s | ◎ Gold Par: %d Moves" % [tag_text, par_val]
	elif lang == "ja":
		btn_story_pill.text = ("%s · ガイド" % short_prefix) if is_port_pill else ("%s · %s (Par: %d)" % [clean_title, tag_text, par_val])
		story_title_lbl.text = "✦ %s · %s ✦" % [date_text, clean_title]
		story_tag_lbl.text = "テーマ：%s | ◎ ゴールド Par: %d 手" % [tag_text, par_val]
	else:
		btn_story_pill.text = ("%s · 导览" % short_prefix) if is_port_pill else ("《%s》· %s (Par: %d步)" % [clean_title, tag_text, par_val])
		story_title_lbl.text = "✦ 今日心境 %s · 《%s》 ✦" % [date_text, clean_title]
		story_tag_lbl.text = "课题：%s | ◎ 黄金 Par: %d 步" % [tag_text, par_val]
	btn_story_pill.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if is_port_pill else TextServer.OVERRUN_NO_TRIMMING
	story_body_lbl.text = str(current_narrative.get("story", ""))

	var mech_info := ""
	if current_state:
		var has_latched: bool = not current_state.latched_plates.is_empty()
		var has_momentary: bool = false
		for pk in current_state.plates.keys():
			if not current_state.latched_plates.has(pk):
				has_momentary = true
				break
		if lang == "zh":
			if has_latched and has_momentary:
				mech_info = "\n\n⚙ 【机关机制解析】本关包含两类机关：\n• ◆ 金轮自锁开关：踩踏 1 次永久开启对应激光门。\n• ◇ 青蓝重力踏板：需角色或箱子压住开启，离开闭合。"
			elif has_latched:
				mech_info = "\n\n⚙ 【机关机制解析】本关包含 ◆ 金轮自锁开关：踩踏 1 次即可永久解锁激光门。"
			elif has_momentary:
				mech_info = "\n\n⚙ 【机关机制解析】本关包含 ◇ 青蓝重力踏板：需角色或箱子持续压住以开启激光门。"
		elif lang == "ja":
			if has_latched or has_momentary:
				mech_info = "\n\n⚙ [ギミック] プレートや箱をスイッチに置いてレーザーゲートを解放しよう。"
		else:
			if has_latched and has_momentary:
				mech_info = "\n\n⚙ [Mechanics] Gold Switch (◆): press once to permanently open gates. Cyan Plate (◇): stays open only while a twin or crate holds it!"
			elif has_latched:
				mech_info = "\n\n⚙ [Mechanics] Gold Switch (◆): press once to permanently unlock the laser gate."
			elif has_momentary:
				mech_info = "\n\n⚙ [Mechanics] Cyan Plate (◇): laser gate opens only while a twin or crate stands on it!"

	# 纯粹心灵哲思引导与空间拓扑解密技巧（已彻底清除废弃技能玩法）
	var guide_content: String = str(current_narrative.get("guide", ""))
	if not guide_content.is_empty():
		guide_body_lbl.text = guide_content + mech_info
	else:
		guide_body_lbl.text = _tr("guide_fallback") + mech_info

	if is_instance_valid(lbl_feedback):
		lbl_feedback.text = _tr("feedback_default")

	# Tailored Multi-Tier Navigation Guide per active topology
	var topo_name: String = current_state.topology.name if current_state and current_state.topology else ""
	if topo_name.begins_with("Tower"):
		nav_guide_lbl.text = _tr("nav_tower_title") + "\n" + _tr("nav_tower_desc")
	elif topo_name.begins_with("Pyramid") or topo_name.begins_with("Step"):
		nav_guide_lbl.text = _tr("nav_pyramid_title") + "\n" + _tr("nav_pyramid_desc")
	elif topo_name.begins_with("Ring") or topo_name.begins_with("Hollow"):
		nav_guide_lbl.text = _tr("nav_ring_title") + "\n" + _tr("nav_ring_desc")
	else:
		nav_guide_lbl.text = _tr("nav_cube_title") + "\n" + _tr("nav_cube_desc")

func _apply_i18n() -> void:
	if not is_instance_valid(btn_back):
		return
	if is_warmup_mode:
		current_narrative = {
			"title": _tr("warmup_title"),
			"date": "WARM-UP",
			"tag": "Tutorial",
			"par": 3,
			"story": "True Self (Blue) and Shadow Self (Purple) mirror horizontally across faces. Press Left [A / ←] first: True Self rests against the wall while Shadow Self steps right — then reunite on both golden sanctuaries in 3 moves!",
			"guide": "[3-Move Micro Warm-Up] 1. Press Left [A/←] to rub the wall and shift phase. 2. Press Right [D/→]. 3. Press Up [W/↑] to sync!",
			"has_phase_shift": true
		}
		if is_instance_valid(mesh_builder):
			mesh_builder.set_story_narrative(current_narrative)
		if is_instance_valid(_warmup_banner_lbl):
			_warmup_banner_lbl.text = _fmt("warmup_banner", [mini(move_count, 3)])
		if is_instance_valid(_warmup_skip_btn):
			_warmup_skip_btn.text = _tr("warmup_skip")
	elif not current_day_id.is_empty():
		current_narrative = DailyStoryNarratives.get_narrative(current_day_id, optimal_cost, current_narrative.get("has_phase_shift", true))
		if is_instance_valid(mesh_builder):
			mesh_builder.set_story_narrative(current_narrative)

	btn_back.text = _tr("btn_back")
	btn_prev_day.text = _tr("btn_prev_day")
	btn_next_day.text = _tr("btn_next_day")
	btn_refresh_day.text = _tr("btn_refresh").replace("✦ ", "")
	SvgIcons.apply_btn_icon(btn_refresh_day, "refresh", 15)
	btn_roadmap.text = _tr("btn_roadmap").replace("◉ ", "")
	SvgIcons.apply_btn_icon(btn_roadmap, "roadmap", 15)
	btn_settings.text = _tr("btn_settings").replace("⚙ ", "")
	SvgIcons.apply_btn_icon(btn_settings, "settings", 15)
	SvgIcons.apply_btn_icon(btn_story_pill, "guide", 15)

	btn_undo.text = _tr("btn_undo")
	SvgIcons.apply_btn_icon(btn_undo, "undo", 14)
	btn_restart.text = _tr("btn_restart")
	SvgIcons.apply_btn_icon(btn_restart, "restart", 14)
	btn_auto_solve.text = (_tr("btn_auto_solving") if is_auto_playing else _tr("btn_auto_solve")).replace("✦ ", "")
	SvgIcons.apply_btn_icon(btn_auto_solve, "auto_solve", 16)
	btn_rot_l.text = _tr("btn_rot_l")
	SvgIcons.apply_btn_icon(btn_rot_l, "rot_l", 14)
	btn_rot_r.text = _tr("btn_rot_r")
	SvgIcons.apply_btn_icon(btn_rot_r, "rot_r", 14)
	btn_share.text = _tr("victory_btn_share").replace("✦ ", "")
	if is_instance_valid(btn_victory_replay):
		btn_victory_replay.text = _tr("victory_btn_replay").replace("✦ ", "")
		SvgIcons.apply_btn_icon(btn_victory_replay, "restart", 14)
	if is_instance_valid(btn_victory_next):
		btn_victory_next.text = _tr("victory_btn_next").replace("✦ ", "")
	if is_instance_valid(btn_postcard):
		btn_postcard.text = _tr("victory_btn_postcard").replace("✦ ", "")
		SvgIcons.apply_btn_icon(btn_postcard, "postcard", 16)
	if is_instance_valid(btn_reddit_comment):
		btn_reddit_comment.text = _tr("victory_btn_reddit").replace("✦ ", "")
		SvgIcons.apply_btn_icon(btn_reddit_comment, "reddit", 16)
	if is_instance_valid(btn_victory_archive):
		btn_victory_archive.text = _tr("victory_btn_archive")
	if is_instance_valid(btn_ghost_toggle):
		btn_ghost_toggle.text = (_tr("btn_ghost_hide") if _ghost_enabled else _tr("btn_ghost_show")).replace("◇ ", "")
		SvgIcons.apply_btn_icon(btn_ghost_toggle, "ghost", 15)
	if is_instance_valid(btn_ugc_open):
		btn_ugc_open.text = _tr("btn_ugc").replace("❖ ", "")
		SvgIcons.apply_btn_icon(btn_ugc_open, "ugc", 15)
	if is_instance_valid(_btn_ugc_publish):
		_btn_ugc_publish.text = _tr("ugc_publish_shelf")

	if is_instance_valid(victory_panel):
		var v_title := victory_panel.find_child("Title", true, false) as Label
		if v_title:
			v_title.text = _tr("victory_title")
	if is_instance_valid(lbl_feedback):
		lbl_feedback.text = _tr("feedback_default")
	if is_instance_valid(settings_modal):
		var st_t := settings_modal.find_child("Title", true, false) as Label
		if st_t: st_t.text = _tr("settings_title")
		var sl_t := settings_modal.find_child("LangTitle", true, false) as Label
		if sl_t: sl_t.text = _tr("settings_language")
		var ml_t := settings_modal.find_child("MasterLbl", true, false) as Label
		if ml_t: ml_t.text = _tr("settings_master_vol") + ":"
		var bl_t := settings_modal.find_child("BgmLbl", true, false) as Label
		if bl_t: bl_t.text = _tr("settings_bgm_vol") + ":"
		var sfl_t := settings_modal.find_child("SfxLbl", true, false) as Label
		if sfl_t: sfl_t.text = _tr("settings_sfx_vol") + ":"
		var vt_t := settings_modal.find_child("VoiceTitle", true, false) as Label
		if vt_t: vt_t.text = _tr("settings_voice_control")
		var hap_chk := settings_modal.find_child("ChkHaptics", true, false) as CheckBox
		if hap_chk: hap_chk.text = _tr("settings_haptics")
		if is_instance_valid(chk_voice_control):
			chk_voice_control.text = _tr("settings_voice_desc")
		if is_instance_valid(lbl_voice_hud):
			lbl_voice_hud.text = _tr("settings_voice_active_hud")

	_update_ui()
	_update_story_guide_ui()
	_update_responsive_mobile_layout()

func set_level_state(st: PuzzleCore.State, title: String) -> void:
	initial_state = st.clone()
	current_state = st.clone()
	undo_stack.clear()
	event_history.clear()
	_player_move_history.clear()
	_facing_history.clear()
	move_count = 0
	actual_undo_count = 0
	is_animating = false
	is_auto_playing = false
	is_assisted = false
	is_victory = false

	# 角色与心影初始正面绝对面向玩家
	_hero_facing = "S"
	_shadow_facing = "S"
	if is_instance_valid(hero_sprite_node) and hero_sprites.has("S"):
		hero_sprite_node.texture = hero_sprites["S"]
	if is_instance_valid(shadow_sprite_node) and shadow_sprites.has("S"):
		shadow_sprite_node.texture = shadow_sprites["S"]

	if is_instance_valid(mesh_builder):
		mesh_builder.build_scene(current_state)

	# 关卡初始：魔方与角色所在面立即精准面向玩家，杜绝背对或盲区
	_orient_camera_to_cell(current_state.hero_pos)
	if is_instance_valid(maze_pivot):
		maze_pivot.rotation = Vector3(_target_pitch, _target_yaw, 0.0)

	_snap_avatars_to_current(false)
	_update_ui(title)
	if is_instance_valid(victory_panel):
		victory_panel.visible = false
	if is_instance_valid(btn_reddit_comment):
		btn_reddit_comment.text = _tr("victory_btn_reddit")

	if _ghost_enabled:
		_rebuild_ghost_states()
	else:
		_clear_ghost_sprites()

	if is_instance_valid(web_bridge) and not is_warmup_mode:
		web_bridge.send_init_ack(current_state.canonical_hash(), current_day_id)
		_last_community_stats = web_bridge.request_daily_stats(current_day_id, optimal_cost)

	_stall_timer = 0.0
	_wallrub_hint_shown = false
	_wallrub_hint_dismissed = false
	_hide_wallrub_hint_bubble()
	_precompute_first_wallrub()
	_update_first3_premonition_rings()

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_ensure_bgm_playing(false)
	if event is InputEventKey:
		if event.pressed and not event.echo:
			# 单纯旋转魔方视角时，绝不打断自动演示
			if event.keycode == KEY_Q:
				rotate_view_step(-90.0)
				_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
				return
			if event.keycode == KEY_E:
				rotate_view_step(90.0)
				_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
				return

			# 玩家一旦按下了实质操作键（移动、重开、撤销），立即暂停自动演示并由玩家接管！
			if is_auto_playing:
				is_auto_playing = false
				if is_instance_valid(btn_auto_solve):
					btn_auto_solve.text = _tr("btn_auto_solve")
				lbl_feedback.text = _tr("feedback_auto_paused")

			if event.keycode == KEY_ESCAPE:
				_on_back_to_menu()
				return
			if event.keycode == KEY_Z:
				_on_undo_pressed()
				return
			if event.keycode == KEY_R:
				_on_restart_pressed()
				return
			if event.keycode == KEY_P:
				_on_export_postcard_pressed()
				return

			var raw_dir := Vector2i.ZERO
			match event.keycode:
				KEY_W, KEY_UP: raw_dir = Vector2i.UP
				KEY_S, KEY_DOWN: raw_dir = Vector2i.DOWN
				KEY_A, KEY_LEFT: raw_dir = Vector2i.LEFT
				KEY_D, KEY_RIGHT: raw_dir = Vector2i.RIGHT

			if raw_dir != Vector2i.ZERO:
				var key_dir: String = _map_screen_dir_to_logical(raw_dir)
				_das_raw_dir = raw_dir
				_das_dir = key_dir
				_das_held_timer = 0.0
				_arr_step_timer = 0.0
				_is_das_active = false
				_execute_move(key_dir)

		elif not event.pressed:
			var rel_raw := Vector2i.ZERO
			match event.keycode:
				KEY_W, KEY_UP: rel_raw = Vector2i.UP
				KEY_S, KEY_DOWN: rel_raw = Vector2i.DOWN
				KEY_A, KEY_LEFT: rel_raw = Vector2i.LEFT
				KEY_D, KEY_RIGHT: rel_raw = Vector2i.RIGHT
			if rel_raw != Vector2i.ZERO and rel_raw == _das_raw_dir:
				_das_raw_dir = Vector2i.ZERO
				_das_dir = ""
				_das_held_timer = 0.0
				_arr_step_timer = 0.0
				_is_das_active = false

	# Mouse Orbiting & Zoom
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_is_mouse_dragging = event.pressed
			_drag_start_pos = event.position
			if event.pressed:
				_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_cam_dist = clampf(_target_cam_dist - 0.8, 9.0, 24.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_cam_dist = clampf(_target_cam_dist + 0.8, 9.0, 24.0)

	elif event is InputEventMouseMotion and _is_mouse_dragging:
		var delta_px: Vector2 = event.relative
		_target_yaw += delta_px.x * 0.007
		_target_pitch = clampf(_target_pitch + delta_px.y * 0.007, -1.2, 1.2)
		_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0

	# 移动端纯触控分工：单指拖拽仅旋转 3D 魔方，双指捏合缩放；移动仅通过右下角 4 个方向键操作（防误触）
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_points[event.index] = event.position
			_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
			if _touch_points.size() == 2:
				var pts := _touch_points.values()
				_touch_pinch_prev_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		else:
			_touch_points.erase(event.index)
			if _touch_points.size() < 2:
				_touch_pinch_prev_dist = 0.0

	elif event is InputEventScreenDrag:
		_touch_points[event.index] = event.position
		_user_cam_interacted_time = Time.get_ticks_msec() / 1000.0
		if _touch_points.size() >= 2:
			var pts2 := _touch_points.values()
			var cur_dist := (pts2[0] as Vector2).distance_to(pts2[1] as Vector2)
			if _touch_pinch_prev_dist > 1.0:
				var pinch_delta := cur_dist - _touch_pinch_prev_dist
				_target_cam_dist = clampf(_target_cam_dist - pinch_delta * 0.025, 9.0, 24.0)
			_touch_pinch_prev_dist = cur_dist
		else:
			_target_yaw += event.relative.x * 0.0085
			_target_pitch = clampf(_target_pitch + event.relative.y * 0.0085, -1.2, 1.2)

## 获取任意拓扑格子在迷宫局部空间中的正交切向基准向量 (N / E / normal)
func _cell_local_axes(cell_id: String) -> Dictionary:
	var norm: Vector3 = mesh_builder.cell_normals.get(cell_id, Vector3.UP)
	var p0: Vector3 = mesh_builder.cell_transforms.get(cell_id, Transform3D.IDENTITY).origin

	var v_n := Vector3.ZERO
	var v_e := Vector3.ZERO

	if current_state != null and current_state.topology != null:
		var n_nbr = current_state.topology.get_neighbor(cell_id, "N")
		var s_nbr = current_state.topology.get_neighbor(cell_id, "S")
		var e_nbr = current_state.topology.get_neighbor(cell_id, "E")
		var w_nbr = current_state.topology.get_neighbor(cell_id, "W")

		if n_nbr != null and mesh_builder.cell_transforms.has(n_nbr[0]):
			var dn: Vector3 = mesh_builder.cell_transforms[n_nbr[0]].origin - p0
			dn = dn - norm * dn.dot(norm)
			if dn.length_squared() > 0.01:
				v_n = dn.normalized()
		if v_n == Vector3.ZERO and s_nbr != null and mesh_builder.cell_transforms.has(s_nbr[0]):
			var ds: Vector3 = p0 - mesh_builder.cell_transforms[s_nbr[0]].origin
			ds = ds - norm * ds.dot(norm)
			if ds.length_squared() > 0.01:
				v_n = ds.normalized()

		if e_nbr != null and mesh_builder.cell_transforms.has(e_nbr[0]):
			var de: Vector3 = mesh_builder.cell_transforms[e_nbr[0]].origin - p0
			de = de - norm * de.dot(norm)
			if de.length_squared() > 0.01:
				v_e = de.normalized()
		if v_e == Vector3.ZERO and w_nbr != null and mesh_builder.cell_transforms.has(w_nbr[0]):
			var dw: Vector3 = p0 - mesh_builder.cell_transforms[w_nbr[0]].origin
			dw = dw - norm * dw.dot(norm)
			if dw.length_squared() > 0.01:
				v_e = dw.normalized()

	# 安全兜底解析基准
	if v_n == Vector3.ZERO or v_e == Vector3.ZERO:
		if norm.z > 0.7:
			v_n = Vector3(0, 1, 0); v_e = Vector3(1, 0, 0)
		elif norm.z < -0.7:
			v_n = Vector3(0, 1, 0); v_e = Vector3(-1, 0, 0)
		elif norm.x > 0.7:
			v_n = Vector3(0, 1, 0); v_e = Vector3(0, 0, -1)
		elif norm.x < -0.7:
			v_n = Vector3(0, 1, 0); v_e = Vector3(0, 0, 1)
		elif norm.y > 0.7:
			v_n = Vector3(0, 0, -1); v_e = Vector3(1, 0, 0)
		else:
			v_n = Vector3(0, 0, 1); v_e = Vector3(1, 0, 0)

	return {"n": v_n, "e": v_e, "normal": norm}

## 将屏幕固定键位方向 (UP=(0,-1), DOWN=(0,1), LEFT=(-1,0), RIGHT=(1,0)) 映射到当前面逻辑动作 ("N"/"S"/"W"/"E")
## 确保 W/↑ 永远向屏幕上移动、S/↓ 永远向下、A/← 永远向左、D/→ 永远向右，不因魔方旋转或地形翻折而乱变方向！
func _map_screen_dir_to_logical(screen_dir: Vector2i) -> String:
	var fallback := "N"
	if screen_dir == Vector2i.DOWN: fallback = "S"
	elif screen_dir == Vector2i.LEFT: fallback = "W"
	elif screen_dir == Vector2i.RIGHT: fallback = "E"

	if current_state == null or not is_instance_valid(camera) or not is_instance_valid(maze_pivot) or not is_instance_valid(mesh_builder):
		return fallback

	var axes: Dictionary = _cell_local_axes(current_state.hero_pos)
	var v_n: Vector3 = axes["n"]
	var v_e: Vector3 = axes["e"]
	var n_local: Vector3 = axes["normal"]

	var pivot_to_cam: Basis = camera.global_transform.basis.inverse() * maze_pivot.global_transform.basis
	var cn: Vector3 = pivot_to_cam * v_n
	var ce: Vector3 = pivot_to_cam * v_e
	var cnorm: Vector3 = pivot_to_cam * n_local

	var z_bias_sign: float = -1.0 if cnorm.y >= -0.05 else 1.0
	var need_z_tie: bool = absf(cnorm.z) < 0.14

	var eff_n := Vector2(cn.x, cn.y + (z_bias_sign * cn.z * 0.28 if need_z_tie else 0.0))
	var eff_e := Vector2(ce.x, ce.y + (z_bias_sign * ce.z * 0.28 if need_z_tie else 0.0))

	if eff_n.length() > 1e-4:
		eff_n = eff_n.normalized()
	if eff_e.length() > 1e-4:
		eff_e = eff_e.normalized()

	var up_cmd: String
	var down_cmd: String
	var right_cmd: String
	var left_cmd: String

	if absf(eff_n.y) >= absf(eff_e.y):
		up_cmd = "N" if eff_n.y >= 0.0 else "S"
		down_cmd = "S" if up_cmd == "N" else "N"
		right_cmd = "E" if eff_e.x >= 0.0 else "W"
		left_cmd = "W" if right_cmd == "E" else "E"
	else:
		up_cmd = "E" if eff_e.y >= 0.0 else "W"
		down_cmd = "W" if up_cmd == "E" else "E"
		right_cmd = "N" if eff_n.x >= 0.0 else "S"
		left_cmd = "S" if right_cmd == "N" else "N"

	if screen_dir == Vector2i.UP: return up_cmd
	if screen_dir == Vector2i.DOWN: return down_cmd
	if screen_dir == Vector2i.RIGHT: return right_cmd
	if screen_dir == Vector2i.LEFT: return left_cmd
	return fallback

func _facing_from_screen_delta(delta_local: Vector3, fallback: String) -> String:
	if not is_instance_valid(camera) or not is_instance_valid(maze_pivot) or delta_local.length_squared() < 1e-4:
		return fallback
	var pivot_to_cam: Basis = camera.global_transform.basis.inverse() * maze_pivot.global_transform.basis
	var cd: Vector3 = pivot_to_cam * delta_local
	if absf(cd.x) > absf(cd.y) * 1.15 and absf(cd.x) > 0.08:
		return "E" if cd.x > 0.0 else "W"
	if absf(cd.y) > 0.08:
		return "N" if cd.y > 0.0 else "S"
	return fallback

func _execute_move(dir: String) -> void:
	_ensure_bgm_playing(false)
	if is_animating or is_victory or current_state == null:
		return

	var res: PuzzleCore.SimResult = PuzzleCore.simulate_action(current_state, dir)
	if not res.success or res.cost == 0:
		_play_sfx("click")
		WebBridge.vibrate(10)
		lbl_feedback.text = _tr("feedback_blocked")
		_play_squash_and_stretch(dir)
		return

	# 移动立即打断待机状态与重置 30s 卡关计时
	_hero_idle_timer = 0.0
	_shadow_idle_timer = 0.0
	_stall_timer = 0.0
	_hero_next_blink = 2.4
	if res.event == "hero_waited" or res.event == "shadow_waited":
		_wallrub_hint_dismissed = true
		_hide_wallrub_hint_bubble()
	if is_instance_valid(hero_sprite_node):
		hero_sprite_node.rotation = Vector3.ZERO
	if is_instance_valid(shadow_sprite_node):
		shadow_sprite_node.rotation = Vector3.ZERO

	undo_stack.append(current_state.clone())
	_facing_history.append({"hero": _hero_facing, "shadow": _shadow_facing})
	event_history.append(res.event)
	_player_move_history.append(dir)
	move_count += res.cost
	if is_warmup_mode and is_instance_valid(_warmup_banner_lbl):
		_warmup_banner_lbl.text = _fmt("warmup_banner", [mini(move_count, 3)])

	var from_st := current_state.clone()
	current_state = res.new_state.clone()
	_update_first3_premonition_rings()

	# SFX triggers & plate detection
	var hero_on_plate = current_state.plates.has(current_state.hero_pos)
	var shadow_on_plate = current_state.plates.has(current_state.shadow_pos)
	var was_hero_on_plate = from_st.plates.has(from_st.hero_pos)
	var was_shadow_on_plate = from_st.plates.has(from_st.shadow_pos)

	if res.event == "hero_waited" or res.event == "shadow_waited":
		_play_sfx("phase_wait")
		WebBridge.vibrate(14)
		lbl_feedback.text = _tr("feedback_hero_wait") if res.event == "hero_waited" else _tr("feedback_shadow_wait")
		_trigger_wall_rub_juice(res.event, from_st, dir)
	elif hero_on_plate or shadow_on_plate:
		var stepped_cid = current_state.hero_pos if hero_on_plate else current_state.shadow_pos
		var is_latched = current_state.latched_plates.has(stepped_cid)
		if is_latched:
			_play_sfx("plate_latched")
			WebBridge.vibrate([16, 20, 22])
			lbl_feedback.text = _tr("feedback_plate_latch")
		else:
			_play_sfx("plate_press")
			WebBridge.vibrate(20)
			lbl_feedback.text = _tr("feedback_plate_press")
	elif was_hero_on_plate or was_shadow_on_plate:
		var left_cid = from_st.hero_pos if was_hero_on_plate else from_st.shadow_pos
		if not from_st.latched_plates.has(left_cid):
			_play_sfx("plate_release")
			WebBridge.vibrate(12)
			lbl_feedback.text = _tr("feedback_plate_release")
	else:
		var bgm = _get_bgm()
		var mt: int = mesh_builder.current_material_type if is_instance_valid(mesh_builder) else 18
		var is_ice_tile: bool = current_state.ice.has(current_state.hero_pos)
		var is_plate_tile: bool = current_state.plates.has(current_state.hero_pos)
		var s_type: String = "metal" if is_plate_tile else (bgm.surface_sound_for_material(mt, is_ice_tile, false) if bgm else "marble")
		if bgm and bgm.has_method("play_surface_step"):
			bgm.play_surface_step(s_type)
		else:
			_play_sfx("step")
		lbl_feedback.text = _tr("feedback_default")

	_animate_character_movement(from_st, current_state, dir, 0.16)
	_update_ui()

## 模块 1.2：碰撞墙壁的柔性果冻形变 (Squash & Stretch)
func _play_squash_and_stretch(dir: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_squash_time < 0.12:
		return
	_last_squash_time = now

	_hero_idle_timer = 0.0
	_shadow_idle_timer = 0.0

	var squash_scale := Vector3.ONE
	if current_state != null and is_instance_valid(mesh_builder):
		var axes: Dictionary = _cell_local_axes(current_state.hero_pos)
		var vec := Vector3.ZERO
		match dir:
			"N": vec = axes["n"]
			"S": vec = -axes["n"]
			"E": vec = axes["e"]
			"W": vec = -axes["e"]
		var screen_f := _facing_from_screen_delta(vec, dir)
		if screen_f in ["E", "W"]:
			squash_scale = Vector3(0.95, 1.05, 1.05)
		else:
			squash_scale = Vector3(1.05, 0.95, 1.05)
	elif dir in ["E", "W"]:
		squash_scale = Vector3(0.95, 1.05, 1.05)
	else:
		squash_scale = Vector3(1.05, 0.95, 1.05)

	if hero_sprite_node and is_instance_valid(hero_sprite_node):
		var tw := create_tween()
		tw.tween_property(hero_sprite_node, "scale", squash_scale, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(hero_sprite_node, "scale", Vector3.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## 模块二：通关仪式感「生成今日心象日签」（无UI纯净等轴测 3D 拍照构图 + 严格裁剪）
func _capture_clean_maze_snapshot() -> Image:
	var ui_layer := get_node_or_null("UI") as CanvasLayer
	var was_ui_vis: bool = ui_layer.visible if ui_layer else true
	var prev_yaw: float = _target_yaw
	var prev_pitch: float = _target_pitch
	var prev_dist: float = _target_cam_dist
	var prev_rot: Vector3 = maze_pivot.rotation if is_instance_valid(maze_pivot) else Vector3.ZERO

	if ui_layer:
		ui_layer.visible = false
	# 切换至纯净黄金三面等轴测摄影角度，确保画面只见晶莹迷宫与双生云朵
	_target_yaw = -0.66
	_target_pitch = 0.54
	_target_cam_dist = clampf(prev_dist * 0.90, 11.2, 18.0)
	_cam_dist = _target_cam_dist
	if is_instance_valid(maze_pivot):
		maze_pivot.rotation = Vector3(_target_pitch, _target_yaw, 0.0)
	if is_instance_valid(camera):
		camera.position = Vector3(0.0, 0.0, _cam_dist)

	await get_tree().process_frame
	await get_tree().process_frame

	var vp := get_viewport()
	var snap: Image = vp.get_texture().get_image() if vp and vp.get_texture() else null

	# 立即恢复玩家视角与界面层
	_target_yaw = prev_yaw
	_target_pitch = prev_pitch
	_target_cam_dist = prev_dist
	_cam_dist = prev_dist
	if is_instance_valid(maze_pivot):
		maze_pivot.rotation = prev_rot
	if is_instance_valid(camera):
		camera.position = Vector3(0.0, 0.0, _cam_dist)
	if ui_layer:
		ui_layer.visible = was_ui_vis
	return snap

func _on_export_postcard_pressed() -> void:
	lbl_feedback.text = _tr("postcard_generating") if _tr("postcard_generating") != "postcard_generating" else "✦ Capturing clean 3D sanctuary postcard..."
	var snap: Image = await _capture_clean_maze_snapshot()
	var raw_title := str(current_narrative.get("title", current_day_id)).replace("《", "").replace("》", "")
	var stage_title: String = "《%s》" % raw_title if (_get_i18n() and _get_i18n().get_language() == "zh") else raw_title
	var q: Dictionary = PostcardGenerator.get_healing_quote(stage_title, move_count, optimal_cost)
	var beat_pct: int = int(_last_community_stats.get("beatPct", 88))

	if OS.has_feature("web"):
		PostcardGenerator.export_web_postcard(stage_title, move_count, optimal_cost, q["zh"], q["en"], snap, beat_pct)
		lbl_feedback.text = _tr("postcard_saved_web")
	else:
		var path: String = await PostcardGenerator.export_desktop_postcard_rich(get_tree(), stage_title, move_count, optimal_cost, q["zh"], q["en"], snap, beat_pct)
		lbl_feedback.text = _fmt("postcard_saved_desktop", [path.get_file()])

func _animate_character_movement(from_st: PuzzleCore.State, to_st: PuzzleCore.State, dir: String, duration: float) -> void:
	is_animating = true

	var h_moved: bool = (from_st.hero_pos != to_st.hero_pos)
	var s_moved: bool = (from_st.shadow_pos != to_st.shadow_pos)

	var h_start: Vector3 = mesh_builder.get_cell_global_pos(from_st.hero_pos)
	var h_end: Vector3 = mesh_builder.get_cell_global_pos(to_st.hero_pos)
	var s_start: Vector3 = mesh_builder.get_cell_global_pos(from_st.shadow_pos)
	var s_end: Vector3 = mesh_builder.get_cell_global_pos(to_st.shadow_pos)

	if h_moved:
		_hero_facing = _facing_from_screen_delta(h_end - h_start, dir)
	var s_dir: String = PuzzleCore.SHADOW_DIR_MAP.get(dir, dir)
	if s_moved:
		_shadow_facing = _facing_from_screen_delta(s_end - s_start, s_dir)

	var h_norm: Vector3 = mesh_builder.cell_normals.get(to_st.hero_pos, Vector3.UP)
	var s_norm: Vector3 = mesh_builder.cell_normals.get(to_st.shadow_pos, Vector3.UP)

	# Update facings on start of movement
	if hero_sprites.has(_hero_facing) and h_moved:
		hero_sprite_node.texture = hero_sprites[_hero_facing]
	if shadow_sprites.has(_shadow_facing) and s_moved:
		shadow_sprite_node.texture = shadow_sprites[_shadow_facing]

	var tw := create_tween()
	tw.set_parallel(true)

	tw.tween_method(func(progress: float):
		var hop: float = sin(progress * PI) * 0.18
		var stretch: float = 1.0 + sin(progress * PI) * 0.055
		var frame_idx: int = int(progress * 8.0) % 8

		if h_moved:
			hero_avatar.position = h_start.lerp(h_end, progress) + h_norm * hop
			hero_avatar.basis = mesh_builder._basis_from_normal(h_norm)
			if is_instance_valid(hero_sprite_node):
				hero_sprite_node.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0)
				hero_sprite_node.rotation.z = sin(progress * PI) * 0.075
			if hero_sprites.has("walk_%d" % frame_idx):
				hero_sprite_node.texture = hero_sprites["walk_%d" % frame_idx]
		else:
			hero_avatar.position = h_start
			hero_avatar.basis = mesh_builder._basis_from_normal(h_norm)

		if s_moved:
			shadow_avatar.position = s_start.lerp(s_end, progress) + s_norm * hop
			shadow_avatar.basis = mesh_builder._basis_from_normal(s_norm)
			if is_instance_valid(shadow_sprite_node):
				shadow_sprite_node.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0)
				shadow_sprite_node.rotation.z = -sin(progress * PI) * 0.075
			if shadow_sprites.has("walk_%d" % frame_idx):
				shadow_sprite_node.texture = shadow_sprites["walk_%d" % frame_idx]
		else:
			shadow_avatar.position = s_start
			shadow_avatar.basis = mesh_builder._basis_from_normal(s_norm)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Settle on finish
	tw.chain().tween_callback(func():
		hero_avatar.position = h_end
		shadow_avatar.position = s_end
		hero_avatar.basis = mesh_builder._basis_from_normal(h_norm)
		shadow_avatar.basis = mesh_builder._basis_from_normal(s_norm)
		if is_instance_valid(hero_sprite_node): hero_sprite_node.rotation.z = 0.0
		if is_instance_valid(shadow_sprite_node): shadow_sprite_node.rotation.z = 0.0

		# Side-by-side offset if overlapping on the same cell
		if to_st.hero_pos == to_st.shadow_pos:
			var tangent := Vector3.RIGHT if absf(h_norm.dot(Vector3.UP)) > 0.8 else Vector3.UP
			hero_avatar.position -= tangent * 0.16
			shadow_avatar.position += tangent * 0.16

		# Maintain facing direction idle texture without snapping back to "S"
		if hero_sprites.has(_hero_facing):
			hero_sprite_node.texture = hero_sprites[_hero_facing]
		if shadow_sprites.has(_shadow_facing):
			shadow_sprite_node.texture = shadow_sprites[_shadow_facing]

		# 落地压缩微回弹 + 脚步能量扩散光纹环
		var tw_settle := create_tween().set_parallel(true)
		if h_moved:
			hero_sprite_node.scale = Vector3(1.12, 0.88, 1.12)
			tw_settle.tween_property(hero_sprite_node, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK)
			_spawn_daily_step_ripple(h_end, h_norm, Color("#38bdf8"), 0.56)
		if s_moved:
			shadow_sprite_node.scale = Vector3(1.12, 0.88, 1.12)
			tw_settle.tween_property(shadow_sprite_node, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK)
			_spawn_daily_step_ripple(s_end, s_norm, Color("#a855f7"), 0.56)

		mesh_builder.update_scene_state(to_st)
		is_animating = false

		if current_state.is_victory():
			_trigger_victory()
	)

func _snap_avatars_to_current(keep_facing: bool = true) -> void:
	if current_state == null or not is_instance_valid(mesh_builder) or not is_instance_valid(hero_avatar):
		return
	var h_pos: Vector3 = mesh_builder.get_cell_global_pos(current_state.hero_pos)
	var s_pos: Vector3 = mesh_builder.get_cell_global_pos(current_state.shadow_pos)
	var h_norm: Vector3 = mesh_builder.cell_normals.get(current_state.hero_pos, Vector3.UP)
	var s_norm: Vector3 = mesh_builder.cell_normals.get(current_state.shadow_pos, Vector3.UP)

	hero_avatar.position = h_pos
	shadow_avatar.position = s_pos
	hero_avatar.basis = mesh_builder._basis_from_normal(h_norm)
	shadow_avatar.basis = mesh_builder._basis_from_normal(s_norm)

	if current_state.hero_pos == current_state.shadow_pos:
		var tangent := Vector3.RIGHT if absf(h_norm.dot(Vector3.UP)) > 0.8 else Vector3.UP
		hero_avatar.position -= tangent * 0.16
		shadow_avatar.position += tangent * 0.16

	if not keep_facing:
		_hero_facing = "S"
		_shadow_facing = "S"

	if hero_sprites.has(_hero_facing):
		hero_sprite_node.texture = hero_sprites[_hero_facing]
	if shadow_sprites.has(_shadow_facing):
		shadow_sprite_node.texture = shadow_sprites[_shadow_facing]

func _on_undo_pressed() -> void:
	if is_animating or is_auto_playing:
		return
	if undo_stack.is_empty():
		_play_sfx("click")
		lbl_feedback.text = _tr("feedback_undo_empty")
		return

	current_state = undo_stack.pop_back()
	event_history.pop_back()
	if not _player_move_history.is_empty():
		_player_move_history.pop_back()
	move_count = maxi(0, move_count - 1)
	actual_undo_count += 1

	if not _facing_history.is_empty():
		var prev_facing: Dictionary = _facing_history.pop_back()
		_hero_facing = prev_facing.get("hero", "S")
		_shadow_facing = prev_facing.get("shadow", "S")

	_play_sfx("undo")
	_snap_avatars_to_current(true)
	mesh_builder.update_scene_state(current_state)
	_update_ui()
	if is_warmup_mode and is_instance_valid(_warmup_banner_lbl):
		_warmup_banner_lbl.text = _fmt("warmup_banner", [mini(move_count, 3)])
	lbl_feedback.text = _fmt("feedback_undo_done", [undo_stack.size()])

func _on_restart_pressed() -> void:
	if is_animating:
		return
	if is_auto_playing:
		is_auto_playing = false
		btn_auto_solve.text = _tr("btn_auto_solve")

	is_assisted = false
	is_victory = false
	if is_instance_valid(victory_panel):
		victory_panel.visible = false

	current_state = initial_state.clone()
	undo_stack.clear()
	event_history.clear()
	_player_move_history.clear()
	_facing_history.clear()
	move_count = 0
	actual_undo_count = 0
	_hero_facing = "S"
	_shadow_facing = "S"

	_play_sfx("click")
	mesh_builder.update_scene_state(current_state)
	_snap_avatars_to_current(false)
	_update_ui()
	if is_warmup_mode and is_instance_valid(_warmup_banner_lbl):
		_warmup_banner_lbl.text = _fmt("warmup_banner", [0])
	lbl_feedback.text = _tr("feedback_restart")

func _orient_camera_to_cell(cell_id: String) -> void:
	# 只要玩家手动旋转过，绝对服从玩家指令，禁止任何代码强行调整机位！
	if _user_cam_interacted_time > 0.0 or _is_mouse_dragging:
		return
	if not mesh_builder.cell_normals.has(cell_id):
		return
	var norm: Vector3 = mesh_builder.cell_normals[cell_id]
	if norm.y > 0.6:
		# Top Face: High angle overview
		_target_pitch = 1.05
	elif norm.y < -0.6:
		# Bottom Face: Low angle looking up
		_target_pitch = -1.05
	else:
		# Side Faces: Golden isometric angle with slight 3D perspective depth
		_target_pitch = 0.35
		if norm.z > 0.5:
			_target_yaw = 0.0 # Front Face (+Z)
		elif norm.z < -0.5:
			_target_yaw = PI # Back Face (-Z)
		elif norm.x > 0.5:
			_target_yaw = -PI * 0.5 # Right Face (+X)
		elif norm.x < -0.5:
			_target_yaw = PI * 0.5 # Left Face (-X)

func _on_auto_solve_pressed() -> void:
	if is_auto_playing:
		is_auto_playing = false
		btn_auto_solve.text = _tr("btn_auto_solve")
		lbl_feedback.text = _tr("feedback_auto_paused")
		return

	if current_solution_path.is_empty():
		lbl_feedback.text = _tr("feedback_auto_missing")
		return

	var user_rotated := (_user_cam_interacted_time > 0.0)
	_on_restart_pressed()
	is_assisted = true
	is_auto_playing = true
	if not user_rotated:
		_user_cam_interacted_time = -999.0
		if current_state:
			_orient_camera_to_cell(current_state.hero_pos)
	btn_auto_solve.text = _tr("btn_auto_solving")
	lbl_feedback.text = _tr("feedback_auto_running")
	_run_auto_solve_showcase()

func _run_auto_solve_showcase() -> void:
	is_auto_playing = true
	# Glide to best viewing angle at start
	if current_state and _user_cam_interacted_time <= 0.0:
		_orient_camera_to_cell(current_state.hero_pos)
		await get_tree().create_timer(0.20).timeout

	for step_idx in range(current_solution_path.size()):
		if not is_auto_playing or is_victory:
			return

		var move_dir: String = str(current_solution_path[step_idx])
		var prev_hero_pos: String = current_state.hero_pos if current_state else ""
		_execute_move(move_dir)

		# Wait for move animation to finish
		while is_animating:
			await get_tree().process_frame
		await get_tree().create_timer(0.08).timeout

		# If hero crossed onto a different face/surface AND player has not manually rotated camera, smoothly glide
		var player_has_rotated: bool = (_user_cam_interacted_time > 0.0 or _is_mouse_dragging)
		if not player_has_rotated and current_state and current_state.hero_pos != prev_hero_pos:
			var prev_norm: Vector3 = mesh_builder.cell_normals.get(prev_hero_pos, Vector3.ZERO)
			var cur_norm: Vector3 = mesh_builder.cell_normals.get(current_state.hero_pos, Vector3.ZERO)
			if not prev_norm.is_equal_approx(cur_norm):
				_orient_camera_to_cell(current_state.hero_pos)
				await get_tree().create_timer(0.18).timeout

	is_auto_playing = false
	btn_auto_solve.text = _tr("btn_auto_solve")
	lbl_feedback.text = _tr("feedback_auto_done")

func _update_ui(custom_title: String = "") -> void:
	if not is_instance_valid(lbl_title) or not is_instance_valid(lbl_stats):
		return
	if not custom_title.is_empty():
		lbl_title.text = custom_title
	elif current_state:
		var vp_t := get_viewport()
		var portrait_t: bool = (vp_t != null and vp_t.size.y > vp_t.size.x)
		if is_warmup_mode:
			lbl_title.text = "✦ Quick Warm-Up ✦" if portrait_t else ("✦ %s ✦" % _tr("warmup_title"))
		else:
			var raw_t := str(current_narrative.get("title", "")).replace("《", "").replace("》", "")
			if portrait_t and not raw_t.is_empty():
				lbl_title.text = "✦ %s ✦" % raw_t
			else:
				lbl_title.text = "✦ %s · %s · %s ✦" % [_tr("daily_maze_title"), current_day_id, raw_t]

	lbl_stats.text = _fmt("moves_par", [move_count, optimal_cost, actual_undo_count])

func _trigger_victory() -> void:
	is_victory = true
	is_auto_playing = false
	btn_auto_solve.text = _tr("btn_auto_solve")

	# Avatars celebrate with joy hop!
	var tw_vic := create_tween().set_parallel(true)
	if hero_sprite_node and is_instance_valid(hero_sprite_node):
		tw_vic.tween_property(hero_sprite_node, "scale", Vector3(1.15, 1.15, 1.15), 0.25).set_trans(Tween.TRANS_BACK)
	if shadow_sprite_node and is_instance_valid(shadow_sprite_node):
		tw_vic.tween_property(shadow_sprite_node, "scale", Vector3(1.15, 1.15, 1.15), 0.25).set_trans(Tween.TRANS_BACK)

	_play_sfx("victory")
	WebBridge.vibrate([18, 30, 28])
	_clear_guide_rings()
	_hide_wallrub_hint_bubble()
	if current_state and is_instance_valid(mesh_builder):
		var hn: Vector3 = mesh_builder.cell_normals.get(current_state.hero_pos, Vector3.UP)
		var sn: Vector3 = mesh_builder.cell_normals.get(current_state.shadow_pos, Vector3.UP)
		_spawn_daily_step_ripple(mesh_builder.get_cell_global_pos(current_state.hero_pos), hn, Color("#fde047"), 1.4)
		_spawn_daily_step_ripple(mesh_builder.get_cell_global_pos(current_state.shadow_pos), sn, Color("#f472b6"), 1.4)

	# 红线3：热身关通关零弹窗、绝不上报 Redis，0.8 秒轻提示后丝滑进入今日正题魔方！
	if is_warmup_mode:
		_mark_warmup_seen()
		if is_instance_valid(_warmup_banner_lbl):
			_warmup_banner_lbl.text = _tr("warmup_synced")
		if is_instance_valid(_warmup_toast) and is_instance_valid(_warmup_toast_lbl):
			_warmup_toast_lbl.text = _tr("warmup_synced")
			_warmup_toast.visible = true
		await get_tree().create_timer(0.8).timeout
		if not is_warmup_mode:
			return
		var tgt_day := _resolved_today_id if not _resolved_today_id.is_empty() else _resolve_target_day_id("")
		is_archive_practice = false
		load_daily_level(tgt_day)
		return

	var is_gold = (move_count <= optimal_cost)
	var rating_text = _fmt("victory_rating_gold", [move_count, optimal_cost]) if is_gold else _fmt("victory_rating_silver", [move_count, optimal_cost])

	if is_instance_valid(btn_reddit_comment):
		btn_reddit_comment.disabled = false
		btn_reddit_comment.text = _tr("victory_btn_reddit").replace("✦ ", "")

	# 档案试玩练习模式：仅本地结算展示并允许继续挑关，不污染每日排行榜或覆盖今日连胜
	if is_archive_practice:
		if not _active_ugc_shelf_id.is_empty() and is_instance_valid(web_bridge):
			web_bridge.report_ugc_attempt(_active_ugc_shelf_id, true)
		var prac_header := _tr("victory_assisted_badge") if is_assisted else _tr("victory_practice_subtitle")
		lbl_victory_details.text = prac_header + "\n" + rating_text + " · Undos: %d" % actual_undo_count
		if is_instance_valid(_beat_pct_lbl):
			_beat_pct_lbl.text = prac_header
		if is_instance_valid(_community_summary_lbl):
			_community_summary_lbl.text = "Day Seed: %s · Today's Live Rank Untouched" % current_day_id
		if is_instance_valid(btn_reddit_comment):
			btn_reddit_comment.visible = false
		victory_panel.visible = true
		return

	if is_instance_valid(btn_reddit_comment):
		btn_reddit_comment.visible = true

	var share_txt := generate_wordle_share()
	if not is_assisted:
		completed_days[current_day_id] = {
			"moves": move_count,
			"optimal": optimal_cost,
			"undos": actual_undo_count
		}
		_save_progress()

	# 向 Devvit Interactive Post 同步社区分布与结算面板（Auto Solve 辅助演示局 is_assisted=true 绝不写榜或覆盖 Ghost/金杯/连胜）
	var ghost_seq: Array = [] if is_assisted else (_player_move_history.duplicate() if not _player_move_history.is_empty() else current_solution_path.duplicate())
	if is_instance_valid(web_bridge):
		_last_community_stats = web_bridge.submit_victory_stats(
			current_day_id,
			current_state.canonical_hash() if current_state else "",
			move_count,
			optimal_cost,
			actual_undo_count,
			share_txt,
			ghost_seq,
			is_assisted
		)
		_render_community_stats_ui(_last_community_stats)

	if is_assisted:
		if is_instance_valid(_ach_badge_lbl):
			_ach_badge_lbl.text = _tr("victory_assisted_flair_hint")
		lbl_victory_details.text = _tr("victory_assisted_badge") + "\n" + rating_text + " · Undos: %d" % actual_undo_count
	else:
		_evaluate_achievements()
		lbl_victory_details.text = _tr("victory_subtitle") + "\n" + rating_text + " · Undos: %d" % actual_undo_count
	victory_panel.visible = true

func _on_share_pressed() -> void:
	var share_text := generate_wordle_share()
	DisplayServer.clipboard_set(share_text)
	lbl_feedback.text = _tr("share_copied")

func generate_wordle_share() -> String:
	var topo_str := current_state.topology.name.replace("_", " ") if (current_state and current_state.topology) else "Cube"
	var day_lbl := current_state.level_id if current_state else current_day_id
	var badge := "◇ Assisted Clear" if is_assisted else ("★ Gold" if move_count <= optimal_cost else "☆ Clear")
	var grid := ""
	var shown_steps := mini(event_history.size(), 18)
	for i in range(shown_steps):
		var ev: String = event_history[i]
		if ev == "hero_waited":
			grid += "🟦"
		elif ev == "shadow_waited":
			grid += "🟪"
		else:
			grid += "🟩"
		if (i + 1) % 6 == 0 and i + 1 < shown_steps:
			grid += "\n"
	return "Inner Self · %s (%s)\n%d/%d Moves · %s\n%s" % [day_lbl, topo_str, move_count, optimal_cost, badge, grid.strip_edges()]

# =========================================================================
# 社区直方图、一键回复 Reddit 评论、历史回放幽灵、UGC 分享码与 15s 新手引导
# =========================================================================

func _render_community_stats_ui(stats: Dictionary) -> void:
	var total_players: int = maxi(0, int(stats.get("totalPlayers", 0)))
	var raw_beat = stats.get("beatPct", 84)
	var beat_pct: int = clampi(int(raw_beat) if typeof(raw_beat) in [TYPE_INT, TYPE_FLOAT] else 84, 1, 100)
	var raw_avg = float(stats.get("avgMoves", 0.0))
	var valid_avg: bool = (total_players > 0 and not is_nan(raw_avg) and not is_inf(raw_avg) and raw_avg > 0.0)
	var cutoff: int = maxi(1, int(stats.get("top10Cutoff", optimal_cost)))
	var streak: int = maxi(1, int(stats.get("streak", 1)))

	if is_instance_valid(_beat_pct_lbl):
		if total_players <= 0:
			_beat_pct_lbl.text = _tr("victory_first_pioneer")
		else:
			_beat_pct_lbl.text = _fmt("victory_beat_line", [beat_pct])
	if is_instance_valid(_community_summary_lbl):
		if not valid_avg:
			_community_summary_lbl.text = _fmt("victory_community_stats_empty", [cutoff])
		else:
			_community_summary_lbl.text = _fmt("victory_community_stats", [raw_avg, cutoff, streak])

	if is_instance_valid(victory_panel):
		var hist_title := victory_panel.find_child("HistTitle", true, false) as Label
		if hist_title:
			hist_title.text = _tr("victory_hist_title")

	if not is_instance_valid(_histogram_box):
		return
	for c in _histogram_box.get_children():
		c.queue_free()

	var buckets: Array = stats.get("histogram", [])
	var max_cnt: int = 1
	for b in buckets:
		max_cnt = maxi(max_cnt, int(b.get("count", 1)))

	for b in buckets:
		var cnt: int = int(b.get("count", 0))
		var is_pl: bool = bool(b.get("is_player", false))
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.custom_minimum_size = Vector2(40, 56)
		col.add_theme_constant_override("separation", 2)

		var bar_h: float = maxf(6.0, 34.0 * float(cnt) / float(max_cnt))
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(26, bar_h)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.color = Color("#fbbf24") if is_pl else Color("#38bdf8", 0.55)
		col.add_child(bar)

		var lbl := Label.new()
		lbl.text = str(b.get("label", "")) + (" ★" if is_pl else "")
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color("#fde047") if is_pl else Color("#94a3b8"))
		col.add_child(lbl)

		_histogram_box.add_child(col)

func _on_post_reddit_comment_pressed() -> void:
	if not is_instance_valid(web_bridge):
		return
	if is_instance_valid(btn_reddit_comment):
		btn_reddit_comment.disabled = true
		btn_reddit_comment.text = "Posting..."
	var raw_beat = _last_community_stats.get("beatPct", 84)
	var beat_pct: int = clampi(int(raw_beat) if typeof(raw_beat) in [TYPE_INT, TYPE_FLOAT] else 84, 1, 100)
	web_bridge.post_result_to_comments(current_day_id, generate_wordle_share(), move_count, optimal_cost, beat_pct)

func _get_active_ghost_info() -> Dictionary:
	if not is_warmup_mode and not is_archive_practice and not _host_daily_ghost.is_empty():
		var g_day := str(_host_daily_ghost.get("dayId", current_day_id))
		var g_path: Array = _host_daily_ghost.get("path", [])
		var raw_gu := str(_host_daily_ghost.get("username", "")).strip_edges()
		var low_gu := raw_gu.to_lower()
		var valid_gu := (not raw_gu.is_empty()) and not (low_gu in ["undefined", "null", "anon", "redditexplorer", "<null>"])
		if g_day == current_day_id and not g_path.is_empty():
			return {
				"path": g_path,
				"username": raw_gu if valid_gu else "RedditExplorer",
				"has_named_user": valid_gu,
				"moves": maxi(1, int(_host_daily_ghost.get("moves", g_path.size()))),
				"is_community": true
			}
	return {
		"path": current_solution_path,
		"username": "",
		"has_named_user": false,
		"moves": current_solution_path.size(),
		"is_community": false
	}

func _on_ghost_toggle_pressed() -> void:
	_ghost_enabled = not _ghost_enabled
	if is_instance_valid(btn_ghost_toggle):
		btn_ghost_toggle.text = (_tr("btn_ghost_hide") if _ghost_enabled else _tr("btn_ghost_show")).replace("◇ ", "")
	if _ghost_enabled:
		_rebuild_ghost_states()
		var g_info := _get_active_ghost_info()
		if bool(g_info.get("is_community", false)) and bool(g_info.get("has_named_user", false)):
			lbl_feedback.text = _fmt("ghost_replaying_fmt", [str(g_info["username"]), int(g_info["moves"])])
		elif is_instance_valid(web_bridge) and web_bridge.devvit_active:
			lbl_feedback.text = _tr("ghost_none_toast")
		else:
			lbl_feedback.text = _tr("ghost_active_toast")
	else:
		_clear_ghost_sprites()

func _clear_ghost_sprites() -> void:
	if is_instance_valid(_ghost_hero_sprite):
		_ghost_hero_sprite.queue_free()
	if is_instance_valid(_ghost_shadow_sprite):
		_ghost_shadow_sprite.queue_free()
	_ghost_hero_sprite = null
	_ghost_shadow_sprite = null

func _rebuild_ghost_states() -> void:
	_clear_ghost_sprites()
	_ghost_states.clear()
	_ghost_step_idx = 0
	_ghost_timer = 0.0
	var g_info := _get_active_ghost_info()
	var replay_path: Array = g_info.get("path", [])
	if initial_state == null or replay_path.is_empty():
		return

	var sim := initial_state.clone()
	_ghost_states.append({"hero": sim.hero_pos, "shadow": sim.shadow_pos})
	for d in replay_path:
		var res: PuzzleCore.SimResult = PuzzleCore.simulate_action(sim, str(d))
		if res and res.new_state:
			sim = res.new_state
		_ghost_states.append({"hero": sim.hero_pos, "shadow": sim.shadow_pos})

	if not is_instance_valid(maze_pivot):
		return
	_ghost_hero_sprite = Sprite3D.new()
	_ghost_hero_sprite.texture = hero_sprites.get("S")
	_ghost_hero_sprite.pixel_size = 0.0029
	_ghost_hero_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ghost_hero_sprite.modulate = Color(0.45, 0.90, 1.0, 0.45)
	_ghost_hero_sprite.render_priority = 22
	maze_pivot.add_child(_ghost_hero_sprite)

	_ghost_shadow_sprite = Sprite3D.new()
	_ghost_shadow_sprite.texture = shadow_sprites.get("S")
	_ghost_shadow_sprite.pixel_size = 0.0029
	_ghost_shadow_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ghost_shadow_sprite.modulate = Color(0.86, 0.56, 1.0, 0.45)
	_ghost_shadow_sprite.render_priority = 22
	maze_pivot.add_child(_ghost_shadow_sprite)
	_apply_ghost_frame()

func _update_ghost_preview(delta: float) -> void:
	if _ghost_states.is_empty() or not is_instance_valid(_ghost_hero_sprite):
		return
	_ghost_timer += delta
	if _ghost_timer >= 0.52:
		_ghost_timer = 0.0
		_ghost_step_idx = (_ghost_step_idx + 1) % _ghost_states.size()
		_apply_ghost_frame()

func _apply_ghost_frame() -> void:
	if _ghost_states.is_empty() or not is_instance_valid(mesh_builder):
		return
	var entry: Dictionary = _ghost_states[_ghost_step_idx]
	var hp := str(entry["hero"])
	var sp := str(entry["shadow"])
	var h_norm: Vector3 = mesh_builder.cell_normals.get(hp, Vector3.UP)
	var s_norm: Vector3 = mesh_builder.cell_normals.get(sp, Vector3.UP)
	if is_instance_valid(_ghost_hero_sprite):
		_ghost_hero_sprite.position = mesh_builder.get_cell_global_pos(hp) + h_norm * 0.48
	if is_instance_valid(_ghost_shadow_sprite):
		_ghost_shadow_sprite.position = mesh_builder.get_cell_global_pos(sp) + s_norm * 0.48

func _build_ugc_modal() -> void:
	ugc_backdrop = ColorRect.new()
	ugc_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	ugc_backdrop.color = Color(0, 0, 0, 0.72)
	ugc_backdrop.visible = false
	ugc_backdrop.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_toggle_ugc_modal()
	)
	$UI.add_child(ugc_backdrop)

	ugc_modal = PanelContainer.new()
	ugc_modal.set_anchors_preset(Control.PRESET_CENTER)
	ugc_modal.custom_minimum_size = Vector2(540, 340)
	ugc_modal.offset_left = -270.0
	ugc_modal.offset_top = -170.0
	ugc_modal.offset_right = 270.0
	ugc_modal.offset_bottom = 170.0
	ugc_modal.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.18, 0.98)
	st.border_color = Color(0.65, 0.45, 0.98, 0.85)
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(18)
	ugc_modal.add_theme_stylebox_override("panel", st)

	var ugc_outer := VBoxContainer.new()
	ugc_outer.add_theme_constant_override("separation", 10)
	ugc_modal.add_child(ugc_outer)

	var hdr := HBoxContainer.new()
	var t_lbl := Label.new()
	t_lbl.name = "UgcTitle"
	t_lbl.text = _tr("ugc_title")
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.clip_text = true
	t_lbl.add_theme_font_size_override("font_size", 16)
	t_lbl.add_theme_color_override("font_color", Color("#e9d5ff"))
	hdr.add_child(t_lbl)
	var x_btn := Button.new()
	x_btn.text = " ✕ "
	x_btn.pressed.connect(_toggle_ugc_modal)
	hdr.add_child(x_btn)
	ugc_outer.add_child(hdr)

	_ugc_scroll = ScrollContainer.new()
	_ugc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ugc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ugc_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ugc_outer.add_child(_ugc_scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	_ugc_scroll.add_child(vb)

	var d_lbl := Label.new()
	d_lbl.text = _tr("ugc_desc")
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	vb.add_child(d_lbl)

	var exp_row := HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 8)
	ugc_export_edit = LineEdit.new()
	ugc_export_edit.editable = false
	ugc_export_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_row.add_child(ugc_export_edit)
	var copy_btn := Button.new()
	copy_btn.text = _tr("ugc_copy_code")
	copy_btn.pressed.connect(func():
		if ugc_export_edit:
			DisplayServer.clipboard_set(ugc_export_edit.text)
			if ugc_status_lbl: ugc_status_lbl.text = _tr("ugc_copied_code")
			if is_instance_valid(web_bridge):
				var topo_n := initial_state.topology.name if (initial_state and initial_state.topology) else "Cube"
				web_bridge.broadcast_ugc_code(ugc_export_edit.text, current_day_id, optimal_cost, topo_n, false)
			_increment_ugc_count()
	)
	exp_row.add_child(copy_btn)
	vb.add_child(exp_row)

	_btn_ugc_publish = Button.new()
	_btn_ugc_publish.name = "BtnUgcPublishShelf"
	_btn_ugc_publish.text = _tr("ugc_publish_shelf")
	_btn_ugc_publish.custom_minimum_size = Vector2(0, 36)
	var st_pub := StyleBoxFlat.new()
	st_pub.bg_color = Color(0.24, 0.16, 0.44, 0.94)
	st_pub.border_color = Color("#c084fc")
	st_pub.set_border_width_all(1)
	st_pub.set_corner_radius_all(8)
	_btn_ugc_publish.add_theme_stylebox_override("normal", st_pub)
	_btn_ugc_publish.add_theme_stylebox_override("hover", st_pub)
	_btn_ugc_publish.pressed.connect(func():
		if initial_state and ugc_export_edit:
			var code := ugc_export_edit.text.strip_edges()
			if code.is_empty():
				code = _encode_ugc_code(initial_state)
				ugc_export_edit.text = code
			var bfs_ok := _verify_ugc_solvable(initial_state, 8000)
			if bfs_ok.is_empty() and not initial_state.is_victory():
				if ugc_status_lbl: ugc_status_lbl.text = _tr("ugc_unsolvable")
				return
			var topo_n := initial_state.topology.name if initial_state.topology else "Cube"
			if is_instance_valid(web_bridge):
				web_bridge.broadcast_ugc_code(code, current_day_id, bfs_ok.size(), topo_n, true)
			_increment_ugc_count()
			if ugc_status_lbl:
				ugc_status_lbl.text = _tr("ugc_published_ok")
	)
	vb.add_child(_btn_ugc_publish)

	var in_lbl := Label.new()
	in_lbl.text = _tr("ugc_input_hint")
	in_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	in_lbl.add_theme_font_size_override("font_size", 12)
	in_lbl.add_theme_color_override("font_color", Color("#93c5fd"))
	vb.add_child(in_lbl)

	var imp_row := HBoxContainer.new()
	imp_row.add_theme_constant_override("separation", 8)
	ugc_import_edit = LineEdit.new()
	ugc_import_edit.placeholder_text = "INNERSELF-V1-..."
	ugc_import_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_row.add_child(ugc_import_edit)
	var load_btn := Button.new()
	load_btn.text = _tr("ugc_load_btn")
	load_btn.pressed.connect(func():
		if ugc_import_edit:
			_import_ugc_code(ugc_import_edit.text.strip_edges())
	)
	imp_row.add_child(load_btn)
	vb.add_child(imp_row)

	ugc_status_lbl = Label.new()
	ugc_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ugc_status_lbl.add_theme_font_size_override("font_size", 12)
	ugc_status_lbl.add_theme_color_override("font_color", Color("#4ade80"))
	vb.add_child(ugc_status_lbl)

	$UI.add_child(ugc_modal)

func _toggle_ugc_modal() -> void:
	if not is_instance_valid(ugc_modal):
		return
	var show_it := not ugc_modal.visible
	if show_it and initial_state and is_instance_valid(ugc_export_edit):
		ugc_export_edit.text = _encode_ugc_code(initial_state)
		if is_instance_valid(ugc_status_lbl):
			ugc_status_lbl.text = ""
	ugc_backdrop.visible = show_it
	ugc_modal.visible = show_it

func _encode_ugc_code(st: PuzzleCore.State) -> String:
	var payload := {
		"v": 1,
		"d": current_day_id,
		"t": st.topology.name if st.topology else "Cube_5x5",
		"h": st.hero_pos,
		"s": st.shadow_pos,
		"hg": st.hero_goal,
		"sg": st.shadow_goal,
		"w": st.walls.keys(),
		"p": optimal_cost
	}
	if not st.doors.is_empty():
		payload["dr"] = st.doors.keys()
	if not st.plates.is_empty():
		payload["pl"] = st.plates
	if not st.latched_plates.is_empty():
		payload["lp"] = st.latched_plates.keys()
	if not st.boxes.is_empty():
		payload["bx"] = st.boxes.keys()
	var b64 := Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer())
	b64 = b64.replace("+", "-").replace("/", "_").rstrip("=")
	return "INNERSELF-V1-" + b64

func _import_ugc_code(raw_code: String) -> bool:
	if not raw_code.begins_with("INNERSELF-V1-"):
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_invalid")
		return false
	var raw_b64 := raw_code.substr("INNERSELF-V1-".length()).strip_edges()
	if raw_b64.length() < 8 or (raw_b64.length() % 4) == 1:
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_invalid")
		return false
	var b64 := raw_b64.replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var raw_bytes := Marshalls.base64_to_raw(b64)
	if raw_bytes.is_empty():
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_invalid")
		return false
	var utf8 := raw_bytes.get_string_from_utf8()
	if not utf8.begins_with("{"):
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_invalid")
		return false
	var data = JSON.parse_string(utf8)
	if not (data is Dictionary) or not data.has("t"):
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_invalid")
		return false

	var topo := PuzzleCore.create_topology_by_type(str(data.get("t", "Cube_5x5")))
	var st := PuzzleCore.State.new(str(data.get("d", "UGC")), topo)
	st.hero_pos = str(data.get("h", "f0_1_1"))
	st.shadow_pos = str(data.get("s", "f0_3_1"))
	st.hero_goal = str(data.get("hg", "f0_1_3"))
	st.shadow_goal = str(data.get("sg", "f0_1_4"))
	for wk in data.get("w", []):
		st.walls[str(wk)] = true
	for drk in data.get("dr", []):
		st.doors[str(drk)] = false
	var pl_d = data.get("pl", {})
	if pl_d is Dictionary:
		for pk in pl_d.keys():
			st.plates[str(pk)] = str(pl_d[pk])
	for lpk in data.get("lp", []):
		st.latched_plates[str(lpk)] = true
	for bxk in data.get("bx", []):
		st.boxes[str(bxk)] = true
	PuzzleCore.update_mechanics(st)

	var bfs_path := _verify_ugc_solvable(st, 8000)
	if bfs_path.is_empty() and not st.is_victory():
		if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_unsolvable")
		return false

	is_warmup_mode = false
	is_archive_practice = true
	if is_instance_valid(_warmup_banner):
		_warmup_banner.visible = false
	current_solution_path = bfs_path
	optimal_cost = bfs_path.size()
	set_level_state(st, "UGC Challenge · Par %d" % optimal_cost)
	_increment_ugc_count()
	if is_instance_valid(ugc_status_lbl): ugc_status_lbl.text = _tr("ugc_loaded_ok")
	if is_instance_valid(lbl_feedback): lbl_feedback.text = _tr("ugc_loaded_ok")
	if is_instance_valid(ugc_modal) and ugc_modal.visible:
		_toggle_ugc_modal()
	return true

func _ugc_state_key(st: PuzzleCore.State) -> String:
	var bk := st.boxes.keys()
	bk.sort()
	var dk: Array[String] = []
	for k in st.doors.keys():
		dk.append("%s:%d" % [k, 1 if st.doors[k] else 0])
	dk.sort()
	return "%s|%s|%s|%s" % [st.hero_pos, st.shadow_pos, ",".join(bk), ",".join(dk)]

func _verify_ugc_solvable(start_st: PuzzleCore.State, max_nodes: int = 12000) -> Array:
	if start_st.is_victory():
		return []
	var visited := {_ugc_state_key(start_st): true}
	var queue: Array = [{"st": start_st, "path": []}]
	var q_idx := 0
	var dirs := ["N", "S", "E", "W"]
	while q_idx < queue.size() and visited.size() < max_nodes:
		var node: Dictionary = queue[q_idx]
		q_idx += 1
		var cur: PuzzleCore.State = node["st"]
		var p: Array = node["path"]
		if p.size() >= 60:
			continue
		for d in dirs:
			var res: PuzzleCore.SimResult = PuzzleCore.simulate_action(cur, d)
			if res == null or res.new_state == null:
				continue
			var nxt: PuzzleCore.State = res.new_state
			var h: String = _ugc_state_key(nxt)
			if not visited.has(h):
				visited[h] = true
				var np: Array = p.duplicate()
				np.append(d)
				if nxt.is_victory():
					return np
				queue.append({"st": nxt, "path": np})
	return []

func _maybe_show_onboarding() -> void:
	# 比赛精简版已用 3 步交互热身替代文本覆盖弹窗
	return

# =========================================================================
# 移动端手势隔离、自适应竖屏、前 3 步预兆、30s 微光气泡、脚步波纹与 Flair 成就
# =========================================================================

func _fire_daily_touch_swipe(delta_v: Vector2) -> void:
	if is_animating or is_victory or current_state == null:
		return
	if is_auto_playing:
		is_auto_playing = false
		if is_instance_valid(btn_auto_solve):
			btn_auto_solve.text = _tr("btn_auto_solve")
	var raw_dir := Vector2i.ZERO
	if absf(delta_v.x) > absf(delta_v.y):
		raw_dir = Vector2i.RIGHT if delta_v.x > 0.0 else Vector2i.LEFT
	else:
		raw_dir = Vector2i.DOWN if delta_v.y > 0.0 else Vector2i.UP
	if raw_dir != Vector2i.ZERO:
		_execute_move(_map_screen_dir_to_logical(raw_dir))

func _apply_modal_box(modal: Control, mw: float, mh: float) -> void:
	if not is_instance_valid(modal):
		return
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.custom_minimum_size = Vector2(mw, mh)
	modal.offset_left = -mw * 0.5
	modal.offset_right = mw * 0.5
	modal.offset_top = -mh * 0.5
	modal.offset_bottom = mh * 0.5

func _update_responsive_mobile_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var win_sz: Vector2 = Vector2(vp.size)
	var is_portrait: bool = (win_sz.x > 0.0 and win_sz.y > win_sz.x)
	# 竖屏手机端将逻辑宽度稳在 ~540px，确保文字清晰、按钮可触控且弹窗完整居中
	var target_cs: float = clampf(1280.0 / 540.0, 2.05, 2.45) if is_portrait else 1.0
	if absf(vp.content_scale_factor - target_cs) > 0.02:
		vp.content_scale_factor = target_cs

	var v_sz: Vector2 = vp.get_visible_rect().size
	var top_bar := get_node_or_null("UI/TopBar") as Control
	var bot_bar := get_node_or_null("UI/BottomBar") as Control
	var dpad := get_node_or_null("UI/DPad") as Control
	var right_col := get_node_or_null("UI/RightColumn") as Control

	if is_instance_valid(btn_refresh_day):
		btn_refresh_day.visible = not is_portrait
	if is_instance_valid(btn_prev_day):
		btn_prev_day.text = "◀" if is_portrait else _tr("btn_prev_day")
	if is_instance_valid(btn_next_day):
		btn_next_day.text = "▶" if is_portrait else _tr("btn_next_day")
	if is_instance_valid(btn_roadmap):
		btn_roadmap.visible = true
	if is_instance_valid(lbl_feedback):
		lbl_feedback.visible = not is_portrait
	if is_instance_valid(lbl_title):
		lbl_title.clip_text = true
		lbl_title.custom_minimum_size.x = 40.0
		lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_portrait else HORIZONTAL_ALIGNMENT_CENTER
		lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl_title.add_theme_font_size_override("font_size", 12 if is_portrait else 16)
	if is_instance_valid(btn_story_pill):
		btn_story_pill.clip_text = is_portrait
		btn_story_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait else Control.SIZE_SHRINK_CENTER
	if is_instance_valid(lbl_stats):
		lbl_stats.clip_text = false

	# BottomBar 全采用子集字体安全 ASCII/UI 词条，避免竖屏出现旋转符号(U+27F2/U+27F3)缺字豆腐块
	if is_instance_valid(btn_undo):
		btn_undo.text = "Undo" if is_portrait else _tr("btn_undo")
	if is_instance_valid(btn_restart):
		btn_restart.text = "Reset" if is_portrait else _tr("btn_restart")
	if is_instance_valid(btn_rot_l):
		btn_rot_l.text = "Rot L" if is_portrait else _tr("btn_rot_l")
	if is_instance_valid(btn_rot_r):
		btn_rot_r.text = "Rot R" if is_portrait else _tr("btn_rot_r")

	if top_bar:
		top_bar.offset_top = 6.0
		top_bar.offset_bottom = 92.0 if is_portrait else 88.0
		top_bar.offset_left = 6.0 if is_portrait else 16.0
		top_bar.offset_right = -6.0 if is_portrait else -16.0
	if bot_bar:
		bot_bar.offset_left = 6.0 if is_portrait else 16.0
		bot_bar.offset_right = -202.0 if is_portrait else -176.0
		bot_bar.offset_top = -56.0 if is_portrait else -54.0
		bot_bar.offset_bottom = -10.0 if is_portrait else -12.0
		var bot_hbox := bot_bar.get_node_or_null("HBox") as HBoxContainer
		if bot_hbox:
			bot_hbox.add_theme_constant_override("separation", 4 if is_portrait else 10)
	for b_ctrl in [btn_undo, btn_restart, btn_rot_l, btn_rot_r]:
		if is_instance_valid(b_ctrl):
			b_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait else Control.SIZE_SHRINK_CENTER
			b_ctrl.add_theme_font_size_override("font_size", 11 if is_portrait else 13)
	if dpad:
		if is_portrait:
			dpad.scale = Vector2(1.40, 1.40)
			dpad.offset_left = -196.0
			dpad.offset_top = -194.0
			dpad.offset_right = -14.0
			dpad.offset_bottom = -12.0
		else:
			dpad.scale = Vector2.ONE
			dpad.offset_left = -160.0
			dpad.offset_top = -176.0
			dpad.offset_right = -22.0
			dpad.offset_bottom = -38.0
	if is_instance_valid(camera):
		camera.fov = 50.0 if is_portrait else 42.0

	if is_instance_valid(_warmup_banner):
		var wb_half := minf(290.0, v_sz.x * 0.47)
		_warmup_banner.offset_left = -wb_half
		_warmup_banner.offset_right = wb_half
		_warmup_banner.offset_top = 96.0 if is_portrait else 96.0
		_warmup_banner.offset_bottom = 138.0 if is_portrait else 136.0
	if is_instance_valid(_warmup_toast):
		var wt_half := minf(210.0, v_sz.x * 0.45)
		_warmup_toast.offset_left = -wt_half
		_warmup_toast.offset_right = wt_half
	if is_instance_valid(_hint_bubble_panel):
		var hb_half := minf(264.0, v_sz.x * 0.46)
		_hint_bubble_panel.offset_left = -hb_half
		_hint_bubble_panel.offset_right = hb_half
		# 竖屏把壁障低语提示框抬高到 D-Pad (-194px) 上方，避免遮挡方向键
		_hint_bubble_panel.offset_top = -258.0 if is_portrait else -126.0
		_hint_bubble_panel.offset_bottom = -202.0 if is_portrait else -68.0

	var mw := minf(620.0, v_sz.x * 0.92)
	var mh := minf(480.0, v_sz.y * 0.78)
	_apply_modal_box(story_modal, mw, mh)
	_apply_modal_box(roadmap_modal, mw, mh)
	_apply_modal_box(settings_modal, minf(520.0, v_sz.x * 0.92), minf(460.0, v_sz.y * 0.80))
	_apply_modal_box(ugc_modal, minf(560.0, v_sz.x * 0.92), minf(400.0, v_sz.y * 0.78))
	_apply_modal_box(victory_panel, minf(540.0, v_sz.x * 0.94), minf(600.0, v_sz.y * 0.88))
	var vic_vbox := victory_panel.find_child("VBox", true, false) as VBoxContainer if is_instance_valid(victory_panel) else null
	if vic_vbox:
		vic_vbox.add_theme_constant_override("separation", 6 if is_portrait else 8)

	if is_instance_valid(_story_scroll):
		_story_scroll.custom_minimum_size = Vector2(maxf(200.0, mw - 48.0), maxf(160.0, mh - 110.0))
	if is_instance_valid(_roadmap_scroll):
		_roadmap_scroll.custom_minimum_size = Vector2(maxf(200.0, mw - 48.0), maxf(160.0, mh - 90.0))
	if is_instance_valid(_settings_scroll):
		_settings_scroll.custom_minimum_size = Vector2(maxf(200.0, minf(520.0, v_sz.x * 0.92) - 48.0), maxf(160.0, minf(460.0, v_sz.y * 0.80) - 86.0))
	if is_instance_valid(_ugc_scroll):
		_ugc_scroll.custom_minimum_size = Vector2(maxf(200.0, minf(560.0, v_sz.x * 0.92) - 48.0), maxf(140.0, minf(400.0, v_sz.y * 0.78) - 86.0))

	if right_col:
		if is_portrait:
			right_col.offset_top = 144.0 if is_warmup_mode else 100.0
			right_col.offset_left = -158.0
			right_col.offset_right = -8.0
		else:
			right_col.offset_top = 96.0
			right_col.offset_left = -240.0
			right_col.offset_right = -16.0
	if current_state != null:
		_update_ui()
		_update_story_guide_ui()

func _trigger_wall_rub_juice(ev: String, from_st: PuzzleCore.State, move_dir: String) -> void:
	if not is_instance_valid(mesh_builder) or from_st == null:
		return
	var is_hero := (ev == "hero_waited")
	var cell_id := from_st.hero_pos if is_hero else from_st.shadow_pos
	var avatar_node := hero_sprite_node if is_hero else shadow_sprite_node
	var actor_dir := move_dir if is_hero else str(PuzzleCore.SHADOW_DIR_MAP.get(move_dir, move_dir))
	var tint := Color("#38bdf8") if is_hero else Color("#c084fc")

	var axes: Dictionary = _cell_local_axes(cell_id)
	var wall_vec := Vector3.ZERO
	match actor_dir:
		"N": wall_vec = axes["n"]
		"S": wall_vec = -axes["n"]
		"E": wall_vec = axes["e"]
		"W": wall_vec = -axes["e"]

	var norm: Vector3 = mesh_builder.cell_normals.get(cell_id, Vector3.UP)
	var base_pos: Vector3 = mesh_builder.get_cell_global_pos(cell_id)
	var impact_pos: Vector3 = base_pos + wall_vec * 0.42 + norm * 0.28

	# 1. 受阻方定向挤压回弹
	if is_instance_valid(avatar_node):
		var tw := create_tween()
		var nudge_world := Vector3(0.0, -0.05, 0.0)
		tw.tween_property(avatar_node, "scale", Vector3(1.18, 0.80, 1.12), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(avatar_node, "position", Vector3(0.0, 0.42, 0.0) + nudge_world, 0.07)
		tw.tween_property(avatar_node, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(avatar_node, "position", Vector3(0.0, 0.42, 0.0), 0.16)

	# 2. 撞击点星芒涟漪粒子 + 光环
	_spawn_daily_step_ripple(base_pos, norm, tint, 0.82)
	_spawn_wall_rub_sparks(impact_pos, norm, tint)

	# 3. 魔方上方 0.65 秒漂浮 "Phase Shift!" 提示
	_spawn_phase_shift_callout(base_pos + norm * 0.95, tint)

func _spawn_wall_rub_sparks(origin: Vector3, norm: Vector3, tint: Color) -> void:
	if not is_instance_valid(maze_pivot) or not is_inside_tree():
		return
	var right_a := norm.cross(Vector3.FORWARD)
	if right_a.length_squared() < 0.01:
		right_a = norm.cross(Vector3.RIGHT)
	right_a = right_a.normalized()
	var fwd_a := right_a.cross(norm).normalized()

	for i in range(6):
		var angle := (TAU / 6.0) * float(i)
		var out_dir := (right_a * cos(angle) + fwd_a * sin(angle) + norm * 0.65).normalized()
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.08, 0.08)
		sp.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 2.2
		sp.material_override = mat
		sp.position = origin
		maze_pivot.add_child(sp)

		var tw := create_tween().set_parallel(true)
		tw.tween_property(sp, "position", origin + out_dir * 0.52, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector3(0.1, 0.1, 0.1), 0.34)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
		tw.chain().tween_callback(func():
			if is_instance_valid(sp): sp.queue_free()
		)

func _spawn_phase_shift_callout(local_pos: Vector3, tint: Color) -> void:
	var ui_layer := get_node_or_null("UI")
	if ui_layer == null or not is_instance_valid(camera) or not is_instance_valid(maze_pivot):
		return
	var world_pos := maze_pivot.to_global(local_pos)
	var screen_pt := camera.unproject_position(world_pos)
	var vp_sz := get_viewport().get_visible_rect().size
	screen_pt.x = clampf(screen_pt.x, 70.0, maxf(70.0, vp_sz.x - 150.0))
	screen_pt.y = clampf(screen_pt.y, 110.0, maxf(110.0, vp_sz.y - 120.0))

	var lbl := Label.new()
	lbl.text = "✦ %s" % _tr("phase_shift_toast")
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", tint.lightened(0.35))
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = screen_pt - Vector2(56.0, 24.0)
	ui_layer.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 38.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.62).set_delay(0.15)
	tw.chain().tween_callback(func():
		if is_instance_valid(lbl): lbl.queue_free()
	)

func _spawn_daily_step_ripple(wpos: Vector3, norm: Vector3, tint: Color, max_scale: float = 0.56) -> void:
	if not is_instance_valid(maze_pivot) or not is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.24
	tm.outer_radius = 0.30
	tm.rings = 24
	tm.ring_segments = 10
	ring.mesh = tm
	var up_v := norm.normalized() if norm.length_squared() > 0.01 else Vector3.UP
	ring.position = wpos + up_v * 0.018
	if absf(up_v.dot(Vector3.FORWARD)) < 0.99:
		var xa := Vector3.FORWARD.cross(up_v).normalized()
		var za := xa.cross(up_v).normalized()
		ring.basis = Basis(xa, up_v, za)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 1.35
	ring.material_override = mat
	ring.scale = Vector3(0.30, 0.30, 0.30)
	maze_pivot.add_child(ring)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_scale / 0.30, 0.35, max_scale / 0.30), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.36)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring): ring.queue_free()
	)

func _build_stall_hint_bubble() -> void:
	if is_instance_valid(_hint_bubble_panel):
		return
	_hint_bubble_panel = PanelContainer.new()
	_hint_bubble_panel.name = "StallHintBubble"
	_hint_bubble_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_bubble_panel.offset_left = -280.0
	_hint_bubble_panel.offset_right = 280.0
	_hint_bubble_panel.offset_top = -128.0
	_hint_bubble_panel.offset_bottom = -74.0
	_hint_bubble_panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.11, 0.24, 0.94)
	st.border_color = Color("#fbbf24")
	st.set_border_width_all(2)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(10)
	st.shadow_color = Color(0.96, 0.75, 0.18, 0.35)
	st.shadow_size = 12
	_hint_bubble_panel.add_theme_stylebox_override("panel", st)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_hint_bubble_panel.add_child(hb)

	var hint_icon := SvgIcons.make_icon_rect("hint", 18)
	hb.add_child(hint_icon)

	_hint_bubble_lbl = Label.new()
	_hint_bubble_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_bubble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_bubble_lbl.add_theme_font_size_override("font_size", 12)
	_hint_bubble_lbl.add_theme_color_override("font_color", Color("#fef3c7"))
	hb.add_child(_hint_bubble_lbl)

	var dismiss_btn := Button.new()
	dismiss_btn.text = _tr("hint_30s_dismiss")
	dismiss_btn.focus_mode = Control.FOCUS_NONE
	dismiss_btn.pressed.connect(func():
		_wallrub_hint_dismissed = true
		_hide_wallrub_hint_bubble()
	)
	hb.add_child(dismiss_btn)
	$UI.add_child(_hint_bubble_panel)

func _precompute_first_wallrub() -> void:
	_first_wallrub_info.clear()
	if initial_state == null or current_solution_path.is_empty():
		return
	var sim: PuzzleCore.State = initial_state.clone()
	for i in range(current_solution_path.size()):
		var d: String = str(current_solution_path[i])
		var res: PuzzleCore.SimResult = PuzzleCore.simulate_action(sim, d)
		if res == null:
			break
		if res.event == "hero_waited" or res.event == "shadow_waited":
			_first_wallrub_info = {
				"step_idx": i,
				"dir": d,
				"event": res.event,
				"cell": sim.hero_pos if res.event == "hero_waited" else sim.shadow_pos
			}
			return
		if res.new_state:
			sim = res.new_state

func _show_wallrub_hint_bubble() -> void:
	if _first_wallrub_info.is_empty():
		return
	_wallrub_hint_shown = true
	var d: String = str(_first_wallrub_info.get("dir", "N"))
	var dir_lbl := "Up"
	match d:
		"S": dir_lbl = "Down"
		"W": dir_lbl = "Left"
		"E": dir_lbl = "Right"
	if _get_i18n() and _get_i18n().get_language() == "zh":
		match d:
			"N": dir_lbl = "上"
			"S": dir_lbl = "下"
			"W": dir_lbl = "左"
			"E": dir_lbl = "右"
	if is_instance_valid(_hint_bubble_lbl) and is_instance_valid(_hint_bubble_panel):
		_hint_bubble_lbl.text = _fmt("hint_30s_bubble", [dir_lbl])
		_hint_bubble_panel.visible = true

	var cell_id: String = str(_first_wallrub_info.get("cell", ""))
	if not cell_id.is_empty() and is_instance_valid(mesh_builder) and is_instance_valid(maze_pivot):
		if not is_instance_valid(_hint_3d_ring):
			_hint_3d_ring = _make_guide_torus(Color("#fbbf24"), 0.34, 0.42)
			maze_pivot.add_child(_hint_3d_ring)
		var norm: Vector3 = mesh_builder.cell_normals.get(cell_id, Vector3.UP)
		_hint_3d_ring.position = mesh_builder.get_cell_global_pos(cell_id) + norm * 0.03
		_hint_3d_ring.basis = mesh_builder._basis_from_normal(norm)
		_hint_3d_ring.visible = true

func trigger_stall_hint_now() -> void:
	_stall_timer = 31.0
	_show_wallrub_hint_bubble()

func _hide_wallrub_hint_bubble() -> void:
	if is_instance_valid(_hint_bubble_panel):
		_hint_bubble_panel.visible = false
	if is_instance_valid(_hint_3d_ring):
		_hint_3d_ring.visible = false

func _update_first3_premonition_rings() -> void:
	if current_state == null or move_count >= 3 or current_solution_path.size() <= move_count or not is_instance_valid(mesh_builder) or not is_instance_valid(maze_pivot):
		if is_instance_valid(_premonition_hero_ring): _premonition_hero_ring.visible = false
		if is_instance_valid(_premonition_shadow_ring): _premonition_shadow_ring.visible = false
		return

	var next_dir: String = str(current_solution_path[move_count])
	var res: PuzzleCore.SimResult = PuzzleCore.simulate_action(current_state, next_dir)
	if res == null or res.new_state == null:
		return

	if not is_instance_valid(_premonition_hero_ring):
		_premonition_hero_ring = _make_guide_torus(Color("#38bdf8"), 0.25, 0.31)
		maze_pivot.add_child(_premonition_hero_ring)
	if not is_instance_valid(_premonition_shadow_ring):
		_premonition_shadow_ring = _make_guide_torus(Color("#c084fc"), 0.25, 0.31)
		maze_pivot.add_child(_premonition_shadow_ring)

	var hn: Vector3 = mesh_builder.cell_normals.get(res.new_state.hero_pos, Vector3.UP)
	var sn: Vector3 = mesh_builder.cell_normals.get(res.new_state.shadow_pos, Vector3.UP)
	_premonition_hero_ring.position = mesh_builder.get_cell_global_pos(res.new_state.hero_pos) + hn * 0.025
	_premonition_hero_ring.basis = mesh_builder._basis_from_normal(hn)
	_premonition_hero_ring.visible = (res.new_state.hero_pos != current_state.hero_pos)

	_premonition_shadow_ring.position = mesh_builder.get_cell_global_pos(res.new_state.shadow_pos) + sn * 0.025
	_premonition_shadow_ring.basis = mesh_builder._basis_from_normal(sn)
	_premonition_shadow_ring.visible = (res.new_state.shadow_pos != current_state.shadow_pos)

func _make_guide_torus(tint: Color, inner_r: float, outer_r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = 28
	tm.ring_segments = 10
	m.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 1.4
	m.material_override = mat
	return m

func _pulse_guide_rings() -> void:
	var p := 1.0 + sin(_idle_time * 4.2) * 0.10
	for r in [_premonition_hero_ring, _premonition_shadow_ring, _hint_3d_ring]:
		if is_instance_valid(r) and r.visible:
			r.scale = Vector3(p, 1.0, p)

func _clear_guide_rings() -> void:
	for r in [_premonition_hero_ring, _premonition_shadow_ring, _hint_3d_ring]:
		if is_instance_valid(r):
			r.visible = false

func _increment_ugc_count() -> void:
	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		var cnt: int = int(sd.data.get("ugc_verified_count", 0)) + 1
		sd.data["ugc_verified_count"] = cnt
		if sd.has_method("save_progress"):
			sd.save_progress()
		if cnt >= 3 and is_instance_valid(web_bridge):
			web_bridge.unlock_flair_achievement("ugc_architect_3", _tr("ach_ugc_3"))

func _evaluate_achievements() -> void:
	var sd = get_node_or_null("/root/SaveData")
	var unlocked_list: Array = []
	var streak_val: int = int(_last_community_stats.get("streak", 1))
	var ugc_cnt: int = int(sd.data.get("ugc_verified_count", 0)) if (sd and "data" in sd) else 0

	if streak_val >= 10:
		unlocked_list.append(_tr("ach_streak_10"))
		if is_instance_valid(web_bridge):
			web_bridge.unlock_flair_achievement("streak_10", _tr("ach_streak_10"))
	if move_count <= optimal_cost and actual_undo_count == 0:
		unlocked_list.append(_tr("ach_zero_undo"))
		if is_instance_valid(web_bridge):
			web_bridge.unlock_flair_achievement("zero_undo_gold", _tr("ach_zero_undo"))
	if ugc_cnt >= 3:
		unlocked_list.append(_tr("ach_ugc_3"))
		if is_instance_valid(web_bridge):
			web_bridge.unlock_flair_achievement("ugc_architect_3", _tr("ach_ugc_3"))

	if is_instance_valid(_ach_badge_lbl):
		if unlocked_list.is_empty():
			_ach_badge_lbl.text = "◎ Next Flair: 10-Day Streak (%d/10) · 3 UGC (%d/3)" % [streak_val, ugc_cnt]
		else:
			_ach_badge_lbl.text = "◈ Subreddit Flairs: " + " · ".join(unlocked_list)
