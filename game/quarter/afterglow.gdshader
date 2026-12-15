shader_type spatial;
render_mode cull_front, unshaded, fog_disabled, shadows_disabled;

// Sky at infinity. The sun vector also drives the street's directional shadow
// map. Independent of camera heading; the clock stops when the city pauses.
uniform vec3 sun;
uniform float minute = 0.;
uniform float veil = 0.;
varying vec3 ray;

void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,0.)).xyz;
}

float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),a.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),a.x),a.y);
}
float bank(vec2 p) {
	mat2 spin=mat2(vec2(1.68,1.19),vec2(-1.19,1.68));
	float v=noise2(p)*.502;
	p=spin*p+3.9; v+=noise2(p)*.253;
	p=spin*p+9.2; v+=noise2(p)*.138;
	p=spin*p+7.1; v+=noise2(p)*.072;
	p=spin*p-4.3; v+=noise2(p)*.035;
	return v;
}

void fragment(){
	vec3 v=normalize(ray);
	float h=max(.0,v.y);
	float d=length(v-sun);
	float toward=pow(max(dot(v,sun),.0),7.);
	vec3 horizon=mix(vec3(.976,.543,.285),vec3(1.53,.599,.153),toward);
	vec3 zenith=vec3(.036,.132,.341);
	vec3 blue=mix(vec3(.131,.452,.738),zenith,smoothstep(.20,.795,h));
	vec3 sky=mix(horizon,blue,smoothstep(.031,.288,h));
	sky*=vec3(1.,1.-.61*toward,1.-.866*toward);
	sky+=vec3(.843,.213,.031)*exp(-4.872*d)+vec3(.41,.105,.021)*exp(-9.7*d*d);
	// A broken sheet of high cirrus and a bank of sunlit clouds below.
	vec2 slope=v.xz/(h+.077);
	vec2 uv=slope*vec2(1.541,1.732)+vec2(.0078,-.0016)*minute+vec2(3.21,2.48);
	float warp=noise2(uv*.884);
	float density=bank(uv+warp*.639);
	float trailing=bank(slope*vec2(.976,5.3)+vec2(.014,.001)*minute+warp);
	float thin=smoothstep(.531,.785,trailing)*.379;
	float cloud=smoothstep(.58,.72,density+.061*(trailing-.5));
	float edge=smoothstep(.49,.633,density)*(1.-smoothstep(.633,.77,density));
	vec3 lit=mix(vec3(1.571,.919,.482),vec3(1.27,1.35,1.55),smoothstep(.147,.49,h));
	lit=mix(lit,vec3(1.713,.729,.217),toward);
	vec3 shade=mix(vec3(.771,.433,.31),vec3(.451,.553,.711),smoothstep(.12,.431,h));
	vec3 vapor=mix(lit,shade,smoothstep(.623,.82,density)*.728);
	vapor+=edge*vec3(.54,.313,.121)*toward;
	float mask=smoothstep(.061,.161,h)*(1.-.42*smoothstep(.69,1.,h));
	sky=mix(sky,vapor,clamp(mask*(.818*cloud+thin),.0,.897));
	float disc=1.-smoothstep(.023,.026,d);
	sky+=vec3(1.,.611,.187)*(.014/(d+.02)+1.23*exp(-27.*d));
	sky+=vec3(12.,9.,5.73)*disc;
	// Only the last alley is affected by the impossible second shadow.
	vec3 omen=mix(vec3(.421,.163,.103),vec3(.035,.057,.116),smoothstep(.0,.346,h));
	omen+=vec3(.127,.073,.061)*density+.062*cloud+vec3(.584,.116,.024)*exp(-6.*d);
	ALBEDO=mix(sky,omen,veil);
}
