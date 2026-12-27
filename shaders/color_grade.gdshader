shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.65;
uniform float exposure : hint_range(0.5, 2.0) = 1.18;
uniform float gamma_lift : hint_range(0.5, 1.5) = 0.88;
uniform float contrast : hint_range(0.5, 2.0) = 1.06;
uniform float black_point : hint_range(0.0, 0.1) = 0.006;

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb * exposure;
	color = pow(max(color, vec3(0.0)), vec3(gamma_lift));
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	float shadows = (1.0 - smoothstep(0.03, 0.42, luma)) * strength;
	float highlights = smoothstep(0.42, 0.88, luma) * strength;

	// Ombres froides bleu-violet, avec une très légère remontée pour garder le relief.
	color *= mix(vec3(1.0), vec3(0.78, 0.84, 1.12), shadows * 0.55);
	color += vec3(0.004, 0.002, 0.012) * shadows;

	// Hautes lumières magenta, puis cyan sur les sources déjà froides.
	color *= mix(vec3(1.0), vec3(1.10, 0.90, 1.08), highlights * 0.42);
	float cyan = smoothstep(0.30, 0.80, color.b) * highlights;
	color *= mix(vec3(1.0), vec3(0.90, 1.08, 1.12), cyan * 0.25);

	color = (color - black_point) * contrast + black_point;
	COLOR = vec4(max(color, vec3(0.0)), 1.0);
}
