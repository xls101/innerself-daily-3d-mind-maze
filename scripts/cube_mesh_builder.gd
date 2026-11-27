class_name CubeMeshBuilder
extends Node3D

## High-Fidelity 3D Multi-Topology Mesh Builder & Dynamic Mechanism Renderer
## Supports Procedural Topologies: Cubes, Towers, Cuboids, Hollow Rings, Step Pyramids, Crosses.
## 5 Unique World Palettes with obsidian rune inlays, monolithic crystal obelisks,
## recessed mechanical pressure plates, dual-emitter laser gates, and sacred lotus sanctuaries.

const TILE_SIZE: float = 1.0
const PuzzleCore = preload("res://scripts/puzzle_core.gd")

var cell_transforms: Dictionary = {} # cid -> Transform3D
var cell_normals: Dictionary = {}    # cid -> Vector3
var tile_nodes: Dictionary = {}      # cid -> Node3D
var door_meshes: Dictionary = {}     # cid -> Dictionary
var plate_meshes: Dictionary = {}    # cid -> MeshInstance3D
var rotating_elements: Array[Node3D] = []
var crates_root: Node3D = null
var crate_items: Array[Dictionary] = []

var _wireframe_node: Node3D = null
var current_material_type: int = 0

func set_story_narrative(narrative: Dictionary) -> void:
	var tag: String = str(narrative.get("tag", ""))
	var title: String = str(narrative.get("title", ""))
	var text_key: String = title + " " + tag

	# 54 种丰富心境材质映射 (9 大质感家族 x 6 大细分品类)
	if tag.contains("脆弱") or tag.contains("温柔") or tag.contains("接纳") or title.contains("脆弱") or title.contains("温柔"):
		current_material_type = 6 # 纯白立体柔绒/棉花 (Fluffy Cotton / Velvet)
	elif tag.contains("深渊") or tag.contains("桥梁") or tag.contains("流水") or tag.contains("流动") or title.contains("深渊") or title.contains("桥梁"):
		current_material_type = 0 # 碧波湖泊水流 (Azure Lake Water Flow)
	elif tag.contains("记忆") or tag.contains("刻痕") or tag.contains("岁月") or tag.contains("年轮") or title.contains("记忆") or title.contains("刻痕"):
		current_material_type = 12 # 古树雕刻年轮原木 (Carved Wood Grain)
	elif tag.contains("冷酷") or tag.contains("理性") or tag.contains("冷峻") or title.contains("真相") or title.contains("冷峻"):
		current_material_type = 18 # 冷纹抛光大理石 (Polished Veined Marble)
	elif tag.contains("羁绊") or tag.contains("编织") or tag.contains("千丝") or title.contains("羁绊") or title.contains("枷锁") or title.contains("千丝"):
		current_material_type = 9 # 丝绸金线锦缎布料 (Woven Fabric & Tapestry)
	elif tag.contains("时间") or tag.contains("荒原") or tag.contains("流沙") or title.contains("流沙") or title.contains("虚空"):
		current_material_type = 24 # 金辉风蚀流沙 (Wind-Swept Desert Sand)
	elif tag.contains("初醒") or tag.contains("萌芽") or tag.contains("生机") or title.contains("初醒") or title.contains("萌芽"):
		current_material_type = 30 # 生机翠绿草甸/苔藓 (Lush Living Moss / Grass)
	elif tag.contains("执念") or tag.contains("打破") or tag.contains("镜") or title.contains("执念") or title.contains("镜"):
		current_material_type = 36 # 澄澈多棱白水晶 (Refractive Prism Crystal)
	elif tag.contains("铠甲") or tag.contains("防备") or tag.contains("钢铁") or title.contains("假面") or title.contains("铠甲"):
		current_material_type = 42 # 拉丝钛金铠甲 (Brushed Metal)
	elif tag.contains("冲突") or tag.contains("抗争") or tag.contains("电") or title.contains("冲突") or title.contains("矛盾"):
		current_material_type = 48 # 激荡集成电路 (Pulsing Electric Circuit)
	elif text_key.contains("极光") or text_key.contains("泉"):
		current_material_type = 1 # 极光幽蓝深水
	elif text_key.contains("翡翠") or text_key.contains("碧玉"):
		current_material_type = 2 # 碧玉翡翠泉
	elif text_key.contains("朝霞") or text_key.contains("晨曦"):
		current_material_type = 3 # 晨曦朝霞水面
	elif text_key.contains("冰川") or text_key.contains("融雪"):
		current_material_type = 4 # 琉璃冰川融水
	elif text_key.contains("星河") or text_key.contains("微澜"):
		current_material_type = 5 # 星河流萤微澜
	elif text_key.contains("薰衣草") or text_key.contains("紫绒"):
		current_material_type = 7 # 薰衣草紫绒
	elif text_key.contains("羊绒") or text_key.contains("针织"):
		current_material_type = 8 # 暖阳羊绒
	elif text_key.contains("亚麻") or text_key.contains("粗布"):
		current_material_type = 10 # 粗织亚麻
	elif text_key.contains("羽毛") or text_key.contains("星羽"):
		current_material_type = 11 # 梦境星羽
	elif text_key.contains("乌木") or text_key.contains("沉香"):
		current_material_type = 13 # 沉香乌木
	elif text_key.contains("晨雾") or text_key.contains("灵木"):
		current_material_type = 15 # 荧光灵木
	elif text_key.contains("竹") or text_key.contains("节"):
		current_material_type = 16 # 翠绿幽竹
	elif text_key.contains("金丝") or text_key.contains("卡拉拉"):
		current_material_type = 19 # 金丝大理石
	elif text_key.contains("玄武") or text_key.contains("岩"):
		current_material_type = 20 # 裂隙玄武岩
	elif text_key.contains("青金") or text_key.contains("矿"):
		current_material_type = 21 # 青金石碎星矿
	elif text_key.contains("孔雀石"):
		current_material_type = 22 # 孔雀石波纹岩
	elif text_key.contains("紫沙") or text_key.contains("暮色"):
		current_material_type = 25 # 暮色紫沙
	elif text_key.contains("沃土") or text_key.contains("绿洲"):
		current_material_type = 26 # 绿洲沃土
	elif text_key.contains("红土"):
		current_material_type = 27 # 灼热红土
	elif text_key.contains("星尘") or text_key.contains("月"):
		current_material_type = 28 # 银月星尘
	elif text_key.contains("熔岩") or text_key.contains("地热"):
		current_material_type = 29 # 地热熔岩
	elif text_key.contains("菌") or text_key.contains("夜光"):
		current_material_type = 31 # 夜光菌斑
	elif text_key.contains("樱花") or text_key.contains("花瓣"):
		current_material_type = 32 # 樱花草甸
	elif text_key.contains("珊瑚") or text_key.contains("深海"):
		current_material_type = 33 # 深海珊瑚
	elif text_key.contains("霜") or text_key.contains("冬"):
		current_material_type = 34 # 霜冻冬草
	elif text_key.contains("多肉"):
		current_material_type = 35 # 多肉生灵
	elif text_key.contains("海蓝") or text_key.contains("宝"):
		current_material_type = 37 # 海蓝宝
	elif text_key.contains("碧玺") or text_key.contains("粉"):
		current_material_type = 38 # 粉红碧玺
	elif text_key.contains("玄冰") or text_key.contains("极地"):
		current_material_type = 39 # 透光玄冰
	elif text_key.contains("紫水晶"):
		current_material_type = 40 # 紫水晶簇
	elif text_key.contains("黄玉") or text_key.contains("金红"):
		current_material_type = 41 # 金红石黄玉
	elif text_key.contains("暗金"):
		current_material_type = 43 # 锻造暗金
	elif text_key.contains("陨铁"):
		current_material_type = 44 # 陨铁合金
	elif text_key.contains("青铜"):
		current_material_type = 45 # 铜绿青铜
	elif text_key.contains("水银") or text_key.contains("镀银"):
		current_material_type = 46 # 水银镜面
	elif text_key.contains("晶钢"):
		current_material_type = 47 # 曜黑晶钢
	elif text_key.contains("等离子"):
		current_material_type = 49 # 等离子体
	elif text_key.contains("星云"):
		current_material_type = 50 # 时空星云
	elif text_key.contains("符文"):
		current_material_type = 51 # 灵能符文
	elif text_key.contains("激光") or text_key.contains("超导"):
		current_material_type = 52 # 超导激光
	elif text_key.contains("奇点") or text_key.contains("终末"):
		current_material_type = 53 # 终末奇点
	else:
		var seed_val: int = abs(text_key.hash())
		current_material_type = seed_val % 54

