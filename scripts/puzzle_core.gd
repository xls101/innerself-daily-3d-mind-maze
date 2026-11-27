class_name PuzzleCore
extends RefCounted
## V9 纯 3D 六面多层魔方解谜引擎：消除边角重叠、增加明确阻挡原因反馈、支持跨棱行走、切层旋转、内心潜入与穿心光束。

signal state_changed
signal ability_cast(ability_id: String, success: bool)
signal out_of_steps
signal story_toast(msg: String)
signal phase_shifted(who: String)
signal win

const GRID_N: int = 5
const HALF_EXTENT: float = 2.62
const CELL_STEP: float = 0.96

var chapter_id: int = 1
var floors: Dictionary = {}
var water_tiles: Dictionary = {}
var thorns: Dictionary = {}
var stakes: Dictionary = {}
var braziers: Dictionary = {}
var obsidian_ice: Dictionary = {}
var portals: Dictionary = {}
var fragile_tiles: Dictionary = {}
var drop_rifts: Dictionary = {}
var need_all_plates: bool = false
var blocks: Array[String] = []
var plates: Array[String] = []
var gates: Array[String] = []
var gates_open: bool = false

var real_pos: Dictionary = {"face": 0, "x": 1, "y": 3}
var shadow_pos: Dictionary = {"face": 2, "x": 3, "y": 3}
var target_real: Dictionary = {"face": 0, "x": 3, "y": 1}
var target_shadow: Dictionary = {"face": 2, "x": 1, "y": 1}
var last_dir: Vector2i = Vector2i.UP

var steps_taken: int = 0
var max_steps: int = 22
var remaining_steps: int = 22
var frozen_turns: int = 0
var slice_rot_deg: float = 0.0
var history: Array[Dictionary] = []

static func key_of(c: Dictionary) -> String:
	return "%d:%d:%d" % [int(c["face"]), int(c["x"]), int(c["y"])]

static func parse_key(k: String) -> Dictionary:
	var parts: PackedStringArray = k.split(":")
	return {"face": int(parts[0]), "x": int(parts[1]), "y": int(parts[2])}

static func face_basis(face: int) -> Dictionary:
	match face:
		0: return {"center": Vector3(0, 0, HALF_EXTENT), "right": Vector3(1, 0, 0), "up": Vector3(0, 1, 0), "normal": Vector3(0, 0, 1)}
		1: return {"center": Vector3(HALF_EXTENT, 0, 0), "right": Vector3(0, 0, -1), "up": Vector3(0, 1, 0), "normal": Vector3(1, 0, 0)}
		2: return {"center": Vector3(0, 0, -HALF_EXTENT), "right": Vector3(-1, 0, 0), "up": Vector3(0, 1, 0), "normal": Vector3(0, 0, -1)}
		3: return {"center": Vector3(-HALF_EXTENT, 0, 0), "right": Vector3(0, 0, 1), "up": Vector3(0, 1, 0), "normal": Vector3(-1, 0, 0)}
		4: return {"center": Vector3(0, HALF_EXTENT, 0), "right": Vector3(1, 0, 0), "up": Vector3(0, 0, -1), "normal": Vector3(0, 1, 0)}
		5: return {"center": Vector3(0, -HALF_EXTENT, 0), "right": Vector3(1, 0, 0), "up": Vector3(0, 0, 1), "normal": Vector3(0, -1, 0)}
		6: # INNER_SHALLOW 浅层心象 · 回音层 (Y = +1.15，宽敞挑高无穿模)
			return {"center": Vector3(0, 1.15, 0), "right": Vector3(1, 0, 0), "up": Vector3(0, 0, -1), "normal": Vector3(0, 1, 0)}
		7: # INNER_SANCTUM 深层潜意识 · 本真圣所 (Y = -1.15，层间距 2.30 无穿模)
			return {"center": Vector3(0, -1.15, 0), "right": Vector3(1, 0, 0), "up": Vector3(0, 0, -1), "normal": Vector3(0, 1, 0)}
		_: return {"center": Vector3(0, 0, 0), "right": Vector3(1, 0, 0), "up": Vector3(0, 0, -1), "normal": Vector3(0, 1, 0)}

static func cell_to_world(c: Dictionary, lift: float = 0.0) -> Vector3:
	var b: Dictionary = face_basis(int(c["face"]))
	var u: float = float(int(c["x"]) - 2) * CELL_STEP
	var v: float = float(2 - int(c["y"])) * CELL_STEP
	var center: Vector3 = b["center"]
	var right: Vector3 = b["right"]
	var up: Vector3 = b["up"]
	var normal: Vector3 = b["normal"]
	return center + right * u + up * v + normal * lift

func load_level(lv: Dictionary) -> void:
	chapter_id = int(lv.get("chapter", 1))
	floors.clear()
	water_tiles.clear()
	thorns.clear()
	stakes.clear()
	braziers.clear()
	obsidian_ice.clear()
	portals.clear()
	fragile_tiles.clear()
	drop_rifts.clear()
	blocks.clear()
	plates.clear()
	gates.clear()
	history.clear()
	need_all_plates = bool(lv.get("need_all_plates", false))

	for c in lv.get("floors", []): floors[key_of(c)] = true
	for c in lv.get("water", []): water_tiles[key_of(c)] = true
	for c in lv.get("thorns", []): thorns[key_of(c)] = true
	for c in lv.get("stakes", []): stakes[key_of(c)] = true
	for c in lv.get("braziers", []): braziers[key_of(c)] = false
	for c in lv.get("obsidian_ice", []): obsidian_ice[key_of(c)] = true
	if lv.has("portals"):
		var p_data = lv["portals"]
		if p_data is Dictionary:
			for src_k in p_data.keys():
				var dst_val = p_data[src_k]
				var sk: String = key_of(src_k) if src_k is Dictionary else str(src_k)
				portals[sk] = dst_val
		elif p_data is Array:
			for c in p_data:
				portals[key_of(c)] = {"face": 6, "x": int(c["x"]), "y": int(c["y"])}
	for c in lv.get("fragile", []): fragile_tiles[key_of(c)] = true
	for c in lv.get("drop_rifts", []): drop_rifts[key_of(c)] = true
	for c in lv.get("blocks", []): blocks.append(key_of(c))
	for c in lv.get("plates", []): plates.append(key_of(c))
	for c in lv.get("gates", []): gates.append(key_of(c))

	gates_open = gates.is_empty()
	real_pos = lv["start_real"].duplicate()
	shadow_pos = lv["start_shadow"].duplicate()
	target_real = lv["target_real"].duplicate()
	target_shadow = lv["target_shadow"].duplicate()
	max_steps = int(lv.get("max_steps", 22))
	remaining_steps = max_steps
	steps_taken = 0
	frozen_turns = 0
	slice_rot_deg = 0.0
	_update_plates()

