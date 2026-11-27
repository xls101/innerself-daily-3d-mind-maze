extends SceneTree
## 比赛专版 12/08–12/17 机关关卡生成器与全量数学/非装饰性机关强校验脚本
## 运行方式: godot --headless --path . -s res://tests/design_and_verify_hackathon.gd

const PuzzleCore = preload("res://scripts/puzzle_core.gd")

func _init() -> void:
	print("=== Inner Self Hackathon Level Designer & Strict Verifier ===")
	if not _verify_warmup_level():
		push_error("Warm-Up 3-step level verification FAILED!")
		quit(1)
		return

	var catalog_path := "res://data/daily_365_catalog.json"
	var f := FileAccess.open(catalog_path, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + catalog_path)
		quit(1)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary) or not parsed.has("catalog"):
		push_error("Invalid catalog JSON")
		quit(1)
		return

	var cat: Dictionary = parsed["catalog"]

	# 10 天评审窗口配置: 12/08-12/10 压至 6-8 步爽局; 12/11-12/17 为 8-11 步多形态混排
	var specs: Array[Dictionary] = [
		{"day": "2026-12-08", "topo": "Cube_3x3",    "min": 6, "max": 8,  "kind": "plate_door", "seed": 801},
		{"day": "2026-12-09", "topo": "Cuboid_4x2x5","min": 6, "max": 8,  "kind": "latch_door", "seed": 902},
		{"day": "2026-12-10", "topo": "Cube_4x4",    "min": 7, "max": 8,  "kind": "box_plate",  "seed": 1003},
		{"day": "2026-12-11", "topo": "Tower_3x3x5", "min": 8, "max": 10, "kind": "latch_door", "seed": 1104},
		{"day": "2026-12-12", "topo": "Cuboid_5x3x4","min": 8, "max": 11, "kind": "box_plate",  "seed": 1205},
		{"day": "2026-12-13", "topo": "Cube_5x5",    "min": 9, "max": 11, "kind": "plate_door", "seed": 1306},
		{"day": "2026-12-14", "topo": "Tower_2x2x6", "min": 8, "max": 10, "kind": "latch_door", "seed": 1407},
		{"day": "2026-12-15", "topo": "Cuboid_2x4x6","min": 9, "max": 11, "kind": "box_plate",  "seed": 1508},
		{"day": "2026-12-16", "topo": "Cube_4x4",    "min": 9, "max": 11, "kind": "plate_door", "seed": 1609},
		{"day": "2026-12-17", "topo": "Tower_4x4x6", "min": 9, "max": 11, "kind": "box_plate",  "seed": 1710},
	]

	for sp in specs:
		var day_id: String = sp["day"]
		var entry: Dictionary = _synthesize_day_level(sp)
		if entry.is_empty():
			push_error("Failed to synthesize valid level for " + day_id)
			quit(1)
			return
		var old_idx: int = int(cat.get(day_id, {}).get("dayIndex", 15))
		entry["dayIndex"] = old_idx
		cat[day_id] = entry
		var init_d: Dictionary = entry["initialState"]
		print("OK %s | %s | opt=%d | kind=%s | doors=%d plates=%d latch=%d boxes=%d | path=%s" % [
			day_id,
			entry["topologyType"],
			int(entry["optimalCost"]),
			sp["kind"],
			init_d.get("doors", []).size(),
			init_d.get("plates", {}).size(),
			init_d.get("latchedPlates", []).size(),
			init_d.get("boxes", []).size(),
			"".join(PackedStringArray(entry["solutionPath"]))
		])

	# 全量校验 365 天所有关卡都能严格回放通关
	var all_dates := cat.keys()
	all_dates.sort()
	for d in all_dates:
		var e: Dictionary = cat[d]
		if not _verify_entry_replay(d, e):
			push_error("Catalog replay verification FAILED for day " + str(d))
			quit(1)
			return

	parsed["catalog"] = cat
	var out_f := FileAccess.open(catalog_path, FileAccess.WRITE)
	out_f.store_string(JSON.stringify(parsed, "\t"))
	out_f.close()
	print("=== ALL 365 DAYS REPLAY-VERIFIED & DEC 08-17 UPDATED SUCCESSFULLY ===")
	quit(0)

