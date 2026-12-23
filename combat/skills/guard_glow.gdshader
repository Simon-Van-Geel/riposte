// Bulle visible surtout sur les bords, pour ne pas cacher le personnage.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 glow_color : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = glow_color.rgb;
	ALPHA = clamp((0.1 + rim * 0.9) * strength, 0.0, 1.0);
}
