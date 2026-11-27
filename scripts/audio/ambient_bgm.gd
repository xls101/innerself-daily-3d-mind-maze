extends Node

## 程序化环境原声与「低音调磨砂质感」物理声学音效引擎
## - 全套 10 种材质脚步声与全部交互/机关/共鸣音效均采用低音域温暖基底 + 磨砂阻尼颗粒噪声滤波，杜绝刺耳高频啸叫
## - 同时驱动 Web Audio API 实时零外部依赖建模与桌面端 AudioStreamWAV 高精度离线 DSP 合成

var _bgm_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
const SFX_POOL_SIZE: int = 4
var _current_track_key: String = ""
var _desired_kind: String = ""
var _desired_chapter_id: int = 0
var _desired_day_id: String = ""
var _desired_narrative: Dictionary = {}
var _cache: Dictionary = {}
var _sfx_cache: Dictionary = {}

var master_volume: float = 1.0
var bgm_volume: float = 0.8
var sfx_volume: float = 0.85
var is_muted: bool = false

func _ensure_players() -> void:
	if _bgm_player == null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.name = "BGMPlayer"
		add_child(_bgm_player)
	if _sfx_player == null:
		_sfx_player = AudioStreamPlayer.new()
		_sfx_player.name = "SFXPlayer"
		add_child(_sfx_player)
	if _sfx_pool.is_empty():
		_sfx_pool.append(_sfx_player)
		for idx in range(1, SFX_POOL_SIZE):
			var p := AudioStreamPlayer.new()
			p.name = "SFXPlayer_%d" % idx
			add_child(p)
			_sfx_pool.append(p)

func _next_sfx_player() -> AudioStreamPlayer:
	_ensure_players()
	var p: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx % _sfx_pool.size()]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	return p

func _ready() -> void:
	_ensure_players()

	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		master_volume = float(sd.data.get("master_volume", 1.0))
		bgm_volume = float(sd.data.get("bgm_volume", 0.8))
		sfx_volume = float(sd.data.get("sfx_volume", 0.85))

	_apply_volumes()
	_precache_sfx()

func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_volumes()

func set_bgm_volume(val: float) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_volumes()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_volumes()

func toggle_mute() -> bool:
	is_muted = not is_muted
	_apply_volumes()
	return is_muted

func _apply_volumes() -> void:
	if is_muted or master_volume <= 0.001:
		if _bgm_player: _bgm_player.volume_db = -80.0
		for p in _sfx_pool:
			if is_instance_valid(p): p.volume_db = -80.0
		return

	if _bgm_player:
		var bgm_linear := master_volume * bgm_volume
		_bgm_player.volume_db = linear_to_db(maxf(0.001, bgm_linear))
	var sfx_linear := master_volume * sfx_volume
	var sfx_db := linear_to_db(maxf(0.001, sfx_linear))
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.volume_db = sfx_db

func _save_volumes() -> void:
	var sd = get_node_or_null("/root/SaveData")
	if sd and "data" in sd:
		sd.data["master_volume"] = master_volume
		sd.data["bgm_volume"] = bgm_volume
		sd.data["sfx_volume"] = sfx_volume
		if sd.has_method("save_progress"):
			sd.save_progress()

func play_chapter_bgm(track_id: int) -> void:
	_ensure_players()
	_desired_kind = "chapter"
	_desired_chapter_id = track_id
	var key := "ch_%d" % track_id
	if _current_track_key == key and _bgm_player.playing:
		return
	_current_track_key = key
	if not _cache.has(key):
		_cache[key] = _build_chapter_wav(track_id)
	_bgm_player.stream = _cache[key] as AudioStreamWAV
	_bgm_player.play()

func play_daily_bgm(day_id: String, narrative: Dictionary = {}) -> void:
	_ensure_players()
	_desired_kind = "daily"
	_desired_day_id = day_id
	_desired_narrative = narrative
	var key := "daily_%s" % day_id
	if _current_track_key == key and _bgm_player.playing:
		return
	_current_track_key = key
	if not _cache.has(key):
		_cache[key] = _build_daily_wav(day_id, narrative)
	_bgm_player.stream = _cache[key] as AudioStreamWAV
	_bgm_player.play()

func ensure_bgm_playing(force_restart_after_unlock: bool = false) -> void:
	if is_muted or master_volume <= 0.001 or bgm_volume <= 0.001:
		return
	_ensure_players()
	if _desired_kind == "daily" and not _desired_day_id.is_empty():
		var key := "daily_%s" % _desired_day_id
		if _bgm_player.stream == null or _current_track_key != key:
			play_daily_bgm(_desired_day_id, _desired_narrative)
		elif not _bgm_player.playing or force_restart_after_unlock:
			var resume_pos := _bgm_player.get_playback_position() if _bgm_player.playing else 0.0
			_bgm_player.play(resume_pos)
	elif _desired_kind == "chapter" and _desired_chapter_id != 0:
		var ch_key := "ch_%d" % _desired_chapter_id
		if _bgm_player.stream == null or _current_track_key != ch_key:
			play_chapter_bgm(_desired_chapter_id)
		elif not _bgm_player.playing or force_restart_after_unlock:
			var ch_pos := _bgm_player.get_playback_position() if _bgm_player.playing else 0.0
			_bgm_player.play(ch_pos)