func _block_reason(c: Dictionary, is_shadow_actor: bool) -> String:
	var k: String = key_of(c)
	var who: String = "Shadow Self" if is_shadow_actor else "True Self"
	if not floors.get(k, false):
		return "%s faces an open void and cannot step there." % who
	if thorns.get(k, false):
		return "%s is blocked by crimson thorns." % who
	if obsidian_ice.get(k, false):
		return "%s is blocked by obsidian ice." % who
	if gates.has(k) and not gates_open:
		return "Laser gate is locked — move a character or crate onto the plate!"
	if water_tiles.get(k, false) and frozen_turns <= 0:
		return "%s faces deep water." % who
	return ""

func _is_walkable(c: Dictionary) -> bool:
	return _block_reason(c, false) == ""

func step_across_cube(c: Dictionary, dir: Vector2i) -> Dictionary:
	var f: int = int(c["face"])
	var nx: int = int(c["x"]) + dir.x
	var ny: int = int(c["y"]) + dir.y
	if nx >= 0 and nx < GRID_N and ny >= 0 and ny < GRID_N:
		return {"face": f, "x": nx, "y": ny}
	if f >= 6:
		return c.duplicate()

	var b: Dictionary = face_basis(f)
	var step_3d: Vector3 = (b["right"] * float(dir.x)) - (b["up"] * float(dir.y))
	var old_n: Vector3 = b["normal"]
	var best_face: int = f
	var best_dot: float = -2.0
	for cand in range(6):
		var cn: Vector3 = face_basis(cand)["normal"]
		var d: float = cn.dot(step_3d)
		if d > best_dot:
			best_dot = d
			best_face = cand

	var nb: Dictionary = face_basis(best_face)
	var old_u: float = float(int(c["x"]) - 2)
	var old_v: float = float(2 - int(c["y"]))
	var world_edge_pt: Vector3 = b["right"] * old_u + b["up"] * old_v + old_n * 2.0 + step_3d * 0.5
	var proj_x: int = clampi(int(round(world_edge_pt.dot(nb["right"]) + 2.0)), 0, 4)
	var proj_y: int = clampi(int(round(2.0 - world_edge_pt.dot(nb["up"]))), 0, 4)
	return {"face": best_face, "x": proj_x, "y": proj_y}

func push_snapshot() -> void:
	history.append({
		"real": real_pos.duplicate(),
		"shadow": shadow_pos.duplicate(),
		"steps": steps_taken,
		"rem": remaining_steps,
		"frozen": frozen_turns,
		"slice": slice_rot_deg,
		"blocks": blocks.duplicate(),
		"braziers": braziers.duplicate(),
		"ice": obsidian_ice.duplicate(),
		"gates_open": gates_open,
		"floors": floors.duplicate()
	})

func undo() -> bool:
	if history.is_empty():
		story_toast.emit("Already at the starting state.")
		return false
	var snap: Dictionary = history.pop_back()
	real_pos = snap["real"]
	shadow_pos = snap["shadow"]
	steps_taken = int(snap["steps"])
	remaining_steps = int(snap["rem"])
	frozen_turns = int(snap["frozen"])
	slice_rot_deg = float(snap["slice"])
	blocks = snap["blocks"]
	braziers = snap["braziers"]
	obsidian_ice = snap["ice"]
	gates_open = bool(snap["gates_open"])
	floors = snap["floors"]
	story_toast.emit("Reverted 1 move.")
	state_changed.emit()
	return true

