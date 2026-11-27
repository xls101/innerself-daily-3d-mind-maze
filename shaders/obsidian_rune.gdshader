shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_opaque;

// 54 Story-Driven Procedural Material Presets (9 Distinct Families x 6 Specialized Variants)
// 0..5:   Water & Fluids (碧波湖泊、极光幽蓝流水、碧玉翡翠泉、晨曦朝霞水面、琉璃冰川融水、星河流萤微澜)
// 6..11:  Fluffy & Velvet Fabrics (纯白立体柔绒/棉花、薰衣草紫绒天鹅绒、暖阳羊绒针织、丝绸金线锦缎、粗织亚麻、梦境星羽)
// 12..17: Wood & Forest Flora (古树年轮原木、沉香乌木雕花、晨雾生机苔藓、荧光灵木、翠绿幽竹节纹、秋意红枫落叶木)
// 18..23: Marble & Geological Minerals (冷纹抛光大理石、罗曼金丝大理石、裂隙玄武岩、青金石碎星矿、孔雀石波纹岩、风蚀页岩)
// 24..29: Sand & Terrestrial Earth (金辉流沙沙丘、暮色紫沙荒漠、绿洲沃土微生、灼热红土平原、银月星尘细沙、地热熔岩岩床)
// 30..35: Lush Vegetation & Natural Wonders (生机翠绿草甸、幽谷夜光菌斑、樱花飘落草坪、深海珊瑚礁脉、霜冻冬草霜华、晨曦多肉生灵)
// 36..41: Crystals & Precious Gems (澄澈多棱白水晶、幽蓝海蓝宝石、炽热粉红碧玺、极地透光玄冰、秘境紫水晶簇、闪耀金红石晶面)
// 42..47: Metals & Chiseled Armor (拉丝钛金铠甲、锻造暗金浮雕、陨铁星核合金、铜绿青铜古器、镀银水银镜面、曜黑高碳晶钢)
// 48..53: Cosmic Energy & Pulsing Circuits (激荡集成电路、量子星门等离子体、时空星河星云、灵能符文能量阵、超导激光导轨、终末奇点光华)
uniform int material_type = 0;

uniform vec3 stone_color : source_color = vec3(0.05, 0.07, 0.11);
uniform vec3 rune_color : source_color = vec3(0.35, 0.75, 1.0);
uniform float activation : hint_range(0.0, 1.0) = 0.0;

