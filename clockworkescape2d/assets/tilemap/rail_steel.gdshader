shader_type canvas_item;

// Only the cool steel in the walkable atlas gets this finish. The copper
// plate, tooth cutouts and the transparency of the original sprite stay intact.
void fragment() {
	vec3 base = COLOR.rgb;
	float steel = 1.0 - smoothstep(0.0, 0.13, base.r - base.b);
	if (steel > 0.0 && COLOR.a > 0.0) {
		// 10 by 5 cells. Measuring from each centre excludes Godot's atlas padding.
		vec2 grid = UV * vec2(10.0, 5.0);
		vec2 cell = floor(grid);
		vec2 p = (fract(grid) - 0.5) / (TEXTURE_PIXEL_SIZE * vec2(10.0, 5.0));
		bool cap = cell.x >= 6.0;
		vec2 side = cap ? sign(vec2(7.0, 1.0) - cell) : sign(cell - 2.0);
		vec2 inset = 32.0 - side * p;
		float depth = cap ? max(inset.x, inset.y) : min(inset.x, inset.y);

		// A shallow rolled edge, lit from above and left.
		vec2 texel = TEXTURE_PIXEL_SIZE;
		float bevel = texture(TEXTURE, UV + vec2(texel.x, 0.0)).a
				+ texture(TEXTURE, UV + vec2(0.0, texel.y)).a
				- texture(TEXTURE, UV - vec2(texel.x, 0.0)).a
				- texture(TEXTURE, UV - vec2(0.0, texel.y)).a;
		vec3 metal = mix(vec3(0.265, 0.277, 0.299), vec3(0.63, 0.68, 0.72), base.g);
		metal += 0.115 * bevel + 0.15 * (1.0 - smoothstep(0.0, 1.8, depth));
		metal -= 0.16 * (1.0 - smoothstep(0.1, 1.7, abs(depth - 8.2)));
		metal += vec3(0.19, 0.20, 0.21) * (1.0 - smoothstep(0.0, 2.8, abs(depth - 10.7)));

		// Reflected brass along the seam, with a recessed pin at each joint.
		float seam = 1.0 - smoothstep(0.3, 1.6, abs(depth - 14.7));
		metal = mix(metal, vec3(0.92, 0.66, 0.34), 0.78 * seam);
		metal *= 1.0 - 0.62 * smoothstep(15.1, 16.8, depth);
		if (side.x * side.y != 0.0) {
			vec2 pin = p - side * (cap ? 23.0 : 19.5);
			float r = length(pin);
			metal = mix(metal, vec3(0.20, 0.12, 0.07), 1.0 - smoothstep(3.4, 4.5, r));
			float shine = 1.0 - smoothstep(0.0, 4.25, length(pin + vec2(0.8, 1.3)));
			vec3 brass = mix(vec3(0.45, 0.23, 0.07), vec3(1.0, 0.84, 0.51), shine);
			metal = mix(metal, brass, 1.0 - smoothstep(2.0, 3.2, r));
		}
		COLOR.rgb = mix(base, metal, steel);
	}
}