func _verify_warmup_level() -> bool:
	var topo := PuzzleCore.create_topology_by_type("Cube_3x3")
	var st := PuzzleCore.State.new("WARMUP", topo)
	st.hero_pos = "f0_1_2"
	st.shadow_pos = "f0_1_1"
	st.hero_goal = "f0_2_1"
	st.shadow_goal = "f0_1_0"
	st.walls["f0_0_2"] = true
	st.walls["f0_2_0"] = true
	var sol := PuzzleCore.solve_bfs(st, 8, 20000)
	if sol.size() != 3:
		print("Warmup sol size expected 3, got ", sol.size(), " path=", sol)
		return false
	# Verify step 1 is wall rub
	var cur := st.clone()
	var had_shift := false
	for idx in range(sol.size()):
		var res := PuzzleCore.simulate_action(cur, str(sol[idx]))
		if not res.success:
			return false
		if idx == 0 and (res.event == "hero_waited" or res.event == "shadow_waited"):
			had_shift = true
		cur = res.new_state
	if not had_shift or not cur.is_victory():
		print("Warmup verification failed: had_shift=", had_shift, " victory=", cur.is_victory())
		return false
	print("OK WARMUP Cube_3x3 | opt=3 | step1_wallrub=true | path=", "".join(PackedStringArray(sol)))
	return true

func _topo_prefix(topo_type: String) -> String:
	if topo_type.begins_with("Cuboid"): return "cb"
	if topo_type.begins_with("Tower"): return "t"
	return "f"

func _topo_dims(topo_type: String) -> Vector3i:
	var parts := topo_type.split("_")
	if parts.size() >= 2:
		var d := parts[1].split("x")
		if d.size() >= 3:
			return Vector3i(int(d[0]), int(d[1]), int(d[2]))
		elif d.size() >= 1:
			var s := int(d[0])
			return Vector3i(s, s, s)
	return Vector3i(4, 4, 4)

func _cell(pfx: String, f: int, u: int, v: int) -> String:
	return "%s%d_%d_%d" % [pfx, f, u, v]

