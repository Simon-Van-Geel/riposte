// Trace de la lame : vive derrière l'épée, elle s'efface sur un tour. Un bord fin montre la portée.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 trail_color : source_color = vec4(0.8, 0.92, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	vec2 from_center = (UV - vec2(0.5)) * 2.0;
	float dist = length(from_center);
	// 0 sur la lame, puis de plus en plus loin derrière elle.
	float behind = fract(-atan(from_center.x, -from_center.y) / TAU);
	float tail = pow(1.0 - behind, 1.8) * smoothstep(0.0, 0.03, behind);
	float blade = smoothstep(0.25, 0.75, dist) * (1.0 - smoothstep(0.94, 1.0, dist));
	float rim = smoothstep(0.9, 0.96, dist) * (1.0 - smoothstep(0.97, 1.0, dist));
	ALBEDO = trail_color.rgb;
	ALPHA = clamp((blade * tail * 0.55 + rim * 0.3) * strength, 0.0, 1.0);
}
