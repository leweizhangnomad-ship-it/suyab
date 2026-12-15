shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float t=0.;
uniform float omen=0.;
uniform float wind=0.;
uniform sampler2D paper:repeat_enable,filter_linear_mipmap;
varying flat int family;
varying vec4 dye;
varying vec2 slip;
varying float wing;
void vertex(){
	vec3 p=VERTEX;
	family=int(UV2.x);
	float r=fract(UV2.x);
	float s=UV2.y;
	float a=r*TAU;
	float v=s*TAU;
	float k=t*(.86+.293*s)+a*5.16;
	float q=fract(t*(.173+.088*r)+s);
	float u=sin(PI*q);
	vec2 size=vec2(.01);
	float spin=0.;
	slip=vec2(r+.031*t,s);
	wing=cos(k);
	if(family==0) {
		p+=vec3(sin(.711*k)+.93*wind,.364*cos(k+v),.39*cos(.63*k)+.22*wind);
		size=vec2(.0031+.007*r)*(.64+.36*u);
		dye=vec4(1.18,.724,.233,.22*(.39+.61*sin(1.04*k)*sin(1.04*k)));
	} else if(family==1) {
		q=fract(t*(.162+.043*r)+s);
		p.x+=q*(1.82+2.681*r)+.61*sin(k*1.813)+wind*.532;
		p.z+=.815*cos(k*1.55)+1.063*q;
		p.y=max(.041,p.y*(1.-q)+.127*sin(4.*k));
		size=vec2(.052+.051*s,.031*abs(cos(4.61*k))+.008);
		dye=vec4(mix(vec3(.131,.091,.028),vec3(.887,.412,.071),s),smoothstep(.0,.13,min(q,1.-q)));
		spin=a+2.193*k;
	} else if(family==2 || family==6) {
		bool magic=family==6;
		q=fract(t*(.101+.082*r)+s);
		u=sin(q*PI);
		p.x+=(q-.5)*(magic?-5.6:6.2)+.661*wind;
		p.z+=.51*cos(k)+.312*wind;
		p.y+=u*(magic?.251:.164);
		size=vec2(1.51+u*2.741,r*.136+.29*u)*(magic?1.671:1.);
		dye=magic?vec4(mix(vec3(.014,.012,.029),vec3(.317,.052,.017),r*r),.33*u*omen):vec4(.732,.441,.238,.023*u);
		spin=sin(k)*.103;
	} else if(family==3 || family==8) {
		bool stove=family==8;
		bool fire=p.x>36.;
		q=fract(t*(stove?.324:fire?.154:.11)+s);
		float billow=stove?.164:fire?.551:1.;
		u=sin(PI*q);
		p.y+=q*8.414*billow;
		p.x+=(q*q*5.526+q*(sin(4.317*q+v*.651+t*.947)+.985*wind))*billow;
		p.z+=q*(sin(k*1.171)+.364)*billow;
		size=vec2((.497+q*(1.524+2.213*r))*billow);
		dye=vec4(stove?vec3(.971,.838,.657):fire?vec3(.068,.049,.055):mix(vec3(.281,.25,.236),vec3(.83,.632,.431),r),u*(stove?.108:fire?.165:.079));
		spin=1.163*q+a;
		slip.y+=q*.138;
	} else if(family==4){
		q=fract(t*(.467+.304*r)+s);
		p+=vec3(.891*q*q+.327*q*sin(k*6.),q*(1.153+r*2.107),q*.436*sin(k*5.62));
		size=vec2(.006+.012*r,.027+.017*s);
		dye=vec4(3.617,.642+.524*s,.026,.943*sin(PI*q));
		spin=.326*sin(7.*k);
	} else if(family==5){
		q=fract(t*(.179+.072*s)+r);
		p.y=4.77*q;
		p.x+=.661*cos(k*3.1)-2.268*q+.914*wind;
		p.z+=.62*sin(k*2.617)+q*1.643;
		spin=a+4.712*q;
		size=vec2(.016+.024*r,.008+.014*abs(cos(4.*k)));
		dye=vec4(s>.886?vec3(1.912,.153,.023):vec3(.019,.017,.026),.926*sin(q*PI)*omen);
	} else if(family==7){
		float arc=.311*t+.462*r+(p.x>0.?1.216:-.871);
		p+=vec3(16.18*sin(arc),1.416*sin(4.*arc+a*.12)+.117*cos(12.*k),12.7*cos(arc));
		wing=cos(k*12.38)*smoothstep(-.85,.04,sin(1.948*k));
		spin=.316*cos(arc*2.)+.193*wing;
		size=vec2(.258+.172*abs(cos(arc)),.231);
		dye=vec4(.014,.018,.021,.933);
	} else if(family==9){
		p+=vec3(.34*sin(k*3.86)+.081*sin(t*8.),.217*sin(k*6.)+.183,.286*cos(k*3.341));
		size=vec2(.016+.012*sin(53.*k),.018);
		spin=3.*k;
		dye=vec4(.91,.579,.167,.826);
	} else {
		size=vec2(1.714,1.382);
		dye=vec4(1.427,.302,.037,.147+.019*sin(14.*t+a));
	}
	float dist=distance(p,CAMERA_POSITION_WORLD);
	dye.a*=smoothstep(.46,1.61,dist)*(1.-smoothstep(52.,103.,dist));
	vec2 plane=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*(UV*size);
	VERTEX=p+INV_VIEW_MATRIX[0].xyz*plane.x+INV_VIEW_MATRIX[1].xyz*plane.y;
}
void fragment(){
	float r=dot(UV,UV);
	float strength=1.-smoothstep(.04,.938,r);
	if(family==2 || family==3 || family==6 || family==8){
		vec3 marbling=texture(paper,UV*.41+slip).rgb-.5;
		strength=clamp(strength*(.65+marbling.r*1.693+marbling.g*.519),0.,1.);
	} else if(family==7) {
		float b=abs(UV.x);
		float y=.175*sin(b*PI)+wing*(.88*b*b-.024);
		float body=(1.-smoothstep(.009,.128,length(vec2(b*.77,UV.y*.33))));
		strength=max(body,1.-smoothstep(.052,.214,abs(UV.y-y)+.143*pow(b,3.)));
	} else if(family==1||family==5){
		strength=1.-smoothstep(.656,.984,abs(UV.x)+.73*abs(UV.y+.24*UV.x));
	} else if(family==10) strength=pow(strength,3.)*.48+.52*exp(-r*16.);
	ALBEDO=dye.rgb;
	ALPHA=dye.a*strength;
}
