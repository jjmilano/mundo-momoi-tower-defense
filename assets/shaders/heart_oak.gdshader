shader_type canvas_item;
render_mode unshaded;
uniform float phase_time = 0.0;
uniform float motion_amount : hint_range(0.0, 1.0) = 1.0;
uniform float health : hint_range(0.0, 1.0) = 1.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float breath = 0.5 + 0.5 * sin(phase_time * 1.5 * motion_amount);
	float gold = smoothstep(0.02, 0.22, base.r - base.b) * smoothstep(0.35, 0.7, UV.y);
	float danger = 1.0 - smoothstep(0.18, 0.48, health);
	float danger_pulse = (0.5 + 0.5 * sin(phase_time * 4.2 * motion_amount)) * danger * 0.16;
	base.rgb += vec3(0.13, 0.09, 0.02) * gold * breath * 0.3;
	base.rgb = mix(base.rgb, base.rgb * vec3(0.9, 0.78, 0.71), (1.0 - health) * 0.3);
	base.rgb = mix(base.rgb, vec3(0.82, 0.39, 0.31), danger_pulse);
	base.rgb = mix(base.rgb, vec3(1.0, 0.76, 0.54), hurt * 0.35);
	COLOR = base;
}