// Analytical height functions for physical 3D vertex displacement & tangent normals
// 保证高度始终 >= 0.0，杜绝任何顶点向下塌陷穿透底板产生黑斑
float get_material_height(vec2 uv, float t) {
	int family = material_type / 6;
	int variant = material_type % 6;

	if (family == 0) {
		// 1. 水流与流体系 (Water & Fluids): 双频交错流体波浪，光滑无锯齿
		float freq = 8.0 + float(variant) * 1.5;
		float speed = 1.6 + float(variant) * 0.25;
		float w1 = sin(uv.x * freq + t * speed + sin(uv.y * 5.0)) * 0.5 + 0.5;
		float w2 = cos(uv.y * freq - t * (speed * 0.8) + cos(uv.x * 5.0)) * 0.5 + 0.5;
		float w3 = sin((uv.x - uv.y) * 12.0 + t * 2.1) * 0.5 + 0.5;
		return (w1 * 0.45 + w2 * 0.40 + w3 * 0.15) * 0.022;
	}
	else if (family == 1) {
		// 2. 柔软绒毛与织物系 (Fluffy & Velvet): 蓬松柔绒簇团 + 微细织锦浮雕
		float puff_freq = 14.0 + float(variant) * 2.5;
		float p1 = sin(uv.x * puff_freq + sin(uv.y * 10.0) * 1.2) * cos(uv.y * puff_freq + cos(uv.x * 10.0) * 1.2) * 0.5 + 0.5;
		float p2 = (sin((uv.x + uv.y) * 24.0) * cos((uv.x - uv.y) * 24.0) * 0.5 + 0.5);
		return (pow(p1, 1.3) * 0.72 + p2 * 0.28) * 0.036;
	}
	else if (family == 2) {
		// 3. 年轮原木与生机森林系 (Wood & Forest): 有机树木年轮起伏与细腻木理
		vec2 wood_p = (uv - vec2(0.5, 0.5)) * vec2(1.2 + float(variant) * 0.2, 3.2);
		float warp = sin(uv.y * 9.0 + uv.x * 5.0) * 0.18;
		float ring = sin((length(wood_p) + warp) * 20.0) * 0.5 + 0.5;
		float grain = sin(uv.x * 46.0 + warp * 4.0) * 0.5 + 0.5;
		return (ring * 0.72 + grain * 0.28) * 0.020;
	}
	else if (family == 3) {
		// 4. 大理石与地质岩石系 (Marble & Geology): 自然矿物裂脉浅浮雕
		float v1 = sin(uv.x * 9.0 + sin(uv.y * 11.0) * 1.8);
		float v2 = sin(uv.y * 13.0 + sin(uv.x * 8.0) * 1.5);
		float vein = smoothstep(0.32, 0.62, sin(v1 + v2 * 0.7) * 0.5 + 0.5);
		return vein * 0.016;
	}
	else if (family == 4) {
		// 5. 流沙与大地泥土系 (Sand & Earth): 连续风蚀沙丘波纹
		float dune = sin(uv.x * 14.0 + uv.y * 7.0 + sin(uv.y * 11.0) * 0.6) * 0.5 + 0.5;
		float micro_dune = sin(uv.x * 28.0 - uv.y * 14.0) * 0.5 + 0.5;
		return (dune * 0.8 + micro_dune * 0.2) * 0.022;
	}
	else if (family == 5) {
		// 6. 生机植被与自然奇观系 (Lush Flora): 圆润生态苔藓/草簇起伏
		float g1 = sin(uv.x * 18.0 + sin(uv.y * 9.0)) * cos(uv.y * 18.0 + cos(uv.x * 9.0)) * 0.5 + 0.5;
		float g2 = sin((uv.x + uv.y) * 28.0) * 0.5 + 0.5;
		return (g1 * 0.7 + g2 * 0.3) * 0.030;
	}
	else if (family == 6) {
		// 7. 琉璃宝石与多棱水晶系 (Crystals & Gems): 光滑对称宝石切面棱线
		float k = 6.0 + float(variant) * 0.8;
		float f_hex = abs(sin((uv.x * 1.732 + uv.y) * k) * sin((uv.x * 1.732 - uv.y) * k));
		return (1.0 - smoothstep(0.02, 0.22, f_hex)) * 0.026;
	}
	else if (family == 7) {
		// 8. 金属合金与精雕甲胄系 (Metals & Armor): 拉丝金属凹槽与边缘铆甲
		float brush = (sin(uv.y * (54.0 + float(variant) * 10.0)) * 0.5 + 0.5) * 0.008;
		vec2 rivet_d = abs(uv - vec2(0.5)) - vec2(0.36);
		float plate_rim = 1.0 - smoothstep(0.0, 0.06, max(rivet_d.x, rivet_d.y));
		return brush + plate_rim * 0.012;
	}
	else {
		// 9. 能量脉冲与星云奇点系 (Cosmic Energy & Circuits): 光滑浮雕脉冲母线
		float grid_k = 3.0 + float(variant % 3);
		float wire_x = 1.0 - smoothstep(0.03, 0.12, abs(fract(uv.x * grid_k) - 0.5));
		float wire_y = 1.0 - smoothstep(0.03, 0.12, abs(fract(uv.y * grid_k) - 0.5));
		return clamp(wire_x + wire_y, 0.0, 1.2) * 0.014;
	}
}

void vertex() {
	// 物理 3D 顶点位移变换（54 种材质立体微地形，沿各表面真实法线向上微凸，严禁向下穿模）
	float h = max(0.0, get_material_height(UV, TIME));
	VERTEX += NORMAL * h;
}

