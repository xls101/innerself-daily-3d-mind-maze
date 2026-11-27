class_name DailyStoryNarratives
extends RefCounted
## 每日心象迷宫 · 365天全量深度心理故事与多语言(中/英/日)机制通关指引库

static var _narratives_cache: Dictionary = {}
static var _loaded: bool = false

const _EN_TAGS := {
	"创伤与弥合": "Wound & Mending",
	"勇气与定力": "Courage & Stillness",
	"压抑与突破": "Release & Breakthrough",
	"坚定与专注": "Steadfast Focus",
	"孤寂与共鸣": "Solitude & Resonance",
	"宽容与自省": "Forgiveness & Reflection",
	"希望与启程": "Dawn & New Beginning",
	"执念与接纳": "Symmetry & Acceptance",
	"探索与觉知": "Depth & Awareness",
	"整合与归一": "Unity & Integration",
	"沟通与理解": "Listening Within",
	"焦虑与舒缓": "Pause & Relief",
	"脆弱与坚韧": "Fragility & Strength",
	"自足与安详": "Calm Wholeness",
	"解脱与轻盈": "Unburdened Lightness",
	"转化与蜕变": "Alchemy of Memory",
	"辨识与洞察": "Clarity & Insight",
	"边界与觉察": "Freedom in Structure",
	"迷茫与初醒": "Confusion & Awakening",
	"释然与新生": "Grace & Renewal"
}

const _EN_TITLES := {
	"面对内在冲突": "Facing Inner Conflict",
	"打破镜像执念": "Breaking the Mirror Illusion",
	"接纳停顿的勇气": "Courage to Pause",
	"未被言说的恐惧": "Unspoken Fears",
	"在规则与自由之间": "Between Rules and Freedom",
	"暗室中的微光": "Lantern in the Dark",
	"跨越深渊的桥梁": "Bridge Over the Abyss",
	"原谅迟疑的脚步": "Forgiving Hesitant Steps",
	"回音壁前的倾听": "Listening at the Echo Wall",
	"晨曦微露的期许": "First Light of Dawn",
	"放下的释重之感": "Weight Set Down",
	"重塑记忆的刻痕": "Carvings of Memory",
	"深潜无意识之海": "Diving Beneath Consciousness",
	"带着阴影继续前行": "Walking Beside Your Shadow",
	"凝视深渊的坦然": "Calmly Gazing Into Stillness",
	"独处时的丰盈": "Richness of Solitude",
	"穿越风暴的航标": "Beacon Through the Storm",
	"虚幻与真实的交叠": "Illusion & Truth Overlapping",
	"与脆弱的自己和解": "Making Peace With Vulnerability",
	"光影重合的瞬间": "Moment Light Meets Shadow"
}

const _EN_STORIES := {
	"面对内在冲突": "When True Self surges ahead while Shadow lingers behind, that tension is not an obstacle — it is your mind asking you to pause and recognize the half left unseen.",
	"打破镜像执念": "Have you insisted your shadow match every stride perfectly? True awakening begins the instant symmetry cracks open a path neither half could walk alone.",
	"接纳停顿的勇气": "We fear standing still, mistaking every wall for failure. Inside the Mind Maze, leaning against stone lets your silent shadow quietly catch up.",
	"未被言说的恐惧": "Unvoiced fears harden into closed energy gates. Only when you trust your shadow to press the distant plate can both doors swing open.",
	"在规则与自由之间": "Rules define the stone edges of the maze, yet within those firm boundaries your two steps weave their most graceful trajectory.",
	"暗室中的微光": "When the world grows quiet, your inner voice rings clearest. Turning the tower offers another angle on what seemed impassable.",
	"跨越深渊的桥梁": "Fractured memories never vanish cleanly — each crossing gathers scattered pieces back into one steady bridge.",
	"原谅迟疑的脚步": "Moves are counted, yet self-compassion has no limit. Undo never erases who you are; it gently hands you another try.",
	"回音壁前的倾听": "Every step you send across the cube returns softly in your shadow's echo. Listen closely to the part of you that rarely speaks.",
	"晨曦微露的期许": "First dawn warms the stone tiles beneath your feet. Regardless of yesterday's maze, every sunrise restores your power to realign.",
	"放下的释重之感": "Carrying heavy armor makes every tile twice as steep. Set one wall aside and notice your shadow already cleared the way.",
	"重塑记忆的刻痕": "Past scars polish into obsidian walls — no longer prisons, but anchors that help you redirect your steps.",
	"深潜无意识之海": "Descending isn't falling; it's gathering pearls hidden deep beneath routine. Every shadow step lights a new landmark.",
	"带着阴影继续前行": "The maze refreshes every midnight, just as life begins anew. You don't have to become flawless — only whole.",
	"凝视深渊的坦然": "When you stop resisting empty space between faces, your breath becomes an unshakeable anchor.",
	"独处时的丰盈": "Walking under wide starlight does not mean loneliness; once True Self and Shadow reconcile, the whole sky steadies around you.",
	"穿越风暴的航标": "Nebulae swirl and crystal shards drift, yet with eyes fixed on twin sanctuaries, your steps never stray.",
	"虚幻与真实的交叠": "Mirrors may invert direction, yet the resonance when both light and shadow meet never lies.",
	"与脆弱的自己和解": "We tuck tenderness into hidden corners, forgetting soft soil holds our deepest resilience. Hold your shadow close.",
	"光影重合的瞬间": "Final peace is never erasing darkness — it is letting light and shadow stand together at last on sacred golden tiles."
}

