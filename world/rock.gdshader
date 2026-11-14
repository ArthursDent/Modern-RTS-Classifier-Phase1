shader_type spatial;

// Poly Haven scanned rock (CC0): its own albedo, normal and AO/roughness maps, with the warm scan colour
// pulled toward the theatre's grey-green stone. `grey` is how much colour is removed.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D arm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grey = 0.6;
uniform vec3 tint : source_color = vec3(0.86, 0.9, 0.88);

void fragment() {
	vec3 c = texture(albedo_map, UV).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(luma), grey) * tint;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	vec3 arm = texture(arm_map, UV).rgb;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = max(arm.g, 0.7);
	METALLIC = 0.0;
}
