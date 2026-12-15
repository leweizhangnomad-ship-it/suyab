shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, fog_disabled;
uniform sampler2D pigment : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stucco : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wood = false;
uniform bool earth = false;
uniform bool inlay = false;
uniform bool scarlet = false;
uniform bool show_ink = true;
uniform vec3 base = vec3(.5);
uniform int batch = 0;
uniform bool is_cloth = false;
uniform bool is_banner = false;
uniform bool is_metal = false;
uniform bool damask = false;
uniform bool flesh = false;
uniform float glint = 0.0;
uniform float minute = 0.0;
uniform vec3 courier;
uniform vec3 beast;
uniform vec3 paw;
uniform vec2 contact_center;
uniform float impact_time = 12.;
instance uniform float flash = 0.;
varying vec3 world;
varying vec3 anchor;
varying vec3 axis;
varying vec3 sunlight;

float shade(vec2 p, vec2 radius) {
	vec2 v=p/radius;
	return exp(-dot(v,v));
}

float stroke(float d, float width) {
	float blur = max(.0015,fwidth(d)*.65);
	return 1.-smoothstep(width-blur,width+blur,abs(d));
}

vec3 landing(vec3 color, vec2 p, vec3 fibres, float brushwork) {
	float dt = impact_time;
	float focus = smoothstep(-.62,-.06,dt)*(1.-smoothstep(0.,.11,dt));
	float release = smoothstep(-.011,.025,dt)*(1.-smoothstep(.49,1.74,dt));
	float radius = length(p);
	float a = atan(p.y,p.x);
	float s = clamp(dt,0.,1.);
	vec3 copper = vec3(1.037,.368,.071);
	vec3 ash = vec3(.058,.043,.051);
	float mark = stroke(radius-.452-fibres.g*.114,.063)*.72;
	mark += stroke(radius-1.585-fibres.g*.047,.033)*(.37+.23*cos(a*6.))*(.54+fibres.r);
	color = mix(color,copper,focus*mark);
	float r = radius+.243*brushwork+.066*sin(18.*a)+.09*cos(37.*a);
	float bloom = .372+1.43*(1.-exp(-7.1*s));
	float ink = (1.-smoothstep(.36*bloom,bloom,r))*(.716+.261*fibres.g);
	float feather = max(sin(16.*a+.41*sin(a*3.)),cos(27.*a+.165*r));
	ink += (1.-smoothstep(.43*bloom,1.62*bloom,r))*smoothstep(.91,1.,feather)*.88;
	float rim = stroke(radius-(.43+2.77*(1.-exp(-3.096*s)))-.27*brushwork,.081-.05*s);
	color = mix(color,ash,release*clamp(ink+rim*.49,0.,1.));
	color = mix(color,copper,rim*release*.98*smoothstep(-.41,.36,brushwork)*exp(-.67*s));
	return color+exp(-11.*s)*release*exp(-2.7*radius)*copper*1.96;
}

// Brocaded roundels. The seam follows the local axes of the clothing.
float roundel(vec2 p) {
	float level = 1.-smoothstep(.048,.23,max(fwidth(p.x),fwidth(p.y)));
	p.x += mod(floor(p.y),2.)*.5;
	vec2 tile = fract(p)-.5;
	float radius = length(tile), angle=atan(tile.y,tile.x+.00001);
	float circle = max(stroke(radius-.328,.012),stroke(radius-.454,.014));
	float dots = stroke(length(vec2(radius-.397,sin(angle*11.)*.055)),.028);
	float flower = stroke(radius-(.174+.084*cos(6.*angle)),.036);
	return level * max(flower,max(circle,dots));
}

