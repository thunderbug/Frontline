shader_type spatial;

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 stripe : source_color;
uniform vec4 skin_tone : source_color;
uniform float team;

void fragment() {
	vec3 base = texture(fabric, UV).rgb;
	float h = COLOR.r * 2.0;
	float luminance = dot(base, vec3(0.299,0.587,0.114));
	float face = smoothstep(0.018,0.12,base.r-base.g);
	float exposed = max(step(1.46,h), COLOR.g * step(h,0.871));
	float skin = exposed * face;
	if (team > 0.5) {
		float boot = 1.0 - smoothstep(0.42,0.427,h);
		float leather = max(boot, COLOR.b);
		vec3 dye = mix(vec3(0.58,0.71,0.66),vec3(0.21,0.165,0.14),leather);
		base = mix(luminance * dye,base,skin);
	}
	base *= mix(vec3(0.78),vec3(0.43),step(1.63,h));
	base *= mix(vec3(1.0),skin_tone.rgb * vec3(1.0,1.35,1.55) + vec3(0.22,0.31,0.38),skin);
	float band = COLOR.g * smoothstep(1.204,1.21,h) * (1.0-smoothstep(1.268,1.276,h));
	ALBEDO = mix(base, stripe.rgb * (0.36+luminance), band);
	NORMAL_MAP = texture(detail,UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = mix(0.86,0.57,skin);
}
