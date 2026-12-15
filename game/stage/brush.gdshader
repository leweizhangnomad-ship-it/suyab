shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = 2.*UV-1.;
	float opacity = COLOR.a;
	float kind = UV2.x;
	vec3 grain = texture(paper,UV*vec2(.86,.24)).rgb-.5;
	if(kind<.5) {
		// A torn flat edge. Individual strands leave streaks in the direction of travel.
		opacity *= smoothstep(.02,.4,1.-abs(p.y)+grain.r*.34);
		opacity *= clamp(.91+grain.b*.65+grain.r*.32,.0,1.);
	} else if(kind<1.5) {
		opacity *= smoothstep(.0,1.,1.-length(p)+.28*grain.b);
	} else if(kind<2.5) {
		opacity *= 1.-smoothstep(.0,.98,abs(p.y));
	} else if(kind<3.5) {
		opacity *= 1.-smoothstep(.52,1.,abs(p.y)+abs(p.x)*.46);
	} else {
		float ring=length(p)+grain.r*.35+grain.b*.26;
		opacity*=1.-smoothstep(.53,1.,ring);
		opacity*=smoothstep(-.42,.07,grain.g+.11*cos(UV.x*31.));
	}
	if(opacity<.009) discard;
	ALBEDO = COLOR.rgb*UV2.y;
	ALPHA = min(.97,opacity);
}