void fragment() {
	int family = material_type / 6;
	int variant = material_type % 6;

	float h = max(0.0, get_material_height(UV, TIME));

	// 有限差分梯度重算平滑法线（限制斜率，严禁法线倒翻形成死黑背阴面）
	float delta = 0.005;
	float h_r = max(0.0, get_material_height(UV + vec2(delta, 0.0), TIME));
	float h_u = max(0.0, get_material_height(UV + vec2(0.0, delta), TIME));
	float dh_dx = clamp((h_r - h) / delta, -0.28, 0.28);
	float dh_dy = clamp((h_u - h) / delta, -0.28, 0.28);
	
	// 水体与流体使用更平缓的法线过渡（0.18 坡度），彻底消除暗角与黑斑
	float normal_scale = (family == 0) ? 0.18 : 0.45;

	vec2 edge_dist = min(UV, vec2(1.0) - UV);
	float min_ed = min(edge_dist.x, edge_dist.y);
	float aa_ed = max(fwidth(min_ed), 0.004);
	float border_alpha = smoothstep(0.0, 0.045 + aa_ed, min_ed);

	vec3 albedo_out = stone_color;
	float metallic_out = 0.10;
	float roughness_out = 0.35;
	vec3 emission_out = vec3(0.0);

	// ================= 54 种丰富材质实时 PBR 物理着色包 (全流程 fwidth 抗锯齿优化) =================
	if (family == 0) {
		// 【0..5 水流与流体系】— 清澈波纹焦散、表面水光高光、零黑斑与边缘抗锯齿
		vec2 w_uv = UV * (9.0 + float(variant) * 1.4);
		float wave1 = sin(w_uv.x + TIME * 1.9 + sin(w_uv.y * 1.3));
		float wave2 = cos(w_uv.y - TIME * 1.5 + cos(w_uv.x * 1.3));
		float caustic_raw = sin(wave1 + wave2) * 0.5 + 0.5;
		float caustic = pow(caustic_raw, 2.8);
		float micro_glint = smoothstep(0.84, 0.98, caustic_raw);
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);

		vec3 base_water = vec3(0.11, 0.50, 0.86);
		vec3 light_water = vec3(0.32, 0.84, 0.98);
		if (variant == 1) {
			base_water = vec3(0.09, 0.42, 0.80);
			light_water = vec3(0.24, 0.76, 0.97);
		} else if (variant == 2) {
			base_water = vec3(0.10, 0.58, 0.62);
			light_water = vec3(0.28, 0.90, 0.84);
		} else if (variant == 3) {
			base_water = vec3(0.20, 0.50, 0.85);
			light_water = vec3(0.58, 0.84, 0.99);
		} else if (variant == 4) {
			base_water = vec3(0.26, 0.66, 0.92);
			light_water = vec3(0.74, 0.94, 1.0);
		} else if (variant == 5) {
			base_water = vec3(0.16, 0.46, 0.90);
			light_water = vec3(0.45, 0.82, 1.0);
		}

		albedo_out = mix(base_water, light_water, caustic * 0.55 + 0.45);
		albedo_out += vec3(0.85, 0.97, 1.0) * micro_glint * 0.16;
		metallic_out = 0.04;
		roughness_out = 0.18;
		emission_out = light_water * (caustic * 0.34 + fresnel * 0.22 + 0.24) + rune_color * activation * 0.32;
	}
	else if (family == 1) {
		// 【6..11 柔软绒毛与织物系】— 天鹅绒边缘散射光晕、柔暖微纤维凹凸、丝绒织物光泽
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 fabric_tint = vec3(0.92, 0.90, 0.98);
		if (variant == 1) fabric_tint = vec3(0.78, 0.70, 0.92);
		else if (variant == 2) fabric_tint = vec3(0.96, 0.88, 0.78);
		else if (variant == 3) fabric_tint = vec3(0.92, 0.82, 0.60);
		else if (variant == 4) fabric_tint = vec3(0.80, 0.75, 0.68);
		else if (variant == 5) fabric_tint = vec3(0.85, 0.92, 1.00);

		float weave = sin(UV.x * 48.0) * sin(UV.y * 48.0) * 0.04;
		float tuft_factor = clamp(h * 26.0 + weave, 0.0, 1.0);
		albedo_out = mix(mix(stone_color, fabric_tint, 0.55), fabric_tint, tuft_factor);
		metallic_out = (variant == 3) ? 0.15 : 0.0;
		roughness_out = (variant == 3) ? 0.45 : 0.94;
		emission_out = fabric_tint * fresnel * 0.36 + rune_color * activation * 0.32;
	}
	else if (family == 2) {
		// 【12..17 年轮原木与生机森林系】— 有机扭曲年轮 + fwidth 平滑抗锯齿木纤维 + 温润清漆
		vec2 wood_p = (UV - vec2(0.5, 0.5)) * vec2(1.2 + float(variant) * 0.2, 3.2);
		float warp = sin(UV.y * 9.0 + UV.x * 5.0) * 0.18;
		float ring_arg = (length(wood_p) + warp) * 20.0;
		float ring = sin(ring_arg) * 0.5 + 0.5;
		float fiber_aa = clamp(1.0 - fwidth(UV.x) * 35.0, 0.0, 1.0);
		float fiber = sin(UV.x * 46.0 + warp * 4.0) * 0.08 * fiber_aa;
		vec3 w_dark = vec3(0.25, 0.15, 0.08);
		vec3 w_light = vec3(0.50, 0.34, 0.19);
		if (variant == 1) { w_dark = vec3(0.12, 0.08, 0.06); w_light = vec3(0.26, 0.19, 0.14); }
		else if (variant == 2) { w_dark = vec3(0.10, 0.24, 0.12); w_light = vec3(0.28, 0.54, 0.26); }
		else if (variant == 3) { w_dark = vec3(0.10, 0.18, 0.28); w_light = vec3(0.24, 0.52, 0.75); }
		else if (variant == 4) { w_dark = vec3(0.15, 0.32, 0.16); w_light = vec3(0.36, 0.68, 0.34); }
		else if (variant == 5) { w_dark = vec3(0.38, 0.16, 0.10); w_light = vec3(0.68, 0.32, 0.19); }
		albedo_out = mix(w_dark, w_light, clamp(ring + fiber, 0.0, 1.0));
		metallic_out = 0.05;
		roughness_out = 0.44;
		emission_out = (variant == 3 ? vec3(0.15, 0.45, 0.72) * ring * 0.4 : vec3(0.0)) + rune_color * activation * 0.38;
	}
	else if (family == 3) {
		// 【18..23 大理石与地质岩石系】— 层次感自然矿脉 + 平滑抗锯齿边缘 + 高抛光镜面微反
		float v1 = sin(UV.x * 9.0 + sin(UV.y * 11.0) * 1.8);
		float v2 = sin(UV.y * 13.0 + sin(UV.x * 8.0) * 1.5);
		float v_val = sin(v1 + v2 * 0.7) * 0.5 + 0.5;
		float v_aa = max(fwidth(v_val), 0.03);
		float vein = smoothstep(0.42 - v_aa, 0.48 + v_aa, v_val);
		float sub_vein = smoothstep(0.68 - v_aa, 0.74 + v_aa, v_val) * 0.4;
		vec3 m_base = mix(stone_color, vec3(0.86, 0.90, 0.95), 0.48);
		vec3 m_vein = vec3(0.12, 0.16, 0.24);
		if (variant == 1) { m_vein = vec3(0.76, 0.58, 0.26); }
		else if (variant == 2) { m_base = vec3(0.11, 0.13, 0.17); m_vein = vec3(0.04, 0.05, 0.08); }
		else if (variant == 3) { m_base = vec3(0.12, 0.22, 0.55); m_vein = vec3(0.88, 0.76, 0.38); }
		else if (variant == 4) { m_base = vec3(0.08, 0.38, 0.24); m_vein = vec3(0.02, 0.18, 0.10); }
		else if (variant == 5) { m_base = vec3(0.28, 0.26, 0.30); m_vein = vec3(0.15, 0.14, 0.18); }
		albedo_out = mix(m_base, m_vein, clamp(vein * 0.75 + sub_vein * 0.35, 0.0, 1.0));
		metallic_out = (variant == 1 || variant == 3) ? 0.20 : 0.12;
		roughness_out = 0.12;
		emission_out = (variant == 1 ? vec3(0.7, 0.55, 0.2) * sub_vein * 0.35 : vec3(0.0)) + rune_color * activation * 0.34;
	}
	else if (family == 4) {
		// 【24..29 流沙与大地泥土系】— 风蚀沙丘双波纹 + 基于距离衰减的抗锯齿石英微晶闪烁
		float dune = sin(UV.x * 14.0 + UV.y * 7.0 + sin(UV.y * 11.0) * 0.6) * 0.5 + 0.5;
		vec2 cell_uv = floor(UV * 42.0) / 42.0;
		float grain_rnd = fract(sin(dot(cell_uv, vec2(127.1, 311.7))) * 43758.5453);
		float aa_atten = clamp(1.0 - fwidth(UV.x) * 40.0, 0.0, 1.0);
		float sparkle = smoothstep(0.94, 0.99, grain_rnd) * aa_atten * 0.35;
		vec3 s_base = vec3(0.42, 0.32, 0.19);
		vec3 s_crest = vec3(0.72, 0.56, 0.35);
		if (variant == 1) { s_base = vec3(0.35, 0.22, 0.42); s_crest = vec3(0.60, 0.40, 0.70); }
		else if (variant == 2) { s_base = vec3(0.20, 0.28, 0.16); s_crest = vec3(0.40, 0.52, 0.30); }
		else if (variant == 3) { s_base = vec3(0.48, 0.22, 0.15); s_crest = vec3(0.75, 0.38, 0.25); }
		else if (variant == 4) { s_base = vec3(0.35, 0.38, 0.45); s_crest = vec3(0.68, 0.74, 0.86); }
		else if (variant == 5) { s_base = vec3(0.24, 0.12, 0.10); s_crest = vec3(0.58, 0.24, 0.12); }
		albedo_out = mix(s_base, s_crest, dune) + vec3(sparkle);
		metallic_out = 0.05;
		roughness_out = 0.84;
		emission_out = (variant == 5) ? vec3(0.9, 0.32, 0.1) * (dune * 0.35) : rune_color * activation * 0.24;
	}
	else if (family == 5) {
		// 【30..35 生机植被与自然奇观系】— 丰饶分层草叶簇 + 晨露润泽微高光
		vec3 g_deep = vec3(0.09, 0.26, 0.12);
		vec3 g_light = vec3(0.28, 0.62, 0.30);
		if (variant == 1) { g_deep = vec3(0.12, 0.10, 0.32); g_light = vec3(0.30, 0.60, 0.86); }
		else if (variant == 2) { g_deep = vec3(0.38, 0.20, 0.28); g_light = vec3(0.78, 0.50, 0.64); }
		else if (variant == 3) { g_deep = vec3(0.10, 0.25, 0.35); g_light = vec3(0.24, 0.68, 0.76); }
		else if (variant == 4) { g_deep = vec3(0.22, 0.35, 0.42); g_light = vec3(0.68, 0.86, 0.96); }
		else if (variant == 5) { g_deep = vec3(0.18, 0.38, 0.30); g_light = vec3(0.45, 0.74, 0.58); }
		float g_fac = clamp(h * 32.0, 0.0, 1.0);
		float dew = smoothstep(0.75, 0.98, g_fac);
		albedo_out = mix(g_deep, g_light, g_fac) + vec3(0.12, 0.18, 0.12) * dew;
		metallic_out = 0.02;
		roughness_out = mix(0.78, 0.35, dew);
		emission_out = g_light * g_fac * 0.28 + rune_color * activation * 0.34;
	}
	else if (family == 6) {
		// 【36..41 琉璃宝石与多棱水晶系】— fwidth 抗锯齿宝石棱面折射 + 边缘菲涅尔晶光
		float k = 6.0 + float(variant) * 0.8;
		float f_hex = abs(sin((UV.x * 1.732 + UV.y) * k) * sin((UV.x * 1.732 - UV.y) * k));
		float f_aa = max(fwidth(f_hex), 0.02);
		float facet = 1.0 - smoothstep(0.06 - f_aa, 0.16 + f_aa, f_hex);
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
		vec3 c_tint = vec3(0.85, 0.95, 1.0);
		if (variant == 1) c_tint = vec3(0.35, 0.75, 0.95);
		else if (variant == 2) c_tint = vec3(0.95, 0.45, 0.68);
		else if (variant == 3) c_tint = vec3(0.70, 0.88, 1.00);
		else if (variant == 4) c_tint = vec3(0.65, 0.40, 0.92);
		else if (variant == 5) c_tint = vec3(0.95, 0.75, 0.30);
		albedo_out = mix(stone_color, c_tint, 0.44) + c_tint * facet * 0.48;
		metallic_out = 0.22;
		roughness_out = 0.07;
		emission_out = c_tint * (facet * 0.75 + fresnel * 0.35) + rune_color * activation * 0.55;
	}
	else if (family == 7) {
		// 【42..47 金属合金与精雕甲胄系】— fwidth 抗锯齿金属拉丝 + 铠甲倒角边缘高光
		float brush_aa = clamp(1.0 - fwidth(UV.y) * 45.0, 0.0, 1.0);
		float brush = sin(UV.y * (54.0 + float(variant) * 10.0)) * 0.055 * brush_aa;
		vec2 rivet_d = abs(UV - vec2(0.5)) - vec2(0.36);
		float r_aa = max(fwidth(max(rivet_d.x, rivet_d.y)), 0.008);
		float plate_rim = smoothstep(0.0 - r_aa, 0.02 + r_aa, max(rivet_d.x, rivet_d.y)) * (1.0 - smoothstep(0.03, 0.06 + r_aa, max(rivet_d.x, rivet_d.y)));
		vec3 m_col = vec3(0.62, 0.66, 0.74);
		if (variant == 1) m_col = vec3(0.84, 0.70, 0.36);
		else if (variant == 2) m_col = vec3(0.44, 0.47, 0.58);
		else if (variant == 3) m_col = vec3(0.36, 0.60, 0.50);
		else if (variant == 4) m_col = vec3(0.86, 0.90, 0.94);
		else if (variant == 5) m_col = vec3(0.22, 0.25, 0.30);
		albedo_out = mix(stone_color, m_col, 0.78) + vec3(brush) + m_col * plate_rim * 0.22;
		metallic_out = 0.90;
		roughness_out = 0.20;
		emission_out = m_col * plate_rim * 0.12 + rune_color * activation * 0.38;
	}
	else {
		// 【48..53 能量脉冲与星云奇点系】— 严格 fwidth 抗锯齿细光路导轨 + 等离子体微光
		float grid_k = 3.0 + float(variant % 3);
		float dx = abs(fract(UV.x * grid_k) - 0.5);
		float dy = abs(fract(UV.y * grid_k) - 0.5);
		float aa_x = max(fwidth(UV.x * grid_k), 0.02);
		float aa_y = max(fwidth(UV.y * grid_k), 0.02);
		float wire_x = 1.0 - smoothstep(0.025, 0.055 + aa_x, dx);
		float wire_y = 1.0 - smoothstep(0.025, 0.055 + aa_y, dy);
		float pulse = sin(TIME * (5.0 + float(variant) * 0.6) - (UV.x + UV.y) * 12.0) * 0.5 + 0.5;
		float arc = clamp(wire_x + wire_y, 0.0, 1.3) * (0.38 + pulse * 0.62);
		vec3 e_col = rune_color;
		if (variant == 1) e_col = vec3(0.3, 0.9, 0.8);
		else if (variant == 2) e_col = vec3(0.8, 0.4, 0.95);
		else if (variant == 3) e_col = vec3(0.4, 0.8, 1.0);
		else if (variant == 4) e_col = vec3(1.0, 0.6, 0.2);
		else if (variant == 5) e_col = vec3(0.9, 0.3, 0.7);
		albedo_out = mix(stone_color, vec3(0.06, 0.09, 0.17), 0.85);
		metallic_out = 0.55;
		roughness_out = 0.28;
		emission_out = e_col * arc * 2.2 + rune_color * activation * 0.45;
	}

	// 柔和微倒角边界环境遮挡，消除方块硬边缘锯齿
	albedo_out *= (0.76 + 0.24 * border_alpha);

	ALBEDO = albedo_out;
	METALLIC = metallic_out;
	ROUGHNESS = roughness_out;
	EMISSION = emission_out;
	// 视图空间切线/副切线法线扰动，确保无论哪个面的朝向，表面法线均向外微动，严禁倒翻入黑腔
	NORMAL = normalize(NORMAL - dh_dx * normal_scale * TANGENT - dh_dy * normal_scale * BINORMAL);
}
