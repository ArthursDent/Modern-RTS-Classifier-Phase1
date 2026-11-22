shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;

// Tree foliage cards (ambientCG CC0 atlases). Vertex colour: red = how far the card sits from its
// anchor, green = ambient light up the crown (darker low down). `grey` pulls the
// scan colour toward grey before `tint` is applied, so one atlas makes any green.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.3, 0.45, 0.2);
uniform vec3 dry_tint : source_color = vec3(0.45, 0.5, 0.2);
uniform float grey = 0.5;
uniform float cutoff = 0.2;
uniform float alpha_boost = 2.5; // Keeps thin strands alive in the distant mip levels.

varying float variation;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	variation = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	ALPHA = clamp(tex.a * alpha_boost, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 base = mix(tex.rgb, vec3(luma), grey);
	vec3 colour = mix(tint, dry_tint, smoothstep(0.6, 1.0, variation));
	ALBEDO = base * colour * 2.0 * mix(0.5, 1.0, COLOR.g);
	ROUGHNESS = 1.0;
}
