shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, depth_draw_never, depth_test_disabled;
uniform sampler2D ink_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
uniform vec3 center;
uniform float intensity = 0.;
uniform float roll = 0.;

void fragment() {
	if(intensity<.001) discard;
	// Thin cinnabar wash on the part of the courier hidden by a foreground sleeve.
	// Both depths are in view metres. Ignore the courier's own overlapping layers.
	float screen_z = textureLod(ink_depth,SCREEN_UV,0.).r;
	vec4 opaque = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,screen_z,1.);
	vec3 surface = opaque.xyz / opaque.w;
	float cover = surface.z-VERTEX.z;
	vec3 world = (INV_VIEW_MATRIX*vec4(surface,1.)).xyz;
	float over = smoothstep(.535,.926,distance(world.xz,center.xz));
	float mask = smoothstep(.247,.623,cover)*over;
	if(mask*intensity<.019) discard;
	vec3 streak = texture(paper,SCREEN_UV*vec2(5.21,3.12)).rgb-.5;
	float edge = pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),1.41);
	vec3 cloth = mix(vec3(.76,.125,.028),vec3(.39,.668,.67),roll);
	vec3 rim = mix(vec3(1.57,.622,.163),vec3(.913,1.34,1.2),roll);
	ALBEDO = mix(cloth*.47,rim,edge);
	ALPHA = mask*intensity*clamp(.117+.37*edge+streak.g*.16,0.,.53);
}
