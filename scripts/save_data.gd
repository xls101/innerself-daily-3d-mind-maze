extends Node

const SAVE_PATH := "user://inner_self_v7_cube3d.json"

var data: Dictionary = {
	"version": 8,
	"unlocked_chapter": 1,
	"cleared_chapters": [],
	"unlocked_relics": [1],
	"overworld_unlocked": false,
	"language": "en",
	"master_volume": 1.0,
	"bgm_volume": 0.8,
	"sfx_volume": 0.85,
	"voice_control_enabled": false,
	"voice_threshold": 0.15,
	"haptics_enabled": true,
	"ugc_verified_count": 0,
	"unlocked_achievements": []
}

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]

func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))

func mark_chapter_cleared(chapter_id: int) -> void:
	var cleared: Array = data.get("cleared_chapters", [])
	if not cleared.has(chapter_id):
		cleared.append(chapter_id)
	data["cleared_chapters"] = cleared
	var next_ch: int = mini(10, chapter_id + 1)
	if next_ch > int(data.get("unlocked_chapter", 1)):
		data["unlocked_chapter"] = next_ch
	var relics: Array = data.get("unlocked_relics", [1])
	if chapter_id <= 9 and not relics.has(chapter_id):
		relics.append(chapter_id)
	data["unlocked_relics"] = relics
	if chapter_id >= 10:
		data["overworld_unlocked"] = true
	save_progress()