const _EN_TOPOS := {
	"Cube_3x3": "3x3x3 Pocket Cube",
	"Cube_4x4": "4x4x4 Cascade Cube",
	"Cube_5x5": "5x5x5 Classic Mind Cube",
	"Cube_6x6": "6x6x6 Grand Cube",
	"Cuboid_2x4x6": "2x4x6 Oblique Monolith",
	"Cuboid_3x5x6": "3x5x6 Crystal Prism",
	"Cuboid_4x2x5": "4x2x5 Asymmetric Terrace",
	"Cuboid_5x3x4": "5x3x4 Broad Sanctuary",
	"DoubleConcentric_7x5x2": "7x5x2 Twin Concentric Rings",
	"HollowRing_5x3x2": "5x3x2 Hollow Halo Corridor",
	"HollowRing_5x3x3": "5x3x3 Echo Courtyard Ring",
	"HollowRing_6x4x2": "6x4x2 Wide Cloister Ring",
	"HollowRing_6x4x3": "6x4x3 Spirit Cloister",
	"HollowRing_7x3x2": "7x3x2 Starlight Gallery",
	"StepPyramid_5x3": "5x3 Stepped Pyramid",
	"StepPyramid_6x4x2": "6x4x2 Grand Ziggurat",
	"Tower_2x2x6": "2x2x6 Twin Spire",
	"Tower_3x3x5": "3x3x5 Reflection Pillar",
	"Tower_3x3x7": "3x3x7 Insight Tower",
	"Tower_3x3x9": "3x3x9 Skyward Spire",
	"Tower_4x4x10": "4x4x10 Celestial Nexus",
	"Tower_4x4x6": "4x4x6 Citadel Column",
	"Tower_4x4x8": "4x4x8 Astral Sanctuary"
}

const _JA_TAGS := {
	"创伤与弥合": "癒やしと再生", "勇气与定力": "勇気と静寂", "压抑与突破": "解放と突破",
	"坚定与专注": "揺るがぬ集中", "孤寂与共鸣": "孤独と共鳴", "宽容与自省": "許しと内省",
	"希望与启程": "夜明けと旅立ち", "执念与接纳": "対称の解放", "探索与觉知": "深層への気づき",
	"整合与归一": "統合と調和", "沟通与理解": "内なる対話", "焦虑与舒缓": "安らぎの間合い",
	"脆弱与坚韧": "優しさと強さ", "自足与安详": "穏やかな充足", "解脱与轻盈": "軽やかな解放",
	"转化与蜕变": "記憶の昇華", "辨识与洞察": "明晰な洞察", "边界与觉察": "構造の中の自由",
	"迷茫与初醒": "迷いと目覚め", "释然与新生": "和解と再生"
}

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/daily_story_narratives.json"
	if not FileAccess.file_exists(path):
		return
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return
	var txt := fa.get_as_text()
	fa.close()
	var json_res = JSON.parse_string(txt)
	if json_res is Dictionary and json_res.has("narratives"):
		_narratives_cache = json_res["narratives"]

