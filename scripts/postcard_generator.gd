class_name PostcardGenerator
extends RefCounted
## 高级感 3:4 (1080×1440) 心象日签生成器（支持真实无UI 3D截屏严格裁剪 + 双语高级排版 + 朱砂印章）

static func get_today_date_str() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var wd := ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
	var wd_zh := ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
	var idx: int = clampi(int(dt.get("weekday", 0)), 0, 6)
	var lang := _current_lang()
	if lang == "zh":
		return "%04d.%02d.%02d %s" % [dt.get("year", 2026), dt.get("month", 11), dt.get("day", 24), wd_zh[idx]]
	return "%04d.%02d.%02d · %s" % [dt.get("year", 2026), dt.get("month", 11), dt.get("day", 24), wd[idx]]

static func _current_lang() -> String:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root.has_node("I18n"):
		return ml.root.get_node("I18n").get_language()
	return "zh"

static func _center_crop_and_check(snap_img: Image) -> Image:
	if snap_img == null or snap_img.is_empty():
		return null
	var w := snap_img.get_width()
	var h := snap_img.get_height()
	if w < 16 or h < 16:
		return null

	# 采样检测画面是否全黑或无明显色彩对比（避免导出黑框废片）
	var sample_min := 1.0
	var sample_max := 0.0
	var non_bg := 0
	for sy in range(8):
		for sx in range(8):
			var px := snap_img.get_pixel(int((sx + 0.5) * w / 8.0), int((sy + 0.5) * h / 8.0))
			var lum := px.r * 0.299 + px.g * 0.587 + px.b * 0.114
			sample_min = minf(sample_min, lum)
			sample_max = maxf(sample_max, lum)
			if lum > 0.14 or px.b > 0.22:
				non_bg += 1
	if (sample_max - sample_min) < 0.045 and non_bg < 4:
		return null

	# 以核心迷宫居中的 4:2.85 拍立得黄金视野裁切（剔除边缘 HUD/黑边）
	var target_aspect: float = 884.0 / 612.0
	var crop_w: int = int(round(float(w) * 0.78))
	var crop_h: int = int(round(float(crop_w) / target_aspect))
	if crop_h > int(round(float(h) * 0.84)):
		crop_h = int(round(float(h) * 0.84))
		crop_w = int(round(float(crop_h) * target_aspect))
	crop_w = clampi(crop_w, 64, w)
	crop_h = clampi(crop_h, 64, h)
	var x0: int = clampi((w - crop_w) / 2, 0, w - crop_w)
	var y0: int = clampi(int((h - crop_h) * 0.48), 0, h - crop_h)

	var cropped := snap_img.get_region(Rect2i(x0, y0, crop_w, crop_h))
	cropped.resize(884, 612, Image.INTERPOLATE_LANCZOS)
	return cropped

static func get_healing_quote(stage_title: String, steps: int, par: int) -> Dictionary:
	var quotes := [
		{"zh": "停顿不是退缩，而是让被落下的影子和你重新对齐呼吸。", "en": "Pausing is never retreat — it lets your quiet shadow catch its breath beside you."},
		{"zh": "你不必成为完美的人，成为完整接纳双面的自己就已足够明亮。", "en": "You never had to be flawless — wholeness arrives the instant light and shadow shake hands."},
		{"zh": "每一堵看似冰冷的墙，都在默默帮你调整走向圣所的相位。", "en": "Even unyielding stone walls quietly help realign the steps you thought were lost."},
		{"zh": "光亮从不驱逐暗面，它们共同构成宇宙里独一无二的星象。", "en": "Light does not erase shadow; together they sketch a constellation uniquely yours."},
		{"zh": "无需打破自我去迎合世界，真我与心影的共舞本就是最完美的和鸣。", "en": "No need to fracture the self; True Self and Shadow already dance in harmony."}
	]
	var h: int = absi((stage_title + str(steps) + str(par)).hash()) % quotes.size()
	return quotes[h]

