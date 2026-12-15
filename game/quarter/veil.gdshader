shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D picture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
uniform float moon=0.;

void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
	// This pass is hidden in the city. At its activation radius both
	// value and first derivative match the unfiltered scene.
	vec2 u=SCREEN_UV;
	vec3 raw=textureLod(picture,u,0.).rgb;
	vec3 brush=texture(paper,u*vec2(1.071,.613)).rgb-.5;
	vec2 step_size=(1.235+.43*brush.g)/VIEWPORT_SIZE;
	vec2 dx=vec2(step_size.x,0.),dy=vec2(0.,step_size.y);
	float center=textureLod(depths,u,0.).r;
	vec4 taps=vec4(textureLod(depths,u+dx,0.).r,textureLod(depths,u-dx,0.).r,
		textureLod(depths,u+dy,0.).r,textureLod(depths,u-dy,0.).r);
	vec4 delta=abs(taps-center)/max(center,.00073);
	float edge=smoothstep(.065,.461,max(max(delta.r,delta.g),max(delta.b,delta.a)));
	float bright=smoothstep(.11,.63,max(raw.r,max(raw.g,raw.b)));
	float dry=brush.b*.157+.071*brush.r;
	float radius=dot(u-.5,u-.5);
	vec3 dye=mix(vec3(.736,.866,1.082),vec3(1.027,.944,.858),smoothstep(.012,.24,raw.r));
	vec3 ink=raw*dye*(1.+dry-.443*radius)*(1.-.375*edge*(1.-bright));
	ink+=vec3(.0016,.0022,.0036)*(.89+dry);
	ALBEDO=mix(raw,ink,smoothstep(.026,.978,moon));
}
