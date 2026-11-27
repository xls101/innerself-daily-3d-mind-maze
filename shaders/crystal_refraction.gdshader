shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 crystal_tint : source_color = vec3(0.25, 0.38, 0.50);
uniform float ior : hint_range(1.05, 1.70) = 1.45;
uniform float thickness : hint_range(0.0, 0.035) = 0.012;
uniform float opacity : hint_range(0.05, 0.65) = 0.32;
uniform float absorption : hint_range(0.0, 0.5) = 0.16;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float facing = clamp(dot(n, v), 0.0, 1.0);
    float f0 = (ior - 1.0) / (ior + 1.0);
    f0 *= f0;
    float fresnel = f0 + (1.0 - f0) * pow(1.0 - facing, 5.0);
    vec2 offset = n.xy * thickness * (1.0 - 1.0 / ior);
    vec2 sample_uv = clamp(SCREEN_UV + offset, vec2(0.002), vec2(0.998));
    vec3 transmitted = texture(scene_color, sample_uv).rgb;
    ALBEDO = mix(transmitted, crystal_tint, absorption) + crystal_tint * fresnel * 0.35;
    ALPHA = clamp(opacity + fresnel * 0.20, 0.05, 0.80);
}
