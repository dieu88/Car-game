shader_type sky;

uniform vec3 top_color : source_color = vec3(0.025, 0.018, 0.055);
uniform vec3 horizon_color : source_color = vec3(0.16, 0.10, 0.22);
uniform vec3 ground_color : source_color = vec3(0.015, 0.018, 0.028);
uniform vec3 cyan_color : source_color = vec3(0.20, 0.65, 0.72);
uniform vec3 magenta_color : source_color = vec3(0.72, 0.20, 0.42);
uniform float neon_strength : hint_range(0.0, 1.0) = 0.28;
uniform float nebula_strength : hint_range(0.0, 1.0) = 0.45;
uniform float nebula_scale : hint_range(0.5, 8.0) = 3.2;
uniform int nebula_octaves : hint_range(0, 4) = 4;
uniform float energy : hint_range(0.1, 2.0) = 1.25;

vec3 hash33(vec3 p) {
	p = vec3(
		dot(p, vec3(127.1, 311.7, 74.7)),
		dot(p, vec3(269.5, 183.3, 246.1)),
		dot(p, vec3(113.5, 271.9, 124.6))
	);
	return normalize(fract(sin(p) * 43758.5453123) * 2.0 - 1.0);
}

// Bruit de Perlin 3D : des gradients évitent les plaques des bruits de valeur.
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float n000 = dot(hash33(i + vec3(0.0, 0.0, 0.0)), f - vec3(0.0, 0.0, 0.0));
	float n100 = dot(hash33(i + vec3(1.0, 0.0, 0.0)), f - vec3(1.0, 0.0, 0.0));
	float n010 = dot(hash33(i + vec3(0.0, 1.0, 0.0)), f - vec3(0.0, 1.0, 0.0));
	float n110 = dot(hash33(i + vec3(1.0, 1.0, 0.0)), f - vec3(1.0, 1.0, 0.0));
	float n001 = dot(hash33(i + vec3(0.0, 0.0, 1.0)), f - vec3(0.0, 0.0, 1.0));
	float n101 = dot(hash33(i + vec3(1.0, 0.0, 1.0)), f - vec3(1.0, 0.0, 1.0));
	float n011 = dot(hash33(i + vec3(0.0, 1.0, 1.0)), f - vec3(0.0, 1.0, 1.0));
	float n111 = dot(hash33(i + vec3(1.0, 1.0, 1.0)), f - vec3(1.0, 1.0, 1.0));
	float value = mix(
		mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
		mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y),
		u.z
	);
	return clamp(value * 0.5 + 0.5, 0.0, 1.0);
}

float fbm(vec3 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		if (i >= nebula_octaves) {
			break;
		}
		value += amplitude * noise3(p);
		p = p * 2.03 + vec3(17.1, 9.2, 13.7);
		amplitude *= 0.5;
	}
	return value;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float height = direction.y;
	float upper = pow(clamp(height, 0.0, 1.0), 0.45);
	vec3 color = mix(horizon_color, top_color, upper);
	if (height < 0.0) {
		color = mix(horizon_color, ground_color, clamp(-height * 3.0, 0.0, 1.0));
	}
	float horizon = exp(-abs(height) * 22.0);
	float azimuth = atan(direction.z, direction.x);
	float cyan_band = pow(max(0.0, cos(azimuth - 0.8)), 12.0);
	float magenta_band = pow(max(0.0, cos(azimuth + 1.4)), 16.0);
	color += horizon * (cyan_color * cyan_band + magenta_color * magenta_band) * neon_strength;
	float nebula_band = smoothstep(0.02, 0.20, height) * (1.0 - smoothstep(0.65, 0.95, height));
	float cloud = fbm(direction * 4.5 + vec3(2.0, 7.0, 1.0));
	float detail = fbm(direction * 14.0 + vec3(4.0, 2.0, 8.0));
	float filaments = pow(clamp(cloud * 1.55 - 0.28, 0.0, 1.0), 1.4) * (0.72 + 0.28 * detail);
	float blue_noise = fbm(direction * 2.1 + vec3(8.0, 1.0, 4.0));
	vec3 nebula_color = mix(vec3(0.10, 0.035, 0.20), vec3(0.025, 0.07, 0.18), blue_noise);
	color += nebula_color * filaments * nebula_band * nebula_strength;
	COLOR = color * energy;
}
