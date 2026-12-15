shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, blend_mix;
instance uniform vec4 pads;
instance uniform vec2 lift;
instance uniform vec2 measure = vec2(1.0);
instance uniform float animal = 0.;
void fragment() {
	vec2 v=(UV-.5)*2.;
	float base=1.-smoothstep(.08,.98,dot(v,v));
	vec2 world=v*measure;
	vec2 a=(world-pads.xy)*vec2(6.,3.8);
	vec2 b=(world-pads.zw)*vec2(6.,3.8);
	float shoes=max((1.-smoothstep(.03,1.,dot(a,a)))*lift.x,
			(1.-smoothstep(.03,1.,dot(b,b)))*lift.y);
	ALBEDO=vec3(.008,.0065,.014);
	ALPHA=base*(.29+.151*animal)+shoes*.49;
}
