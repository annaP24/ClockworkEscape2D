shader_type canvas_item;
render_mode unshaded;

// The case is 960 units square in the same coordinates as the dial artwork.
vec3 brass(float light) {
	vec3 base = mix(vec3(0.18, 0.073, 0.028), vec3(0.81, 0.43, 0.105), smoothstep(0.0, 0.58, light));
	return mix(base, vec3(1.0, 0.9, 0.52), smoothstep(0.52, 1.0, light));
}

vec3 lip(vec3 under, float radius, float center, float width, float light) {
	float x = (radius - center) / width;
	float brightness = 0.56 + light * x * 0.47 - x * x * 0.23;
	brightness += 0.32 * exp(-42.0 * pow(abs(x - 0.38 * light), 2.0));
	return mix(under, brass(brightness), 1.0 - smoothstep(width - 1.0, width + 0.6, abs(radius - center)));
}

void fragment() {
	vec2 p = (UV - 0.5) * 960.0;
	float r = length(p);
	vec2 light_dir = vec2(-0.45, -0.893);
	float light = dot(p / max(r, 1.0), light_dir);
	float gleam = pow(abs(light), 6.0);
	float grain = fract(52.982 * fract(dot(p, vec2(0.06711, 0.00584)))) - 0.5;

	// Recessed ivory dial, with a warm shadow just beneath the inner bevel.
	float vignette = length(p - light_dir * 56.0) / 400.0;
	vec3 face = mix(vec3(1.0, 0.965, 0.813), vec3(0.95, 0.74, 0.39), vignette * vignette);
	face *= 1.0 - (0.32 + light * 0.15) * smoothstep(312.0, 354.0, r);
	face *= 1.0 - 0.13 * smoothstep(339.0, 352.0, r);
	face += grain * 0.027;

	// An inset window for the three meshing gears.
	vec2 aperture = (p - vec2(0.0, 114.0)) / 0.9;
	float d = length(aperture);
	float bevel = dot(aperture / max(d, 1.0), light_dir);
	vec3 recess = mix(vec3(0.25, 0.122, 0.05), vec3(0.085, 0.04, 0.022), smoothstep(30.0, 82.0, d));
	face = mix(recess, face, smoothstep(89.0, 92.0, d));
	face = lip(face, d, 85.0, 5.0, bevel);

	// Turned brass, concentric polished lips, and a dark track for the lamps.
	vec3 metal = brass(0.54 + 0.13 * light + 0.14 * gleam + grain * 0.07 + 0.012 * sin(r * 1.5));
	metal *= 0.57 + 0.43 * smoothstep(365.0, 378.0, r);
	metal *= 1.0 - 0.37 * smoothstep(395.0, 408.0, r);
	metal = mix(metal, vec3(0.17, 0.079, 0.029), smoothstep(405.0, 408.0, r));
	metal = lip(metal, r, 357.5, 7.5, light);
	metal = lip(metal, r, 368.0, 2.3, light);
	metal = lip(metal, r, 409.0, 7.5, light);
	metal = lip(metal, r, 455.0, 7.0, light);
	vec3 surface = mix(face, metal, smoothstep(349.0, 351.0, r));
	float shadow = 1.0 - smoothstep(457.0, 476.0, length(p - vec2(0.0, 6.0)));
	float cover = 1.0 - smoothstep(461.0, 463.0, r);
	COLOR = vec4(mix(vec3(0.065, 0.025, 0.008), surface, cover), max(cover, shadow * 0.73));
}
