shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D paper:repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying float layer_depth;
uniform float minute=0.;
uniform float seed=0.;
uniform float warm=0.;
uniform bool light_only;
uniform bool haze;
void vertex(){
	vec3 up=vec3(0.,1.,0.);
	vec3 right=normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 x=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	vec3 move=right*VERTEX.x+up*VERTEX.y;
	vec4 here=VIEW_MATRIX*vec4(x+move,1.);
	layer_depth=-here.z;
	POSITION=PROJECTION_MATRIX*here;
}
void fragment(){
	float v=1.-UV.y;
	float t=minute/12.;
	float x=2.*UV.x-1.;
	float wave=sin(TAU*t*3.+seed*24.+x);
	if(light_only){
		float d=length(vec2(x,2.*v-1.));
		ALPHA=exp(-d*4.75)*(.55+.054*wave)*(1.-smoothstep(.5,.995,d));
		ALBEDO=vec3(1.41,.403,.062);
	}else if(haze){
		vec3 wisps=texture(paper,vec2((x+.4)*.386+seed+t,.344*v+seed)).rgb-.5;
		float cover=smoothstep(.0,.336,v)*(1.-smoothstep(.253,.99,v));
		float z=texture(scene_depth,SCREEN_UV).r;
		vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float softness=smoothstep(.0,1.373,-view.z/view.w-layer_depth);
		ALPHA=(.125+.217*wisps.r+.084*wisps.g)*cover*(1.-x*x)*softness;
		ALBEDO=mix(vec3(.327,.296,.278),vec3(.702,.418,.184),warm);
	}else{
		vec2 p=vec2(x*.52+seed+t,.453*v+seed-t);
		vec3 swirl=texture(paper,p).rgb-.5;
		vec3 veil=texture(paper,p*vec2(2.,3.)+vec2(v,seed+t)).rgb-.5;
		float lobe=(x-.41+v*.93+v*wave*.106+v*swirl.r*.58+.077*veil.r)/(.034+v*.53);
		float fade=1.-smoothstep(.186,1.,v);
		float mass=smoothstep(.021,.161,v)*exp(-lobe*lobe)*fade;
		float mist=clamp(.61+.673*swirl.r+.367*swirl.g+.38*veil.r,0.,1.);
		ALPHA=mass*mist*.711;
		ALBEDO=mix(vec3(.039,.034,.041),vec3(.44,.303,.216),warm)*(.83+.23*swirl.r);
	}
}