func move(dir: Vector2i) -> bool:
	last_dir = dir

	# 1. 判定真我目标格 (Hero)
	var cand_real: Dictionary = step_across_cube(real_pos, dir)
	var rk: String = key_of(cand_real)
	var r_blocked: bool = false
	var r_reason: String = ""
	var box_push_from: String = ""
	var box_push_to: String = ""
	var box_rift_drop: bool = false

	if blocks.has(rk):
		var blk_dest: Dictionary = step_across_cube(cand_real, dir)
		var bk: String = key_of(blk_dest)
		if drop_rifts.get(bk, false):
			box_push_from = rk
			box_push_to = bk
			box_rift_drop = true
		else:
			var blk_err: String = _block_reason(blk_dest, false)
			if blk_err != "" or blocks.has(bk):
				r_blocked = true
				r_reason = "Crate path is blocked!"
			else:
				box_push_from = rk
				box_push_to = bk
	else:
		var r_err: String = _block_reason(cand_real, false)
		if r_err != "":
			r_blocked = true
			r_reason = r_err

	var next_real: Dictionary = real_pos if r_blocked else cand_real

	# 2. 判定心影目标格 (Shadow: 水平反向 -dir.x, 垂直同向 dir.y)
	var s_dir := Vector2i(-dir.x, dir.y)
	var cand_shadow: Dictionary = step_across_cube(shadow_pos, s_dir)
	var sk: String = key_of(cand_shadow)
	var s_blocked: bool = false
	var s_reason: String = ""

	if blocks.has(sk):
		# 心影无法推动滑块
		s_blocked = true
		s_reason = "Shadow Self cannot push crates."
	else:
		var s_err: String = _block_reason(cand_shadow, true)
		if s_err != "":
			s_blocked = true
			s_reason = s_err

	var next_shadow: Dictionary = shadow_pos if s_blocked else cand_shadow

	# 3. 双方均受阻：整步判定为非法，原子回滚且不消耗步数 (Cost 0)
	if r_blocked and s_blocked:
		var err_msg: String = r_reason if r_reason != "" else s_reason
		story_toast.emit(err_msg)
		return false

	# 4. 判定机制：角色与影子可以自由重叠共处于同一格
	var is_overlapping: bool = (key_of(next_real) == key_of(next_shadow))
	if is_overlapping and key_of(real_pos) != key_of(shadow_pos):
		story_toast.emit("✦ Convergence: True Self & Shadow Self aligned!")

	# 记录状态快照以支持无限撤销
	push_snapshot()

	# 5. 蹭墙调相反馈：单侧受阻时，受阻方等待，另一侧前行 (Cost 1，相位打破)
	if r_blocked:
		phase_shifted.emit("hero_waited")
		story_toast.emit("Wall-Rub! True Self held while Shadow Self moved.")
	elif s_blocked:
		phase_shifted.emit("shadow_waited")
		story_toast.emit("Wall-Rub! Shadow Self held while True Self moved.")

	# 6. 执行推箱逻辑
	if box_push_from != "":
		if box_rift_drop:
			blocks.erase(box_push_from)
			var land_k: String = "7:%d:%d" % [int(parse_key(box_push_to)["x"]), int(parse_key(box_push_to)["y"])]
			floors[land_k] = true
			story_toast.emit("Crate fell into the rift, forming a bridge below.")
		else:
			var bi: int = blocks.find(box_push_from)
			if bi >= 0:
				blocks[bi] = box_push_to

	# 7. 更新双方位置
	var prev_rk: String = key_of(real_pos)
	real_pos = next_real
	shadow_pos = next_shadow

	# 折跃门传送
	var r_dest = portals.get(key_of(real_pos), null)
	if r_dest != null:
		real_pos = r_dest.duplicate()
		story_toast.emit("Warped through spatial portal.")
	var s_dest = portals.get(key_of(shadow_pos), null)
	if s_dest != null:
		shadow_pos = s_dest.duplicate()

	# 易碎地块踩踏碎裂
	if not r_blocked and fragile_tiles.get(prev_rk, false):
		floors[prev_rk] = false
		fragile_tiles.erase(prev_rk)

	# 水面凝冰一滑到底
	if not r_blocked:
		var guard: int = 0
		while frozen_turns > 0 and water_tiles.get(key_of(real_pos), false) and guard < 10:
			guard += 1
			var slide_r: Dictionary = step_across_cube(real_pos, dir)
			if _is_walkable(slide_r) and not blocks.has(key_of(slide_r)):
				real_pos = slide_r
			else:
				break

	# 8. 步数统计与机关状态刷新（移除惩罚性步数死亡，步数作为评价与勋章计分）
	steps_taken += 1
	if remaining_steps > 0:
		remaining_steps -= 1
	if frozen_turns > 0:
		frozen_turns -= 1

	_update_plates()
	state_changed.emit()

	if is_win():
		win.emit()

	return true

func cast_ability(ability_id: String) -> bool:
	# 比赛精简版内联共振消耗，移除对剧情注册表 MindShadowRegistry 的依赖
	var cost: int = 2
	if ability_id.is_empty():
		cost = 0
	if remaining_steps < cost:
		story_toast.emit("Not enough moves left (%d required)." % cost)
		ability_cast.emit(ability_id, false)
		return false

	push_snapshot()
	var ok: bool = false
	match ability_id:
		"ice_blue":
			frozen_turns = 3
			ok = true
			story_toast.emit("Frost Pulse: Water frozen for 3 turns.")
		"emerald":
			var probe: Dictionary = real_pos.duplicate()
			for _i in range(4):
				probe = step_across_cube(probe, last_dir)
				if stakes.get(key_of(probe), false):
					real_pos = probe
					ok = true
					story_toast.emit("Vine Grapple latched onto opposite post.")
					break
			if not ok:
				var hop: Dictionary = step_across_cube(step_across_cube(real_pos, last_dir), last_dir)
				if _is_walkable(hop):
					real_pos = hop
					ok = true
					story_toast.emit("Vine Grapple leaped 2 tiles ahead.")
				else:
					story_toast.emit("No grapple anchor ahead.")
		"molten_gold":
			for bk in braziers.keys():
				braziers[bk] = true
			for ik in obsidian_ice.keys():
				obsidian_ice[ik] = false
			ok = not braziers.is_empty() or not obsidian_ice.is_empty()
			if ok:
				story_toast.emit("Molten Pulse ignited braziers and cleared ice.")
			else:
				story_toast.emit("No obsidian ice to melt in this puzzle.")
		"slice_rotate":
			_rotate_middle_slice()
			ok = true
			story_toast.emit("Cube mid-layer rotated 90°.")
		"void_swap":
			var tmp: Dictionary = real_pos.duplicate()
			real_pos = shadow_pos.duplicate()
			shadow_pos = tmp
			ok = true
			story_toast.emit("Void Swap: True Self & Shadow traded places.")
		"core_dive":
			var target: Dictionary
			if int(real_pos["face"]) < 6:
				target = {"face": 6, "x": int(real_pos["x"]), "y": int(real_pos["y"])}
			elif int(real_pos["face"]) == 6 and floors.has(key_of({"face": 7, "x": int(real_pos["x"]), "y": int(real_pos["y"])})):
				target = {"face": 7, "x": int(real_pos["x"]), "y": int(real_pos["y"])}
			else:
				target = {"face": 0, "x": int(real_pos["x"]), "y": int(real_pos["y"])}
			if floors.get(key_of(target), false):
				real_pos = target
				ok = true
				if int(target["face"]) == 6:
					story_toast.emit("Dived into Echo Layer.")
				elif int(target["face"]) == 7:
					story_toast.emit("Dived into Inner Sanctuary.")
				else:
					story_toast.emit("Returned to outer cube face.")
			else:
				story_toast.emit("No connecting path in target layer.")
		_:
			_rotate_middle_slice()
			ok = true

	if ok:
		steps_taken += cost
		remaining_steps = maxi(0, remaining_steps - cost)
		_update_plates()
		state_changed.emit()
		if is_win():
			win.emit()
	else:
		history.pop_back()

	ability_cast.emit(ability_id, ok)
	return ok