# World Aesthetic Palettes (5 Distinct Cosmic Realms)
var current_palette: Dictionary = {
	"stone": Color("0b1424"),
	"rune": Color("38bdf8"),
	"metal": Color("334155"),
	"wall_gem": Color("38bdf8"),
	"accent": Color("60a5fa")
}

func set_world_seed(seed_val: int) -> void:
	var world_idx: int = abs(seed_val) % 5
	match world_idx:
		0: # Deep Obsidian Navy (深空曜石)
			current_palette = {
				"stone": Color("0b1424"),
				"rune": Color("38bdf8"),
				"metal": Color("334155"),
				"wall_gem": Color("38bdf8"),
				"accent": Color("60a5fa")
			}
		1: # Amethyst Void (虚空紫晶)
			current_palette = {
				"stone": Color("160c26"),
				"rune": Color("c084fc"),
				"metal": Color("47325c"),
				"wall_gem": Color("d946ef"),
				"accent": Color("e879f9")
			}
		2: # Emerald Matrix (矩阵翡翠)
			current_palette = {
				"stone": Color("071915"),
				"rune": Color("34d399"),
				"metal": Color("1e3d34"),
				"wall_gem": Color("10b981"),
				"accent": Color("6ee7b7")
			}
		3: # Solar Amber Citadel (太阳金辉)
			current_palette = {
				"stone": Color("211208"),
				"rune": Color("fbbf24"),
				"metal": Color("52391e"),
				"wall_gem": Color("f59e0b"),
				"accent": Color("fde047")
			}
		4: # Astral Midnight Slate (星界苍穹)
			current_palette = {
				"stone": Color("0e1726"),
				"rune": Color("7dd3fc"),
				"metal": Color("3b4d66"),
				"wall_gem": Color("0284c7"),
				"accent": Color("93c5fd")
			}

func _process(delta: float) -> void:
	for elem in rotating_elements:
		if is_instance_valid(elem):
			elem.rotate_y(delta * 1.8)

func clear_scene() -> void:
	for c in get_children():
		c.queue_free()
	cell_transforms.clear()
	cell_normals.clear()
	tile_nodes.clear()
	door_meshes.clear()
	plate_meshes.clear()
	rotating_elements.clear()
	crate_items.clear()
	crates_root = null
	_wireframe_node = null

func build_scene(st: PuzzleCore.State) -> void:
	clear_scene()
	if st == null or st.topology == null:
		return

	var topo_name: String = st.topology.name
	if topo_name.begins_with("Tower"):
		var tw_w := 3
		var tw_h := 9
		var parts := topo_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				tw_w = int(dim_parts[0])
				tw_h = int(dim_parts[2])
		_build_tower_wireframe(float(tw_w), float(tw_h))
		_build_tower_tiles(st, tw_w, tw_h)
	elif topo_name.begins_with("Ring") or topo_name.begins_with("Hollow"):
		var rw := 5
		var ri := 3
		var rh := 3
		var parts := topo_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				rw = int(dim_parts[0])
				ri = int(dim_parts[1])
				rh = int(dim_parts[2])
		_build_ring_wireframe(float(rw), float(ri), float(rh))
		_build_ring_tiles(st, rw, ri, rh)
	elif topo_name.begins_with("Pyramid") or topo_name.begins_with("Step"):
		_build_pyramid_wireframe()
		_build_pyramid_tiles(st)
	elif topo_name.begins_with("Cuboid"):
		var cw := 4
		var cd := 2
		var ch := 5
		var parts := topo_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 3:
				cw = int(dim_parts[0])
				cd = int(dim_parts[1])
				ch = int(dim_parts[2])
		_build_cuboid_wireframe(float(cw), float(cd), float(ch))
		_build_cuboid_tiles(st, cw, cd, ch)
	else:
		var c_sz := 5
		var parts := topo_name.split("_")
		if parts.size() >= 2:
			var dim_parts := parts[1].split("x")
			if dim_parts.size() >= 1 and dim_parts[0].is_valid_int():
				c_sz = int(dim_parts[0])
		_build_cube_wireframe(float(c_sz))
		_build_cube_tiles(st, c_sz)

	_build_all_crates(st)

