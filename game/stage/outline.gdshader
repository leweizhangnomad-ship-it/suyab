shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D picture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_linear, repeat_disable;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
uniform float moon = 0.;
uniform float strength = .686;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

vec4 around(vec2 uv, vec2 step_size) {
	vec2 x = vec2(step_size.x,0.);
	vec2 y = vec2(0.,step_size.y);
	return vec4(textureLod(depths,uv-x,0.).r,textureLod(depths,uv+x,0.).r,
		textureLod(depths,uv-y,0.).r,textureLod(depths,uv+y,0.).r);
}

vec3 pair_edges(vec4 depth, float d) {
	// Reversed-Z. Keep line width in pixels and threshold depth changes relative to the centre.
	vec4 diff = (vec4(d)-depth)/max(d,.0008);
	float inside = max(max(diff.x,diff.y),max(diff.z,diff.w));
	float outside = -min(min(diff.x,diff.y),min(diff.z,diff.w));
	float sun = max(diff.z,diff.x)-max(diff.w,diff.y)*.31;
	return vec3(inside,outside,sun);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1./VIEWPORT_SIZE;
	vec3 ink = texture(paper,uv*vec2(1.91,1.06)).rgb-.5;
	vec3 dry = texture(paper,uv*vec2(.53,.30)).rgb-.5;
	// Paper fibres interrupt the outline in the same place whenever a frame is replayed.
	vec2 warp = vec2(dry.r+.26*ink.r,dry.g+.27*ink.g)*px*mix(1.91,.73,moon);
	uv += warp;
	vec3 raw = textureLod(picture,uv,0.).rgb;
	float d = textureLod(depths,uv,0.).r;
	vec4 ends = around(uv,px*.83);
	vec3 edge = pair_edges(ends,d);
	float weight = mix(2.66,1.51,moon) + .94*dry.r + .42*dry.g;
	vec3 thick = pair_edges(around(uv,px*weight),d);
	float near = smoothstep(.002,.0079,d);
	float hair = smoothstep(.012,.064,edge.x);
	float outer = smoothstep(.044,.32,edge.y);
	float broad = smoothstep(.05,.47,thick.x);
	float tint = smoothstep(.063,.56,thick.z);
	float stroke = mix(hair*.76+broad*.49, hair*.48+broad*.24,moon);
	stroke *= (.185+.815*near)*clamp(.96+.62*dry.r+.38*ink.g,.32,1.);
	stroke += outer*.42*smoothstep(.003,.009,max(max(ends.x,ends.y),max(ends.z,ends.w)));
	// Preserve the glints of a metal edge.
	float light = smoothstep(.48,1.12,max(raw.r,max(raw.g,raw.b)));
	stroke *= strength*(1.0-light*.9);
	vec3 shade = mix(vec3(.0029,.0026,.0023),vec3(.002,.004,.009),moon);
	vec3 color = mix(raw,shade,clamp(stroke,0.,.91));
	float gild = tint*near*smoothstep(-.38,.15,dry.r+.4*ink.g);
	color += moon*.56*vec3(1.,.521,.141)*gild*strength;
	// A dark pigment spreads a little farther into the neighbouring light wet paper.
	vec2 brush = px * vec2(2.94+dry.g*2.1,1.44+dry.r);
	vec3 l = textureLod(picture,uv-brush,0.).rgb;
	vec3 r = textureLod(picture,uv+brush,0.).rgb;
	vec3 u = textureLod(picture,uv+vec2(-brush.x,brush.y),0.).rgb;
	vec3 v = textureLod(picture,uv+vec2(brush.x,-brush.y),0.).rgb;
	vec3 pool = min(min(l,r),min(u,v));
	vec3 blurred = .25*(l+r+u+v);
	float spread = mix(.187,.124,moon)*(1.0-smoothstep(.12,.44,ink.r+dry.g));
	color = mix(color,min(pool,color),spread*(1.-light*.83));
	color = mix(color,blurred,mix(.087,.052,moon)*(1.-light*.53));
	float dye = .149*ink.b+.08*ink.g+.064*dry.r+.043*dry.g;
	float corners = pow(length((SCREEN_UV-.5)*vec2(1.39,1.14)),2.2);
	float dim = smoothstep(.02,.17,dot(color,vec3(.28,.64,.08)));
	color *= 1.+dye - corners*mix(.28,.48,moon);
	color += (.0016*dry.r+.0008*ink.b)*(1.-dim);
	vec3 luma = vec3(dot(color,vec3(.2126,.7152,.0722)));
	float dusk=smoothstep(.003,.16,luma.r);
	color=mix(luma,color,.84+.15*smoothstep(.06,.334,color.r-color.g));
	color*=mix(vec3(.732,.918,1.136),vec3(1.091,1.025,.949),dusk);
	color *= 1.-.29*smoothstep(.132,.81,corners);
	color += vec3(.0021,.0032,.0044)*(1.-dusk);
	ALBEDO = max(vec3(0.),color);
}