func _rotate_middle_slice() -> void:
	slice_rot_deg = fmod(slice_rot_deg + 90.0, 360.0)
	var new_floors: Dictionary = floors.duplicate()
	for y in [1, 2, 3]:
		for x in range(5):
			for f in range(4):
				var next_f: int = (f + 1) % 4
				var src_k: String = "%d:%d:%d" % [f, x, y]
				var dst_k: String = "%d:%d:%d" % [next_f, x, y]
				new_floors[dst_k] = floors.get(src_k, false)
	floors = new_floors
	for bi in range(blocks.size()):
		var bp: Dictionary = parse_key(blocks[bi])
		if int(bp["face"]) < 4 and int(bp["y"]) in [1, 2, 3]:
			bp["face"] = (int(bp["face"]) + 1) % 4
			blocks[bi] = key_of(bp)
	if int(real_pos["face"]) < 4 and int(real_pos["y"]) in [1, 2, 3]:
		real_pos["face"] = (int(real_pos["face"]) + 1) % 4
	if int(shadow_pos["face"]) < 4 and int(shadow_pos["y"]) in [1, 2, 3]:
		shadow_pos["face"] = (int(shadow_pos["face"]) + 1) % 4

func _update_plates() -> void:
	if gates.is_empty():
		gates_open = true
		return
	var rk: String = key_of(real_pos)
	var sk: String = key_of(shadow_pos)
	if need_all_plates:
		var all_on: bool = true
		for pk in plates:
			if rk != pk and sk != pk and not blocks.has(pk):
				all_on = false
				break
		gates_open = all_on
	else:
		var pressed: bool = false
		for pk in plates:
			if rk == pk or sk == pk or blocks.has(pk):
				pressed = true
				break
		gates_open = pressed

func is_win() -> bool:
	return key_of(real_pos) == key_of(target_real) and key_of(shadow_pos) == key_of(target_shadow)

# ==============================================================================
# Reddit Devvit & Daily Mind Maze Discrete Solver/Verification Authority
# ==============================================================================

const DIR_VECTORS: Dictionary = {
	"N": Vector2i(0, -1),
	"S": Vector2i(0, 1),
	"E": Vector2i(1, 0),
	"W": Vector2i(-1, 0),
}

const OPPOSITE_DIR: Dictionary = {
	"N": "S",
	"S": "N",
	"E": "W",
	"W": "E",
}

const SHADOW_DIR_MAP: Dictionary = {
	"N": "N",
	"S": "S",
	"E": "W",
	"W": "E",
}

class Topology:
	var name: String = ""
	var cells: Dictionary = {} # cell_id -> {id, surface, u, v, neighbors}

	func _init(p_name: String):
		name = p_name

	func add_cell(cell_id: String, surface: int, u: int, v: int) -> void:
		cells[cell_id] = {
			"id": cell_id,
			"surface": surface,
			"u": u,
			"v": v,
			"neighbors": {},
		}

	func link(from_id: String, from_dir: String, to_id: String, to_dir: String) -> void:
		cells[from_id]["neighbors"][from_dir] = [to_id, to_dir]
		var rev_to = OPPOSITE_DIR[to_dir]
		var rev_from = OPPOSITE_DIR[from_dir]
		cells[to_id]["neighbors"][rev_to] = [from_id, rev_from]

	func get_neighbor(cell_id: String, direction: String) -> Variant:
		if not cells.has(cell_id):
			return null
		return cells[cell_id]["neighbors"].get(direction, null)

static func create_cube_topology(size: int = 5) -> Topology:
	var topo = Topology.new("Cube_%dx%d" % [size, size])
	var cid = func(f: int, u: int, v: int) -> String:
		return "f%d_%d_%d" % [f, u, v]

	for f in range(6):
		for u in range(size):
			for v in range(size):
				topo.add_cell(cid.call(f, u, v), f, u, v)

	for f in range(6):
		for u in range(size):
			for v in range(size):
				var curr = cid.call(f, u, v)
				if u + 1 < size:
					topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < size:
					topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	for v in range(size):
		topo.link(cid.call(0, size - 1, v), "E", cid.call(1, 0, v), "E")
		topo.link(cid.call(1, size - 1, v), "E", cid.call(2, 0, v), "E")
		topo.link(cid.call(2, size - 1, v), "E", cid.call(3, 0, v), "E")
		topo.link(cid.call(3, size - 1, v), "E", cid.call(0, 0, v), "E")

	for u in range(size):
		topo.link(cid.call(4, u, size - 1), "S", cid.call(0, u, 0), "S")
		topo.link(cid.call(4, u, 0), "N", cid.call(2, size - 1 - u, 0), "S")
	for v in range(size):
		topo.link(cid.call(4, size - 1, v), "E", cid.call(1, size - 1 - v, 0), "S")
		topo.link(cid.call(4, 0, v), "W", cid.call(3, v, 0), "S")

	for u in range(size):
		topo.link(cid.call(5, u, 0), "N", cid.call(0, u, size - 1), "N")
		topo.link(cid.call(5, u, size - 1), "S", cid.call(2, size - 1 - u, size - 1), "N")
	for v in range(size):
		topo.link(cid.call(5, size - 1, v), "E", cid.call(1, v, size - 1), "N")
		topo.link(cid.call(5, 0, v), "W", cid.call(3, size - 1 - v, size - 1), "N")

	return topo

