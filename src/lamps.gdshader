shader_type canvas_item;
// A printed glass with six bulbs behind it. "warm" goes from 0, off, to 1, fully lit.
// A filament that is still cool glows redder than a hot one.
uniform float warm[6];
uniform float shape = 1.0;
uniform float exposure = 1.0;

const vec2 BULB[6] = {
	vec2(0.18, 0.22), vec2(0.5, 0.16), vec2(0.82, 0.22),
	vec2(0.2, 0.76), vec2(0.5, 0.7), vec2(0.8, 0.76)
};

void fragment() {
	vec4 print = texture(TEXTURE, UV);
	float lit = 0.0;
	float all = 0.0001;
	for (int i = 0; i < 6; i++) {
		vec2 way = (UV - BULB[i]) * vec2(max(shape, 1.0), 1.0);
		float near = exp(-dot(way, way) * 7.0);
		lit += warm[i] * near;
		all += near;
	}
	float heat = lit / all;
	float level = heat * mix(0.9, 1.06, clamp(lit, 0.0, 1.0));
	vec3 tint = mix(vec3(1.0, 0.55, 0.22), vec3(1.0), smoothstep(0.0, 0.9, heat));
	COLOR = vec4(print.rgb * exposure * max(level, 0.05) * tint, print.a);
}