func _basis_from_normal(n: Vector3) -> Basis:
	if n.is_equal_approx(Vector3.UP):
		return Basis.IDENTITY
	if n.is_equal_approx(Vector3.DOWN):
		return Basis(Vector3.RIGHT, PI)
	var axis: Vector3 = Vector3.UP.cross(n).normalized()
	var angle: float = acos(clampf(Vector3.UP.dot(n), -1.0, 1.0))
	return Basis(axis, angle)

func _build_tower_wireframe(w: float, h: float) -> void:
	_wireframe_node = Node3D.new()
	_wireframe_node.name = "WireframeRoot"
	add_child(_wireframe_node)

	var core_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w - 0.08, h - 0.08, w - 0.08)
	core_mesh.mesh = box
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = current_palette["stone"].darkened(0.3)
	c_mat.roughness = 0.5
	core_mesh.material_override = c_mat
	_wireframe_node.add_child(core_mesh)

func _build_cuboid_wireframe(w: float, d: float, h: float) -> void:
	_wireframe_node = Node3D.new()
	_wireframe_node.name = "WireframeRoot"
	add_child(_wireframe_node)

	var core_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w - 0.08, h - 0.08, d - 0.08)
	core_mesh.mesh = box
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = current_palette["stone"].darkened(0.3)
	c_mat.roughness = 0.5
	core_mesh.material_override = c_mat
	_wireframe_node.add_child(core_mesh)

func _build_cuboid_tiles(st: PuzzleCore.State, w: int = 4, d: int = 2, h: int = 5) -> void:
	var offset_w: float = float(w) * 0.5 * TILE_SIZE
	var offset_d: float = float(d) * 0.5 * TILE_SIZE
	var offset_h: float = float(h) * 0.5 * TILE_SIZE
	var half_w: float = (float(w) - 1.0) * 0.5
	var half_d: float = (float(d) - 1.0) * 0.5
	var half_h: float = (float(h) - 1.0) * 0.5

	for cid in st.topology.cells.keys():
		var data = st.topology.cells[cid]
		var f: int = data["surface"]
		var u: int = data["u"]
		var v: int = data["v"]

		var pos = Vector3.ZERO
		var normal = Vector3.UP

		match f:
			0: # Front (+Z)
				var lx = (float(u) - half_w) * TILE_SIZE
				var ly = (half_h - float(v)) * TILE_SIZE
				pos = Vector3(lx, ly, offset_d)
				normal = Vector3(0, 0, 1)
			1: # Right (+X)
				var lz = (half_d - float(u)) * TILE_SIZE
				var ly = (half_h - float(v)) * TILE_SIZE
				pos = Vector3(offset_w, ly, lz)
				normal = Vector3(1, 0, 0)
			2: # Back (-Z)
				var lx = (half_w - float(u)) * TILE_SIZE
				var ly = (half_h - float(v)) * TILE_SIZE
				pos = Vector3(lx, ly, -offset_d)
				normal = Vector3(0, 0, -1)
			3: # Left (-X)
				var lz = (float(u) - half_d) * TILE_SIZE
				var ly = (half_h - float(v)) * TILE_SIZE
				pos = Vector3(-offset_w, ly, lz)
				normal = Vector3(-1, 0, 0)
			4: # Top (+Y)
				var lx = (float(u) - half_w) * TILE_SIZE
				var lz = (float(v) - half_d) * TILE_SIZE
				pos = Vector3(lx, offset_h, lz)
				normal = Vector3(0, 1, 0)
			5: # Bottom (-Y)
				var lx = (float(u) - half_w) * TILE_SIZE
				var lz = (half_d - float(v)) * TILE_SIZE
				pos = Vector3(lx, -offset_h, lz)
				normal = Vector3(0, -1, 0)

		var t := Transform3D(_basis_from_normal(normal), pos)
		cell_transforms[cid] = t
		cell_normals[cid] = normal
		_create_tile_mesh(cid, t, normal, st)

func _build_cube_wireframe(sz: float) -> void:
	_build_tower_wireframe(sz, sz)

func _build_ring_wireframe(w: float, inner_w: float, h: float) -> void:
	_wireframe_node = Node3D.new()
	_wireframe_node.name = "WireframeRoot"
	add_child(_wireframe_node)

func _build_pyramid_wireframe() -> void:
	_wireframe_node = Node3D.new()
	_wireframe_node.name = "WireframeRoot"
	add_child(_wireframe_node)

func _build_tower_tiles(st: PuzzleCore.State, w: int = 3, h: int = 9) -> void:
	var half_w: float = (float(w) - 1.0) * 0.5
	var half_h: float = (float(h) - 1.0) * 0.5
	var offset_w: float = float(w) * 0.5 * TILE_SIZE
	var offset_h: float = float(h) * 0.5 * TILE_SIZE

	for cid in st.topology.cells.keys():
		var data = st.topology.cells[cid]
		var f: int = data["surface"]
		var u: int = data["u"]
		var v: int = data["v"]

		var lx = (float(u) - half_w) * TILE_SIZE
		var ly = (half_h - float(v)) * TILE_SIZE

		var pos = Vector3.ZERO
		var normal = Vector3.UP

		if f < 4:
			match f:
				0: # Front (+Z)
					pos = Vector3(lx, ly, offset_w)
					normal = Vector3(0, 0, 1)
				1: # Right (+X)
					pos = Vector3(offset_w, ly, -lx)
					normal = Vector3(1, 0, 0)
				2: # Back (-Z)
					pos = Vector3(-lx, ly, -offset_w)
					normal = Vector3(0, 0, -1)
				3: # Left (-X)
					pos = Vector3(-offset_w, ly, lx)
					normal = Vector3(-1, 0, 0)
		elif f == 4: # Top (+Y)
			var lz = (float(v) - half_w) * TILE_SIZE
			pos = Vector3(lx, offset_h, lz)
			normal = Vector3(0, 1, 0)
		elif f == 5: # Bottom (-Y)
			var lz = (half_w - float(v)) * TILE_SIZE
			pos = Vector3(lx, -offset_h, lz)
			normal = Vector3(0, -1, 0)

		var t := Transform3D(_basis_from_normal(normal), pos)
		cell_transforms[cid] = t
		cell_normals[cid] = normal
		_create_tile_mesh(cid, t, normal, st)

