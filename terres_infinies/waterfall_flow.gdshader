shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;

uniform vec4 water_tint : source_color = vec4(0.13, 0.55, 0.66, 0.88);
uniform float flow_speed : hint_range(0.1, 8.0) = 2.8;
uniform float streak_frequency : hint_range(4.0, 48.0) = 22.0;

void fragment() {
	float flow_phase = UV.y * streak_frequency - TIME * flow_speed;
	float wave = sin(flow_phase + sin(UV.x * 13.0 + TIME * 0.8) * 1.1);
	float streak = smoothstep(-0.35, 0.85, wave);
	float turbulence = sin(UV.x * 31.0 + sin(UV.y * 12.0 - TIME * 1.7) * 1.8) * 0.5 + 0.5;
	float foam = smoothstep(0.72, 0.96, turbulence) * 0.42;
	vec3 base_color = water_tint.rgb * (0.68 + streak * 0.32);
	ALBEDO = mix(base_color, vec3(0.82, 0.96, 0.98), foam);
	EMISSION = base_color * 0.08;
	ALPHA = water_tint.a;
}
