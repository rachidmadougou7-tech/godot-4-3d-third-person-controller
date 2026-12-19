shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 water_tint : source_color = vec4(0.18, 0.62, 0.72, 0.82);
uniform float flow_speed : hint_range(0.1, 8.0) = 2.6;
uniform float streak_frequency : hint_range(4.0, 48.0) = 24.0;
uniform float turbulence_scale : hint_range(4.0, 64.0) = 28.0;
uniform float foam_strength : hint_range(0.0, 1.0) = 0.38;

void fragment() {
	float flow = UV.y * streak_frequency - TIME * flow_speed;
	float broad_streaks = sin(flow + sin(UV.x * 12.0 + TIME * 0.7) * 1.25);
	float fine_streaks = sin(flow * 1.9 + UV.x * turbulence_scale + sin(TIME * 1.8 + UV.y * 8.0));
	float turbulence = broad_streaks * 0.58 + fine_streaks * 0.22;
	float bright_water = smoothstep(-0.45, 0.82, turbulence);
	float broken_foam = smoothstep(0.58, 0.94, sin(UV.x * 37.0 + flow * 0.72) * 0.5 + 0.5);
	float base_splash = smoothstep(0.78, 1.0, UV.y) * broken_foam * foam_strength;
	vec3 deep_color = water_tint.rgb * (0.62 + bright_water * 0.34);
	ALBEDO = mix(deep_color, vec3(0.82, 0.96, 0.98), base_splash * 0.75);
	EMISSION = deep_color * 0.07;
	ALPHA = clamp(water_tint.a * (0.72 + bright_water * 0.28), 0.0, 0.92);
}