static func export_web_postcard(stage_title: String, steps: int, par: int, quote_zh: String, quote_en: String, snap_img: Image = null, beat_pct: int = 88) -> void:
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return
	var date_str := get_today_date_str()
	var is_gold: bool = (steps <= par)
	var lang := _current_lang()
	var sync_rate: int = clampi(int(round(100.0 * float(par) / maxf(1.0, float(steps)))), 68, 100)

	var snap_b64: String = ""
	var clean_img := _center_crop_and_check(snap_img)
	if clean_img != null:
		var png_bytes: PackedByteArray = clean_img.save_png_to_buffer()
		if png_bytes.size() > 200 and png_bytes.size() < 2_400_000:
			snap_b64 = Marshalls.raw_to_base64(png_bytes)

	var payload := {
		"title": stage_title,
		"date": date_str,
		"steps": steps,
		"par": par,
		"isGold": is_gold,
		"syncRate": sync_rate,
		"beatPct": beat_pct,
		"lang": lang,
		"qZh": quote_zh,
		"qEn": quote_en,
		"snapB64": snap_b64
	}
	var json_str := JSON.stringify(payload)
	var win = JavaScriptBridge.get_interface("window")
	if win and win.innerSelfExportPostcard:
		win.innerSelfExportPostcard(json_str)

static func export_desktop_postcard(stage_title: String, steps: int, par: int, quote_zh: String, quote_en: String, snap_img: Image = null) -> String:
	return "" # 统一收敛至 export_desktop_postcard_rich 进行高精度 SubViewport 排版