func _build_cube_tiles(st: PuzzleCore.State, size: int = 5) -> void:
	var half_sz: float = (float(size) - 1.0) * 0.5
	var cube_offset: float = float(size) * 0.5 * TILE_SIZE

	for cid in st.topology.cells.keys():
		var data = st.topology.cells[cid]
		var f: int = data["surface"]
		var u: int = data["u"]
		var v: int = data["v"]

		var lx = (float(u) - half_sz) * TILE_SIZE
		var ly = (half_sz - float(v)) * TILE_SIZE

		var pos = Vector3.ZERO
		var normal = Vector3.UP

		match f:
			0:
				pos = Vector3(lx, ly, cube_offset)
				normal = Vector3(0, 0, 1)
			1:
				pos = Vector3(cube_offset, ly, -lx)
				normal = Vector3(1, 0, 0)
			2:
				pos = Vector3(-lx, ly, -cube_offset)
				normal = Vector3(0, 0, -1)
			3:
				pos = Vector3(-cube_offset, ly, lx)
				normal = Vector3(-1, 0, 0)
			4:
				pos = Vector3(lx, cube_offset, (float(v) - half_sz) * TILE_SIZE)
				normal = Vector3(0, 1, 0)
			5:
				pos = Vector3(lx, -cube_offset, (half_sz - float(v)) * TILE_SIZE)
				normal = Vector3(0, -1, 0)

		var t := Transform3D(_basis_from_normal(normal), pos)
		cell_transforms[cid] = t
		cell_normals[cid] = normal
		_create_tile_mesh(cid, t, normal, st)

func _build_ring_tiles(st: PuzzleCore.State, w: int = 5, inner_w: int = 3, h: int = 3) -> void:
	var outer_r: float = float(w) * 0.5 * TILE_SIZE
	var inner_r: float = float(inner_w) * 0.5 * TILE_SIZE
	var half_h: float = float(h) * 0.5 * TILE_SIZE
	var half_w: float = (float(w) - 1.0) * 0.5
	var half_in: float = (float(inner_w) - 1.0) * 0.5

	for cid in st.topology.cells.keys():
		var data: Dictionary = st.topology.cells[cid]
		var f: int = data["surface"]
		var u: int = data["u"]
		var v: int = data["v"]

		var pos := Vector3.ZERO
		var normal := Vector3.UP

		if f < 4:
			# Outer 4 faces
			var lx: float = (float(u) - half_w) * TILE_SIZE
			var ly: float = ((float(h) - 1.0) * 0.5 - float(v)) * TILE_SIZE
			match f:
				0:
					pos = Vector3(lx, ly, outer_r)
					normal = Vector3(0, 0, 1)
				1:
					pos = Vector3(outer_r, ly, -lx)
					normal = Vector3(1, 0, 0)
				2:
					pos = Vector3(-lx, ly, -outer_r)
					normal = Vector3(0, 0, -1)
				3:
					pos = Vector3(-outer_r, ly, lx)
					normal = Vector3(-1, 0, 0)
		elif f < 8:
			# Inner 4 faces
			var in_f: int = f - 4
			var lx: float = (float(u) - half_in) * TILE_SIZE
			var ly: float = ((float(h) - 1.0) * 0.5 - float(v)) * TILE_SIZE
			match in_f:
				0:
					pos = Vector3(lx, ly, inner_r)
					normal = Vector3(0, 0, -1)
				1:
					pos = Vector3(inner_r, ly, -lx)
					normal = Vector3(-1, 0, 0)
				2:
					pos = Vector3(-lx, ly, -inner_r)
					normal = Vector3(0, 0, 1)
				3:
					pos = Vector3(-inner_r, ly, lx)
					normal = Vector3(1, 0, 0)
		elif f == 8:
			# Top bridge surface
			var lx: float = (float(u) - half_w) * TILE_SIZE
			var lz: float = (float(v) - half_w) * TILE_SIZE
			pos = Vector3(lx, half_h, lz)
			normal = Vector3(0, 1, 0)
		elif f == 9:
			# Bottom bridge surface
			var lx: float = (float(u) - half_w) * TILE_SIZE
			var lz: float = (half_w - float(v)) * TILE_SIZE
			pos = Vector3(lx, -half_h, lz)
			normal = Vector3(0, -1, 0)

		var t := Transform3D(_basis_from_normal(normal), pos)
		cell_transforms[cid] = t
		cell_normals[cid] = normal
		_create_tile_mesh(cid, t, normal, st)

func _build_pyramid_tiles(st: PuzzleCore.State) -> void:
	for cid in st.topology.cells.keys():
		var data = st.topology.cells[cid]
		var tier = data["surface"]
		var u = data["u"]
		var v = data["v"]

		var pos = Vector3.ZERO
		var normal = Vector3.UP

		var y = float(tier) * 0.65
		var r = (2.5 - float(tier) * 0.5) * TILE_SIZE

		if tier == 3:
			pos = Vector3(0, y, 0)
			normal = Vector3(0, 1, 0)
		else:
			var max_coord = 5 - tier * 2
			var edge = 0
			var step_idx = 0
			if v == 0:
				edge = 0
				step_idx = u
			elif u == max_coord - 1:
				edge = 1
				step_idx = v
			elif v == max_coord - 1:
				edge = 2
				step_idx = max_coord - 1 - u
			else:
				edge = 3
				step_idx = max_coord - 1 - v

			var lx = (float(step_idx) - float(max_coord - 1) * 0.5) * TILE_SIZE
			match edge:
				0: pos = Vector3(lx, y, r)
				1: pos = Vector3(r, y, -lx)
				2: pos = Vector3(-lx, y, -r)
				3: pos = Vector3(-r, y, lx)
			normal = Vector3(0, 1, 0)

		var t := Transform3D(_basis_from_normal(normal), pos)
		cell_transforms[cid] = t
		cell_normals[cid] = normal
		_create_tile_mesh(cid, t, normal, st)

