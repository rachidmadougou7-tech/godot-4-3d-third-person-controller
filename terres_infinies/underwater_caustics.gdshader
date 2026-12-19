shader_type canvas_item;

uniform vec4 water_tint : source_color = vec4(0.015, 0.13, 0.22, 1.0);
uniform float opacity : hint_range(0.0, 0.65) = 0.30;
uniform float caustic_strength : hint_range(0.0, 0.25) = 0.085;

void fragment() {
	vec2 uv = SCREEN_UV;
	float wave_a = sin(uv.x * 19.0 + uv.y * 11.0 + TIME * 0.72);
	float wave_b = sin(uv.y * 23.0 - uv.x * 8.0 - TIME * 0.54);
	float caustic = smoothstep(0.78, 0.98, wave_a * wave_b);
	vec3 tint = mix(water_tint.rgb, vec3(0.24, 0.62, 0.68), caustic * caustic_strength * 3.0);
	COLOR = vec4(tint, opacity);
}
