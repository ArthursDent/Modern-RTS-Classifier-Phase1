shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;

// Photo grass sprigs (ambientCG Foliage007, CC0) on crossed cards. Vertex colour red is height up the
// card: it drives wind sway and darkens the roots. Each tuft gets its own tint from its world position.
uniform sampler2D sprigs : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind_strength = 0.16;
uniform float wind_speed = 1.3;
uniform vec3 fresh_tint : source_color = vec3(1.1, 1.25, 0.7);
uniform vec3 dry_tint : source_color = vec3(1.35, 1.2, 0.7);

varying float variation;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	variation = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float t = TIME * wind_speed;
	float gust = sin(t + origin.x * 0.045 + origin.z * 0.03) * 0.6 + sin(t * 2.3 + origin.x * 0.2) * 0.4;
	float lift = COLOR.r * COLOR.r;
	VERTEX.x += gust * wind_strength * lift;
	VERTEX.z += cos(t * 0.8 + origin.z * 0.05) * wind_strength * 0.5 * lift;
	NORMAL = vec3(0.0, 1.0, 0.0); // Lit like the ground: no dark backs on double-sided cards.
}

void fragment() {
	vec4 tex = texture(sprigs, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	vec3 tint = mix(fresh_tint, dry_tint, smoothstep(0.55, 1.0, variation));
	ALBEDO = tex.rgb * tint * mix(0.72, 1.0, COLOR.r);
	ROUGHNESS = 1.0;
}