void vertex() {
	anchor=VERTEX;
	if (is_banner) {
		float t = TAU*minute/12.;
		float h=VERTEX.y;
		VERTEX.z += sin(4.*h+VERTEX.x*2.4+7.*t)*.101;
		VERTEX.x += sin(2.*h+VERTEX.x*.87+5.*t)*.093;
		VERTEX.y += sin(2.4*h+VERTEX.x*1.2+6.*t)*.036;
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}

vec3 lin(vec3 v) {
	return pow(clamp((v+.055)/1.055,vec3(0),vec3(2.)),vec3(2.4));
}

void fragment(){
	vec3 n=normalize(axis);
	if(!FRONT_FACING) n = -n;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 sun=normalize(vec3(-.79,.67,-.63));
	vec3 sky=normalize(vec3(-.55,.72,.505));
	vec2 p=vec2(anchor.x+.54*anchor.z, anchor.y-.485*anchor.z);
	bool figure=batch==2;
	if (figure) p = UV;
	if(batch==1) p=anchor.xz;
	vec3 wash=texture(pigment,p*(figure?.72:.102)).rgb-.5;
	vec3 nib=texture(pigment,p*(figure?3.43:.61)).rgb-.5;
	float damage=wash.r+.51*wash.g+.54*nib.g+.31*nib.b;
	float grit=nib.b+.57*wash.g;
	// Blend tinted lime, eroded seams, crumbling plaster and coarse fibres.
	vec3 stain=texture(stucco, p*(batch==1?.289:(figure?1.773:.119))).rgb;
	vec3 etch=texture(stucco,p*(figure?.977:.349)+vec2(.2,.39)).rgb;
	float chalk=stain.r-.5;
	float leak=etch.b-.5;
	float wear_line=.0;
	if(batch==1){
		wear_line=clamp(.71*stain.g+.34*etch.g+.394*smoothstep(.144,.5,damage),0.,1.);
		damage+=.39*chalk-.664*wear_line;
	}else if(batch==3||batch==0){
		wear_line=(.853*stain.g+.32*etch.g+.24*smoothstep(.02,.45,leak));
		damage+=chalk*.417-(earth?.852:.58)*wear_line+.299*leak;
		if(wood){
			damage+=.458*stain.b-.236+.237*leak;
		}
	}else if(figure){
		damage+=chalk*.27+.18*leak;
	}
	float brushed=dot(n,sky)+.218*damage;
	float noon=dot(n,sun);
	float grazing=pow(clamp(1.-dot(n,eye),0.,1.),3.);
	float rim=grazing*smoothstep(-.42,.74,noon+.047*damage);
	float shine=pow(max(.0,dot(n,normalize(sky+eye))),is_metal?19.:39.);
	float side=pow(max(.0,dot(n,normalize(sun+eye))),is_metal?25.:12.);
	vec3 pigment_color=base;
	if(earth){
		// Uneven repairs on the exposed lower courses of rammed walls.
		float seam=stroke(fract(world.y*2.14+.053*chalk+.035*wash.r)-.5,.019);
		float patch=smoothstep(-.03,.14,leak+.114*chalk+.118*wash.r+.31*damage);
		pigment_color*=1.+.105*patch-.106*seam*patch;
	}
	if(damask){
		float thread=roundel(p*4.9);
		pigment_color=mix(base,vec3(.765,.446,.175),thread*.69);
	}
	float saturation = figure?(is_cloth?.614:.556):(inlay?.83:.54);
	vec3 gray=vec3(dot(pigment_color,vec3(.27,.67,.06)));
	pigment_color=mix(gray,pigment_color,saturation);
	pigment_color*=1.+.357*damage+.184*grit+.12*chalk;
	vec3 bounce=vec3(.043,.052,.068);
	float light=.368+.138*brushed+.124*smoothstep(-.1,.09,brushed)
				+.249*smoothstep(.148,.86,brushed);
	vec3 amb=bounce+pigment_color*(vec3(.904,.959,1.023)*light);
	vec3 warm=vec3(1.,.631,.331);
	if(figure){
		amb+=pigment_color*.064+.054*rim;
		if(flesh){
			amb+=vec3(.117,.052,.018)*max(0.,dot(eye,n))+.114*shine;
		}
		if(is_metal){
			amb+=warm*(.308*shine+.177*rim+.108*max(0.,brushed));
			amb+=vec3(.102,.095,.091)*smoothstep(.76,.93,brushed+.2*damage);
		}
		if(is_cloth) amb+=.058*grazing;
	}
	float key=max(.0,noon);
	vec3 lit=amb+warm*(pigment_color*(.487*key+.059)+(.29+.341*key)*rim+side*(is_metal?.83:.192));
	if(batch!=4){
		float worn=smoothstep(.124,.45,damage+.53*leak-.143);
		float grunge=clamp(.94*wear_line+.371*worn,0.,.86);
		amb*=mix(vec3(1.),vec3(.24,.243,.289),grunge);
		lit*=mix(vec3(1.),vec3(.344,.287,.22),grunge);
	}
	float ao = COLOR.r;
	float wear = smoothstep(.09,.56,.77*damage+.29*grit);
	amb *= (1.-.24*wear)*mix(.359,1.,ao);
	lit *= (1.-.17*wear)*mix(.587,1.,ao);
	if(figure){
		amb*=vec3(.713,.744,.837);
		lit = mix(lit,amb,.389) + warm*rim*.197;
		vec3 ink_edge=vec3(.84,.79,.682)*pow(grazing,2.)*.156;
		amb+=ink_edge;
		lit+=ink_edge;
		if(scarlet) {
			amb+=vec3(.207,.006,.002);
			lit=mix(lit,vec3(.63,.059,.01),.374);
		}
		if(is_cloth){
			vec3 raw_color=base-pigment_color;
			amb += raw_color*.056;
		}
	}
	if(figure){
		// Cool reflected skylight separates the traveller's trailing foot and arm from charcoal.
		vec3 edge=vec3(.31,.327,.358)*pow(grazing,.64);
		float facing=smoothstep(-.514,.457,n.y+.27*n.x+.124*damage);
		amb+=edge*(.34+.67*facing);
		lit+=edge*(.32+.57*facing);
		amb+=pigment_color*.086;
		if(scarlet){
			lit=mix(lit,vec3(.62,.067,.027),.458);
		}
	}
	if(batch==1){
		float occlusion=min(1.,shade(world.xz-courier.xz,vec2(.627,.432))+
			shade(world.xz-beast.xz,vec2(1.03,.706))+
			shade(world.xz-paw.xz,vec2(.48,.46))*exp(-4.*max(.0,paw.y)));
		float scraped=smoothstep(.02,.316,damage+.57*leak);
		float radial=smoothstep(2.44,6.32,length(world.xz)+wash.r*.39);
		vec3 reflected=reflect(-eye,n);
		float hot=pow(max(0.,dot(reflected,normalize(vec3(-.389,.22,-.931)))),14.);
		vec3 gleam=hot*vec3(.483,.227,.073)*(.39+.66*scraped)*(.85+grit*.55);
		float charred=1.-.431*radial;
		amb=amb*vec3(.357,.407,.507)*charred+.029*vec3(.6,.78,.91)*scraped;
		lit=lit*vec3(.651,.658,.691)*charred + gleam*(1.-.839*wear_line);
		if(inlay) {
			vec3 stone=base*.213*(1.-.58*wear_line);
			amb+=stone+.02;
			lit+=stone*.598+.02;
		}
		amb*=1.-.717*occlusion;
		lit*=1.-.64*occlusion;
		float edge = length(world.xz);
		float brass = (stroke(edge-6.51,.022)+stroke(edge-6.59,.016))*(.42+.24*grit);
		float aura = exp(-4.*abs(edge-6.52))*smoothstep(5.26,6.32,length(courier.xz));
		amb += vec3(1.,.63,.22)*(brass+.41*aura);
		lit += vec3(1.,.56,.19)*(brass+.47*aura);
		if(show_ink && impact_time>-.63 && impact_time<1.8){
			amb=landing(amb,world.xz-contact_center,nib+.5,damage);
			lit=landing(lit,world.xz-contact_center,nib+.5,damage);
		}
	}
	float dist=length(CAMERA_POSITION_WORLD-world);
	float haze=figure?0.:smoothstep(5.3,56.,dist+damage*1.4)*.68;
	vec3 fog=vec3(.651,.653,.642);
	if(batch==0){
		amb*=vec3(.469,.541,.626);lit*=vec3(.779,.737,.674);
		haze=.33*smoothstep(5.,19.6,dist);
	}
	if(batch==3){
		vec2 field=vec2(world.x+world.z*.36,world.y+.105*world.z);
		vec2 w=vec2(.076*sin(minute*TAU/12.),.01*cos(minute*TAU/12.));
		vec3 vapor=texture(pigment,field*vec2(.039,.108)+w).rgb-.5;
		float low=exp(-max(.0,world.y)*.612)*smoothstep(5.,17.,dist);
		haze+=low*(.314+.314*vapor.r+.212*vapor.g);
		fog=mix(vec3(.574,.603,.638),vec3(.844,.689,.512),smoothstep(.0,.914,low));
		fog=mix(fog,vec3(.511,.478,.462),(1.-smoothstep(-3.,.05,world.y))*(1.-smoothstep(20.,51.,dist)));
		haze+=.107*vapor.r+.035*damage;
		float mouth=shade(world.xy-vec2(-8.73,1.33),vec2(3.91,1.28))*smoothstep(7.8,8.953,-world.z);
		float last=shade(world.xy-vec2(3.,3.1),vec2(3.,1.86))*smoothstep(3.1,8.,-world.z);
		haze+=mouth*.23+last*.18;
		float pool=shade(world.xy-vec2(-8.31,2.413),vec2(4.3,2.684))*smoothstep(7.85,8.93,-world.z);
		amb+=vec3(.318,.176,.046)*mouth+vec3(.397,.207,.086)*pool;
		lit+=vec3(.28,.139,.056)*pool;
		haze=clamp(haze,.02,.851);
		if(world.z < -54.){
			fog = mix(vec3(.613,.61,.579),vec3(.666,.642,.582),vapor.r+.5);
			haze=.832+.113*vapor.g;
			amb=base*.677;
			lit=base*.755;
		}
		amb*=vec3(.357,.422,.527);
		lit*=vec3(.887,.752,.629);
		amb+=vec3(.104,.063,.023)*pool;
	}
	if(batch==4){
		vec3 ridge=vec3(.104,.145,.178)+pigment_color*(.36+.236*brushed)+.052*wash.r;
		ridge+=.34*damage+.19*leak;
		float snowfield=smoothstep(.072,.19,world.y/dist+.043*damage+.048*brushed);
		ridge+=vec3(.198,.187,.149)*snowfield*(.7+.51*brushed);
		float streak=smoothstep(.013,.191,world.y/dist+wash.r*.014);
		float steppe=smoothstep(72.,196.,dist);
		amb=ridge;lit=amb;
		haze=mix(.844,.34+.311*steppe,streak);
		fog=vec3(.687,.685,.672);
	}
	if(glint>0.){
		amb=base*(.891+.41*glint)*(glint<.2?.77:1.);
		lit=amb;
	}

	vec3 contact=mix(amb,fog,haze);
	vec3 daylight=mix(lit,fog,haze);
	EMISSION=lin(contact);
	if(figure) {
		vec3 response = flash < 0. ? vec3(1.,.132,.051) : vec3(1.,.65,.32);
		EMISSION += abs(flash)*response*(.23+.86*grazing*grazing);
	}
	ALBEDO=vec3(1.);
	sunlight=max(vec3(0.),lin(daylight)-EMISSION);
}

void light(){
	DIFFUSE_LIGHT+=sunlight*ATTENUATION;
}
