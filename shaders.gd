extends RefCounted
# Shader code: PS1 look (objects) and VHS filter (screen)

const PS1 := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float emission_strength = 0.0;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 snap = vec2(200.0, 112.0);
uniform bool stable = false;
uniform float density = 0.5;
varying vec2 uv_affine;
varying float w_clip;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 cp = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	uv_affine = UV * uv_scale * cp.w;
	w_clip = cp.w;
	if (!stable && cp.w > 0.5) {
		vec2 n = cp.xy / cp.w;
		n = floor(n * snap + 0.5) / snap;
		cp.xy = n * cp.w;
		vec4 vp = INV_PROJECTION_MATRIX * cp;
		VERTEX = (inverse(MODELVIEW_MATRIX) * vp).xyz;
	}
}

void fragment() {
	vec2 uv = uv_affine / w_clip;
	if (stable) {
		vec3 a = abs(world_normal);
		vec2 q = world_pos.xy;
		if (a.y > 0.5) {
			q = world_pos.xz;
		} else if (a.x > 0.5) {
			q = world_pos.zy;
		}
		uv = q * density;
	}
	vec3 t = texture(tex, uv).rgb;
	ALBEDO = t * tint.rgb;
	ROUGHNESS = 1.0;
	EMISSION = tint.rgb * emission_strength;
}
"""

const VHS := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float disturbance = 0.0;
uniform float time_s = 0.0;
uniform float snow = 0.0;
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float rand_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float tracking_band = 1.0 - smoothstep(0.0, 0.05, abs(uv.y - fract(time_s * 0.11)));
	uv.x += tracking_band * (0.006 + disturbance * 0.05) * sin(time_s * 40.0 + uv.y * 150.0);
	uv.x += (rand_hash(vec2(floor(uv.y * 160.0), floor(time_s * 25.0))) - 0.5) * 0.012 * disturbance;
	uv.x += sin(uv.y * 30.0 + time_s * 2.0) * 0.0007;
	if (uv.y > 0.955) {
		uv.x += (rand_hash(vec2(floor(time_s * 30.0), floor(uv.y * 80.0))) - 0.5) * 0.05;
	}
	float aberration = 0.0015 + disturbance * 0.006;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(aberration, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(aberration, 0.0)).b;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, 0.7) * vec3(1.06, 1.0, 0.88);
	col *= 0.9 + 0.1 * sin(uv.y * 1000.0);
	col += (rand_hash(uv * vec2(640.0, 480.0) + fract(time_s)) - 0.5) * (0.07 + disturbance * 0.3);
	col += tracking_band * disturbance * 0.15;
	col *= mix(0.55, 1.0, 1.0 - smoothstep(0.25, 0.95, distance(uv, vec2(0.5))));
	col = mix(col, vec3(rand_hash(uv * vec2(640.0, 480.0) + fract(time_s * 3.0))), snow);
	ivec2 fc = ivec2(FRAGCOORD.xy / 2.0);
	float th = BAYER[(fc.y % 4) * 4 + (fc.x % 4)] / 16.0 - 0.5;
	col += th / 20.0;
	col = floor(col * 31.0 + 0.5) / 31.0;
	COLOR = vec4(col, 1.0);
}
"""