func _build_chapter_wav(tid: int) -> AudioStreamWAV:
	var cfg: Dictionary = _chapter_track_cfg(tid)
	return _synthesize_ambient_wav(cfg["chords"], float(cfg["arp"]), float(cfg["bright"]), float(cfg["pulse"]))

func _build_daily_wav(day_id: String, narrative: Dictionary = {}) -> AudioStreamWAV:
	var tag: String = str(narrative.get("tag", ""))
	var title: String = str(narrative.get("title", ""))
	var day_idx: int = int(narrative.get("dayIndex", 0))
	var base_seed: int = abs(day_id.hash()) + day_idx * 31

	var theme_id: int = 0
	if tag.contains("初醒") or tag.contains("觉醒") or title.contains("Awakening"):
		theme_id = 0
	elif tag.contains("执念") or tag.contains("接纳") or title.contains("Mirror"):
		theme_id = 1
	elif tag.contains("焦虑") or tag.contains("舒缓") or title.contains("Pause"):
		theme_id = 2
	elif tag.contains("恐惧") or tag.contains("暗影") or title.contains("Fear"):
		theme_id = 3
	elif tag.contains("深渊") or tag.contains("桥梁") or title.contains("Bridge"):
		theme_id = 4
	elif tag.contains("记忆") or tag.contains("刻痕") or title.contains("Memory"):
		theme_id = 5
	elif tag.contains("连接") or tag.contains("并肩") or title.contains("Shadow"):
		theme_id = 6
	elif tag.contains("光芒") or tag.contains("澄明") or title.contains("Light"):
		theme_id = 7
	else:
		theme_id = (base_seed % 8)

	var semitone_shift: int = ((day_idx * 3 + 2) % 7) - 3
	var pitch_mult: float = pow(2.0, float(semitone_shift) / 12.0)

	var raw_chords: Array = []
	var arp: float = 0.50
	var bright: float = 0.14
	var pulse: float = 0.0

	match theme_id:
		0:
			raw_chords = [[110.0, 138.59, 164.81, 220.0, 277.18], [98.0, 123.47, 146.83, 196.0, 246.94]]
			arp = 0.42; bright = 0.16; pulse = 1.6
		1:
			raw_chords = [[116.54, 138.59, 174.61, 233.08, 277.18], [130.81, 155.56, 196.0, 261.63, 311.13]]
			arp = 0.54; bright = 0.14; pulse = 0.0
		2:
			raw_chords = [[130.81, 146.83, 164.81, 196.0, 220.0], [110.0, 130.81, 146.83, 174.61, 196.0]]
			arp = 0.65; bright = 0.12; pulse = 0.0
		3:
			raw_chords = [[98.0, 146.83, 174.61, 220.0, 261.63], [110.0, 164.81, 196.0, 246.94, 293.66]]
			arp = 0.58; bright = 0.13; pulse = 1.1
		4:
			raw_chords = [[146.83, 185.0, 220.0, 293.66, 369.99], [123.47, 146.83, 185.0, 246.94, 293.66]]
			arp = 0.46; bright = 0.15; pulse = 1.8
		5:
			raw_chords = [[110.0, 164.81, 196.0, 220.0, 261.63], [98.0, 146.83, 174.61, 196.0, 246.94]]
			arp = 0.48; bright = 0.14; pulse = 0.0
		6:
			raw_chords = [[116.54, 146.83, 174.61, 220.0, 261.63], [130.81, 164.81, 196.0, 261.63, 293.66]]
			arp = 0.36; bright = 0.16; pulse = 2.1
		_:
			raw_chords = [[130.81, 164.81, 196.0, 246.94, 293.66], [110.0, 146.83, 174.61, 220.0, 261.63]]
			arp = 0.60; bright = 0.15; pulse = 0.8

	var transposed_chords: Array = []
	for chord in raw_chords:
		var tch: Array = []
		for f in chord:
			tch.append(float(f) * pitch_mult)
		transposed_chords.append(tch)

	return _synthesize_ambient_wav(transposed_chords, arp, bright, pulse)

