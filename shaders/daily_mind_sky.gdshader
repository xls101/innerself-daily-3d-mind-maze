shader_type sky;

uniform float day_seed : hint_range(0.0, 65535.0) = 1124.0;
uniform int octaves : hint_range(2, 4) = 3;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;
uniform float nebula_gain : hint_range(0.0, 1.0) = 0.55;
uniform vec3 void_color : source_color = vec3(0.018, 0.025, 0.060);
uniform vec3 mist_a : source_color = vec3(0.16, 0.24, 0.42);
uniform vec3 mist_b : source_color = vec3(0.24, 0.16, 0.34);

float hash3(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x);
    float b = mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x);
    float c = mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x);
    float d = mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x);
    return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

float fbm3(vec3 p) {
    float sum = 0.0;
    float weight = 0.5;
    float norm = 0.0;
    for (int i = 0; i < 4; i++) {
        if (i >= octaves) {
            break;
        }
        sum += weight * noise3(p);
        norm += weight;
        p = p * 2.03 + vec3(13.1, 7.7, 19.3);
        weight *= 0.5;
    }
    return sum / max(norm, 0.001);
}

void sky() {
    if (AT_CUBEMAP_PASS) {
        COLOR = void_color + (mist_a + mist_b) * 0.035;
    } else {
        vec3 dir = normalize(EYEDIR);
        vec3 seed_offset = vec3(day_seed * 0.0031, day_seed * 0.0017, day_seed * 0.0023);
        
        // 动态多频深空星云流速（平滑灵动，生生不息）
        float phase = TIME * 0.038;
        vec3 drift = vec3(sin(phase * 0.8), 0.35 * cos(phase * 1.2), 0.20 * sin(phase * 1.6));
        vec3 p = dir * 3.8 + seed_offset + drift * 2.8 * motion_scale;
        
        float warp = fbm3(p * 0.73 + vec3(sin(TIME * 0.025) * 0.4));
        float cloud = fbm3(p + vec3(warp * 1.6));
        float density = smoothstep(0.38, 0.76, cloud);
        float color_mix = smoothstep(0.20, 0.80, fbm3(p * 0.54 + vec3(8.1, sin(TIME * 0.03) * 0.5, 0.0)));
        
        // 星云呼吸律动与深空极光缎带
        float breath = sin(TIME * 0.30) * 0.10 + 0.90;
        float aurora = sin(TIME * 0.45 + p.y * 2.2 + warp * 3.5) * 0.5 + 0.5;
        vec3 aurora_color = mix(vec3(0.25, 0.65, 0.95), vec3(0.75, 0.35, 0.88), aurora);
        
        // 繁星微光闪烁（Twinkling Starfield）
        float star_hash = hash3(floor(dir * 175.0 + seed_offset));
        float twinkle = sin(TIME * 2.8 + star_hash * 25.0) * 0.35 + 0.65;
        float stars = pow(max(noise3(dir * 175.0 + seed_offset), 0.0), 34.0) * 1.9 * twinkle;
        
        vec3 final_nebula = mix(mist_a, mist_b, color_mix) * density * nebula_gain * breath;
        COLOR = void_color + final_nebula + aurora_color * pow(aurora, 2.8) * 0.25 * density;
        COLOR += vec3(0.78, 0.86, 0.98) * stars;
    }
}