static func _resolve_lang(lang: String) -> String:
	if not lang.is_empty():
		return lang
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root.has_node("I18n"):
		return ml.root.get_node("I18n").get_language()
	return "zh"

static func _extract_title_suffix(zh_title: String) -> String:
	var parts := zh_title.split("·")
	var raw := parts[parts.size() - 1] if parts.size() > 1 else zh_title
	return raw.replace("》", "").strip_edges()

static func localize_entry(n: Dictionary, par: int, has_phase_shift: bool, lang: String = "") -> Dictionary:
	var resolved := _resolve_lang(lang)
	var out := n.duplicate()
	out["par"] = par
	out["has_phase_shift"] = has_phase_shift
	if resolved == "zh":
		return out

	var day_num := int(out.get("dayIndex", 0)) + 1
	var suffix := _extract_title_suffix(str(out.get("title", "")))
	var tag_zh := str(out.get("tag", ""))
	var topo_type := str(out.get("topologyType", "Cube_5x5"))

	if resolved == "en":
		var en_suf: String = _EN_TITLES.get(suffix, "Silent Alignment")
		var en_tag: String = _EN_TAGS.get(tag_zh, "Mindfulness")
		var en_topo: String = _EN_TOPOS.get(topo_type, topo_type.replace("_", " "))
		var en_story: String = _EN_STORIES.get(suffix, "Walk together across all faces of the cube. When one stops at stone, the other aligns toward your shared sanctuary.")
		var phase_txt := "Hold one self against a wall at least once to break symmetry!" if has_phase_shift else "Keep steady rhythm with crates & pressure plates."
		out["title"] = "Day %d · %s" % [day_num, en_suf]
		out["tag"] = en_tag
		out["topologyTitle"] = en_topo
		out["story"] = en_story
		out["guide"] = "[%s] Move both avatars simultaneously with fixed screen directions. Use walls & gates to break mirror lock and meet on golden goals." % en_topo
		out["phase_tip"] = "✦ Par: %d Moves | %s" % [par, phase_txt]
	elif resolved == "ja":
		var en_suf_j: String = _EN_TITLES.get(suffix, "静かな共鳴")
		var ja_tag: String = _JA_TAGS.get(tag_zh, tag_zh)
		var en_topo_j: String = _EN_TOPOS.get(topo_type, topo_type)
		out["title"] = "第%d日 · %s" % [day_num, suffix if not suffix.is_empty() else en_suf_j]
		out["tag"] = ja_tag
		out["topologyTitle"] = en_topo_j
		out["guide"] = "【%s】画面固定の方向キーで真我と影を同時に導き、壁当ての位相差で両方の聖所を揃えましょう。" % en_topo_j
		out["phase_tip"] = "✦ 本日の目安 Par: %d 手 | 壁での待機を活用して位相を調整！" % par
	return out

static func get_narrative(date_str: String, par: int, has_phase_shift: bool, lang: String = "") -> Dictionary:
	_ensure_loaded()

	if _narratives_cache.has(date_str):
		var n: Dictionary = _narratives_cache[date_str].duplicate()
		n["date"] = date_str
		return localize_entry(n, par, has_phase_shift, lang)

	var day_idx: int = abs(date_str.hash()) % 365
	var fallback := {
		"dayId": date_str,
		"date": date_str,
		"dayIndex": day_idx,
		"title": "《第 %d 日 · 晨曦微露的期许》" % (day_idx + 1),
		"tag": "希望与启程",
		"par": par,
		"topologyType": "Cube_5x5",
		"topologyTitle": "5x5x5 经典魔方",
		"story": "当第一缕曙光刺破夜幕，迷宫的地砖泛起温润的微光。无论昨日经历了怎样的迷茫，每一个黎明都赋予我们重新对齐心念的权力。",
		"guide": "【机制指引】注意二人镜像移动与障碍阻隔。善用蹭墙等待，打破初始相对相位锁定，协同抵达心核圣所。",
		"phase_tip": "✦ 本日黄金 Par: %d 步 | 保持步调节奏，注意踏板与机关配合。" % par,
		"has_phase_shift": has_phase_shift
	}
	return localize_entry(fallback, par, has_phase_shift, lang)
