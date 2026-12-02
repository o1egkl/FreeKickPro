shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec2 impact;
uniform float displacement = 0.0;
varying vec2 grid;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 normal = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	grid = (normal.z > 0.5 ? world.xy : (normal.y > 0.5 ? world.xz : world.zy)) / 0.13;
	float edges = smoothstep(0.0, 0.16, min(min(3.66 - abs(world.x), world.y), 2.44 - world.y));
	float pull = displacement * exp(-1.5 * length(world.xy - impact)) * edges * smoothstep(0.0, 1.1, -world.z);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(0.0, 0.0, -pull, 0.0)).xyz;
}

void fragment() {
	vec2 distance_to_cord = abs(fract(grid + 0.5) - 0.5);
	vec2 pixels = max(fwidth(grid), vec2(0.001));
	vec2 cord = 1.0 - smoothstep(vec2(0.0), pixels * 0.85, distance_to_cord);
	ALBEDO = vec3(0.77, 0.76, 0.68);
	ALPHA = max(cord.x, cord.y) * 0.32;
}
