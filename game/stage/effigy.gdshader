shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, fog_disabled;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform vec3 gilding = vec3(.76,.39,.146);
uniform float fade = 0.;
uniform float minute = 0.;
uniform bool gold = false;
uniform bool eye = false;
uniform bool halo = false;
varying vec3 bind;
varying vec3 axis;
varying vec3 pos;

void vertex() {
	bind = VERTEX;
	axis = MODEL_NORMAL_MATRIX*NORMAL;
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p=vec2(bind.x+.43*bind.z,bind.y-.28*bind.z);
	vec3 dye=texture(paper,p*vec2(.31,.42)+vec2(.026,-.041)*minute).rgb-.5;
	vec3 tiny=texture(paper,p*vec2(.421,1.48)+vec2(.042,-.023)*minute).rgb-.5;
	float field=dye.r+.38*dye.g+.34*tiny.r+.15*tiny.g;
	float age=1.-fade;
	float rise=clamp(.61+.34*bind.y+field*.38,0.,1.);
	float edge=field+.62*rise+.73*fade;
	float reveal=smoothstep(.3,.83,edge);
	float key=dot(normalize(axis),normalize(vec3(-.77,.66,.61)));
	float rim=pow(1.-abs(dot(normalize(axis),normalize(CAMERA_POSITION_WORLD-pos))),2.48);
	vec3 body=mix(vec3(.013,.018,.022),vec3(.17,.146,.109),smoothstep(-.1,.91,key+field*.48));
	vec3 ink=body*(.24+reveal*.71);
	ink+=vec3(.8,.36,.112)*(.27*rim+smoothstep(.102,.414,tiny.g+field)*.091);
	if(gold) ink = vec3(1.,.441,.084)*(.063+.617*reveal+.19*key+.426*field);
	if(eye) ink=vec3(2.4,1.134,.34);
	if(halo) ink=vec3(1.53,.657,.174)*(.319+.47*dye.r+.393*tiny.g);
	float density=smoothstep(.041,.43,fade+.29*field)*fade;
	if(halo) density*=smoothstep(-.41,.14,field+.116*bind.x);
	if(gold) density*=smoothstep(-.38,.06,field);
	if(!eye && !gold && !halo) density=clamp(.24*fade+density,0.,1.);
	density*=halo?1.:mix(.041,.84,smoothstep(-1.11,.134,bind.y+.31*field));
	density*=eye?1.05:(.31+.68*reveal);
	if(density<.012) discard;
	ALPHA=clamp(density,.0,.96);
	ALBEDO=ink;
}
