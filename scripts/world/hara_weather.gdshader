shader_type spatial;
render_mode specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void vertex() {
	// Dominant-axis projection keeps the mortar and paving at the same scale.
	vec3 n = abs(NORMAL);
	UV = (n.y > max(n.x, n.z) ? VERTEX.xz : (n.x > n.z ? VERTEX.zy : VERTEX.xy)) * 0.16;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float coarse = texture(grain, UV).r;
	float fine = texture(grain, UV * 4.7).r;
	ALBEDO = COLOR.rgb * (0.42 + coarse * 0.5 + fine * 0.66);
	ROUGHNESS = 0.95;
}
