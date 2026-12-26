shader_type canvas_item;
// Tones down the bright parts of the pictures and leaves the dark ones as they are. What flashes
// when pictures rush past is the step from dark to bright, and "cap" is how bright it may get:
// 1 is full luminance, and from 2.5 on nothing changes.
uniform float cap = 2.5;

void fragment() {
	// Dark pictures are drawn brighter than their files, and the screen ends at 1.
	COLOR.rgb = min(COLOR.rgb, vec3(1.0));
	float light = dot(pow(COLOR.rgb, vec3(2.2)), vec3(0.2126, 0.7152, 0.0722));
	float knee = cap * 0.4;
	if (light > knee) {
		float less = knee + (cap - knee) * (1.0 - exp((knee - light) / (cap - knee)));
		COLOR.rgb *= pow(less / light, 1.0 / 2.2);
	}
}
