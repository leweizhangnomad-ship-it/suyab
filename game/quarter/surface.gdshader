shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, fog_disabled;
uniform sampler2D ink: repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime: repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D site: repeat_disable, filter_linear_mipmap;

#include "res://quarter/openings.gdshaderinc"
uniform float clock = 0.;
uniform vec3 foot;
uniform vec3 heel_l;
uniform vec3 tip_l;
uniform vec3 heel_r;
uniform vec3 tip_r;
uniform vec3 sun;
uniform float omen = 0.;
uniform vec4 double_walk;
uniform bool living = false;
varying vec3 p;
varying vec3 axis;
varying flat int kind;

vec3 lin(vec3 v) {
	return pow(max(vec3(.0001),(v+.055)/1.055),vec3(2.4));
}
float edge(float v, float r) {
	float aa = clamp(fwidth(v)*.59,.001,1.);
	return 1.-smoothstep(r-aa,r+aa,abs(v));
}
float ringlets(vec2 tile) {
	float lod=1.-smoothstep(.04,.23,max(fwidth(tile.x),fwidth(tile.y)));
	tile.x+=.5*mod(floor(tile.y),2.);
	tile=fract(tile)-.5;
	float r=length(tile);
	float a=atan(tile.y,tile.x+.00001);
	float wreath=max(edge(r-.384,.013),edge(r-.467,.011));
	float pearls=edge(length(vec2(r-.427,.083*cos(a*14.))),.021);
	float bloom=edge(r-(.231+.062*cos(8.*a)),.027);
	return max(max(pearls,wreath),max(bloom,edge(r-.085,.018)))*lod;
}

float limb(vec2 q,vec2 a,vec2 b,float width){
	vec2 delta=b-a;
	float m=clamp(dot(q-a,delta)/dot(delta,delta),0.,1.);
	return length(q-(a+delta*m))-width;
}
// A second, impossible cast shadow. Project the cape, hat, legs and sleeve
// onto the real stones so it disappears into the open joints in the paving.
float stranger(vec2 q,float noise){
	float walk=sin(double_walk.z);
	q.x+=.212*q.y-.037*walk;
	q.y+=.041*walk*walk;
	q+=vec2(.088,-.062)*noise;
	float mark=length(vec2(q.x*.337,q.y-2.668))-.171;
	mark=min(mark,limb(q,vec2(.0,2.82),vec2(.0,1.934),.176));
	mark=min(mark,limb(q,vec2(.0,2.236),vec2(.0,1.176),.288+.111*smoothstep(1.738,2.04,2.977-q.y)));
	mark=min(mark,limb(q,vec2(-.239,2.16),vec2(-.418,1.517+walk*.226),.126));
	mark=min(mark,limb(q,vec2(.239,2.16),vec2(.428,1.535-walk*.242),.126));
	mark=min(mark,limb(q,vec2(-.171,1.333),vec2(-.196,.072-walk*.312),.128));
	mark=min(mark,limb(q,vec2(.171,1.333),vec2(.187,.072+walk*.312),.128));
	float trail=q.y-2.362+.174*sin(q.x*5.+clock*3.2)+q.x*.27;
	mark=min(mark,abs(trail)+.079*q.x-.122+smoothstep(1.34,1.52,q.x)+1.-step(.0,q.x));
	return 1.-smoothstep(-.048,.073,mark+.087*noise);
}

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
	kind=int(UV.x+.5);
	float w=UV.y;
	if(kind==12 || kind==11 || kind==17) {
		float a=clock*2.76+p.x*1.61+p.y*4.54+p.z*2.1;
		float b=clock*1.131+p.x*.84-p.z*.46;
		float gust=sin(a)*.081+cos(a*.48+b)*.152+.111;
		VERTEX.x+=w*(gust+.168*sin(b));
		VERTEX.z+=w*(.118*sin(a*1.9)+.273*cos(b));
		VERTEX.y+=w*.051*sin(1.17*a);
	}
	if(kind==21){
		VERTEX.x+=w*(.037*sin(18.*clock+p.z)+.022*sin(9.*clock+p.x));
		VERTEX.y+=w*.052*sin(14.*clock+p.x);
	}
	if(kind==14) VERTEX.y+=.008*sin(clock*2.9+p.z*2.+p.x);
	if(kind==17 && textureLod(site,p.xz/128.+.5,0.).b>.47) VERTEX.y-=.74;
}