func _synthesize_day_level(sp: Dictionary) -> Dictionary:
	var day_id: String = sp["day"]
	var topo_type: String = sp["topo"]
	var min_s: int = int(sp["min"])
	var max_s: int = int(sp["max"])
	var kind: String = sp["kind"]

	var topo := PuzzleCore.create_topology_by_type(topo_type)
	var pfx := _topo_prefix(topo_type)
	var dims := _topo_dims(topo_type)
	var fw: int = dims.x
	var fh: int = dims.z # front face height

	# 构建候选池，重点在前表面 f0 周围及侧面构造天然机关房间 + 蹭墙点，并用真实 BFS 与反事实校验筛出最优谜题
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sp["seed"])

	var valid_cells: Array = topo.cells.keys()
	var front_cells: Array[String] = []
	for u in range(fw):
		for v in range(fh):
			var c := _cell(pfx, 0, u, v)
			if topo.cells.has(c):
				front_cells.append(c)

	# 周边可见面(右面/左面/顶面)候选池，增加立体翻面感
	var near_cells: Array[String] = front_cells.duplicate()
	for ck in valid_cells:
		var cell_d: Dictionary = topo.cells[ck]
		var sf: int = int(cell_d["surface"])
		if sf in [1, 3, 4]:
			near_cells.append(ck)

	for attempt in range(3600):
		var st := PuzzleCore.State.new(day_id, topo)
		var hg_u: int = rng.randi_range(0, fw - 1)
		var hg_v: int = rng.randi_range(0, mini(2, fh - 1))
		var hero_g := _cell(pfx, 0, hg_u, hg_v)

		# 将门设置在 hero_goal 的某一个邻格中，并用墙封死 hero_goal 其余 3 个邻格，使 hero 必须穿过开启的激光门进入圣所！
		var door_dirs := ["N", "S", "E", "W"]
		door_dirs.shuffle()
		var door_cell := ""
		var seal_walls: Array[String] = []
		for dir in door_dirs:
			var nb = topo.get_neighbor(hero_g, dir)
			if nb == null:
				continue
			var n_cid: String = str(nb[0])
			if door_cell.is_empty():
				door_cell = n_cid
			else:
				seal_walls.append(n_cid)
		if door_cell.is_empty() or seal_walls.size() < 2:
			continue

		for wk in seal_walls:
			st.walls[wk] = true
		st.doors[door_cell] = false
		st.hero_goal = hero_g

		# 随机挑选 plate 位置 (禁止落在 wall/door/hero_goal 上；推箱子优先让踏板落在可见正表面，便于玩家一眼理解推箱压板逻辑)
		var forbidden := {hero_g: true, door_cell: true}
		for wk in st.walls.keys():
			forbidden[wk] = true

		var plate_pool: Array[String] = front_cells if kind == "box_plate" else near_cells
		var plate_cell := ""
		for _t in range(16):
			var cand := plate_pool[rng.randi_range(0, plate_pool.size() - 1)]
			if not forbidden.has(cand):
				plate_cell = cand
				break
		if plate_cell.is_empty():
			continue
		forbidden[plate_cell] = true
		st.plates[plate_cell] = door_cell
		if kind == "latch_door":
			st.latched_plates[plate_cell] = true

		# 若包含 1 个可推箱子，构造性把箱子放在距离踏板 1 格且背后留出空位的正表面直线通道上，确保 Hero 能干净顺滑地推动压板
		var box_cell := ""
		var preferred_h_cands: Array[String] = []
		if kind == "box_plate":
			var push_cands: Array[Dictionary] = []
			for d in ["N", "E", "S", "W"]:
				# 假设 Hero 朝 opposite(d) 把箱子推到 plate_cell: 那么 box 在 nb1，Hero 需要从 box 的同侧 nb2 推进来
				var nb1 = topo.get_neighbor(plate_cell, d)
				if nb1 == null:
					continue
				var bx := str(nb1[0])
				if forbidden.has(bx):
					continue
				var nb2 = topo.get_neighbor(bx, str(nb1[1]))
				if nb2 == null:
					continue
				var back := str(nb2[0])
				if forbidden.has(back) or back == bx:
					continue
				push_cands.append({"box": bx, "back": back})
			if push_cands.is_empty():
				continue
			var chosen_p := push_cands[rng.randi_range(0, push_cands.size() - 1)]
			box_cell = chosen_p["box"]
			preferred_h_cands.append(str(chosen_p["back"]))
			for d in ["N", "E", "S", "W"]:
				var nb_h = topo.get_neighbor(str(chosen_p["back"]), d)
				if nb_h != null and not forbidden.has(str(nb_h[0])) and str(nb_h[0]) != box_cell:
					preferred_h_cands.append(str(nb_h[0]))
			forbidden[box_cell] = true
			st.boxes[box_cell] = true

		# Hero & Shadow 初始尽量落在前表面 f0，玩家开局一眼就能同时看见双子与机关门
		var h_cands: Array[String] = []
		for fc in front_cells:
			if not forbidden.has(fc):
				h_cands.append(fc)
		if h_cands.is_empty():
			continue
		if not preferred_h_cands.is_empty() and rng.randf() < 0.75:
			st.hero_pos = preferred_h_cands[rng.randi_range(0, preferred_h_cands.size() - 1)]
		else:
			st.hero_pos = h_cands[rng.randi_range(0, h_cands.size() - 1)]

		var s_cands: Array[String] = []
		for fc in h_cands:
			if fc != st.hero_pos:
				s_cands.append(fc)
		if s_cands.is_empty():
			continue
		st.shadow_pos = s_cands[rng.randi_range(0, s_cands.size() - 1)]

		# Shadow Goal 落在可见区域且不可落在墙/门/起点；推箱关禁止 Shadow 偷懒站上踏板替代箱子
		var sg_cands: Array[String] = []
		for nc in near_cells:
			if not st.walls.has(nc) and nc != door_cell and nc != st.shadow_pos and nc != hero_g:
				if kind != "box_plate" or (nc != plate_cell and nc != box_cell):
					sg_cands.append(nc)
		if sg_cands.is_empty():
			continue
		st.shadow_goal = sg_cands[rng.randi_range(0, sg_cands.size() - 1)]

		# 补充 1-3 块策略墙制造蹭墙点（不堵箱子推线）
		var extra_w := rng.randi_range(1, 2 if kind == "box_plate" else 3)
		for _w in range(extra_w):
			var wc := near_cells[rng.randi_range(0, near_cells.size() - 1)]
			if not forbidden.has(wc) and wc != st.hero_pos and wc != st.shadow_pos and wc != st.shadow_goal and not preferred_h_cands.has(wc):
				st.walls[wc] = true

		PuzzleCore.update_mechanics(st)
		var sol := PuzzleCore.solve_bfs(st, max_s, 10000)
		if sol.size() < min_s or sol.size() > max_s:
			continue

		# 检查连续重复方向不超过 3 次
		var max_run := 1
		var cur_run := 1
		for i in range(1, sol.size()):
			if sol[i] == sol[i - 1]:
				cur_run += 1
				max_run = maxi(max_run, cur_run)
			else:
				cur_run = 1
		if max_run > 3:
			continue

		# 严格追踪真实推演：检查是否有蹭墙、门开启且穿越、踏板触发、箱子实际移动
		var sim := st.clone()
		var has_phase_shift := false
		var door_opened := false
		var door_entered := false
		var plate_activated := false
		var box_moved := false
		var ok_replay := true
		for act in sol:
			var prev_boxes := sim.boxes.keys()
			var res := PuzzleCore.simulate_action(sim, str(act))
			if not res.success:
				ok_replay = false
				break
			if res.event == "hero_waited" or res.event == "shadow_waited":
				has_phase_shift = true
			sim = res.new_state
			if sim.doors.get(door_cell, false):
				door_opened = true
			if sim.hero_pos == door_cell or sim.shadow_pos == door_cell or sim.boxes.has(door_cell):
				door_entered = true
			if sim.hero_pos == plate_cell or sim.shadow_pos == plate_cell or sim.boxes.has(plate_cell):
				plate_activated = true
			if kind == "box_plate" and sim.boxes.keys() != prev_boxes:
				box_moved = true

		if not ok_replay or not sim.is_victory():
			continue
		if not has_phase_shift or not door_opened or not door_entered or not plate_activated:
			continue
		if kind == "box_plate" and not box_moved:
			continue

		# 反事实 1（杜绝摆设机关）：把所有激光门替换成永久死墙，如果依然能在 max_s+2 步内过关说明门和踏板都是摆设！
		var st_no_door := st.clone()
		for dk in st_no_door.doors.keys():
			st_no_door.walls[dk] = true
		st_no_door.doors.clear()
		st_no_door.plates.clear()
		st_no_door.latched_plates.clear()
		var bypass_sol := PuzzleCore.solve_bfs(st_no_door, max_s + 2, 12000)
		if not bypass_sol.is_empty():
			continue

		# 反事实 2（杜绝摆设推箱子）：如果是推箱关，移除箱子后如果依然能在 max_s+1 步内过关说明箱子可不用！
		if kind == "box_plate":
			var st_no_box := st.clone()
			st_no_box.boxes.clear()
			PuzzleCore.update_mechanics(st_no_box)
			var no_box_sol := PuzzleCore.solve_bfs(st_no_box, max_s + 1, 12000)
			if not no_box_sol.is_empty():
				continue

		# 通过全部硬核校验！组装标准 catalog JSON 结构
		var walls_arr := st.walls.keys()
		walls_arr.sort()
		var doors_arr := st.doors.keys()
		doors_arr.sort()
		var latches_arr := st.latched_plates.keys()
		latches_arr.sort()
		var boxes_arr := st.boxes.keys()
		boxes_arr.sort()
		var sol_arr: Array[String] = []
		for a in sol:
			sol_arr.append(str(a))

		return {
			"dayId": day_id,
			"dayIndex": 0,
			"topologyType": topo_type,
			"topologyTitle": topo_type.replace("_", " "),
			"optimalCost": sol_arr.size(),
			"solutionPath": sol_arr,
			"hasPhaseShift": true,
			"initialState": {
				"heroPos": st.hero_pos,
				"shadowPos": st.shadow_pos,
				"heroGoal": st.hero_goal,
				"shadowGoal": st.shadow_goal,
				"walls": walls_arr,
				"doors": doors_arr,
				"plates": st.plates,
				"latchedPlates": latches_arr,
				"boxes": boxes_arr,
				"ice": [],
				"fissures": []
			}
		}

	return {}