static func create_ring_topology(w: int = 5, inner_w: int = 3, h: int = 3) -> Topology:
	var topo = Topology.new("Ring_%dx%dx%d" % [w, inner_w, h])
	var cid = func(f: int, u: int, v: int) -> String:
		return "r%d_%d_%d" % [f, u, v]

	for f in range(4):
		for u in range(w):
			for v in range(h):
				topo.add_cell(cid.call(f, u, v), f, u, v)

	for f in range(4, 8):
		for u in range(inner_w):
			for v in range(h):
				topo.add_cell(cid.call(f, u, v), f, u, v)

	for f in range(8, 12):
		for u in range(inner_w):
			topo.add_cell(cid.call(f, u, 0), f, u, 0)

	for f in range(4):
		for u in range(w):
			for v in range(h):
				var curr = cid.call(f, u, v)
				if u + 1 < w: topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < h: topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	for f in range(4, 8):
		for u in range(inner_w):
			for v in range(h):
				var curr = cid.call(f, u, v)
				if u + 1 < inner_w: topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < h: topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	# Internal links: Bridge corridors
	for f in range(8, 12):
		for u in range(inner_w - 1):
			topo.link(cid.call(f, u, 0), "E", cid.call(f, u + 1, 0), "E")

	for v in range(h):
		topo.link(cid.call(0, w - 1, v), "E", cid.call(1, 0, v), "E")
		topo.link(cid.call(1, w - 1, v), "E", cid.call(2, 0, v), "E")
		topo.link(cid.call(2, w - 1, v), "E", cid.call(3, 0, v), "E")
		topo.link(cid.call(3, w - 1, v), "E", cid.call(0, 0, v), "E")

	for v in range(h):
		topo.link(cid.call(4, inner_w - 1, v), "E", cid.call(5, 0, v), "E")
		topo.link(cid.call(5, inner_w - 1, v), "E", cid.call(6, 0, v), "E")
		topo.link(cid.call(6, inner_w - 1, v), "E", cid.call(7, 0, v), "E")
		topo.link(cid.call(7, inner_w - 1, v), "E", cid.call(4, 0, v), "E")

	for i in range(4):
		var out_f: int = i
		var top_f: int = 8 + i
		var inn_f: int = 4 + i
		for u in range(inner_w):
			topo.link(cid.call(out_f, u + 1, 0), "N", cid.call(top_f, u, 0), "N")
			topo.link(cid.call(top_f, u, 0), "N", cid.call(inn_f, u, 0), "S")

	topo.link(cid.call(0, 2, h - 1), "S", cid.call(4, 1, h - 1), "N")
	topo.link(cid.call(2, 2, h - 1), "S", cid.call(6, 1, h - 1), "N")
	return topo

static func create_pyramid_topology() -> Topology:
	var topo = Topology.new("StepPyramid_4Tiers")
	var cid = func(tier: int, f: int, u: int) -> String:
		return "p%d_%d_%d" % [tier, f, u]

	var tier_sizes = [7, 5, 3]
	for tier in range(tier_sizes.size()):
		var sz: int = tier_sizes[tier]
		for f in range(4):
			for u in range(sz):
				topo.add_cell(cid.call(tier, f, u), tier * 4 + f, u, 0)
	topo.add_cell("p3_0_0", 12, 0, 0)

	for tier in range(tier_sizes.size()):
		var sz: int = tier_sizes[tier]
		for f in range(4):
			for u in range(sz):
				var curr = cid.call(tier, f, u)
				if u + 1 < sz:
					topo.link(curr, "E", cid.call(tier, f, u + 1), "E")
			topo.link(cid.call(tier, f, sz - 1), "E", cid.call(tier, (f + 1) % 4, 0), "E")

	for f in range(4):
		for u in range(5):
			topo.link(cid.call(0, f, u + 1), "N", cid.call(1, f, u), "N")
	for f in range(4):
		for u in range(3):
			topo.link(cid.call(1, f, u + 1), "N", cid.call(2, f, u), "N")

	topo.link(cid.call(2, 0, 1), "N", "p3_0_0", "N")
	topo.link(cid.call(2, 1, 1), "N", "p3_0_0", "W")
	topo.link(cid.call(2, 2, 1), "N", "p3_0_0", "S")
	topo.link(cid.call(2, 3, 1), "N", "p3_0_0", "E")
	return topo

static func create_topology_by_type(type_name: String) -> Topology:
	if type_name.begins_with("Tower"):
		var tw_w := 3
		var tw_h := 9
		var parts := type_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				tw_w = int(dim_parts[0])
				tw_h = int(dim_parts[2])
		return create_tower_topology(tw_w, tw_h)
	elif type_name.begins_with("Cuboid"):
		var cw := 4
		var cd := 2
		var ch := 5
		var parts := type_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				cw = int(dim_parts[0])
				cd = int(dim_parts[1])
				ch = int(dim_parts[2])
		return create_cuboid_topology(cw, cd, ch)
	elif type_name.begins_with("Ring") or type_name.begins_with("Hollow") or type_name.begins_with("Double"):
		var rw := 5
		var ri := 3
		var rh := 3
		var parts := type_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				rw = int(dim_parts[0])
				ri = int(dim_parts[1])
				rh = int(dim_parts[2])
		return create_ring_topology(rw, ri, rh)
	elif type_name.begins_with("Pyramid") or type_name.begins_with("Step"):
		return create_pyramid_topology()
	else:
		var c_sz := 5
		var parts := type_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 1 and dim_parts[0].is_valid_int():
				c_sz = int(dim_parts[0])
		return create_cube_topology(c_sz)

