shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform int pad_state = 0; // 0 = locked, 1 = filling, 2 = unlocked
uniform vec4 bg_color : source_color = vec4(0.937, 0.886, 0.769, 1.0);
uniform vec4 fill_color : source_color = vec4(0.878, 0.698, 0.227, 1.0);
uniform vec4 unlocked_color : source_color = vec4(0.851, 0.780, 0.604, 1.0);
uniform vec4 border_color : source_color = vec4(0.180, 0.478, 0.455, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.722, 0.251, 0.184, 1.0);

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = bg_color.rgb;

	if (pad_state == 2) {
		col = unlocked_color.rgb;
		vec2 p = uv - vec2(0.5);
		float circ_mask = 1.0 - smoothstep(0.20, 0.212, length(p));
		float d_check = min(
			sd_segment(p, vec2(-0.085, 0.005), vec2(-0.02, 0.07)),
			sd_segment(p, vec2(-0.02, 0.07), vec2(0.09, -0.06))
		);
		float check_mask = 1.0 - smoothstep(0.024, 0.032, d_check);
		col = mix(col, border_color.rgb, circ_mask);
		col = mix(col, bg_color.rgb, check_mask * circ_mask);
	} else if (pad_state == 1 && progress > 0.001) {
		float filled = step(1.0 - progress, uv.y);
		col = mix(bg_color.rgb, fill_color.rgb, filled);
	}

	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	if (edge < 0.066) {
		col = border_color.rgb;
	} else if (edge >= 0.098 && edge < 0.116) {
		col = stripe_color.rgb;
	}

	vec2 stud_uv = abs(uv - vec2(0.5));
	float d_stud = length(stud_uv - vec2(0.363, 0.363));
	col = mix(col, border_color.rgb, 1.0 - smoothstep(0.021, 0.027, d_stud));

	ALBEDO = col;
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
}
