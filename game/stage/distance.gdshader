shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;

uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform sampler2D landscape : repeat_disable, filter_linear_mipmap;
uniform float minute = 0.;
uniform float veil = 0.;
varying vec3 direction;

void vertex(){direction = VERTEX;}

void fragment(){
	vec3 sight = normalize(direction);
	vec2 p = vec2(atan(sight.x,-sight.z),asin(sight.y));
	vec2 st = vec2((p.x+1.25)*.5,(.545-p.y)*1.50);
	float ridges = (1.-texture(landscape,clamp(st,vec2(0.),vec2(1.))).r)*smoothstep(.0,.13,min(st.x,1.-st.x));
	float beat = TAU*minute/12.;
	vec2 wind = .047*vec2(sin(beat),.33*cos(beat));
	// Each wash wraps an integer number of times around the player.
	vec3 broad = texture(paper,p*vec2(5./TAU,1.72)+wind).rgb-.5;
	vec3 wash = texture(paper,p*vec2(12./TAU,2.532)+wind+vec2(.32,.22)).rgb-.5;
	vec3 fine = texture(paper,p*vec2(29./TAU,5.6)).rgb-.5;
	vec2 cloud_pos = p*vec2(4./TAU,3.73)+vec2(wind.x,.012*broad.r+.034*wash.r);
	vec3 cloud = texture(paper,cloud_pos).rgb-.5;
	float storm = broad.r*.25 + cloud.r*.30 + cloud.g*.146 + wash.r*.18 + fine.r*.063;
	vec2 ray=p-vec2(-.405,.218);
	float dist=length(ray);
	float high=smoothstep(.087,.342,p.y+storm*.361-.128*exp(-6.7*dist));
	vec3 top=vec3(.041,.067,.103);
	vec3 blank=vec3(.847,.814,.751);
	vec3 ash=vec3(.63,.631,.607);
	vec3 tone=mix(blank,top,high);
	tone+=.24*storm+.036*wash.g+.036*fine.b;
	float fire=exp(-6.3*dist);
	vec3 reflection=vec3(.993,.314,.116);
	tone=mix(tone,reflection,fire*.451);
	tone+=vec3(.294,.117,.006)*exp(-abs(ray.y)*20.)*exp(-abs(ray.x)*3.16);
	float size=.085+wash.r*.0032 + fine.r*.0029 + fine.b*.0011;
	float disc=1.-smoothstep(size-.001,size+.001,dist);
	vec3 orb=vec3(1.011,.151,.052)+.226*wash.r+.051*fine.b+.167*cloud.r;
	orb+=vec3(.06,.081,.025)*smoothstep(.021,.095,dist);
	tone=mix(tone,orb,disc);
	// Horizontal dry brush banks, and a ragged penumbra over the disc.
	float veils=smoothstep(.02,.36,cloud.g*.89+wash.g*.37+fine.g*.194+storm*.37);
	float halo=1.-smoothstep(.014,.23,abs(ray.y));
	tone=mix(tone,mix(ash,vec3(.924,.596,.362),fire),veils*.67*halo);
	float overcast=smoothstep(.183,.443,p.y+.114*broad.r+.043*cloud.g);
	tone=mix(tone,vec3(.091,.093,.117)+storm*.36,overcast*.61);
	float cover = 1.-exp(-ridges*2.6);
	float layer=smoothstep(.003,.142,p.y);
	tone=mix(tone,vec3(.275,.283,.293),cover*.68*layer);
	tone+=.154*smoothstep(.03,.23,cloud.g)*exp(-abs(p.y-.143)*17.);
	float low_fog = 1.-smoothstep(.0,.17,p.y+cloud.r*.049);
	tone = mix(tone,vec3(.711,.706,.678),.67*low_fog);
	tone=mix(tone,tone*vec3(.372,.496,.617)+vec3(.114,.033,.021)*low_fog,veil);
	ALBEDO=pow(max(vec3(.002), (tone+.055)/1.055),vec3(2.4));
}