func _chapter_track_cfg(tid: int) -> Dictionary:
	match tid:
		100: return {"chords": [[98.0, 146.83, 196.0, 246.94], [110.0, 164.81, 220.0, 277.18]], "arp": 0.46, "bright": 0.14, "pulse": 0.8}
		101: return {"chords": [[110.0, 164.81, 220.0, 329.63], [123.47, 185.0, 246.94, 369.99]], "arp": 0.28, "bright": 0.18, "pulse": 4.2}
		102: return {"chords": [[130.81, 164.81, 196.0, 261.63], [146.83, 185.0, 220.0, 293.66]], "arp": 0.34, "bright": 0.16, "pulse": 2.4}
		1: return {"chords": [[130.81, 164.81, 196.0, 246.94], [110.0, 130.81, 164.81, 196.0]], "arp": 0.65, "bright": 0.10, "pulse": 0.0}
		2: return {"chords": [[146.83, 174.61, 220.0, 261.63], [116.54, 146.83, 174.61, 220.0]], "arp": 0.55, "bright": 0.14, "pulse": 0.0}
		3: return {"chords": [[98.0, 146.83, 196.0, 246.94], [110.0, 138.59, 164.81, 220.0]], "arp": 0.70, "bright": 0.12, "pulse": 0.0}
		4: return {"chords": [[116.54, 146.83, 174.61, 220.0], [130.81, 164.81, 196.0, 233.08]], "arp": 0.50, "bright": 0.12, "pulse": 0.0}
		5: return {"chords": [[130.81, 155.56, 196.0, 233.08], [103.83, 130.81, 155.56, 196.0]], "arp": 0.38, "bright": 0.16, "pulse": 1.6}
		6: return {"chords": [[103.83, 130.81, 155.56, 196.0], [87.31, 103.83, 130.81, 155.56]], "arp": 0.60, "bright": 0.11, "pulse": 0.0}
		7: return {"chords": [[110.0, 130.81, 164.81, 196.0], [98.0, 123.47, 146.83, 196.0]], "arp": 0.58, "bright": 0.11, "pulse": 0.0}
		8: return {"chords": [[123.47, 146.83, 185.0, 220.0], [98.0, 123.47, 146.83, 185.0]], "arp": 0.62, "bright": 0.13, "pulse": 0.0}
		9: return {"chords": [[130.81, 155.56, 196.0, 233.08], [103.83, 130.81, 155.56, 196.0]], "arp": 0.36, "bright": 0.16, "pulse": 2.0}
		10: return {"chords": [[146.83, 185.0, 220.0, 277.18], [123.47, 146.83, 185.0, 220.0]], "arp": 0.48, "bright": 0.15, "pulse": 1.2}
		_: return {"chords": [[116.54, 146.83, 174.61, 220.0], [130.81, 146.83, 164.81, 196.0]], "arp": 0.68, "bright": 0.11, "pulse": 0.0}

