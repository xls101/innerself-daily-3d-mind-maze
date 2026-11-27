shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque;

uniform vec3 crystal_tint : source_color = vec3(0.25, 0.38, 0.50);
uniform float opacity : hint_range(0.05, 0.65) = 0.32;

void fragment() {
    float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
    float rim = pow(1.0 - facing, 5.0);
    ALBEDO = crystal_tint * (0.55 + 0.45 * rim);
    ALPHA = clamp(opacity + rim * 0.18, 0.05, 0.80);
}