func _create_tile_mesh(cid: String, t: Transform3D, normal: Vector3, st: PuzzleCore.State) -> void:
	var root := Node3D.new()
	root.name = cid
	root.transform = t
	add_child(root)
	tile_nodes[cid] = root

	var is_wall = st.walls.has(cid)
	var is_door = st.doors.has(cid)
	var is_plate = st.plates.has(cid)
	var is_latched = st.latched_plates.has(cid)
	var is_hero_goal = (cid == st.hero_goal)
	var is_shadow_goal = (cid == st.shadow_goal)
	var is_box = st.boxes.has(cid)
	var is_ice = st.ice.has(cid)
	var is_fissure = st.fissures.has(cid)

	# 1. Base Beveled Stone Tile
	var base_tile := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(0.96, 0.08, 0.96)
	base_tile.mesh = base_box
	base_tile.position = Vector3(0, 0.04, 0)

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = current_palette["stone"]
	base_mat.roughness = 0.32
	base_mat.metallic = 0.2
	base_tile.material_override = base_mat
	root.add_child(base_tile)

	# 2. Illuminated Inlay with Obsidian Rune Shader
	var cap_mesh := MeshInstance3D.new()
	var cap_box := BoxMesh.new()
	cap_box.size = Vector3(0.88, 0.02, 0.88)
	cap_box.subdivide_width = 20
	cap_box.subdivide_depth = 20
	cap_mesh.mesh = cap_box
	cap_mesh.position = Vector3(0, 0.088, 0)

	var cap_mat: Material = null
	if is_ice:
		var imat := StandardMaterial3D.new()
		imat.albedo_color = Color(0.65, 0.92, 1.0, 0.8)
		imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		imat.roughness = 0.05
		imat.metallic = 0.15
		imat.emission_enabled = true
		imat.emission = Color("a5f3fc")
		imat.emission_energy_multiplier = 0.6
		cap_mat = imat
	elif is_fissure:
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color("0a0914")
		fmat.roughness = 0.8
		fmat.emission_enabled = true
		fmat.emission = Color("7c3aed")
		fmat.emission_energy_multiplier = 0.8
		cap_mat = fmat
	else:
		var r_shader := preload("res://shaders/obsidian_rune.gdshader")
		var smat := ShaderMaterial.new()
		smat.shader = r_shader
		smat.set_shader_parameter("material_type", current_material_type)
		smat.set_shader_parameter("stone_color", current_palette["stone"])
		if is_hero_goal or is_shadow_goal:
			smat.set_shader_parameter("rune_color", Color("f59e0b"))
			smat.set_shader_parameter("activation", 1.0)
		elif is_plate:
			smat.set_shader_parameter("rune_color", current_palette["accent"])
			smat.set_shader_parameter("activation", 0.9)
		elif is_door:
			smat.set_shader_parameter("rune_color", Color("ec4899"))
			smat.set_shader_parameter("activation", 0.8)
		else:
			smat.set_shader_parameter("rune_color", current_palette["rune"])
			smat.set_shader_parameter("activation", 0.3)
		cap_mat = smat
	cap_mesh.material_override = cap_mat
	root.add_child(cap_mesh)

	# 3. HIGH-END MECHANISM 3D MODELS

	# A. Monolithic Obsidian Crystalline Obelisk (Wall / Barrier)
	if is_wall:
		var wall_root := Node3D.new()
		wall_root.name = "WallRig"
		root.add_child(wall_root)

		# 8-sided Beveled Obsidian Plinth
		var obelisk := MeshInstance3D.new()
		var o_cyl := CylinderMesh.new()
		o_cyl.top_radius = 0.36
		o_cyl.bottom_radius = 0.42
		o_cyl.height = 0.68
		o_cyl.radial_segments = 8
		obelisk.mesh = o_cyl
		obelisk.position = Vector3(0, 0.42, 0)
		var o_mat := StandardMaterial3D.new()
		o_mat.albedo_color = current_palette["stone"].darkened(0.2)
		o_mat.metallic = 0.6
		o_mat.roughness = 0.22
		obelisk.material_override = o_mat
		wall_root.add_child(obelisk)

		# Metallic Corner Reinforcement Bevels
		var band := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.38
		b_cyl.bottom_radius = 0.40
		b_cyl.height = 0.08
		b_cyl.radial_segments = 8
		band.mesh = b_cyl
		band.position = Vector3(0, 0.42, 0)
		var band_mat := StandardMaterial3D.new()
		band_mat.albedo_color = current_palette["metal"]
		band_mat.metallic = 0.85
		band_mat.roughness = 0.18
		band.material_override = band_mat
		wall_root.add_child(band)

		# Floating Levitating Crystal Capstone on Top
		var top_gem := MeshInstance3D.new()
		var gem_mesh := PrismMesh.new()
		gem_mesh.size = Vector3(0.26, 0.32, 0.26)
		top_gem.mesh = gem_mesh
		top_gem.position = Vector3(0, 0.88, 0)
		top_gem.rotation = Vector3(PI, 0, 0)
		var g_mat := StandardMaterial3D.new()
		g_mat.albedo_color = current_palette["wall_gem"]
		g_mat.emission_enabled = true
		g_mat.emission = current_palette["wall_gem"]
		g_mat.emission_energy_multiplier = 2.4
		g_mat.roughness = 0.1
		top_gem.material_override = g_mat
		wall_root.add_child(top_gem)
		rotating_elements.append(top_gem)

	# B. Dual-Pylon Magnetic Laser Gate (Door)
	elif is_door:
		var door_rig := Node3D.new()
		door_rig.name = "DoorRig"
		root.add_child(door_rig)

		var pylon_mat := StandardMaterial3D.new()
		pylon_mat.albedo_color = current_palette["metal"]
		pylon_mat.metallic = 0.85
		pylon_mat.roughness = 0.2

		var is_open: bool = bool(st.doors.get(cid, false))
		var active_col: Color = Color("34d399") if is_open else Color("ff2a5f")
		var crystal_mat := StandardMaterial3D.new()
		crystal_mat.albedo_color = active_col
		crystal_mat.emission_enabled = true
		crystal_mat.emission = active_col
		crystal_mat.emission_energy_multiplier = 2.2

		for px in [-0.42, 0.42]:
			var base_cyl := MeshInstance3D.new()
			var bc_mesh := CylinderMesh.new()
			bc_mesh.top_radius = 0.065
			bc_mesh.bottom_radius = 0.08
			bc_mesh.height = 0.82
			bc_mesh.radial_segments = 8
			base_cyl.mesh = bc_mesh
			base_cyl.position = Vector3(px, 0.45, 0)
			base_cyl.material_override = pylon_mat
			door_rig.add_child(base_cyl)

			# Emitter crystal tip
			var tip := MeshInstance3D.new()
			var tip_mesh := SphereMesh.new()
			tip_mesh.radius = 0.055
			tip_mesh.height = 0.11
			tip.mesh = tip_mesh
			tip.position = Vector3(px, 0.88, 0)
			tip.material_override = crystal_mat
			door_rig.add_child(tip)

		# Laser Forcefield Plane
		var barrier := MeshInstance3D.new()
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.76, 0.74, 0.04)
		barrier.mesh = b_box
		barrier.position = Vector3(0, 0.45, 0)

		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(active_col.r, active_col.g, active_col.b, 0.25 if is_open else 0.85)
		b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b_mat.emission_enabled = true
		b_mat.emission = active_col
		b_mat.emission_energy_multiplier = 0.4 if is_open else 2.2
		barrier.material_override = b_mat
		door_rig.add_child(barrier)

		# Vertical Laser Conduit Beams
		var laser_beams: Array[MeshInstance3D] = []
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = active_col
		l_mat.emission_enabled = true
		l_mat.emission = active_col
		l_mat.emission_energy_multiplier = 3.2
		for lx in [-0.22, 0.0, 0.22]:
			var beam := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.016
			bm.bottom_radius = 0.016
			bm.height = 0.72
			bm.radial_segments = 6
			beam.mesh = bm
			beam.position = Vector3(lx, 0.45, 0)
			beam.material_override = l_mat
			beam.visible = not is_open
			door_rig.add_child(beam)
			laser_beams.append(beam)

		door_meshes[cid] = {
			"rig": door_rig,
			"barrier": barrier,
			"lasers": laser_beams,
			"crystal_mat": crystal_mat,
			"barrier_mat": b_mat
		}

	# C. Exquisite Mechanical Pressure Plate & Celestial Latch Mechanism
	elif is_plate:
		var plate_rig := Node3D.new()
		plate_rig.name = "PlateRig"
		root.add_child(plate_rig)

		# 1. Outer Octagonal Heavy Titanium Chassis (八角精密机械基座)
		var chassis := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.40
		c_mesh.bottom_radius = 0.44
		c_mesh.height = 0.04
		c_mesh.radial_segments = 8
		chassis.mesh = c_mesh
		chassis.position = Vector3(0, 0.08, 0)
		var c_mat := StandardMaterial3D.new()
		c_mat.albedo_color = current_palette["metal"]
		c_mat.metallic = 0.85
		c_mat.roughness = 0.28
		chassis.material_override = c_mat
		plate_rig.add_child(chassis)

		# 2. Four Corner Bronze Bolt Studs (四角重型铆钉固件)
		var bolt_offsets: Array[Vector3] = [
			Vector3(-0.28, 0.10, -0.28), Vector3(0.28, 0.10, -0.28),
			Vector3(-0.28, 0.10, 0.28), Vector3(0.28, 0.10, 0.28)
		]
		var bolt_mat := StandardMaterial3D.new()
		bolt_mat.albedo_color = Color("d97706")
		bolt_mat.metallic = 0.90
		bolt_mat.roughness = 0.20
		for bo in bolt_offsets:
			var bolt := MeshInstance3D.new()
			var b_mesh := SphereMesh.new()
			b_mesh.radius = 0.028
			b_mesh.height = 0.05
			bolt.mesh = b_mesh
			bolt.position = bo
			bolt.material_override = bolt_mat
			plate_rig.add_child(bolt)

		# 3. Recessed Concentric Hydraulic Well (内凹同心减震槽)
		var well := MeshInstance3D.new()
		var w_mesh := TorusMesh.new()
		w_mesh.inner_radius = 0.26
		w_mesh.outer_radius = 0.32
		w_mesh.rings = 20
		w_mesh.ring_segments = 8
		well.mesh = w_mesh
		well.position = Vector3(0, 0.09, 0)
		var w_mat := StandardMaterial3D.new()
		w_mat.albedo_color = Color("0f172a")
		w_mat.metallic = 0.7
		w_mat.roughness = 0.6
		well.material_override = w_mat
		plate_rig.add_child(well)

		# 4. Floating Mechanical Energy Pressure Core (核心浮动压盘)
		var core_dial := Node3D.new()
		core_dial.name = "CoreDial"
		core_dial.position = Vector3(0, 0.115, 0)
		plate_rig.add_child(core_dial)

		# Core Stepped Pad
		var pad_mesh_inst := MeshInstance3D.new()
		var p_mesh := CylinderMesh.new()
		p_mesh.top_radius = 0.24
		p_mesh.bottom_radius = 0.26
		p_mesh.height = 0.035
		p_mesh.radial_segments = 16
		pad_mesh_inst.mesh = p_mesh
		pad_mesh_inst.position = Vector3.ZERO
		var pad_mat := StandardMaterial3D.new()
		var base_col: Color = Color("b45309") if is_latched else Color("0369a1")
		pad_mat.albedo_color = base_col
		pad_mat.metallic = 0.70
		pad_mat.roughness = 0.22
		pad_mesh_inst.material_override = pad_mat
		core_dial.add_child(pad_mesh_inst)

		# Concentric Inlaid Rune Ring
		var rune_ring := MeshInstance3D.new()
		var r_mesh := TorusMesh.new()
		r_mesh.inner_radius = 0.14
		r_mesh.outer_radius = 0.18
		r_mesh.rings = 20
		r_mesh.ring_segments = 8
		rune_ring.mesh = r_mesh
		rune_ring.position = Vector3(0, 0.018, 0)
		var rune_mat := StandardMaterial3D.new()
		var emit_col: Color = Color("fbbf24") if is_latched else Color("38bdf8")
		rune_mat.albedo_color = emit_col
		rune_mat.emission_enabled = true
		rune_mat.emission = emit_col
		rune_mat.emission_energy_multiplier = 1.15
		rune_ring.material_override = rune_mat
		core_dial.add_child(rune_ring)

		# Center Sigil (Cross Latch for Latched, Radial Gem for Momentary)
		var sigil := MeshInstance3D.new()
		if is_latched:
			var s_box := BoxMesh.new()
			s_box.size = Vector3(0.12, 0.02, 0.12)
			sigil.mesh = s_box
		else:
			var s_cyl := CylinderMesh.new()
			s_cyl.top_radius = 0.06
			s_cyl.bottom_radius = 0.07
			s_cyl.height = 0.02
			s_cyl.radial_segments = 8
			sigil.mesh = s_cyl
		sigil.position = Vector3(0, 0.022, 0)
		sigil.material_override = rune_mat
		core_dial.add_child(sigil)

		plate_meshes[cid] = {
			"dial": core_dial,
			"pad_mat": pad_mat,
			"rune_mat": rune_mat,
			"is_latched": is_latched,
			"standby_y": 0.115,
			"pressed_y": 0.075
		}

	# D. Blooming Sacred Lotus Sanctuary (Hero & Shadow Goals)
	if is_hero_goal or is_shadow_goal:
		var goal_rig := Node3D.new()
		goal_rig.name = "GoalSanctuary"
		root.add_child(goal_rig)

		var g_col = Color("fef08a") if (is_hero_goal and is_shadow_goal) else (Color("5c8dff") if is_hero_goal else Color("c084fc"))
		var glow_col = Color("f59e0b") if (is_hero_goal and is_shadow_goal) else (Color("3b82f6") if is_hero_goal else Color("9333ea"))

		# Altar Plinth
		var altar := MeshInstance3D.new()
		var a_cyl := CylinderMesh.new()
		a_cyl.top_radius = 0.40
		a_cyl.bottom_radius = 0.44
		a_cyl.height = 0.06
		a_cyl.radial_segments = 16
		altar.mesh = a_cyl
		altar.position = Vector3(0, 0.09, 0)
		var a_mat := StandardMaterial3D.new()
		a_mat.albedo_color = current_palette["metal"]
		a_mat.metallic = 0.65
		a_mat.roughness = 0.2
		altar.material_override = a_mat
		goal_rig.add_child(altar)
		if is_hero_goal:
			SvgIcons.attach_colorblind_sigil(goal_rig, false, Color("7dd3fc"), 0.135, 0.92)
		if is_shadow_goal:
			SvgIcons.attach_colorblind_sigil(goal_rig, true, Color("c084fc"), 0.135, 0.96)

		# Eight Blooming Geometric Lotus Petals
		var petal_mat := StandardMaterial3D.new()
		petal_mat.albedo_color = Color("fbbf24")
		petal_mat.metallic = 0.8
		petal_mat.roughness = 0.18
		petal_mat.emission_enabled = true
		petal_mat.emission = Color("d97706")
		petal_mat.emission_energy_multiplier = 1.0
		for pi in range(8):
			var petal := MeshInstance3D.new()
			var p_mesh := PrismMesh.new()
			p_mesh.size = Vector3(0.12, 0.20, 0.04)
			petal.mesh = p_mesh
			var rot = pi * (TAU / 8.0)
			petal.position = Vector3(cos(rot) * 0.32, 0.13, sin(rot) * 0.32)
			petal.rotation = Vector3(0.35, -rot + PI * 0.5, 0)
			petal.material_override = petal_mat
			goal_rig.add_child(petal)

		# Rotating Soul Diamond Core (柔和晶莹，清晰可见几何刻面)
		var soul_core := MeshInstance3D.new()
		var sc_mesh := BoxMesh.new()
		sc_mesh.size = Vector3(0.20, 0.20, 0.20)
		soul_core.mesh = sc_mesh
		soul_core.position = Vector3(0, 0.38, 0)
		soul_core.rotation = Vector3(0.785, 0.785, 0.785)
		var sc_mat := StandardMaterial3D.new()
		sc_mat.albedo_color = g_col
		sc_mat.emission_enabled = true
		sc_mat.emission = glow_col
		sc_mat.emission_energy_multiplier = 1.15
		sc_mat.metallic = 0.2
		sc_mat.roughness = 0.15
		soul_core.material_override = sc_mat
		goal_rig.add_child(soul_core)
		rotating_elements.append(soul_core)

		# Sacred Celestial Dual Floating Halo Rings (轻灵空灵双环，精细细径，绝无过曝死白)
		var ring1 := MeshInstance3D.new()
		var r_mesh1 := TorusMesh.new()
		r_mesh1.inner_radius = 0.27
		r_mesh1.outer_radius = 0.295
		r_mesh1.rings = 32
		r_mesh1.ring_segments = 16
		ring1.mesh = r_mesh1
		ring1.position = Vector3(0, 0.38, 0)
		ring1.rotation = Vector3(0.35, 0.0, 0.20)
		var r_mat1 := StandardMaterial3D.new()
		r_mat1.albedo_color = Color(g_col.r, g_col.g, g_col.b, 0.85)
		r_mat1.emission_enabled = true
		r_mat1.emission = glow_col
		r_mat1.emission_energy_multiplier = 1.25
		r_mat1.metallic = 0.4
		r_mat1.roughness = 0.15
		ring1.material_override = r_mat1
		goal_rig.add_child(ring1)
		rotating_elements.append(ring1)

		var ring2 := MeshInstance3D.new()
		var r_mesh2 := TorusMesh.new()
		r_mesh2.inner_radius = 0.34
		r_mesh2.outer_radius = 0.365
		r_mesh2.rings = 32
		r_mesh2.ring_segments = 16
		ring2.mesh = r_mesh2
		ring2.position = Vector3(0, 0.38, 0)
		ring2.rotation = Vector3(-0.35, 0.785, -0.20)
		var r_mat2 := StandardMaterial3D.new()
		r_mat2.albedo_color = Color(g_col.r, g_col.g, g_col.b, 0.75)
		r_mat2.emission_enabled = true
		r_mat2.emission = glow_col.lightened(0.2)
		r_mat2.emission_energy_multiplier = 1.15
		r_mat2.metallic = 0.4
		r_mat2.roughness = 0.15
		ring2.material_override = r_mat2
		goal_rig.add_child(ring2)
		rotating_elements.append(ring2)

		# Ground Sacred Resonance Ring (圣所地面镂空细光环，彻底取代实心发光大圆盘，消除俯视白球)
		var halo_disc := MeshInstance3D.new()
		var h_ring := TorusMesh.new()
		h_ring.inner_radius = 0.40
		h_ring.outer_radius = 0.43
		h_ring.rings = 32
		h_ring.ring_segments = 16
		halo_disc.mesh = h_ring
		halo_disc.position = Vector3(0, 0.125, 0)
		var hd_mat := StandardMaterial3D.new()
		hd_mat.albedo_color = Color(g_col.r, g_col.g, g_col.b, 0.70)
		hd_mat.emission_enabled = true
		hd_mat.emission = glow_col
		hd_mat.emission_energy_multiplier = 0.85
		halo_disc.material_override = hd_mat
		goal_rig.add_child(halo_disc)

		# Point Light for natural ambient sanctuary illumination (温润环境辉光，绝不过度曝光)
		var goal_light := OmniLight3D.new()
		goal_light.light_color = g_col
		goal_light.light_energy = 0.45
		goal_light.omni_range = 2.0
		goal_light.omni_attenuation = 1.4
		goal_light.position = Vector3(0, 0.42, 0)
		goal_rig.add_child(goal_light)

