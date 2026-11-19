shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color = vec4(0.74, 0.88, 1.0, 0.25);

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float soft_disc = 1.0 - smoothstep(0.55, 1.0, radius);
	float rim = smoothstep(0.80, 0.88, radius) * (1.0 - smoothstep(0.88, 1.0, radius));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (soft_disc + rim * 0.5);
}
