shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, unshaded;

uniform vec4 tint_color : source_color = vec4(0.56, 0.81, 1.0, 1.0);
uniform float center_alpha : hint_range(0.01, 0.3) = 0.04;
uniform float edge_alpha : hint_range(0.05, 0.8) = 0.28;
uniform float grid_divs = 5.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.2);

	// 抗锯齿平滑网格线
	vec2 uv_scaled = UV * grid_divs;
	vec2 uv_deriv = fwidth(uv_scaled);
	vec2 grid_dist = abs(fract(uv_scaled - 0.5) - 0.5);
	vec2 grid_smooth = smoothstep(uv_deriv * 1.5, vec2(0.0), grid_dist);
	float grid_line = max(grid_smooth.x, grid_smooth.y);

	// 抗锯齿边缘柔和边框
	vec2 border_dist = abs(UV - 0.5);
	vec2 border_deriv = fwidth(border_dist);
	vec2 border_smooth = smoothstep(vec2(0.485) - border_deriv * 2.0, vec2(0.495), border_dist);
	float frame = max(border_smooth.x, border_smooth.y);

	float alpha = clamp(center_alpha + fresnel * edge_alpha + grid_line * 0.10 + frame * 0.25, 0.0, 0.65);
	vec3 col = mix(tint_color.rgb * 0.80, tint_color.rgb * 1.20 + vec3(0.12), fresnel * 0.5 + grid_line * 0.2 + frame * 0.4);
	ALBEDO = col;
	ALPHA = alpha;
}
