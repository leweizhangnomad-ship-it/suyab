shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, fog_disabled;

// Authored swatches and baked occlusion stay on the existing skinned mesh.
// Dynamic cloth passes the same pigments along the three streaming ribbons.
uniform sampler2D grain: repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D site: repeat_disable,filter_linear_mipmap;

#include "res://quarter/openings.gdshaderinc"
uniform vec3 base;
uniform vec3 sun;
uniform bool loose=false;
uniform bool metal=false;
uniform bool scarlet=false;
uniform bool wrap=false;
uniform bool felt=false;
uniform bool skin=false;
uniform bool glazed=false;
uniform float town_dye=1.;
varying vec3 p;
varying vec3 axis;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 n=normalize(axis);
	if(!FRONT_FACING) n=-n;
	float rim=pow(1.-clamp(dot(n,eye),0.,1.),3.);
	vec2 uv=loose?UV*vec2(2.41,.242):UV;
	vec3 cloth=texture(grain,uv*.852).rgb-.5;
	vec3 scratch=texture(grain,uv*vec2(.801,6.13)).rgb-.5;
	vec2 shade=texture(site,p.xz/128.+.5).ba;
	vec2 door=doorway(p,n,shade.x);
	float wear=cloth.r*.143+cloth.b*.332+cloth.g*.246;
	float occlusion=loose?1.:mix(.492,1.,COLOR.r);
	vec3 pigment=base*(.96+wear);
	float softness=.67+.163*cloth.g;
	float glint=.233;
	float fibre=.064;
	vec3 bounce=vec3(.0);
	if(metal){
		pigment*=.961+scratch.g*.33;
		softness=.378+.28*cloth.g+.14*scratch.r;
		glint=.58;
		fibre=.0;
		bounce+=pigment*vec3(.189,.138,.083)*(.72+rim);
	} else if(scarlet){
		float roll=loose?.066*sin(UV.x*37.+UV.y*2.51):0.;
		pigment*=vec3(.827,.511,.478)*(1.+roll+.19*scratch.b);
		float backlight=max(0.,dot(-n,sun));
		fibre=.035;
		glint=.135;
		softness=.514+.134*cloth.r;
		bounce+=pigment*vec3(.109,.052,.041)*(.524+backlight)*(1.-shade.x*.73);
	} else if(felt||wrap) {
		fibre=wrap?.092:.146;
		softness=.806+.101*scratch.g;
		glint=.205;
		vec2 thread=uv*vec2(418.,321.);
		vec2 weave=sin(thread)*(.5+.5*cos(thread.yx))*(1.-smoothstep(vec2(.97),vec2(3.),fwidth(thread)));
		pigment*=1.+.102*scratch.g+.056*(weave.x+weave.y);
		if(felt) pigment*=vec3(.74,.824,.966);
	} else if(skin){
		bounce+=vec3(.051,.017,.006);
		softness=.614;
	} else if(glazed){
		glint=.607;
		softness=.249+.19*cloth.b;
	}
	pigment*=town_dye;
	bounce+=pigment*(vec3(.147,.155,.163)+vec3(.29,.11,.021)*shade.y);
	bounce+=(scarlet?vec3(.036,.005,.002):vec3(.015,.021,.029))*rim;
	bounce+=pigment*vec3(.311,.342,.414)*door.y;
	ALBEDO=pigment;
	SPECULAR=glint;
	ROUGHNESS=clamp(softness,.219,.948);
	METALLIC=metal?.838:.0;
	AO=occlusion*(1.-.694*door.x+.273*door.y);
	AO_LIGHT_AFFECT=.298;
	RIM=fibre;
	RIM_TINT=.91;
	EMISSION=bounce*occlusion*(1.-.32*shade.x);
}
