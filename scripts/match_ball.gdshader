shader_type spatial;
varying vec3 shell_position;
// Voronoi cells of the 12 vertices and 20 face normals of an icosahedron.
const vec3 panels[32] = {vec3(0.000000, -0.525731, -0.850651),
	vec3(-0.525731, -0.850651, 0.000000),
	vec3(-0.850651, 0.000000, -0.525731),
	vec3(0.000000, -0.525731, 0.850651),
	vec3(-0.525731, 0.850651, 0.000000),
	vec3(0.850651, 0.000000, -0.525731),
	vec3(0.000000, 0.525731, -0.850651),
	vec3(0.525731, -0.850651, 0.000000),
	vec3(-0.850651, 0.000000, 0.525731),
	vec3(0.000000, 0.525731, 0.850651),
	vec3(0.525731, 0.850651, 0.000000),
	vec3(0.850651, 0.000000, 0.525731),
	vec3(-0.577350, -0.577350, -0.577350),
	vec3(-0.577350, -0.577350, 0.577350),
	vec3(-0.577350, 0.577350, -0.577350),
	vec3(-0.577350, 0.577350, 0.577350),
	vec3(0.577350, -0.577350, -0.577350),
	vec3(0.577350, -0.577350, 0.577350),
	vec3(0.577350, 0.577350, -0.577350),
	vec3(0.577350, 0.577350, 0.577350),
	vec3(0.000000, -0.934172, -0.356822),
	vec3(-0.934172, -0.356822, 0.000000),
	vec3(-0.356822, 0.000000, -0.934172),
	vec3(0.000000, -0.934172, 0.356822),
	vec3(-0.934172, 0.356822, 0.000000),
	vec3(0.356822, 0.000000, -0.934172),
	vec3(0.000000, 0.934172, -0.356822),
	vec3(0.934172, -0.356822, 0.000000),
	vec3(-0.356822, 0.000000, 0.934172),
	vec3(0.000000, 0.934172, 0.356822),
	vec3(0.934172, 0.356822, 0.000000),
	vec3(0.356822, 0.000000, 0.934172)};

void vertex() {
	shell_position = VERTEX;
}
void fragment() {
	vec3 direction = normalize(shell_position);
	float best = -2.0;
	float next_best = -2.0;
	bool dark = false;
	for (int i = 0; i < 32; i++) {
		float score = dot(direction, panels[i]) - (i < 12 ? 0.016 : 0.0);
		if (score > best) {
			next_best = best;
			best = score;
			dark = i < 12;
		} else {
			next_best = max(next_best, score);
		}
	}
	float edge = smoothstep(0.0005, 0.005, best - next_best);
	vec3 leather = dark ? vec3(0.075, 0.087, 0.10) : vec3(0.82, 0.79, 0.70);
	leather *= mix(0.34, 1.0, edge);
	ALBEDO = OUTPUT_IS_SRGB ? leather : pow(leather, vec3(2.2));
	ROUGHNESS = mix(0.88, 0.62, edge);
	SPECULAR = 0.22;
}