vec2 chips(vec2 uv){
	vec2 cell=floor(uv);
	vec3 r=fract(cell.xyx*vec3(.1031,.1030,.0973));
	r+=dot(r,r.yzx+33.33);
	r=fract((r.xxy+r.yxx)*r.zyx);
	vec2 delta=(fract(uv)-.18-r.xy*.64)*vec2(1.,1.37);
	float shape=length(delta);
	float threshold=.046+.137*r.z*r.z;
	float value=1.-smoothstep(threshold*.28,threshold,shape);
	float aa=1.-smoothstep(.061,.45,max(fwidth(uv.x),fwidth(uv.y)));
	return vec2(value,value*(r.x-r.y)*1.94)*aa;
}

// Interpolated boots on stone, carpet or wood. Use the heel and toe
// independently so a lifted heel never casts a planted footprint.
float sole(vec3 a,vec3 b){
	vec2 lengthwise=b.xz-a.xz;
	float t=clamp(dot(p.xz-a.xz,lengthwise)/max(.0001,dot(lengthwise,lengthwise)),.0,1.);
	vec3 center=mix(a,b,t);
	vec2 offset=p.xz-center.xz;
	float lift=smoothstep(.0,.23,center.y-p.y);
	return (1.-lift)*exp(-dot(offset,offset)*mix(142.,59.,lift));
}

