// FILE: water.gdshader
// PURPOSE: Umaalon at medyo naaaninag na katawan ng Water Spirit.
// VERSION: v1 | 2026-12-30
shader_type spatial;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wobble = 0.03;

void vertex() {
	VERTEX += NORMAL * sin(TIME * 3.0 + VERTEX.y * 9.0 + VERTEX.x * 6.0) * wobble;
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb;
	ALPHA = 0.82;
	ROUGHNESS = 0.1;
	RIM = 0.6;
}
