shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform bool scarlet=false;
uniform bool hem=false;
uniform bool seam=false;
uniform bool underside=false;
uniform float town_dye=1.;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying vec3 direction;
varying vec3 axis;
void vertex(){
	axis=MODEL_NORMAL_MATRIX*NORMAL;
	direction=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(axis);
	float k=dot(normalize(vec3(-.52,.82,-.7)),n);
	vec3 textile=texture(grain,UV*vec2(2.4,.258)).rgb-.5;
	float cloth=.163*textile.g+.093*textile.b+.152*textile.r;
	float light=.5+.39*k+.22*abs(k)+cloth;
	float shine=.18*pow(1.-abs(dot(n,normalize(direction))),3.);
	float roll=sin(UV.x*32.+UV.y*1.98)*.048;
	vec3 deep=scarlet?vec3(.381,.013,.012):vec3(.277,.134,.061);
	vec3 high=scarlet?vec3(.992,.172,.056):vec3(.817,.662,.414);
	if(underside){
		deep*=.434;
		high*=.694;
	}
	if(hem){
		deep=vec3(.43,.184,.032);
		high=vec3(.967,.741,.355);
	}
	if(seam){
		deep=vec3(.122,.073,.059);
		high=vec3(.45,.225,.091);
	}
	vec3 c=mix(deep,high,light+roll)+vec3(.794,.435,.161)*shine;
	c+=.054*vec3(1.,.57,.31)*smoothstep(.826,.988,abs(UV.y));
	if(!scarlet && !hem && !seam){
		float vein=abs(cos(UV.x*86.+sin(UV.y*3.1415)*1.71));
		c*=1.-smoothstep(.72,.98,vein)*.17;
	}
	ALBEDO=pow(clamp((c+.055)/1.055,vec3(.01),vec3(1.)),vec3(2.4))*town_dye;
}