static func export_desktop_postcard_rich(tree: SceneTree, stage_title: String, steps: int, par: int, quote_zh: String, quote_en: String, snap_img: Image = null, beat_pct: int = 88) -> String:
	var lang := _current_lang()
	var sync_rate: int = clampi(int(round(100.0 * float(par) / maxf(1.0, float(steps)))), 68, 100)
	var clean_img: Image = _center_crop_and_check(snap_img)

	# 使用独立隐藏 SubViewport 进行 1080×1440 高清拍立得离屏排版与严格裁剪
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1440)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false

	var root_ctrl := Control.new()
	root_ctrl.size = Vector2(1080, 1440)
	vp.add_child(root_ctrl)

	var font_res: Font = load("res://assets/fonts/ui_font.ttf") as Font

	# 1. 编辑级深邃星空夜幕背景 + 四角微妙暗角渐变
	var bg := ColorRect.new()
	bg.size = Vector2(1080, 1440)
	bg.color = Color("#090e1c")
	root_ctrl.add_child(bg)

	var bg_glow_top := Panel.new()
	bg_glow_top.position = Vector2(60, 40)
	bg_glow_top.size = Vector2(960, 480)
	var st_gt := StyleBoxFlat.new()
	st_gt.bg_color = Color(0.16, 0.34, 0.65, 0.14)
	st_gt.set_corner_radius_all(240)
	bg_glow_top.add_theme_stylebox_override("panel", st_gt)
	root_ctrl.add_child(bg_glow_top)

	# 金丝外装帧框线
	var outer_border := Panel.new()
	outer_border.position = Vector2(36, 36)
	outer_border.size = Vector2(1008, 1368)
	var st_ob := StyleBoxFlat.new()
	st_ob.bg_color = Color(0, 0, 0, 0)
	st_ob.border_color = Color(0.99, 0.88, 0.45, 0.24)
	st_ob.set_border_width_all(2)
	st_ob.set_corner_radius_all(24)
	outer_border.add_theme_stylebox_override("panel", st_ob)
	root_ctrl.add_child(outer_border)

	# 2. 顶部日期与系列报头
	var lbl_top_date := Label.new()
	lbl_top_date.position = Vector2(78, 66)
	lbl_top_date.size = Vector2(540, 36)
	lbl_top_date.text = "✦  " + get_today_date_str()
	if font_res: lbl_top_date.add_theme_font_override("font", font_res)
	lbl_top_date.add_theme_font_size_override("font_size", 24)
	lbl_top_date.add_theme_color_override("font_color", Color("#fde68a"))
	root_ctrl.add_child(lbl_top_date)

	var lbl_top_brand := Label.new()
	lbl_top_brand.position = Vector2(540, 66)
	lbl_top_brand.size = Vector2(462, 36)
	lbl_top_brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_top_brand.text = "INNER SELF  ·  MIND POSTCARD" if lang != "zh" else "《内心深处的我》 · 心象日签"
	if font_res: lbl_top_brand.add_theme_font_override("font", font_res)
	lbl_top_brand.add_theme_font_size_override("font_size", 22)
	lbl_top_brand.add_theme_color_override("font_color", Color("#94a3b8"))
	root_ctrl.add_child(lbl_top_brand)

	# 3. 拍立得纯白厚相纸底板（开启严格裁剪避免任何子元素外溢）
	var frame := Panel.new()
	frame.position = Vector2(70, 128)
	frame.size = Vector2(940, 742)
	frame.clip_contents = true
	var st_frame := StyleBoxFlat.new()
	st_frame.bg_color = Color("#f8fafc")
	st_frame.set_corner_radius_all(22)
	st_frame.shadow_color = Color(0, 0, 0, 0.55)
	st_frame.shadow_size = 28
	frame.add_theme_stylebox_override("panel", st_frame)
	root_ctrl.add_child(frame)

	# 严格裁剪内部画框窗口 (clip_children + clip_contents 双保险！彻底根治图片溢出)
	var photo_clip := Panel.new()
	photo_clip.position = Vector2(28, 28)
	photo_clip.size = Vector2(884, 612)
	photo_clip.clip_contents = true
	photo_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var st_clip := StyleBoxFlat.new()
	st_clip.bg_color = Color("#0c1428")
	st_clip.set_corner_radius_all(14)
	photo_clip.add_theme_stylebox_override("panel", st_clip)
	frame.add_child(photo_clip)

	if clean_img != null:
		var tex := ImageTexture.create_from_image(clean_img)
		var pic := TextureRect.new()
		pic.texture = tex
		pic.position = Vector2.ZERO
		pic.size = Vector2(884, 612)
		pic.clip_contents = true
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo_clip.add_child(pic)
	else:
		# 美术级星穹双生兜底插画（若环境不支持 3D 离屏截图，绝不留黑块）
		_populate_procedural_maze_art(photo_clip, Vector2(884, 612), font_res)

	# 内画框精致暗银边线
	var photo_rim := Panel.new()
	photo_rim.position = Vector2(28, 28)
	photo_rim.size = Vector2(884, 612)
	var st_rim := StyleBoxFlat.new()
	st_rim.bg_color = Color(0, 0, 0, 0)
	st_rim.border_color = Color(0.06, 0.09, 0.16, 0.18)
	st_rim.set_border_width_all(2)
	st_rim.set_corner_radius_all(14)
	photo_rim.add_theme_stylebox_override("panel", st_rim)
	frame.add_child(photo_rim)

	# 拍立得白底留白署名区
	var lbl_stage := Label.new()
	lbl_stage.position = Vector2(28, 654)
	lbl_stage.size = Vector2(884, 64)
	lbl_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_stage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_stage.text = stage_title
	if font_res: lbl_stage.add_theme_font_override("font", font_res)
	lbl_stage.add_theme_font_size_override("font_size", 28)
	lbl_stage.add_theme_color_override("font_color", Color("#0f172a"))
	frame.add_child(lbl_stage)

	# 4. 温暖治愈语录排版区
	var accent_bar := ColorRect.new()
	accent_bar.position = Vector2(84, 922)
	accent_bar.size = Vector2(6, 150)
	accent_bar.color = Color("#f59e0b")
	root_ctrl.add_child(accent_bar)

	var lbl_q1 := Label.new()
	lbl_q1.position = Vector2(114, 920)
	lbl_q1.size = Vector2(876, 108)
	lbl_q1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_q1.text = quote_zh if lang == "zh" else ("“%s”" % quote_en)
	if font_res: lbl_q1.add_theme_font_override("font", font_res)
	lbl_q1.add_theme_font_size_override("font_size", 30)
	lbl_q1.add_theme_color_override("font_color", Color("#f8fafc"))
	root_ctrl.add_child(lbl_q1)

	var lbl_q2 := Label.new()
	lbl_q2.position = Vector2(114, 1034)
	lbl_q2.size = Vector2(876, 62)
	lbl_q2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_q2.text = quote_en if lang == "zh" else quote_zh
	if font_res: lbl_q2.add_theme_font_override("font", font_res)
	lbl_q2.add_theme_font_size_override("font_size", 21)
	lbl_q2.add_theme_color_override("font_color", Color("#94a3b8"))
	root_ctrl.add_child(lbl_q2)

	# 5. 底部分割线与统计指标区
	var line_sep := ColorRect.new()
	line_sep.position = Vector2(84, 1134)
	line_sep.size = Vector2(912, 2)
	line_sep.color = Color(0.58, 0.64, 0.72, 0.25)
	root_ctrl.add_child(line_sep)

	var lbl_stat1 := Label.new()
	lbl_stat1.position = Vector2(84, 1172)
	lbl_stat1.size = Vector2(680, 42)
	lbl_stat1.text = ("✦  融合步数: %d 步   |   完美 Par: %d 步" % [steps, par]) if lang == "zh" else ("✦  Moves: %d   |   Par Target: %d" % [steps, par])
	if font_res: lbl_stat1.add_theme_font_override("font", font_res)
	lbl_stat1.add_theme_font_size_override("font_size", 26)
	lbl_stat1.add_theme_color_override("font_color", Color("#7dd3fc"))
	root_ctrl.add_child(lbl_stat1)

	var lbl_stat2 := Label.new()
	lbl_stat2.position = Vector2(84, 1226)
	lbl_stat2.size = Vector2(700, 42)
	lbl_stat2.text = ("✦  双生共鸣率: %d%%  ·  超越今日 %d%% 探索者" % [sync_rate, beat_pct]) if lang == "zh" else ("✦  Harmonic Sync: %d%%  ·  Beat %d%% of Explorers" % [sync_rate, beat_pct])
	if font_res: lbl_stat2.add_theme_font_override("font", font_res)
	lbl_stat2.add_theme_font_size_override("font_size", 23)
	lbl_stat2.add_theme_color_override("font_color", Color("#4ade80") if steps <= par else Color("#c4b5fd"))
	root_ctrl.add_child(lbl_stat2)

	var lbl_wm := Label.new()
	lbl_wm.position = Vector2(84, 1308)
	lbl_wm.size = Vector2(680, 32)
	lbl_wm.text = "Inner Self · 3D Dual-Self Mind Maze · r/InnerSelf"
	if font_res: lbl_wm.add_theme_font_override("font", font_res)
	lbl_wm.add_theme_font_size_override("font_size", 19)
	lbl_wm.add_theme_color_override("font_color", Color("#64748b"))
	root_ctrl.add_child(lbl_wm)

	# 6. 右下角朱砂红微倾篆刻印章（带双层边框纹理）
	var seal := Panel.new()
	seal.position = Vector2(832, 1188)
	seal.size = Vector2(132, 116)
	seal.pivot_offset = Vector2(66, 58)
	seal.rotation = -0.11
	var st_seal := StyleBoxFlat.new()
	st_seal.bg_color = Color(0.86, 0.14, 0.14, 0.14)
	st_seal.border_color = Color("#ef4444")
	st_seal.set_border_width_all(5)
	st_seal.set_corner_radius_all(14)
	seal.add_theme_stylebox_override("panel", st_seal)
	root_ctrl.add_child(seal)

	var seal_inner := Panel.new()
	seal_inner.position = Vector2(8, 8)
	seal_inner.size = Vector2(116, 100)
	var st_si := StyleBoxFlat.new()
	st_si.bg_color = Color(0, 0, 0, 0)
	st_si.border_color = Color(0.94, 0.27, 0.27, 0.55)
	st_si.set_border_width_all(1)
	st_si.set_corner_radius_all(9)
	seal_inner.add_theme_stylebox_override("panel", st_si)
	seal.add_child(seal_inner)

	var seal_lbl := Label.new()
	seal_lbl.position = Vector2(0, 10)
	seal_lbl.size = Vector2(132, 96)
	seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_lbl.text = "真我\n合一" if lang == "zh" else "INNER\nSELF"
	if font_res: seal_lbl.add_theme_font_override("font", font_res)
	seal_lbl.add_theme_font_size_override("font_size", 28 if lang == "zh" else 24)
	seal_lbl.add_theme_color_override("font_color", Color("#fca5a5"))
	seal.add_child(seal_lbl)

	tree.root.add_child(vp)
	await tree.process_frame
	await tree.process_frame

	var final_img: Image = vp.get_texture().get_image()
	var desktop: String = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	var out_path := "%s/InnerSelf_Postcard_%d.png" % [desktop, Time.get_unix_time_from_system()]
	if final_img != null and not final_img.is_empty():
		final_img.save_png(out_path)
	vp.queue_free()
	return out_path

