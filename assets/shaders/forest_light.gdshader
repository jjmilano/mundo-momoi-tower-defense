shader_type canvas_item;
render_mode unshaded;
uniform float phase_time = 0.0;
uniform float motion_amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 cell = floor(UV * 400.0) / 400.0;
	float t = phase_time * motion_amount;
	float canopy = sin(cell.x * 61.0 + sin(cell.y * 23.0) + t * 0.22)
		* cos(cell.y * 47.0 - cell.x * 11.0 + t * 0.15);
	float shafts = pow(max(0.0, sin((cell.x + cell.y * 0.4) * 36.0 + t * 0.08)), 8.0);
	float edge = smoothstep(0.05, 0.55, distance(UV, vec2(0.5)));
	base.rgb *= 1.0 + canopy * 0.025 - edge * 0.055;
	base.rgb += vec3(0.98, 0.83, 0.44) * shafts * 0.018;
	COLOR = base;
}

