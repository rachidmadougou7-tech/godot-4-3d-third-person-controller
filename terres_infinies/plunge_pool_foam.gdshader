shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 foam_color : source_color = vec4(0.48, 0.78, 0.79, 1.0);
uniform float foam_opacity : hint_range(0.0, 0.8) = 0.38;
uniform float foam_speed : hint_range(0.0, 3.0) = 1.0;

void fragment() {
	vec2 centered_uv = UV - vec2(0.5);
	float radial = length(centered_uv);
	float edge_fade = 1.0 - smoothstep(0.34, 0.50, radial);
	float ring_a = sin(radial * 78.0 - TIME * 2.2 * foam_speed);
	float ring_b = sin((UV.x * 31.0 + UV.y * 19.0) + TIME * 1.7 * foam_speed);
	float ring_c = sin((UV.y * 27.0 - UV.x * 14.0) - TIME * 1.3 * foam_speed);
	float turbulence = ring_a * 0.36 + ring_b * ring_c * 0.42 + 0.32;
	float foam_mask = smoothstep(0.20, 0.78, turbulence);
	float broken_edge = smoothstep(0.04, 0.22, edge_fade + ring_b * 0.035);
	float alpha = foam_opacity * foam_mask * broken_edge * edge_fade;
	ALBEDO = mix(foam_color.rgb * 0.82, vec3(0.88, 0.98, 0.98), foam_mask * 0.45);
	EMISSION = ALBEDO * 0.06;
	ALPHA = alpha;
}