void fragment(){
	vec3 n=normalize(axis);
	if(!FRONT_FACING) n=-n;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	float reach=length(p-CAMERA_POSITION_WORLD);
	// Project metres onto static surfaces. UV2 is the rest pose for a
	// moving body, so weave, skin and fur move with the skeleton.
	vec2 wall=vec2(n.x*n.x>.51?p.z:p.x,p.y);
	vec2 uv=abs(n.y)>.661?p.xz:wall;
	if(living) uv=UV2;
	bool gown=kind==5||kind==6||kind==12||kind==20;
	bool soil=kind==10||kind==23;
	vec2 grain_uv=mat2(vec2(.857,.515),vec2(-.515,.857))*uv;
	vec4 bounds=texture(site,p.xz/128.+.5);
	vec3 stroke=texture(ink,uv*(gown?.87:.142)).rgb-.5;
	vec3 sand=texture(ink,grain_uv*.387+vec2(.218,.623)).rgb-.5;
	vec3 stucco=texture(lime,grain_uv*.131+vec2(.236,.047)).rgb;
	float pores=stucco.r-.51;
	float grain=.67*stroke.r+.52*sand.r+.31*pores;
	float grazing=pow(clamp(1.-dot(n,eye),0.,1.),2.48);
	vec3 base=pow(max(COLOR.rgb,vec3(.00008)),vec3(1./2.2));
	vec3 grey=vec3(dot(base,vec3(.26,.657,.083)));
	base=mix(grey,base,gown||kind==13||kind==15?.935:.89);
	float rough=.851;
	float metal=.0;
	float spec=.243;
	float relief=.0;
	float rim=.0;
	vec3 scatter=vec3(0.);
	if (kind==0){
		// Mud brick under hand-trowelled lime. Erosion is concentrated at
		// the foot of the wall, with only a few exposed horizontal courses.
		vec3 grit=texture(lime,wall*vec2(.283,.357)).rgb-.5;
		float wet=1.-smoothstep(-.023,1.34,p.y+.26*grain);
		float flake=smoothstep(.102,.339,grain+.126*wet+.361*grit.r);
		float crack=stucco.g*smoothstep(-.085,.226,sand.r-.294*stroke.r);
		vec2 bricks=vec2(wall.x*1.763,wall.y*4.88)+vec2(.021*grit.b+.039*pores,.082*grit.r);
		bricks.x+=floor(bricks.y)*.5;
		float mortar=max(edge(fract(bricks.x+.5)-.5,.021),edge(fract(bricks.y+.5)-.5,.041));
		float line=edge(fract(wall.y*2.32+.071*grit.r+.052*stroke.r)-.5,.016);
		float cell=dot(floor(bricks),vec2(1.371,23.57));
		base*=.997+.087*grain+.20*pores+.129*grit.r+.066*grit.b-.107*crack;
		base=mix(base,base*vec3(.901,.798,.714),wet*.65);
		base*=1.-flake*(.092+.131*mortar+.074*sin(cell))-(.029+.039*stroke.r)*line;
		relief=.0064*(.76*pores+.57*grit.r-.68*crack-.112*line)-.0044*flake*(.738+mortar);
		rough=.863+.093*grain;
		spec=.212;
	} else if(kind==1||kind==22||kind==19){
		// Fibres and streaks follow beams, posts and window bars. Coloured
		// lacquer receives a smoother coat than raw or scorched timber.
		float pole=smoothstep(.112,.817,abs(n.y));
		vec2 fiber=mix(uv.yx,uv,step(.53,pole));
		vec3 timber=texture(ink,fiber*vec2(.227,1.127)).rgb-.5;
		float phase=fiber.y*132.+1.76*sin(fiber.x*3.07)+11.*stroke.r+6.1*timber.r;
		float ring=sin(phase)*(1.-smoothstep(.78,4.,fwidth(phase)));
		float red=smoothstep(.19,.39,base.r-base.g);
		float tint=smoothstep(.141,.36,base.g-base.r);
		float coat=max(red,tint);
		base*=1.+.204*timber.g+.082*timber.r+.069*ring+.107*pores;
		base=mix(base,vec3(.548,.197,.124),.278*red);
		if(kind==19) base*=.721+.227*stucco.g;
		relief=.00136*(ring+.75*timber.g+timber.b)*(1.-.54*coat);
		rough=mix(.718,.408,coat)+.128*timber.g;
		spec=.349+.107*coat;
	} else if(soil){
		// Packed loess, loose grit at the verges and the two wheel tracks.
		float tread=smoothstep(.251,.923,bounds.g+.066*grain);
		float track=kind==23?1.:0.;
		float patch=smoothstep(-.083,.286,stroke.r+.545*sand.r);
		vec3 aggregate=texture(ink,uv*.866).rgb-.5;
		vec2 gravel=chips(uv*8.681);
		vec2 fine=chips(grain_uv*26.157+1.);
		float rocks=(gravel.x*.623+fine.x*.941)*(1.-.752*tread);
		float fleck=gravel.y*.19+fine.y*.192;
		base=mix(base,vec3(.793,.644,.491),tread*.862);
		base=mix(base,vec3(.594,.411,.282),.159*patch+.217*track);
		base*=.984+.216*grain+.131*sand.r+.163*aggregate.r+.286*aggregate.b+fleck-.134*rocks;
		relief=.0108*grain+.005*aggregate.r+.0017*aggregate.b+.006*rocks+.00091*fine.x;
		rough=.935-.195*tread+.071*grain;
		spec=.177+.102*tread;
	} else if(kind==3){
		// The cut stones have their own chips and pale mineral veins.
		vec3 cut=texture(lime,uv*.479+vec2(.836,.122)).rgb;
		float vein=stucco.g*smoothstep(-.19,.123,sand.r);
		float pit=smoothstep(.416,.87,cut.g+cut.r*-.25)*.324;
		base*=.962+.19*pores+.142*grain+.097*(cut.r-.5)+.052*stroke.g-.077*vein-.281*pit;
		float polish=smoothstep(.19,.79,bounds.g)*max(.0,n.y);
		rough=.783-.196*polish+.196*pores;
		spec=.356;
		relief=.006*(pores+.453*grain+.68*(cut.r-.5)-pit-.378*vein);
	} else if(kind==2){
		// Fired clay versus glazed roof tiles in the cooler range.
		float glaze=smoothstep(-.252,.042,base.g-base.r);
		float groove=sin(uv.y*212.+stroke.r*7.);
		base*=1.+.19*pores+.037*groove*(1.-glaze)+.094*grain;
		rough=mix(.692,.443,glaze)+.185*grain;
		spec=.39;
		relief=.0025*pores+.00024*groove;
	} else if(gown){
		float silk=kind==6||kind==20?1.:.0;
		if(silk>.0){
			float band=ringlets(uv*(living?7.39:(kind==20?1.76:3.02)));
			base=mix(base,vec3(.954,.68,.316),band*(living?.58:.657));
			metal=.192*band;
		}
		vec2 thread=uv*vec2(442.,541.);
		vec2 weave=sin(thread)*(.5+.5*cos(thread.yx))*(1.-smoothstep(vec2(.98),vec2(3.29),fwidth(thread)));
		base*=1.+.081*stroke.r+.146*stroke.b+.038*(weave.x+weave.y);
		rough=.794-.286*silk+.091*stroke.g;
		relief=.00053*(weave.x+weave.y+stroke.b);
		spec=.26+.109*silk;
		rim=.14+.128*silk;
	} else if(kind==4){
		metal=.843;
		rough=clamp(.354+.187*grain+.176*pores,.218,.579);
		spec=.582;
		base*=1.+.19*grain-.128*stucco.g;
		relief=.0012*pores;
	} else if(kind==7){
		metal=.068;
		spec=.683;
		rough=.217+.088*grain;
		base*=1.+.096*grain;
	} else if(kind==11||kind==17){
		base*=1.+.23*stroke.g+.258*sand.r;
		rough=.592;
		spec=.201;
		relief=.00121*stroke.g;
	} else if(kind==13){
		base*=.977+.153*pores+.108*grain-.12*stucco.g;
		relief=.00163*pores;
	} else if(kind==14){
		float ripple=sin(41.*uv.y+stroke.r*12.+clock*1.51)+sin(uv.x*52.+2.*sand.g-clock);
		base=mix(base,vec3(.349,.478,.464),.692);
		rough=.196;
		spec=.563;
		relief=.00281*ripple;
	} else if(kind==15){
		rough=.643;
		spec=.279;
		rim=.121;
		base=mix(base,vec3(.76,.47,.321),.113);
		scatter=vec3(.035,.014,.008);
	} else if(kind==16){
		rough=.717;
		spec=.216;
		base*=1.+.16*stroke.g;
		rim=.164;
	} else if(kind==24){
		rough=.387;
		spec=.384;
		rim=.046;
		base*=1.+.098*grain;
		scatter=lin(base)*vec3(.109,.087,.052);
	}
	vec3 diffuse=lin(clamp(base,vec3(.014),vec3(.993)));
	// A height gradient in world metres rather than a texture-space normal
	// pasted onto the material. It also works on the bevels of the paving.
	vec3 dpdx=dFdx(p);
	vec3 dpdy=dFdy(p);
	vec3 r1=cross(dpdy,n);
	vec3 r2=cross(n,dpdx);
	float area=dot(dpdx,r1);
	vec3 slope=(r1*dFdx(relief)+r2*dFdy(relief))*sign(area)/max(0.0000001,abs(area));
	slope*=1.-smoothstep(5.,19.,reach);
	vec3 bump=normalize(n-slope*min(1.,.316/max(length(slope),.0001)));
	NORMAL=normalize(mat3(VIEW_MATRIX)*bump);
	RIM=rim;
	RIM_TINT=.663;
	vec2 door=doorway(p,n,bounds.b);
	float ceiling=door.x;
	float pool=bounds.a*(.968+.032*sin(clock*5.4+p.x*.517))*(1.-smoothstep(2.61,6.22,p.y));
	float contact=(.132+.396*(1.-smoothstep(.04,1.82,p.y)))*bounds.r;
	if(living) contact*=.43;
	if(abs(n.y)<.57 && !soil) contact*=.47;
	float under=.0;
	float shoes=.0;
	if(!living && p.y<.172 && distance(p.xz,foot.xz)<1.22){
		under=exp(-dot(p.xz-foot.xz,p.xz-foot.xz)*4.83);
		shoes=max(sole(heel_l,tip_l),sole(heel_r,tip_r));
	}
	float access=(1.-max(contact,.814*under))*(1.-.816*ceiling+.217*door.y);
	vec3 radiance=diffuse*vec3(1.,.44,.143)*(.208*pool+.039*ceiling+.328*pool*ceiling);
	radiance+=diffuse*vec3(.361,.448,.579)*door.y;
	if(living) radiance+=diffuse*(.147+.041*max(.0,n.y))+.013*grazing;
	radiance+=scatter;
	if(kind==11||kind==17) radiance+=diffuse*vec3(.315,.272,.083)*max(.0,dot(-n,sun));
	if(kind==9||kind==21){
		float flick=.966+.029*sin(clock*7.77+p.x)+.021*cos(clock*13.21);
		radiance=diffuse*flick*(kind==21?4.85:1.52);
		diffuse*=.018;
		spec=.0;
	}
	if(kind==18){
		// Mix smooth and faceted normals along the folded shoulders.
		vec3 facet=normalize(cross(dFdx(p),dFdy(p)));
		facet*=sign(dot(eye,facet));
		facet=normalize(mix(facet,n,.625));
		vec2 cut=vec2(p.x+.63*p.z,.42*p.y)+vec2(3.75*pores,grain);
		vec3 rift=texture(ink,cut*.059).rgb-.5;
		float grain_rock=.427*grain+rift.g+.724*rift.r;
		float up=clamp(facet.y+.59*grain_rock,-1.,1.);
		float height=p.y+9.6*up+13.*grain_rock;
		float snow=smoothstep(39.,48.,height)*smoothstep(-.51,.348,up);
		float face_sun=clamp(.452+.56*dot(facet,normalize(vec3(-.82,.625,-.11)))+.27*grain_rock,.03,1.);
		vec3 rock=mix(vec3(.142,.223,.365),vec3(.434,.458,.535),face_sun);
		vec3 ice=mix(vec3(.443,.57,.751),vec3(1.,.925,.812),face_sun);
		radiance=lin(mix(rock,ice,snow));
		diffuse=vec3(0.);
		spec=.0;
	}
	// Keep the near road clear. Only the distant rooftops and two
	// mountain ranges scatter enough skylight to tint the air.
	float mist=(1.-exp(-max(0.,reach-19.)*.00219))*(1.-.79*ceiling);
	if(kind==18) mist=clamp(.14+.205*smoothstep(94.,188.,reach)-p.y*.0021,.107,.44);
	vec3 air=mix(vec3(.381,.535,.757),vec3(.977,.603,.258),.719*pow(max(.0,dot(sun,-eye)),9.));
	diffuse*=1.-mist;
	radiance=mix(radiance,air,mist);
	if(kind!=9 && kind!=21){
		float heat=exp(-.084*dot(p.xz-vec2(42.,31.8),p.xz-vec2(42.,31.8)));
		vec3 ember=vec3(.083,.015,.003)*heat*omen*max(.0,1.-p.y*.097);
		diffuse*=mix(vec3(1.),vec3(.514,.661,.917),omen);
		radiance=radiance*mix(vec3(1.),vec3(.351,.482,.79),omen)+ember;
	}
	if(double_walk.w>.01 && p.y<.149 && !living && p.z<31.763 && abs(p.x-double_walk.x)<2.63){
		float mark=stranger(p.xz-double_walk.xy,grain+stroke.r*.63);
		float amount=.849*smoothstep(.127,.763,double_walk.w)*mark*(1.-smoothstep(30.9,31.75,p.z));
		vec3 soot_ink=vec3(.052,.063,.103)+.089*grain;
		diffuse*=1.-amount;
		radiance=mix(radiance,lin(soot_ink),amount);
	}
	float shade=1.-max(.631*shoes,.224*under*ceiling);
	radiance*=shade;
	diffuse*=shade;
	spec*=shade;
	ALBEDO=diffuse;
	ROUGHNESS=clamp(rough,.162,1.);
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=radiance;
	AO=access;
	AO_LIGHT_AFFECT=.21;
}