static func create_cuboid_topology(w: int = 4, d: int = 2, h: int = 5) -> Topology:
	var topo = Topology.new("Cuboid_%dx%dx%d" % [w, d, h])
	var cid = func(f: int, u: int, v: int) -> String:
		return "cb%d_%d_%d" % [f, u, v]

	# Faces 0 (Front: w x h), 1 (Right: d x h), 2 (Back: w x h), 3 (Left: d x h)
	for f in [0, 2]:
		for u in range(w):
			for v in range(h):
				topo.add_cell(cid.call(f, u, v), f, u, v)
	for f in [1, 3]:
		for u in range(d):
			for v in range(h):
				topo.add_cell(cid.call(f, u, v), f, u, v)
	# Faces 4 (Top: w x d), 5 (Bottom: w x d)
	for f in [4, 5]:
		for u in range(w):
			for v in range(d):
				topo.add_cell(cid.call(f, u, v), f, u, v)

	# Intra-face links
	for f in [0, 2]:
		for u in range(w):
			for v in range(h):
				var curr = cid.call(f, u, v)
				if u + 1 < w: topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < h: topo.link(curr, "S", cid.call(f, u, v + 1), "S")
	for f in [1, 3]:
		for u in range(d):
			for v in range(h):
				var curr = cid.call(f, u, v)
				if u + 1 < d: topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < h: topo.link(curr, "S", cid.call(f, u, v + 1), "S")
	for f in [4, 5]:
		for u in range(w):
			for v in range(d):
				var curr = cid.call(f, u, v)
				if u + 1 < w: topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < d: topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	# Seams between vertical faces 0, 1, 2, 3
	for v in range(h):
		topo.link(cid.call(0, w - 1, v), "E", cid.call(1, 0, v), "E")
		topo.link(cid.call(1, d - 1, v), "E", cid.call(2, 0, v), "E")
		topo.link(cid.call(2, w - 1, v), "E", cid.call(3, 0, v), "E")
		topo.link(cid.call(3, d - 1, v), "E", cid.call(0, 0, v), "E")

	# Top face 4 (w x d) seams
	for u in range(w):
		topo.link(cid.call(4, u, d - 1), "S", cid.call(0, u, 0), "S")
		topo.link(cid.call(4, u, 0), "N", cid.call(2, w - 1 - u, 0), "S")
	for v in range(d):
		topo.link(cid.call(4, w - 1, v), "E", cid.call(1, d - 1 - v, 0), "S")
		topo.link(cid.call(4, 0, v), "W", cid.call(3, v, 0), "S")

	# Bottom face 5 (w x d) seams
	for u in range(w):
		topo.link(cid.call(5, u, 0), "N", cid.call(0, u, h - 1), "N")
		topo.link(cid.call(5, u, d - 1), "S", cid.call(2, w - 1 - u, h - 1), "N")
	for v in range(d):
		topo.link(cid.call(5, w - 1, v), "E", cid.call(1, v, h - 1), "N")
		topo.link(cid.call(5, 0, v), "W", cid.call(3, d - 1 - v, h - 1), "N")

	return topo

static func create_tower_topology(w: int = 3, h: int = 9) -> Topology:
	var topo = Topology.new("Tower_%dx%dx%d" % [w, w, h])
	var cid = func(f: int, u: int, v: int) -> String:
		return "t%d_%d_%d" % [f, u, v]

	for f in range(4):
		for u in range(w):
			for v in range(h):
				topo.add_cell(cid.call(f, u, v), f, u, v)
	for f in [4, 5]:
		for u in range(w):
			for v in range(w):
				topo.add_cell(cid.call(f, u, v), f, u, v)

	for f in range(4):
		for u in range(w):
			for v in range(h):
				var curr = cid.call(f, u, v)
				if u + 1 < w:
					topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < h:
					topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	for f in [4, 5]:
		for u in range(w):
			for v in range(w):
				var curr = cid.call(f, u, v)
				if u + 1 < w:
					topo.link(curr, "E", cid.call(f, u + 1, v), "E")
				if v + 1 < w:
					topo.link(curr, "S", cid.call(f, u, v + 1), "S")

	for v in range(h):
		topo.link(cid.call(0, w - 1, v), "E", cid.call(1, 0, v), "E")
		topo.link(cid.call(1, w - 1, v), "E", cid.call(2, 0, v), "E")
		topo.link(cid.call(2, w - 1, v), "E", cid.call(3, 0, v), "E")
		topo.link(cid.call(3, w - 1, v), "E", cid.call(0, 0, v), "E")

	for u in range(w):
		topo.link(cid.call(4, u, w - 1), "S", cid.call(0, u, 0), "S")
		topo.link(cid.call(4, u, 0), "N", cid.call(2, w - 1 - u, 0), "S")
	for v in range(w):
		topo.link(cid.call(4, w - 1, v), "E", cid.call(1, w - 1 - v, 0), "S")
		topo.link(cid.call(4, 0, v), "W", cid.call(3, v, 0), "S")

	for u in range(w):
		topo.link(cid.call(5, u, 0), "N", cid.call(0, u, h - 1), "N")
		topo.link(cid.call(5, u, w - 1), "S", cid.call(2, w - 1 - u, h - 1), "N")
	for v in range(w):
		topo.link(cid.call(5, w - 1, v), "E", cid.call(1, v, h - 1), "N")
		topo.link(cid.call(5, 0, v), "W", cid.call(3, w - 1 - v, h - 1), "N")

	return topo