func _synthesize_ambient_wav(chords: Array, arp_step: float, bright: float, pulse: float) -> AudioStreamWAV:
	var sample_hz: float = 22050.0
	var duration: float = 8.0
	var total: int = int(sample_hz * duration)
	var buffer := PackedByteArray()
	buffer.resize(total * 2)

	for i in range(total):
		var t: float = float(i) / sample_hz
		var chord_idx: int = 0 if t < 4.0 else 1
		var local_t: float = fmod(t, 4.0)
		var env: float = sin(clampf(local_t / 4.0, 0.0, 1.0) * PI)
		var pad: float = 0.0
		var notes: Array = chords[chord_idx]
		for n_idx in range(notes.size()):
			var freq: float = float(notes[n_idx])
			pad += sin(TAU * freq * t) * (0.24 if n_idx == 0 else 0.12)
			var arp_t: float = fmod(local_t, maxf(0.18, arp_step * 2.0)) - float(n_idx % 2) * arp_step * 0.5
			if arp_t > 0.0:
				pad += sin(TAU * freq * 1.5 * t) * exp(-arp_t * 3.5) * bright
		if pulse > 0.0:
			pad *= (0.78 + 0.22 * sin(TAU * pulse * t))

		var loop_fade: float = clampf(t / 0.35, 0.0, 1.0) * clampf((duration - t) / 0.35, 0.0, 1.0)
		var val: float = pad * (0.38 + 0.62 * env) * loop_fade * 0.34
		buffer.encode_s16(i * 2, int(clampi(int(val * 32767.0), -32768, 32767)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total
	stream.data = buffer
	return stream

# ================= 全套低音调磨砂质感 SFX & 物理脚步合成 =================

func _precache_sfx() -> void:
	# 全部 UI 与机关音效：降调至 65~310Hz 暖厚胸腔音域 + 低通阻尼磨砂颗粒包络，柔和耐听无刺耳高频
	_sfx_cache["step"] = _build_surface_wav("marble")
	_sfx_cache["plate"] = _build_matte_tone_wav([110.0, 165.0], 0.16, 0.42, 16.0, 520.0, 110)
	_sfx_cache["plate_latched"] = _build_matte_tone_wav([130.81, 196.0, 261.63], 0.24, 0.45, 11.0, 620.0, 112)
	_sfx_cache["plate_press"] = _build_matte_sweep_wav(168.0, 88.0, 0.14, 0.42, 480.0, 201)
	_sfx_cache["plate_release"] = _build_matte_sweep_wav(96.0, 174.0, 0.13, 0.34, 520.0, 202)
	_sfx_cache["laser"] = _build_matte_sweep_wav(245.0, 92.0, 0.22, 0.44, 680.0, 203)
	_sfx_cache["phase_wait"] = _build_matte_tone_wav([146.83, 220.0], 0.16, 0.34, 14.0, 540.0, 204)
	_sfx_cache["undo"] = _build_matte_sweep_wav(185.0, 112.0, 0.13, 0.36, 460.0, 205)
	_sfx_cache["click"] = _build_matte_tone_wav([145.0, 96.0], 0.055, 0.28, 38.0, 420.0, 206)
	_sfx_cache["hover"] = _build_matte_tone_wav([162.0], 0.045, 0.16, 44.0, 380.0, 207)
	_sfx_cache["transition"] = _build_matte_sweep_wav(110.0, 220.0, 0.34, 0.40, 580.0, 208)
	_sfx_cache["victory"] = _build_fanfare_wav()

	for st in ["water", "ice", "fabric", "wood", "marble", "sand", "grass", "crystal", "metal", "energy", "water_ice"]:
		_sfx_cache["step_" + st] = _build_surface_wav(st)

static func surface_sound_for_material(mt: int, is_ice: bool = false, is_water: bool = false) -> String:
	if is_ice:
		return "ice"
	if is_water:
		return "water"
	var family: int = mt / 6
	match family:
		0: return "water"
		1: return "fabric"
		2: return "wood"
		3: return "marble"
		4: return "sand"
		5: return "grass"
		6: return "crystal"
		7: return "metal"
		8: return "energy"
		_: return "marble"

func play_sfx(sfx_name: String) -> void:
	if is_muted or master_volume <= 0.001 or sfx_volume <= 0.001:
		return

	# Web 环境同步采用低音调磨砂 Web Audio API 物理建模（告别刺耳正弦波）
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge") and _play_web_matte_sfx(sfx_name):
		return

	if not _sfx_cache.has(sfx_name):
		return
	var p := _next_sfx_player()
	if p == null:
		return
	p.stream = _sfx_cache[sfx_name]
	p.pitch_scale = randf_range(0.95, 1.04)
	var sfx_linear := master_volume * sfx_volume
	p.volume_db = linear_to_db(maxf(0.001, sfx_linear))
	p.play()

func _is_web_eval_allowed() -> bool:
	if not (OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")):
		return false
	var win = JavaScriptBridge.get_interface("window")
	if win and str(win.__INNERSELF_ALLOW_EVAL__) == "true":
		return true
	return false

func _play_web_matte_sfx(sfx_name: String) -> bool:
	if not _is_web_eval_allowed():
		return false
	var web_vol := clampf(master_volume * sfx_volume, 0.0, 1.0)
	var js := """
	(function() {
		try {
			if (!window.AudioContext && !window.webkitAudioContext) return false;
			if (!window._innerself_actx) window._innerself_actx = new (window.AudioContext || window.webkitAudioContext)();
			var ctx = window._innerself_actx;
			if (ctx.state === 'suspended') ctx.resume();
			var t = ctx.currentTime;
			var k = '%s';
			var vol = %f;
			var pj = 0.96 + Math.random() * 0.08;

			function warmNoise(dur, cutHz, q, gAmt, atk, delay) {
				var bs = Math.max(256, Math.floor(ctx.sampleRate * dur));
				var buf = ctx.createBuffer(1, bs, ctx.sampleRate);
				var d = buf.getChannelData(0);
				var last = 0;
				for (var i = 0; i < bs; i++) {
					last = last * 0.72 + (Math.random() * 2 - 1) * 0.28; // 粉/棕暖噪
					d[i] = last;
				}
				var src = ctx.createBufferSource(); src.buffer = buf;
				var flt = ctx.createBiquadFilter(); flt.type = 'lowpass';
				flt.frequency.setValueAtTime(cutHz, t + delay); flt.Q.setValueAtTime(q, t + delay);
				var g = ctx.createGain();
				g.gain.setValueAtTime(0.0001, t + delay);
				g.gain.linearRampToValueAtTime(gAmt * vol, t + delay + atk);
				g.gain.exponentialRampToValueAtTime(0.0001, t + delay + dur);
				src.connect(flt); flt.connect(g); g.connect(ctx.destination);
				src.start(t + delay); src.stop(t + delay + dur + 0.02);
			}
			function lowTone(f0, f1, dur, gAmt, atk, delay, wave) {
				var o = ctx.createOscillator(); o.type = wave || 'sine';
				o.frequency.setValueAtTime(f0 * pj, t + delay);
				if (f1 !== f0) o.frequency.exponentialRampToValueAtTime(Math.max(28, f1 * pj), t + delay + dur);
				var flt = ctx.createBiquadFilter(); flt.type = 'lowpass'; flt.frequency.setValueAtTime(750, t + delay);
				var g = ctx.createGain();
				g.gain.setValueAtTime(0.0001, t + delay);
				g.gain.linearRampToValueAtTime(gAmt * vol, t + delay + atk);
				g.gain.exponentialRampToValueAtTime(0.0001, t + delay + dur);
				o.connect(flt); flt.connect(g); g.connect(ctx.destination);
				o.start(t + delay); o.stop(t + delay + dur + 0.02);
			}

			if (k === 'click') {
				warmNoise(0.045, 480, 0.9, 0.24, 0.004, 0);
				lowTone(145, 78, 0.05, 0.24, 0.003, 0, 'sine');
			} else if (k === 'hover') {
				warmNoise(0.035, 360, 0.7, 0.14, 0.004, 0);
				lowTone(165, 130, 0.04, 0.12, 0.003, 0, 'sine');
			} else if (k === 'undo') {
				warmNoise(0.11, 520, 0.9, 0.22, 0.008, 0);
				lowTone(190, 96, 0.13, 0.28, 0.006, 0, 'triangle');
			} else if (k === 'phase_wait') {
				warmNoise(0.10, 620, 1.2, 0.24, 0.006, 0);
				lowTone(146, 110, 0.14, 0.26, 0.008, 0, 'sine');
				lowTone(220, 165, 0.12, 0.16, 0.008, 0.03, 'sine');
			} else if (k === 'plate_press' || k === 'plate') {
				warmNoise(0.09, 540, 1.1, 0.28, 0.004, 0);
				lowTone(160, 82, 0.15, 0.34, 0.004, 0, 'sine');
			} else if (k === 'plate_release') {
				warmNoise(0.09, 580, 0.9, 0.20, 0.006, 0);
				lowTone(92, 165, 0.13, 0.26, 0.006, 0, 'sine');
			} else if (k === 'plate_latched') {
				warmNoise(0.12, 650, 1.0, 0.24, 0.006, 0);
				lowTone(130, 130, 0.20, 0.28, 0.008, 0, 'sine');
				lowTone(196, 196, 0.22, 0.22, 0.010, 0.04, 'triangle');
			} else if (k === 'laser') {
				warmNoise(0.18, 680, 1.8, 0.30, 0.008, 0);
				lowTone(240, 88, 0.20, 0.34, 0.006, 0, 'triangle');
			} else if (k === 'transition') {
				warmNoise(0.28, 560, 0.9, 0.26, 0.025, 0);
				lowTone(108, 216, 0.32, 0.28, 0.02, 0, 'sine');
			} else if (k === 'victory') {
				[130.81, 164.81, 196.0, 261.63, 329.63].forEach(function(f, idx) {
					lowTone(f, f, 0.55, 0.22, 0.018, idx * 0.15, 'triangle');
				});
				warmNoise(0.45, 580, 0.8, 0.18, 0.02, 0);
			}
			return true;
		} catch(e) { return false; }
	})();
	""" % [sfx_name, web_vol]
	JavaScriptBridge.eval(js)
	return true

## 全材质家族「低音调磨砂质感」物理脚步声回响 (Web Audio API & GDScript DSP)
func play_surface_step(surface_type: String = "wood") -> void:
	if is_muted or master_volume <= 0.001 or sfx_volume <= 0.001:
		return

	if _is_web_eval_allowed():
		var web_vol := clampf(master_volume * sfx_volume, 0.0, 1.0)
		var js_code := """
		(function() {
			try {
				if (!window.AudioContext && !window.webkitAudioContext) return;
				if (!window._innerself_actx) {
					window._innerself_actx = new (window.AudioContext || window.webkitAudioContext)();
				}
				var ctx = window._innerself_actx;
				if (ctx.state === 'suspended') ctx.resume();
				var t = ctx.currentTime;
				var st = '%s';
				var mVol = %f;
				var pj = 0.93 + Math.random() * 0.14;
				var vj = mVol * (0.90 + Math.random() * 0.18);

				// 磨砂暖颗粒噪声生成器（自回归棕粉噪 + 低通滚降抑制刺耳齿音）
				function matteGrain(dur, filterType, freq, qVal, gainAmt, attack, delay) {
					var bs = Math.max(256, Math.floor(ctx.sampleRate * dur));
					var buf = ctx.createBuffer(1, bs, ctx.sampleRate);
					var d = buf.getChannelData(0);
					var last = 0.0;
					for (var i = 0; i < bs; i++) {
						last = last * 0.68 + (Math.random() * 2 - 1) * 0.32;
						d[i] = last;
					}
					var src = ctx.createBufferSource();
					src.buffer = buf;
					var flt = ctx.createBiquadFilter();
					flt.type = filterType;
					flt.frequency.setValueAtTime(Math.min(1150, freq * pj), t + delay);
					if (qVal > 0) flt.Q.setValueAtTime(qVal, t + delay);
					var lp = ctx.createBiquadFilter();
					lp.type = 'lowpass';
					lp.frequency.setValueAtTime(1050, t + delay);
					var g = ctx.createGain();
					g.gain.setValueAtTime(0.0001, t + delay);
					g.gain.linearRampToValueAtTime(gainAmt * vj, t + delay + Math.max(0.005, attack));
					g.gain.exponentialRampToValueAtTime(0.0001, t + delay + dur);
					src.connect(flt); flt.connect(lp); lp.connect(g); g.connect(ctx.destination);
					src.start(t + delay); src.stop(t + delay + dur + 0.015);
				}

				function lowBody(fStart, fEnd, dur, gainAmt, type, delay) {
					var o = ctx.createOscillator();
					var flt = ctx.createBiquadFilter();
					flt.type = 'lowpass';
					flt.frequency.setValueAtTime(680, t + delay);
					var g = ctx.createGain();
					o.type = type || 'sine';
					o.frequency.setValueAtTime(fStart * pj, t + delay);
					if (fEnd !== fStart) o.frequency.exponentialRampToValueAtTime(Math.max(24, fEnd * pj), t + delay + dur);
					g.gain.setValueAtTime(0.0001, t + delay);
					g.gain.linearRampToValueAtTime(gainAmt * vj, t + delay + 0.005);
					g.gain.exponentialRampToValueAtTime(0.0001, t + delay + dur);
					o.connect(flt); flt.connect(g); g.connect(ctx.destination);
					o.start(t + delay); o.stop(t + delay + dur + 0.015);
				}

				if (st === 'water') {
					matteGrain(0.14, 'lowpass', 480, 1.1, 0.34, 0.010, 0.0);
					lowBody(95, 210, 0.08, 0.26, 'sine', 0.0);
					lowBody(135, 290, 0.07, 0.18, 'sine', 0.026);
				} else if (st === 'ice' || st === 'water_ice') {
					// 磨砂霜冰阻尼刮擦（移除高频刺耳玻璃音）
					matteGrain(0.09, 'bandpass', 720, 1.6, 0.30, 0.006, 0.0);
					lowBody(185, 118, 0.09, 0.28, 'triangle', 0.0);
					lowBody(290, 210, 0.07, 0.14, 'sine', 0.008);
				} else if (st === 'fabric') {
					matteGrain(0.10, 'lowpass', 260, 0.6, 0.42, 0.016, 0.0);
					lowBody(68, 38, 0.08, 0.28, 'sine', 0.0);
				} else if (st === 'wood') {
					// 厚实胡桃木/黑檀沉闷腔体共鸣
					lowBody(96, 56, 0.10, 0.44, 'sine', 0.0);
					lowBody(182, 138, 0.06, 0.22, 'triangle', 0.0);
					matteGrain(0.045, 'bandpass', 420, 1.8, 0.22, 0.005, 0.0);
				} else if (st === 'marble') {
					// 沉稳磨砂页岩落地声 + 46ms 深沉余韵
					matteGrain(0.042, 'bandpass', 580, 1.4, 0.30, 0.005, 0.0);
					lowBody(124, 62, 0.07, 0.36, 'sine', 0.0);
					lowBody(245, 175, 0.05, 0.16, 'sine', 0.0);
					matteGrain(0.036, 'lowpass', 440, 0.9, 0.12, 0.006, 0.046);
				} else if (st === 'sand') {
					// 双段低频深沙挤压搓动
					matteGrain(0.09, 'bandpass', 640, 1.0, 0.32, 0.014, 0.0);
					matteGrain(0.08, 'bandpass', 780, 1.1, 0.22, 0.012, 0.032);
					lowBody(76, 44, 0.07, 0.18, 'sine', 0.0);
				} else if (st === 'grass') {
					// 潮润苔藓泥土吸能重踏
					matteGrain(0.085, 'bandpass', 680, 0.9, 0.26, 0.012, 0.0);
					matteGrain(0.080, 'lowpass', 340, 0.7, 0.36, 0.012, 0.010);
				} else if (st === 'crystal') {
					// 温润磨砂玉石马林巴（210 / 315 / 420Hz，柔和不刺耳）
					[210, 315, 420].forEach(function(f, idx) {
						lowBody(f, f * 0.985, 0.15, 0.24 / (idx + 1), 'sine', idx * 0.008);
					});
					matteGrain(0.04, 'lowpass', 620, 0.9, 0.18, 0.005, 0.0);
				} else if (st === 'metal') {
					// 厚重磨砂铸铁/古铜钝响
					[108, 168, 265].forEach(function(f, idx) {
						lowBody(f, f * 0.96, 0.16, 0.28 / (idx * 0.7 + 1), 'triangle', 0.0);
					});
					matteGrain(0.04, 'bandpass', 560, 1.3, 0.22, 0.005, 0.0);
				} else if (st === 'energy') {
					// 低频磁悬浮脉冲踏步
					lowBody(88, 42, 0.11, 0.36, 'sine', 0.0);
					lowBody(220, 310, 0.08, 0.18, 'triangle', 0.008);
					matteGrain(0.055, 'bandpass', 520, 2.0, 0.18, 0.006, 0.014);
				}
			} catch(e) {}
		})();
		""" % [surface_type, web_vol]
		JavaScriptBridge.eval(js_code)
		return

	var p := _next_sfx_player()
	if p == null:
		return
	var wav_key := "step_%s" % surface_type
	if not _sfx_cache.has(wav_key):
		_sfx_cache[wav_key] = _build_surface_wav(surface_type)

	p.stream = _sfx_cache[wav_key]
	p.pitch_scale = randf_range(0.94, 1.05)
	var jitter_vol := randf_range(0.90, 1.08)
	var sfx_linear := master_volume * sfx_volume * jitter_vol
	p.volume_db = linear_to_db(maxf(0.001, sfx_linear))
	p.play()

func _build_surface_wav(stype: String) -> AudioStreamWAV:
	var sample_hz := 22050.0
	var duration := 0.15
	match stype:
		"water": duration = 0.17
		"ice", "water_ice": duration = 0.13
		"fabric": duration = 0.12
		"wood": duration = 0.13
		"marble": duration = 0.15
		"sand": duration = 0.15
		"grass": duration = 0.12
		"crystal": duration = 0.19
		"metal": duration = 0.19
		"energy": duration = 0.15

	var total := int(sample_hz * duration)
	var pcm := PackedByteArray()
	pcm.resize(total * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = abs(stype.hash()) + 20261125
	# 双级磨砂暖噪低通滤波器（彻底消除 1.2kHz 以上尖锐毛刺）
	var lp_deep: float = 0.0   # ~320Hz 绒毛/厚土暗噪
	var lp_matte: float = 0.0  # ~720Hz 磨砂颗粒主噪
	var bp_grit: float = 0.0   # ~880Hz 受控哑光瞬态颗粒
	var prev_matte: float = 0.0
	var out_lp: float = 0.0

	for i in range(total):
		var t := float(i) / sample_hz
		var progress := float(i) / float(total)
		var wn := rng.randf_range(-1.0, 1.0)
		lp_deep = lp_deep * 0.91 + wn * 0.09
		lp_matte = lp_matte * 0.80 + wn * 0.20
		var diff := lp_matte - prev_matte
		prev_matte = lp_matte
		bp_grit = bp_grit * 0.72 + diff * 0.28

		# 6ms 柔顺起音防止任何爆音咔哒声
		var soft_atk := clampf(t / 0.006, 0.0, 1.0)
		var val := 0.0
		match stype:
			"water":
				var splash := lp_matte * exp(-t * 20.0) * clampf(t / 0.014, 0.0, 1.0) * 0.34
				var b1 := sin(t * lerpf(95.0, 215.0, clampf(t / 0.08, 0.0, 1.0)) * TAU) * exp(-t * 30.0) * 0.28
				var b2 := 0.0
				if t >= 0.026:
					var dt2 := t - 0.026
					b2 = sin(dt2 * lerpf(135.0, 290.0, clampf(dt2 / 0.07, 0.0, 1.0)) * TAU) * exp(-dt2 * 34.0) * 0.20
				val = splash + b1 + b2

			"ice", "water_ice":
				var crunch := bp_grit * exp(-t * 36.0) * 0.42
				var frost_body := (sin(t * lerpf(185.0, 118.0, progress) * TAU) * 0.28 + sin(t * 290.0 * TAU) * 0.14) * exp(-t * 26.0)
				val = (crunch + frost_body) * soft_atk

			"fabric":
				var soft_thud := sin(t * lerpf(68.0, 38.0, progress) * TAU) * exp(-t * 26.0) * 0.34
				var velvet := lp_deep * clampf(t / 0.018, 0.0, 1.0) * exp(-t * 20.0) * 0.56
				val = soft_thud + velvet

			"wood":
				var grain := bp_grit * exp(-t * 50.0) * 0.28
				var knock := (sin(t * lerpf(96.0, 56.0, progress) * TAU) * 0.44 + sin(t * 182.0 * TAU) * 0.20) * exp(-t * 25.0)
				val = (grain + knock) * soft_atk

			"marble":
				var tap := (bp_grit * 0.34 + sin(t * lerpf(124.0, 62.0, progress) * TAU) * 0.36 + sin(t * 245.0 * TAU) * 0.14) * exp(-t * 40.0)
				var echo := 0.0
				if t >= 0.046:
					var de := t - 0.046
					echo = (lp_matte * 0.16 + sin(de * 165.0 * TAU) * 0.08) * exp(-de * 42.0)
				val = (tap + echo) * soft_atk

			"sand":
				var g1 := lp_matte * clampf(t / 0.014, 0.0, 1.0) * exp(-t * 22.0) * 0.48
				var g2 := 0.0
				if t >= 0.032:
					var ds := t - 0.032
					g2 = bp_grit * clampf(ds / 0.012, 0.0, 1.0) * exp(-ds * 24.0) * 0.28
				var sink := sin(t * lerpf(76.0, 44.0, progress) * TAU) * exp(-t * 30.0) * 0.18
				val = g1 + g2 + sink

			"grass":
				var rustle := lp_matte * sin(clampf(progress, 0.0, 1.0) * PI) * exp(-t * 16.0) * 0.36
				var turf := lp_deep * exp(-t * 22.0) * 0.42
				val = (rustle + turf) * soft_atk

			"crystal":
				var tap := lp_matte * exp(-t * 55.0) * 0.22
				var jade := (
					sin(t * 210.0 * TAU) * 0.28 * exp(-t * 14.0) +
					sin(t * 315.0 * TAU) * 0.18 * exp(-t * 18.0) +
					sin(t * 420.0 * TAU) * 0.11 * exp(-t * 24.0)
				)
				val = (tap + jade) * soft_atk

			"metal":
				var thud := bp_grit * exp(-t * 48.0) * 0.26
				var bronze := (
					sin(t * 108.0 * TAU) * 0.32 * exp(-t * 14.0) +
					sin(t * 168.0 * TAU) * 0.22 * exp(-t * 19.0) +
					sin(t * 265.0 * TAU) * 0.13 * exp(-t * 26.0)
				)
				val = (thud + bronze) * soft_atk

			"energy":
				var sub := sin(t * lerpf(88.0, 42.0, clampf(t / 0.11, 0.0, 1.0)) * TAU) * exp(-t * 20.0) * 0.38
				var hum := sin(t * lerpf(220.0, 310.0, progress) * TAU) * exp(-t * 26.0) * 0.18
				var spark := bp_grit * exp(-t * 30.0) * 0.20
				val = (sub + hum + spark) * soft_atk

			_:
				val = (sin(t * 112.0 * TAU) * 0.42 + lp_deep * 0.25) * exp(-t * 24.0) * soft_atk

		# 最终总输出柔性磨砂低通（抑制尖峰泛音）
		out_lp = out_lp * 0.32 + val * 0.68
		out_lp = clampf(out_lp, -0.92, 0.92)
		pcm.encode_s16(i * 2, int(clampi(int(out_lp * 32767.0), -32768, 32767)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = pcm
	return stream

func _build_matte_tone_wav(freqs: Array, duration: float, volume: float, decay: float, cutoff_hz: float, seed_val: int) -> AudioStreamWAV:
	var sample_hz := 22050.0
	var total := int(sample_hz * duration)
	var pcm := PackedByteArray()
	pcm.resize(total * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp_n := 0.0
	var lp_out := 0.0
	var rc_a := clampf(cutoff_hz / (cutoff_hz + sample_hz * 0.16), 0.12, 0.72)

	for i in range(total):
		var t := float(i) / sample_hz
		var atk := clampf(t / 0.006, 0.0, 1.0)
		var env := exp(-t * decay) * atk
		lp_n = lp_n * 0.84 + rng.randf_range(-1.0, 1.0) * 0.16
		var val := 0.0
		for f in freqs:
			val += sin(t * float(f) * TAU)
		val = (val / float(maxi(1, freqs.size())) * 0.82 + lp_n * 0.22) * env * volume
		lp_out = lp_out * (1.0 - rc_a) + val * rc_a
		pcm.encode_s16(i * 2, int(clampi(int(clampf(lp_out, -0.92, 0.92) * 32767.0), -32768, 32767)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = pcm
	return stream

func _build_matte_sweep_wav(from_f: float, to_f: float, duration: float, volume: float, cutoff_hz: float, seed_val: int) -> AudioStreamWAV:
	var sample_hz := 22050.0
	var total := int(sample_hz * duration)
	var pcm := PackedByteArray()
	pcm.resize(total * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp_n := 0.0
	var lp_out := 0.0
	var rc_a := clampf(cutoff_hz / (cutoff_hz + sample_hz * 0.16), 0.12, 0.72)

	for i in range(total):
		var progress := float(i) / float(maxi(1, total))
		var t := float(i) / sample_hz
		var cur_f := lerpf(from_f, to_f, progress)
		var env := sin(progress * PI)
		lp_n = lp_n * 0.84 + rng.randf_range(-1.0, 1.0) * 0.16
		var val := (sin(t * cur_f * TAU) * 0.84 + lp_n * 0.20) * env * volume
		lp_out = lp_out * (1.0 - rc_a) + val * rc_a
		pcm.encode_s16(i * 2, int(clampi(int(clampf(lp_out, -0.92, 0.92) * 32767.0), -32768, 32767)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = pcm
	return stream

func _build_fanfare_wav() -> AudioStreamWAV:
	# 低音调温暖共鸣胜利和弦 (C3, E3, G3, C4, E4) + 磨砂气音底衬
	var notes: Array = [130.81, 164.81, 196.0, 261.63, 329.63]
	var duration := 1.8
	var sample_hz := 22050.0
	var total := int(sample_hz * duration)
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	var lp_out := 0.0

	for i in range(total):
		var t := float(i) / sample_hz
		var val := 0.0
		for n_idx in range(notes.size()):
			var start_t: float = float(n_idx) * 0.16
			if t >= start_t:
				var local_t := t - start_t
				var env := exp(-local_t * 2.1) * clampf(local_t / 0.018, 0.0, 1.0)
				val += sin(local_t * float(notes[n_idx]) * TAU) * env * 0.20
		lp_out = lp_out * 0.35 + val * 0.65
		lp_out = clampf(lp_out, -0.9, 0.9)
		pcm.encode_s16(i * 2, int(clampi(int(lp_out * 32767.0), -32768, 32767)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = pcm
	return stream