func _build_all_crates(st: PuzzleCore.State) -> void:
	if is_instance_valid(crates_root):
		crates_root.queue_free()
	crates_root = Node3D.new()
	crates_root.name = "CratesRoot"
	add_child(crates_root)
	crate_items.clear()

	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = current_palette["metal"].lightened(0.15)
	c_mat.metallic = 0.85
	c_mat.roughness = 0.22

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color("f59e0b")
	rim_mat.metallic = 0.90
	rim_mat.roughness = 0.18

	var gem_mat := StandardMaterial3D.new()
	gem_mat.albedo_color = Color("38bdf8")
	gem_mat.emission_enabled = true
	gem_mat.emission = Color("38bdf8")
	gem_mat.emission_energy_multiplier = 2.2

	for cid in st.boxes.keys():
		var crate_rig := Node3D.new()
		crate_rig.name = "Crate_" + cid
		crates_root.add_child(crate_rig)

		# 1. Main Octagonal Reinforced Armor Cube
		var main_box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.72, 0.72, 0.72)
		main_box.mesh = bm
		main_box.material_override = c_mat
		crate_rig.add_child(main_box)

		# 2. Heavy Brass Corner Brackets & Trim
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.76, 0.20, 0.76)
		trim.mesh = tm
		trim.material_override = rim_mat
		crate_rig.add_child(trim)

		var trim_v := MeshInstance3D.new()
		var tm_v := BoxMesh.new()
		tm_v.size = Vector3(0.20, 0.76, 0.76)
		trim_v.mesh = tm_v
		trim_v.material_override = rim_mat
		crate_rig.add_child(trim_v)

		# 3. Glowing Core Crystal
		var gem := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.13
		gm.height = 0.26
		gem.mesh = gm
		gem.material_override = gem_mat
		crate_rig.add_child(gem)
		rotating_elements.append(gem)

		# Position on tile surface
		var norm: Vector3 = cell_normals.get(cid, Vector3.UP)
		var pos: Vector3 = get_cell_global_pos(cid) + norm * 0.40
		crate_rig.position = pos
		crate_rig.basis = _basis_from_normal(norm)

		crate_items.append({"node": crate_rig, "cid": cid})