class State:
	var level_id: String = ""
	var topology: Topology = null
	var hero_pos: String = ""
	var shadow_pos: String = ""
	var hero_dir: String = "N"
	var shadow_dir: String = "N"
	var hero_goal: String = ""
	var shadow_goal: String = ""
	var walls: Dictionary = {} # cell -> true
	var doors: Dictionary = {} # cell -> bool (is_open)
	var plates: Dictionary = {} # cell -> door_cell
	var latched_plates: Dictionary = {} # cell -> true
	var boxes: Dictionary = {} # cell -> true
	var prisms: Dictionary = {} # cell -> orientation
	var ice: Dictionary = {} # cell -> true
	var fissures: Dictionary = {} # cell -> true

	func _init(p_lid: String = "", p_topo: Topology = null) -> void:
		level_id = p_lid
		topology = p_topo

	func clone() -> State:
		var s = State.new()
		s.level_id = level_id
		s.topology = topology
		s.hero_pos = hero_pos
		s.shadow_pos = shadow_pos
		s.hero_dir = hero_dir
		s.shadow_dir = shadow_dir
		s.hero_goal = hero_goal
		s.shadow_goal = shadow_goal
		s.walls = walls.duplicate()
		s.doors = doors.duplicate()
		s.plates = plates.duplicate()
		s.latched_plates = latched_plates.duplicate()
		s.boxes = boxes.duplicate()
		s.prisms = prisms.duplicate()
		s.ice = ice.duplicate()
		s.fissures = fissures.duplicate()
		return s

	func canonical_hash() -> String:
		var d_keys = doors.keys()
		d_keys.sort()
		var d_parts: PackedStringArray = []
		for k in d_keys:
			d_parts.append("%s:%d" % [k, 1 if doors[k] else 0])
		var door_str = ",".join(d_parts)

		var b_keys = boxes.keys()
		b_keys.sort()
		var box_str = ",".join(PackedStringArray(b_keys))

		var p_keys = prisms.keys()
		p_keys.sort()
		var p_parts: PackedStringArray = []
		for k in p_keys:
			p_parts.append("%s:%s" % [k, str(prisms[k])])
		var prism_str = ",".join(p_parts)

		var i_keys = ice.keys()
		i_keys.sort()
		var ice_str = ",".join(PackedStringArray(i_keys))

		var f_keys = fissures.keys()
		f_keys.sort()
		var fissure_str = ",".join(PackedStringArray(f_keys))

		var raw = (
			"H:%s,%s|" % [hero_pos, hero_dir] +
			"S:%s,%s|" % [shadow_pos, shadow_dir] +
			"B:%s|D:%s|P:%s|I:%s|F:%s" % [box_str, door_str, prism_str, ice_str, fissure_str]
		)
		return raw.sha256_text().substr(0, 16)

	func is_victory() -> bool:
		return hero_pos == hero_goal and shadow_pos == shadow_goal

class SimResult:
	var success: bool = false
	var new_state: State = null
	var cost: int = 0
	var event: String = ""

	func _init(p_success: bool, p_state: State, p_cost: int, p_event: String = ""):
		success = p_success
		new_state = p_state
		cost = p_cost
		event = p_event

static func update_mechanics(st: State) -> void:
	var occupants = {st.hero_pos: true, st.shadow_pos: true}
	for b in st.boxes.keys():
		occupants[b] = true

	for p in st.plates.keys():
		var door = st.plates[p]
		if st.doors.has(door):
			var stepped = occupants.has(p)
			if st.latched_plates.has(p):
				if stepped:
					st.doors[door] = true
			else:
				st.doors[door] = stepped

static func simulate_action(old_st: State, action: String) -> SimResult:
	if not DIR_VECTORS.has(action):
		return SimResult.new(false, old_st, 0, "invalid_action")

	var h_req_dir = action
	var s_req_dir = SHADOW_DIR_MAP[action]
	var new_st = old_st.clone()

	# Hero check
	var h_wait = false
	var h_next_cell = ""
	var h_next_dir = h_req_dir
	var h_nbr = old_st.topology.get_neighbor(old_st.hero_pos, h_req_dir)
	if h_nbr == null:
		return SimResult.new(false, old_st, 0, "hero_out_of_bounds")
	var cand_h_cell = h_nbr[0]
	var cand_h_dir = h_nbr[1]
	var h_wall = old_st.walls.has(cand_h_cell) or (old_st.doors.has(cand_h_cell) and not old_st.doors[cand_h_cell])
	if h_wall:
		h_wait = true
		h_next_cell = old_st.hero_pos
	else:
		h_next_cell = cand_h_cell
		h_next_dir = cand_h_dir

	# Shadow check
	var s_wait = false
	var s_next_cell = ""
	var s_next_dir = s_req_dir
	var s_nbr = old_st.topology.get_neighbor(old_st.shadow_pos, s_req_dir)
	if s_nbr == null:
		return SimResult.new(false, old_st, 0, "shadow_out_of_bounds")
	var cand_s_cell = s_nbr[0]
	var cand_s_dir = s_nbr[1]
	var s_wall = old_st.walls.has(cand_s_cell) or (old_st.doors.has(cand_s_cell) and not old_st.doors[cand_s_cell])
	if s_wall:
		s_wait = true
		s_next_cell = old_st.shadow_pos
	else:
		s_next_cell = cand_s_cell
		s_next_dir = cand_s_dir

	if h_wait and s_wait:
		return SimResult.new(false, old_st, 0, "no_action")

	# Box pushing (Hero can push, Shadow cannot)
	if not h_wait and old_st.boxes.has(h_next_cell):
		var b_nbr = old_st.topology.get_neighbor(h_next_cell, h_next_dir)
		if b_nbr == null:
			return SimResult.new(false, old_st, 0, "box_out_of_bounds")
		var target_b_cell = b_nbr[0]
		if old_st.walls.has(target_b_cell) or (old_st.doors.has(target_b_cell) and not old_st.doors[target_b_cell]) or old_st.boxes.has(target_b_cell) or old_st.ice.has(target_b_cell):
			return SimResult.new(false, old_st, 0, "box_blocked")

		if new_st.fissures.has(target_b_cell):
			new_st.boxes.erase(h_next_cell)
			new_st.fissures.erase(target_b_cell)
		else:
			new_st.boxes.erase(h_next_cell)
			new_st.boxes[target_b_cell] = true

	if not s_wait and new_st.boxes.has(s_next_cell):
		return SimResult.new(false, old_st, 0, "shadow_cannot_push")

	if (not h_wait and (new_st.fissures.has(h_next_cell) or new_st.ice.has(h_next_cell))) or \
	   (not s_wait and (new_st.fissures.has(s_next_cell) or new_st.ice.has(s_next_cell))):
		return SimResult.new(false, old_st, 0, "hazard_blocked")

	# 角色与心影可以重合，无需拦截 collision_conflict

	new_st.hero_pos = h_next_cell
	new_st.hero_dir = h_next_dir
	new_st.shadow_pos = s_next_cell
	new_st.shadow_dir = s_next_dir

	update_mechanics(new_st)

	var evt = "both_moved"
	if h_wait:
		evt = "hero_waited"
	elif s_wait:
		evt = "shadow_waited"

	return SimResult.new(true, new_st, 1, evt)

