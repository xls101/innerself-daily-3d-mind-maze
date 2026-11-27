extends SceneTree
## 比赛专版全链路无头功能验收测试 (Warm-Up + Dec 08-17 机关/推箱/撤销 + Archive 防污染 + 30s 提示 + Ghost + UGC)

const PuzzleCore = preload("res://scripts/puzzle_core.gd")

func _init() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error("[E2E FAIL] " + msg)
	quit(1)

func _run() -> void:
	print("=== Starting Hackathon E2E Scene & Gameplay Verification ===")
	var sd = root.get_node_or_null("SaveData")
	if sd and "data" in sd:
		sd.data["warmup_seen"] = false
		sd.data["onboard_seen"] = false
		sd.data["daily_completed_days"] = {}

	var packed := load("res://scenes/daily_mind_maze.tscn") as PackedScene
	if packed == null:
		_fail("Cannot load res://scenes/daily_mind_maze.tscn")
		return
	var ctrl = packed.instantiate()
	root.add_child(ctrl)
	await create_timer(0.25).timeout

	# 1. 验证首进直接进入 3 步微热身（无主菜单、无文本覆盖 OnboardingOverlay）
	if not ctrl.is_warmup_mode:
		_fail("Expected first visit to start in 3-step Warm-Up mode")
		return
	if ctrl.optimal_cost != 3 or ctrl.onboard_overlay != null:
		_fail("Warm-Up cost != 3 or legacy OnboardingOverlay unexpectedly built")
		return
	if is_instance_valid(ctrl.victory_panel) and ctrl.victory_panel.visible:
		_fail("VictoryPanel must be hidden at start")
		return

	# 通关 3 步热身并验证零弹窗 + 0.8s 自动切换至今日关卡 + 零 Redis / 成绩污染
	ctrl._resolved_today_id = "2026-12-10"
	for step_dir in ["W", "E", "N"]:
		ctrl._execute_move(step_dir)
		while ctrl.is_animating:
			await process_frame
		await create_timer(0.05).timeout

	if is_instance_valid(ctrl.victory_panel) and ctrl.victory_panel.visible:
		_fail("VictoryPanel MUST NOT open on Warm-Up completion")
		return
	await create_timer(1.1).timeout
	if ctrl.is_warmup_mode:
		_fail("Warm-Up did not auto-transition after 0.8s")
		return
	if ctrl.current_day_id != "2026-12-10":
		_fail("Expected auto-transition into 2026-12-10, got " + str(ctrl.current_day_id))
		return
	if not ctrl.completed_days.is_empty():
		_fail("Warm-Up polluted completed_days: " + str(ctrl.completed_days))
		return
	print("[PASS] 1. First-visit 3-step Warm-Up -> zero VictoryPanel/Redis -> 0.8s transition to 2026-12-10")

	# 2. 验证 12/08, 12/10(箱+板+门), 12/11(塔+金锁), 12/15(长方+箱+板+门) 真实机关加载、推箱回退重开与通关
	for day_chk in ["2026-12-08", "2026-12-10", "2026-12-11", "2026-12-15"]:
		ctrl.load_daily_level(day_chk)
		await create_timer(0.1).timeout
		if ctrl.current_state.doors.is_empty() or ctrl.current_state.plates.is_empty():
			_fail("Mechanics wiped unexpectedly on " + day_chk)
			return
		var orig_boxes: Array = ctrl.current_state.boxes.keys()
		var orig_hash: String = ctrl.current_state.canonical_hash()
		var path: Array = ctrl.current_solution_path.duplicate()
		if path.size() < 6 or path.size() > 11:
			_fail("Unexpected optimal length on %s: %d" % [day_chk, path.size()])
			return
		# 执行第 1 步后测试 Undo 完美回滚状态
		ctrl._execute_move(str(path[0]))
		while ctrl.is_animating:
			await process_frame
		ctrl._on_undo_pressed()
		await process_frame
		if ctrl.current_state.canonical_hash() != orig_hash or ctrl.current_state.boxes.keys() != orig_boxes:
			_fail("Undo failed to restore exact state/boxes on " + day_chk)
			return
		# 重放完整最优解验证 100% 通关
		for d in path:
			ctrl._execute_move(str(d))
			while ctrl.is_animating:
				await process_frame
			await create_timer(0.02).timeout
		if not ctrl.is_victory:
			_fail("Failed to reach victory on replay of " + day_chk)
			return
	print("[PASS] 2. Dec 08-15 mixed plates/latches/doors/crates + Undo + Victory verified")

	# 3. 验证结算页 Archive 入口 + 试玩练习模式不改写今日通关记录
	if not is_instance_valid(ctrl.btn_victory_archive):
		_fail("VictoryPanel missing BtnVictoryArchive")
		return
	ctrl.completed_days.erase("2026-12-17")
	ctrl.is_archive_practice = true
	ctrl.load_daily_level("2026-12-17")
	await create_timer(0.1).timeout
	for d in ctrl.current_solution_path.duplicate():
		ctrl._execute_move(str(d))
		while ctrl.is_animating:
			await process_frame
	if ctrl.completed_days.has("2026-12-17"):
		_fail("Archive practice run erroneously wrote completed_days")
		return
	if is_instance_valid(ctrl.btn_reddit_comment) and ctrl.btn_reddit_comment.visible:
		_fail("Reddit comment button should be hidden during Archive practice")
		return
	print("[PASS] 3. VictoryPanel Archive button + non-destructive practice mode verified")

	# 4. 验证 30s 卡关提示、Ghost 回放以及含机关 UGC 编码/BFS 验证闭环
	ctrl.is_archive_practice = false
	ctrl.load_daily_level("2026-12-10")
	await create_timer(0.1).timeout
	ctrl.trigger_stall_hint_now()
	if not is_instance_valid(ctrl._hint_bubble_panel) or not ctrl._hint_bubble_panel.visible:
		_fail("30s stall hint bubble did not show")
		return
	ctrl._on_ghost_toggle_pressed()
	if not ctrl._ghost_enabled or ctrl._ghost_states.is_empty():
		_fail("Ghost states empty on 2026-12-10")
		return
	var ugc_code: String = ctrl._encode_ugc_code(ctrl.initial_state)
	var imp_ok: bool = ctrl._import_ugc_code(ugc_code)
	if not imp_ok or ctrl.current_state.boxes.is_empty() or ctrl.current_state.doors.is_empty():
		_fail("UGC encode/import lost box/door mechanics on 2026-12-10: code=" + ugc_code)
		return
	# 单线程 solve_bfs 熔断保护测试
	var capped := PuzzleCore.solve_bfs(ctrl.initial_state, 30, 5)
	if not capped.is_empty():
		_fail("solve_bfs node limit 5 unexpectedly solved an 8-move puzzle")
		return
	print("[PASS] 4. 30s hint, Ghost replay, full-mechanic UGC round-trip, and solve_bfs node cap verified")

	# 5. 验证手机端纯触控只转视角不走步 + 竖屏下全部弹窗不越界
	ctrl.load_daily_level("2026-12-08")
	await create_timer(0.1).timeout
	var before_moves: int = ctrl.move_count
	var before_yaw: float = ctrl._target_yaw
	var stouch := InputEventScreenTouch.new()
	stouch.index = 0
	stouch.pressed = true
	stouch.position = Vector2(200, 350)
	ctrl._unhandled_input(stouch)
	var sdrag := InputEventScreenDrag.new()
	sdrag.index = 0
	sdrag.position = Vector2(280, 350)
	sdrag.relative = Vector2(80, 0)
	ctrl._unhandled_input(sdrag)
	var stouch_up := InputEventScreenTouch.new()
	stouch_up.index = 0
	stouch_up.pressed = false
	stouch_up.position = Vector2(280, 350)
	ctrl._unhandled_input(stouch_up)
	if ctrl.move_count != before_moves:
		_fail("Touch drag unexpectedly triggered a move (should orbit only): %d -> %d" % [before_moves, ctrl.move_count])
		return
	if absf(ctrl._target_yaw - before_yaw) < 0.01:
		_fail("Touch drag failed to rotate 3D cube")
		return

	ctrl._update_responsive_mobile_layout()
	var vp_w := root.get_visible_rect().size.x
	for modal_node in [ctrl.settings_modal, ctrl.story_modal, ctrl.roadmap_modal, ctrl.ugc_modal, ctrl.victory_panel]:
		if is_instance_valid(modal_node):
			var mw: float = modal_node.offset_right - modal_node.offset_left
			if mw > vp_w:
				_fail("Modal %s wider than viewport: %.1f > %.1f" % [modal_node.name, mw, vp_w])
				return
	print("[PASS] 5. Touch-orbit-only isolation (4-key DPad move) and responsive modal bounds verified")

	# 6. 验证第二阶段：蹭墙 Phase Shift! 特效 + 真实玩家 u/xxx 幽灵回放 + 社区 UGC 挑战架
	ctrl.is_archive_practice = false
	ctrl.load_daily_level("2026-12-10")
	await create_timer(0.1).timeout
	var sample_path: Array = ctrl.current_solution_path.duplicate()
	ctrl.web_bridge.ghost_received.emit({
		"dayId": "2026-12-10",
		"username": "Consistent_Boat4371",
		"moves": sample_path.size(),
		"path": sample_path
	})
	if ctrl._ghost_enabled:
		ctrl._on_ghost_toggle_pressed()
	ctrl._on_ghost_toggle_pressed()
	if not ("u/Consistent_Boat4371" in ctrl.lbl_feedback.text):
		_fail("Expected community ghost label u/Consistent_Boat4371, got: " + ctrl.lbl_feedback.text)
		return
	var test_ugc: String = str(ctrl._encode_ugc_code(ctrl.initial_state))
	ctrl.web_bridge.ugc_shelf_received.emit([
		{"id": "shelf_test_1", "code": test_ugc, "author": "Consistent_Boat4371", "topology": "Cube_4x4", "par": sample_path.size(), "attempts": 3, "clears": 2}
	])
	ctrl._refresh_roadmap_items()
	var found_shelf_btn := false
	for child in ctrl.roadmap_list_box.get_children():
		if child is Button and "Consistent_Boat4371" in child.text:
			found_shelf_btn = true
			break
	if not found_shelf_btn:
		_fail("Community UGC shelf item did not render in Archive modal")
		return
	# 触发一次蹭墙动作验证 Phase Shift! 特化视觉无报错
	ctrl._trigger_wall_rub_juice("hero_waited", ctrl.current_state, "W")
	await process_frame
	print("[PASS] 6. Phase 2 Wall-Rub Phase Shift!, u/xxx Ghost Replay, and UGC Challenge Shelf verified")

	# 7. 验证 Auto Solve 公平隔离（is_assisted 仍弹 VictoryPanel 供评委体验，但不污染已完成记录或金牌连胜）
	ctrl.is_archive_practice = false
	ctrl.completed_days.erase("2026-12-09")
	ctrl.load_daily_level("2026-12-09")
	await create_timer(0.1).timeout
	ctrl._on_auto_solve_pressed()
	if not ctrl.is_assisted:
		_fail("Auto Solve must mark is_assisted = true immediately")
		return
	var guard_frames := 0
	while not ctrl.is_victory and guard_frames < 900:
		await process_frame
		guard_frames += 1
	if not ctrl.is_victory or not ctrl.victory_panel.visible:
		_fail("Auto Solve failed to reach VictoryPanel cleanly")
		return
	if ctrl.completed_days.has("2026-12-09"):
		_fail("Assisted Auto Solve run erroneously wrote completed_days!")
		return
	if not ("Assisted Clear" in ctrl.lbl_victory_details.text):
		_fail("VictoryPanel missing Assisted Clear badge, got: " + ctrl.lbl_victory_details.text)
		return
	ctrl._on_restart_pressed()
	if ctrl.is_assisted:
		_fail("Restart must clear is_assisted back to false")
		return
	print("[PASS] 7. Auto Solve fairness isolation (Assisted Clear without rank mutation) verified")

	# 8. 验证刚进入第一关（Warm-Up 热身）即立即启动 BGM 播放且切入今日正题不断流
	ctrl._start_warmup_level()
	await process_frame
	var bgm_node := root.get_node_or_null("AmbientBGM")
	if bgm_node == null or bgm_node._bgm_player == null or bgm_node._bgm_player.stream == null or not bgm_node._bgm_player.playing:
		_fail("Expected BGM playing immediately during first-visit Warm-Up (Level 1)")
		return
	bgm_node.ensure_bgm_playing(false)
	if not bgm_node._bgm_player.playing:
		_fail("ensure_bgm_playing failed to keep BGM running")
		return
	print("[PASS] 8. Level-1 Warm-Up immediate BGM startup & playback guard verified")

	print("=== ALL HACKATHON E2E CHECKS PASSED 100% ===")
	quit(0)