func update_scene_state(st: PuzzleCore.State) -> void:
	if st == null:
		return

	# Update dynamic pushable crates
	var active_boxes = st.boxes.keys()
	for i in range(crate_items.size()):
		if i < active_boxes.size():
			var item = crate_items[i]
			var node: Node3D = item["node"]
			var target_cid: String = active_boxes[i]
			if is_instance_valid(node):
				item["cid"] = target_cid
				var norm: Vector3 = cell_normals.get(target_cid, Vector3.UP)
				var target_pos: Vector3 = get_cell_global_pos(target_cid) + norm * 0.40
				var target_basis: Basis = _basis_from_normal(norm)
				var tw = create_tween().set_parallel(true)
				tw.tween_property(node, "position", target_pos, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(node, "basis", target_basis, 0.12)

	# Update laser barrier and beam states
	for cid in door_meshes.keys():
		var d_data: Dictionary = door_meshes[cid]
		var is_open: bool = bool(st.doors.get(cid, false))
		var active_col: Color = Color("34d399") if is_open else Color("ff2a5f")

		var c_mat: StandardMaterial3D = d_data["crystal_mat"]
		if is_instance_valid(c_mat):
			c_mat.albedo_color = active_col
			c_mat.emission = active_col

		var b_mat: StandardMaterial3D = d_data["barrier_mat"]
		if is_instance_valid(b_mat):
			b_mat.albedo_color = Color(active_col.r, active_col.g, active_col.b, 0.20 if is_open else 0.85)
			b_mat.emission = active_col
			b_mat.emission_energy_multiplier = 0.3 if is_open else 2.2

		for laser in d_data["lasers"]:
			if is_instance_valid(laser):
				laser.visible = not is_open

	# Update mechanical pressure plates depression and color energization
	for cid in plate_meshes.keys():
		var p_data = plate_meshes[cid]
		if not p_data is Dictionary:
			continue
		var dial: Node3D = p_data.get("dial")
		if not is_instance_valid(dial):
			continue
		var is_latched: bool = bool(p_data.get("is_latched", false))
		var is_occupied: bool = (st.hero_pos == cid or st.shadow_pos == cid or st.boxes.has(cid))
		var is_latched_unlocked: bool = is_latched and bool(st.doors.get(st.plates.get(cid, ""), false))
		var is_active: bool = is_occupied or is_latched_unlocked

		var target_y: float = float(p_data["pressed_y"]) if is_active else float(p_data["standby_y"])
		var tw = create_tween()
		tw.tween_property(dial, "position:y", target_y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		var p_mat: StandardMaterial3D = p_data.get("pad_mat")
		var r_mat: StandardMaterial3D = p_data.get("rune_mat")
		if is_latched:
			if is_active:
				if is_instance_valid(p_mat):
					p_mat.albedo_color = Color("065f46")
				if is_instance_valid(r_mat):
					r_mat.albedo_color = Color("34d399")
					r_mat.emission = Color("34d399")
					r_mat.emission_energy_multiplier = 1.8
			else:
				if is_instance_valid(p_mat):
					p_mat.albedo_color = Color("b45309")
				if is_instance_valid(r_mat):
					r_mat.albedo_color = Color("fbbf24")
					r_mat.emission = Color("fbbf24")
					r_mat.emission_energy_multiplier = 0.70
		else:
			if is_occupied:
				if is_instance_valid(p_mat):
					p_mat.albedo_color = Color("047857")
				if is_instance_valid(r_mat):
					r_mat.albedo_color = Color("10b981")
					r_mat.emission = Color("10b981")
					r_mat.emission_energy_multiplier = 1.8
			else:
				if is_instance_valid(p_mat):
					p_mat.albedo_color = Color("0369a1")
				if is_instance_valid(r_mat):
					r_mat.albedo_color = Color("38bdf8")
					r_mat.emission = Color("38bdf8")
					r_mat.emission_energy_multiplier = 0.55

func get_cell_global_pos(cid: String) -> Vector3:
	if cell_transforms.has(cid):
		var t: Transform3D = cell_transforms[cid]
		var n: Vector3 = cell_normals.get(cid, Vector3.UP)
		# Position avatar resting cleanly right on top of the tile cap (tile cap top is at 0.092)
		return t.origin + n * 0.12
	return Vector3.ZERO