static func solve_bfs(initial_st: State, max_depth: int = 30, max_nodes: int = 8000) -> Array:
	if initial_st.is_victory():
		return []

	var queue: Array[Dictionary] = [{"st": initial_st.clone(), "path": []}]
	var visited: Dictionary = {}
	visited[initial_st.canonical_hash()] = true

	var head: int = 0
	var expanded: int = 0
	while head < queue.size():
		# 单线程 WASM 下加入扩展节点数上限熔断保护，防止复杂带箱盘面卡死主线程
		if max_nodes > 0 and expanded >= max_nodes:
			break
		var node: Dictionary = queue[head]
		head += 1
		expanded += 1
		var cur_st: State = node["st"]
		var path: Array = node["path"]

		if path.size() >= max_depth:
			continue

		for act in ["N", "E", "S", "W"]:
			var res: SimResult = simulate_action(cur_st, act)
			if res.success and res.cost > 0:
				var next_st: State = res.new_state
				if next_st.is_victory():
					var sol = path.duplicate()
					sol.append(act)
					return sol

				var h := next_st.canonical_hash()
				if not visited.has(h):
					visited[h] = true
					var next_path = path.duplicate()
					next_path.append(act)
					queue.append({"st": next_st, "path": next_path})

	return []

static func generate_procedural_puzzle(seed_val: int) -> Dictionary:
	var topo_types = [
		"Tower_3x3x7",
		"Tower_3x3x9",
		"Tower_3x3x5",
		"Ring_5x3x3",
		"StepPyramid",
		"Cube_5x5"
	]
	var chosen_topo_name: String = topo_types[abs(seed_val) % topo_types.size()]
	var topo: Topology = create_topology_by_type(chosen_topo_name)

	var st := State.new("proc_%d" % seed_val, topo)
	var all_cells = topo.cells.keys()
	all_cells.sort()

	# Deterministic positions based on seed
	var h_idx = (seed_val * 7 + 3) % all_cells.size()
	var s_idx = (seed_val * 13 + 5) % all_cells.size()
	var hg_idx = (seed_val * 17 + 11) % all_cells.size()
	var sg_idx = (seed_val * 23 + 19) % all_cells.size()

	st.hero_pos = all_cells[h_idx]
	st.shadow_pos = all_cells[s_idx]
	st.hero_goal = all_cells[hg_idx]
	st.shadow_goal = all_cells[sg_idx]

	# Add 2-4 strategic obstacles
	var num_walls = 2 + (seed_val % 3)
	for w_i in range(num_walls):
		var w_cell = all_cells[(seed_val * 31 + w_i * 29) % all_cells.size()]
		if w_cell != st.hero_pos and w_cell != st.shadow_pos and w_cell != st.hero_goal and w_cell != st.shadow_goal:
			st.walls[w_cell] = true

	update_mechanics(st)

	var solution := solve_bfs(st, 26)
	if solution.is_empty():
		# If no quick path, remove walls and connect directly
		st.walls.clear()
		solution = solve_bfs(st, 26)

	# If still empty or too short, fallback to a guaranteed template with seed variations
	if solution.size() < 6:
		var fb_topo := create_tower_topology(3, 9)
		st = State.new("proc_fb_%d" % seed_val, fb_topo)
		st.hero_pos = "t0_1_8"
		st.shadow_pos = "t0_1_8"
		st.hero_goal = "t0_1_0"
		st.shadow_goal = "t2_1_0"
		st.walls["t0_1_4"] = true
		st.walls["t0_0_2"] = true
		update_mechanics(st)
		solution = solve_bfs(st, 26)
		chosen_topo_name = "Tower_3x3x9"

	return {
		"topologyType": chosen_topo_name,
		"initialState": {
			"hero": st.hero_pos,
			"shadow": st.shadow_pos,
			"heroGoal": st.hero_goal,
			"shadowGoal": st.shadow_goal,
			"walls": st.walls.keys(),
			"doors": st.doors,
			"plates": st.plates,
			"latchedPlates": st.latched_plates.keys(),
			"boxes": st.boxes.keys(),
			"ice": st.ice.keys(),
			"fissures": st.fissures.keys()
		},
		"solutionPath": solution,
		"optimalCost": solution.size(),
		"hasPhaseShift": true
	}

