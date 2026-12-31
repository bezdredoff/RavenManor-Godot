shader_type canvas_item;
// A black ball drawn as a real sphere: `turn` rolls it. The figure 8 is on its
// front pole, the round window with dark water on its back pole.
uniform mat3 turn = mat3(1.0);
uniform float stir : hint_range(0.0, 1.0) = 0.0;

float ring(vec2 at, float radius, float width) {
	return abs(length(at) - radius) - width;
}

float wave(vec2 p) {
	return sin(p.x * 7.0 + TIME * 1.3) * sin(p.y * 6.0 - TIME * 1.1) + sin((p.x + p.y) * 5.0 + TIME * 0.7);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.03;
	float r = length(p);
	float soft = fwidth(r) * 1.2;
	vec3 n = vec3(p.x, -p.y, sqrt(max(0.0, 1.0 - r * r)));
	vec3 l = n * turn;
	float light = clamp(dot(n, normalize(vec3(-0.5, 0.72, 0.62))), 0.0, 1.0);
	vec3 color = mix(vec3(0.035, 0.015, 0.07), vec3(0.30, 0.19, 0.44), light * light);
	// The white spot with the figure.
	float front = acos(clamp(l.z, -1.0, 1.0));
	float spot = smoothstep(0.52 + soft, 0.52 - soft, front);
	vec2 q = l.xy / 0.5;
	float eight = min(ring(q - vec2(0.0, 0.25), 0.19, 0.075), ring(q + vec2(0.0, 0.21), 0.25, 0.08));
	vec3 paper = mix(vec3(1.0, 0.96, 0.88), vec3(0.08, 0.04, 0.13), smoothstep(soft * 2.0, -soft * 2.0, eight));
	color = mix(color, paper * (0.45 + 0.6 * light), spot);
	// The window: a rim, then water that is darker at the edge.
	float back = acos(clamp(-l.z, -1.0, 1.0));
	float rim = smoothstep(0.93 + soft, 0.93 - soft, back);
	float water = smoothstep(0.84 + soft, 0.84 - soft, back);
	color = mix(color, mix(vec3(0.42, 0.26, 0.11), vec3(1.0, 0.83, 0.5), light), rim);
	vec3 deep = mix(vec3(0.10, 0.13, 0.42), vec3(0.02, 0.02, 0.10), smoothstep(0.1, 0.84, back));
	deep += vec3(0.05, 0.07, 0.16) * wave(l.xy * (1.0 + stir)) * (0.35 + stir);
	color = mix(color, deep, water);
	// Candle light on the polish and a violet light from behind.
	vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (p - vec2(-0.44, -0.56));
	color += vec3(1.0, 0.95, 0.85) * smoothstep(1.0, 0.2, length(g / vec2(0.26, 0.13))) * 0.62;
	color += vec3(0.42, 0.24, 0.62) * pow(1.0 - n.z, 3.0) * 0.55 * smoothstep(-0.6, 0.9, p.x + p.y);
	COLOR = vec4(color, smoothstep(1.0, 1.0 - soft, r) * COLOR.a);
}
