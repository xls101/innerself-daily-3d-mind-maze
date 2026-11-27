class_name SvgIcons
extends RefCounted
## 双色发光高精矢量 SVG 图标库（零依赖、零平台缺字、自动纹理缓存）

static var _cache: Dictionary = {}

static func get_icon(name: String, size_px: int = 18, hi_dpi: bool = true) -> Texture2D:
	var px := size_px * 2 if hi_dpi else size_px
	var key := "%s_%d" % [name, px]
	if _cache.has(key):
		return _cache[key]
	var svg := _get_svg_markup(name)
	if svg.is_empty():
		return null
	var img := Image.new()
	var err := img.load_svg_from_string(svg, clampf(float(px) / 24.0, 0.5, 4.0))
	if err != OK or img.is_empty():
		return null
	if img.get_width() != px or img.get_height() != px:
		img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func make_icon_rect(name: String, size_px: int = 18) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_icon(name, size_px, true)
	tr.custom_minimum_size = Vector2(size_px, size_px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

static func apply_btn_icon(btn: Button, name: String, size_px: int = 16) -> void:
	if not is_instance_valid(btn):
		return
	var tex := get_icon(name, size_px, false)
	if tex:
		btn.icon = tex
		btn.expand_icon = false
		btn.add_theme_constant_override("icon_max_width", size_px)
		btn.add_theme_constant_override("h_separation", 6)

static func _get_svg_markup(name: String) -> String:
	match name:
		"guide":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M4 5.5C4 4.4 4.9 3.5 6 3.5H11V19.5H6C4.9 19.5 4 18.6 4 17.5V5.5Z" fill="#1e3a8a" stroke="#7dd3fc" stroke-width="1.8"/>
<path d="M20 5.5C20 4.4 19.1 3.5 18 3.5H13V19.5H18C19.1 19.5 20 18.6 20 17.5V5.5Z" fill="#312e81" stroke="#c4b5fd" stroke-width="1.8"/>
<path d="M12 7L12.9 9.1L15 10L12.9 10.9L12 13L11.1 10.9L9 10L11.1 9.1Z" fill="#fde047"/>
</svg>"""
		"roadmap":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<rect x="3.5" y="4.5" width="17" height="15" rx="3" fill="#0f172a" stroke="#38bdf8" stroke-width="1.8"/>
<path d="M7.5 14L10.5 10L13.5 13L17 8.5" stroke="#fde047" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="7.5" cy="14" r="1.5" fill="#7dd3fc"/>
<circle cx="17" cy="8.5" r="1.7" fill="#c084fc"/>
</svg>"""
		"ghost":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M12 3C7.8 3 5 6.1 5 10.2V19.5L7.8 17.5L10.2 19.5L12 17.5L13.8 19.5L16.2 17.5L19 19.5V10.2C19 6.1 16.2 3 12 3Z" fill="#38bdf8" fill-opacity="0.25" stroke="#7dd3fc" stroke-width="1.8" stroke-linejoin="round"/>
<circle cx="9.6" cy="10.2" r="1.3" fill="#f8fafc"/>
<circle cx="14.4" cy="10.2" r="1.3" fill="#f8fafc"/>
</svg>"""
		"ugc":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M12 3L20 7.5V16.5L12 21L4 16.5V7.5L12 3Z" fill="#4c1d95" fill-opacity="0.45" stroke="#c084fc" stroke-width="1.8" stroke-linejoin="round"/>
<path d="M12 12L20 7.5M12 12V21M12 12L4 7.5" stroke="#7dd3fc" stroke-width="1.6"/>
<circle cx="12" cy="12" r="2.1" fill="#fde047"/>
</svg>"""
		"auto_solve":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M12 2.5L14.2 8.8L20.5 11L14.2 13.2L12 19.5L9.8 13.2L3.5 11L9.8 8.8Z" fill="#fde047" fill-opacity="0.88" stroke="#fef08a" stroke-width="1.2" stroke-linejoin="round"/>
<circle cx="18.5" cy="5.5" r="1.4" fill="#7dd3fc"/>
<circle cx="6" cy="18" r="1.2" fill="#c4b5fd"/>
</svg>"""
		"settings":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<circle cx="12" cy="12" r="3.4" stroke="#fde047" stroke-width="1.9"/>
<path d="M12 3.2V5.3M12 18.7V20.8M3.2 12H5.3M18.7 12H20.8M5.8 5.8L7.3 7.3M16.7 16.7L18.2 18.2M18.2 5.8L16.7 7.3M7.3 16.7L5.8 18.2" stroke="#7dd3fc" stroke-width="2.2" stroke-linecap="round"/>
<circle cx="12" cy="12" r="6.2" stroke="#93c5fd" stroke-width="1.5" stroke-dasharray="3 2"/>
</svg>"""
		"hint":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M9 17.5H15M9.8 20.5H14.2M12 3.5C8.7 3.5 6 6.2 6 9.5C6 11.7 7.2 13.6 9 14.6V16H15V14.6C16.8 13.6 18 11.7 18 9.5C18 6.2 15.3 3.5 12 3.5Z" fill="#fde047" fill-opacity="0.28" stroke="#fbbf24" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M12 7.5V10.5M10.5 9H13.5" stroke="#fef08a" stroke-width="1.6" stroke-linecap="round"/>
</svg>"""
		"trophy":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M7 4H17V10C17 12.8 14.8 15 12 15C9.2 15 7 12.8 7 10V4Z" fill="#f59e0b" fill-opacity="0.35" stroke="#fbbf24" stroke-width="1.8"/>
<path d="M7 6H4.5C4.5 9.2 5.5 10.5 7 10.8M17 6H19.5C19.5 9.2 18.5 10.5 17 10.8" stroke="#fde047" stroke-width="1.6" stroke-linecap="round"/>
<path d="M12 15V19M8.5 20H15.5" stroke="#fbbf24" stroke-width="2" stroke-linecap="round"/>
</svg>"""
		"flame":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M12.5 2.5C12.5 2.5 17.5 6.8 17.5 12.5C17.5 16.5 14.8 19.8 12 19.8C9.2 19.8 6.5 16.8 6.5 13C6.5 10.1 8 7.8 9.5 6.4C9.5 8.8 11 9.8 11 9.8C11 6.5 12.5 2.5 12.5 2.5Z" fill="#f97316" fill-opacity="0.45" stroke="#fbbf24" stroke-width="1.8" stroke-linejoin="round"/>
<circle cx="12" cy="14.5" r="2.2" fill="#fef08a"/>
</svg>"""
		"undo":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M9 8H4.5V3.5" stroke="#7dd3fc" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M5 8C7.2 5.4 10.5 4.2 13.8 5.2C17.2 6.2 19.5 9.3 19.5 13C19.5 16.9 16.4 19.5 12.5 19.5H9.5" stroke="#93c5fd" stroke-width="2" stroke-linecap="round"/>
</svg>"""
		"restart":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M19.5 6V10.5H15" stroke="#fde047" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M19 10.5C17.8 7 14.5 5 10.8 5.5C6.8 6 4.2 9.5 4.5 13.5C4.9 17.5 8.5 20 12.5 19.5C15.5 19.1 17.8 17.2 18.8 14.5" stroke="#7dd3fc" stroke-width="2" stroke-linecap="round"/>
</svg>"""
		"rot_l":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M8.5 5L5 8.5L8.5 12" stroke="#c4b5fd" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M6 8.5H14C17 8.5 19 10.5 19 13.5C19 16.5 16.8 18.5 13.8 18.5H9.5" stroke="#7dd3fc" stroke-width="2" stroke-linecap="round"/>
</svg>"""
		"rot_r":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M15.5 5L19 8.5L15.5 12" stroke="#c4b5fd" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M18 8.5H10C7 8.5 5 10.5 5 13.5C5 16.5 7.2 18.5 10.2 18.5H14.5" stroke="#7dd3fc" stroke-width="2" stroke-linecap="round"/>
</svg>"""
		"postcard":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<rect x="4" y="3" width="16" height="18" rx="2.5" fill="#1e293b" stroke="#fde047" stroke-width="1.8"/>
<rect x="6.5" y="5.5" width="11" height="9" rx="1" fill="#38bdf8" fill-opacity="0.35" stroke="#7dd3fc" stroke-width="1.3"/>
<circle cx="15" cy="17.8" r="1.4" fill="#ef4444"/>
</svg>"""
		"reddit":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<circle cx="12" cy="13" r="6.8" fill="#ea580c" fill-opacity="0.35" stroke="#fb923c" stroke-width="1.8"/>
<circle cx="9.6" cy="13" r="1.2" fill="#fef08a"/>
<circle cx="14.4" cy="13" r="1.2" fill="#fef08a"/>
<path d="M12 6.2L13.5 3.5L17 4.2" stroke="#fed7aa" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
</svg>"""
		"refresh":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<path d="M12 3.5L14 8L18.5 9.5L14 11L12 15.5L10 11L5.5 9.5L10 8Z" fill="#fde047"/>
<path d="M17.5 14.5L18.5 17L21 18L18.5 19L17.5 21.5L16.5 19L14 18L16.5 17Z" fill="#7dd3fc"/>
</svg>"""
		"voice":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none">
<rect x="9" y="3.5" width="6" height="10" rx="3" fill="#38bdf8" fill-opacity="0.35" stroke="#7dd3fc" stroke-width="1.8"/>
<path d="M6.5 11.5C6.5 14.5 9 17 12 17C15 17 17.5 14.5 17.5 11.5M12 17V20.5" stroke="#fde047" stroke-width="1.8" stroke-linecap="round"/>
</svg>"""
		_:
			return ""

## 构建色盲友好 3D 几何区分标志（真我 = 十字棱星芒；心影 = 45°旋转中空菱框）
static func attach_colorblind_sigil(parent_3d: Node3D, is_shadow: bool, col: Color, y_offset: float = 0.025, scale_f: float = 1.0) -> Node3D:
	if not is_instance_valid(parent_3d):
		return null
	var sig := Node3D.new()
	sig.name = "SigilDiamond" if is_shadow else "SigilStar"
	sig.position = Vector3(0.0, y_offset, 0.0)
	sig.scale = Vector3.ONE * scale_f

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.25

	if not is_shadow:
		# 真我（蓝）：正十字交叉四角星芒双长条
		for ang in [0.0, PI * 0.5]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.46, 0.018, 0.055)
			bar.mesh = bm
			bar.rotation.y = ang
			bar.material_override = mat
			sig.add_child(bar)
	else:
		# 心影（紫）：45° 旋转空心菱形外框
		var edge_len := 0.34
		var offsets := [
			[Vector3(0.0, 0.0, 0.16), 0.0],
			[Vector3(0.0, 0.0, -0.16), 0.0],
			[Vector3(0.16, 0.0, 0.0), PI * 0.5],
			[Vector3(-0.16, 0.0, 0.0), PI * 0.5]
		]
		var box_wrap := Node3D.new()
		box_wrap.rotation.y = PI * 0.25
		for o in offsets:
			var edge := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(edge_len, 0.018, 0.042)
			edge.mesh = bm
			edge.position = o[0]
			edge.rotation.y = float(o[1])
			edge.material_override = mat
			box_wrap.add_child(edge)
		sig.add_child(box_wrap)

	parent_3d.add_child(sig)
	return sig

## 构建首页与关卡内共享统一风格的设置弹窗（语言 / 三路音量 / 触觉反馈）
static func create_settings_overlay(host_parent: Node, tree: SceneTree) -> Dictionary:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.10, 0.72)
	backdrop.visible = false
	host_parent.add_child(backdrop)

	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.custom_minimum_size = Vector2(460, 360)
	modal.offset_left = -230.0
	modal.offset_top = -180.0
	modal.offset_right = 230.0
	modal.offset_bottom = 180.0
	modal.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.18, 0.97)
	st.border_color = Color(0.45, 0.72, 1.0, 0.85)
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(22)
	modal.add_theme_stylebox_override("panel", st)
	host_parent.add_child(modal)

	var toggle_fn := func():
		var show_it := not modal.visible
		backdrop.visible = show_it
		modal.visible = show_it

	backdrop.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			toggle_fn.call()
	)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	modal.add_child(vb)

	var head := HBoxContainer.new()
	var title := Label.new()
	title.text = "System Settings / 游戏设置"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color("#fef08a"))
	head.add_child(title)
	var close_b := Button.new()
	close_b.text = " ✕ "
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(toggle_fn)
	head.add_child(close_b)
	vb.add_child(head)

	var i18n = tree.root.get_node_or_null("I18n") if tree else null
	var bgm = tree.root.get_node_or_null("AmbientBGM") if tree else null
	var sd = tree.root.get_node_or_null("SaveData") if tree else null

	var lang_lbl := Label.new()
	lang_lbl.text = "Language / 语言"
	lang_lbl.add_theme_font_size_override("font_size", 13)
	lang_lbl.add_theme_color_override("font_color", Color("#93c5fd"))
	vb.add_child(lang_lbl)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 10)
	for lc in [["en", "English"], ["zh", "简体中文"], ["ja", "日本語"]]:
		var b := Button.new()
		b.text = lc[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var code_s: String = lc[0]
		b.pressed.connect(func():
			if i18n: i18n.set_language(code_s, true)
		)
		lang_row.add_child(b)
	vb.add_child(lang_row)

	var sliders := [
		["Master / 主音量", bgm.master_volume if bgm else 1.0, func(v): if bgm: bgm.set_master_volume(v)],
		["BGM / 背景音乐", bgm.bgm_volume if bgm else 0.8, func(v): if bgm: bgm.set_bgm_volume(v)],
		["SFX / 音效大小", bgm.sfx_volume if bgm else 0.85, func(v): if bgm: bgm.set_sfx_volume(v)]
	]
	for sl in sliders:
		var r := HBoxContainer.new()
		var l := Label.new()
		l.text = sl[0]
		l.custom_minimum_size = Vector2(140, 0)
		l.add_theme_font_size_override("font_size", 12)
		r.add_child(l)
		var hs := HSlider.new()
		hs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hs.min_value = 0.0
		hs.max_value = 1.0
		hs.step = 0.05
		hs.value = float(sl[1])
		hs.value_changed.connect(sl[2])
		r.add_child(hs)
		vb.add_child(r)

	var chk_hap := CheckBox.new()
	chk_hap.text = "Mobile Haptics / 移动端触觉微震动反馈"
	chk_hap.button_pressed = bool(sd.data.get("haptics_enabled", true)) if (sd and "data" in sd) else true
	chk_hap.focus_mode = Control.FOCUS_NONE
	chk_hap.toggled.connect(func(on: bool):
		if sd and "data" in sd:
			sd.data["haptics_enabled"] = on
			if sd.has_method("save_progress"): sd.save_progress()
	)
	vb.add_child(chk_hap)

	return {"backdrop": backdrop, "modal": modal, "toggle": toggle_fn}

