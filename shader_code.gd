extends RefCounted
# Shader-Code: PS1-Optik (Objekte) und VHS-Filter (Bildschirm)

const PS1 := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec4 farbe : source_color = vec4(1.0);
uniform float emission_staerke = 0.0;
uniform vec2 uv_skala = vec2(1.0);
uniform vec2 snap = vec2(200.0, 112.0);
uniform bool stabil = false;
uniform float dichte = 0.5;
varying vec2 uv_aff;
varying float ww;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 cp = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	uv_aff = UV * uv_skala * cp.w;
	ww = cp.w;
	if (!stabil && cp.w > 0.5) {
		vec2 n = cp.xy / cp.w;
		n = floor(n * snap + 0.5) / snap;
		cp.xy = n * cp.w;
		vec4 vp = INV_PROJECTION_MATRIX * cp;
		VERTEX = (inverse(MODELVIEW_MATRIX) * vp).xyz;
	}
}

void fragment() {
	vec2 uv = uv_aff / ww;
	if (stabil) {
		vec3 a = abs(wn);
		vec2 q = wp.xy;
		if (a.y > 0.5) {
			q = wp.xz;
		} else if (a.x > 0.5) {
			q = wp.zy;
		}
		uv = q * dichte;
	}
	vec3 t = texture(tex, uv).rgb;
	ALBEDO = t * farbe.rgb;
	ROUGHNESS = 1.0;
	EMISSION = farbe.rgb * emission_staerke;
}
"""

const VHS := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float stoerung = 0.0;
uniform float zeit = 0.0;
uniform float schnee = 0.0;
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = 1.0 - smoothstep(0.0, 0.05, abs(uv.y - fract(zeit * 0.11)));
	uv.x += band * (0.006 + stoerung * 0.05) * sin(zeit * 40.0 + uv.y * 150.0);
	uv.x += (rnd(vec2(floor(uv.y * 160.0), floor(zeit * 25.0))) - 0.5) * 0.012 * stoerung;
	uv.x += sin(uv.y * 30.0 + zeit * 2.0) * 0.0007;
	if (uv.y > 0.955) {
		uv.x += (rnd(vec2(floor(zeit * 30.0), floor(uv.y * 80.0))) - 0.5) * 0.05;
	}
	float ab = 0.0015 + stoerung * 0.006;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(ab, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(ab, 0.0)).b;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, 0.7) * vec3(1.06, 1.0, 0.88);
	col *= 0.9 + 0.1 * sin(uv.y * 1000.0);
	col += (rnd(uv * vec2(640.0, 480.0) + fract(zeit)) - 0.5) * (0.07 + stoerung * 0.3);
	col += band * stoerung * 0.15;
	col *= mix(0.55, 1.0, 1.0 - smoothstep(0.25, 0.95, distance(uv, vec2(0.5))));
	col = mix(col, vec3(rnd(uv * vec2(640.0, 480.0) + fract(zeit * 3.0))), schnee);
	ivec2 fc = ivec2(FRAGCOORD.xy / 2.0);
	float th = BAYER[(fc.y % 4) * 4 + (fc.x % 4)] / 16.0 - 0.5;
	col += th / 20.0;
	col = floor(col * 31.0 + 0.5) / 31.0;
	COLOR = vec4(col, 1.0);
}
"""