func _verify_entry_replay(day_id: String, entry: Dictionary) -> bool:
	var topo := PuzzleCore.create_topology_by_type(str(entry.get("topologyType", "Cube_5x5")))
	var st := PuzzleCore.State.new(day_id, topo)
	var init_d: Dictionary = entry.get("initialState", {})
	st.hero_pos = str(init_d.get("heroPos", ""))
	st.shadow_pos = str(init_d.get("shadowPos", ""))
	st.hero_goal = str(init_d.get("heroGoal", ""))
	st.shadow_goal = str(init_d.get("shadowGoal", ""))
	for w in init_d.get("walls", []):
		st.walls[str(w)] = true
	for dk in init_d.get("doors", []):
		st.doors[str(dk)] = false
	var p_dict: Dictionary = init_d.get("plates", {})
	for pk in p_dict.keys():
		st.plates[str(pk)] = str(p_dict[pk])
	for lk in init_d.get("latchedPlates", []):
		st.latched_plates[str(lk)] = true
	for bk in init_d.get("boxes", []):
		st.boxes[str(bk)] = true
	PuzzleCore.update_mechanics(st)

	var path: Array = entry.get("solutionPath", [])
	for act in path:
		var res := PuzzleCore.simulate_action(st, str(act))
		if not res.success:
			return false
		st = res.new_state
	return st.is_victory()