static func _populate_procedural_maze_art(parent: Control, sz: Vector2, font_res: Font) -> void:
	# 兜底矢量魔方艺术：蓝紫双生云朵在等轴测立方格上发光呼应
	var bg := ColorRect.new()
	bg.size = sz
	bg.color = Color("#0c1328")
	parent.add_child(bg)

	var halo := Panel.new()
	halo.position = Vector2(sz.x * 0.5 - 220, sz.y * 0.5 - 220)
	halo.size = Vector2(440, 440)
	var st_h := StyleBoxFlat.new()
	st_h.bg_color = Color(0.32, 0.52, 0.95, 0.14)
	st_h.border_color = Color(0.49, 0.83, 0.99, 0.45)
	st_h.set_border_width_all(3)
	st_h.set_corner_radius_all(220)
	halo.add_theme_stylebox_override("panel", st_h)
	parent.add_child(halo)

	var cube := Panel.new()
	cube.position = Vector2(sz.x * 0.5 - 125, sz.y * 0.5 - 125)
	cube.size = Vector2(250, 250)
	cube.pivot_offset = Vector2(125, 125)
	cube.rotation = 0.35
	var st_c := StyleBoxFlat.new()
	st_c.bg_color = Color(0.10, 0.18, 0.36, 0.92)
	st_c.border_color = Color(0.45, 0.78, 1.0, 0.8)
	st_c.set_border_width_all(4)
	st_c.set_corner_radius_all(20)
	cube.add_theme_stylebox_override("panel", st_c)
	parent.add_child(cube)

	var blue_dot := Panel.new()
	blue_dot.position = Vector2(sz.x * 0.5 - 92, sz.y * 0.5 - 28)
	blue_dot.size = Vector2(56, 56)
	var st_b := StyleBoxFlat.new()
	st_b.bg_color = Color("#38bdf8")
	st_b.set_corner_radius_all(28)
	blue_dot.add_theme_stylebox_override("panel", st_b)
	parent.add_child(blue_dot)

	var purp_dot := Panel.new()
	purp_dot.position = Vector2(sz.x * 0.5 + 36, sz.y * 0.5 - 28)
	purp_dot.size = Vector2(56, 56)
	var st_p := StyleBoxFlat.new()
	st_p.bg_color = Color("#a855f7")
	st_p.set_corner_radius_all(28)
	purp_dot.add_theme_stylebox_override("panel", st_p)
	parent.add_child(purp_dot)

	var cap := Label.new()
	cap.position = Vector2(0, sz.y - 72)
	cap.size = Vector2(sz.x, 42)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.text = "✦ DUAL-SELF SANCTUARY RESONANCE ✦"
	if font_res: cap.add_theme_font_override("font", font_res)
	cap.add_theme_font_size_override("font_size", 20)
	cap.add_theme_color_override("font_color", Color("#bae6fd"))
	parent.add_child(cap)
