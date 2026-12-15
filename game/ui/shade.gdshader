shader_type canvas_item;
render_mode unshaded;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
uniform float veil = 1.;
uniform float help = 0.;
uniform float shock = 0.;
uniform float low = 0.;
uniform float fade = 0.;
uniform float landing = 0.;
uniform float margin = 0.;
uniform float caption = 0.;

void fragment() {
	vec2 p = UV;
	vec3 fibres = texture(paper,p*vec2(1.91,1.16)).rgb-.5;
	vec3 dry = texture(paper,p*vec2(.89,.67)).rgb-.5;
	float grit = fibres.g*.14+dry.r*.21+fibres.b*.055;
	float w = p.x+.023*sin(9.*p.y)+.032*sin(3.*p.y)+grit*.298;
	float sweep = 1.-smoothstep(.139,.527,w);
	float rim = length((p-.5)*vec2(1.44,1.21));
	float floor_shadow = smoothstep(.692,1.069,p.y+grit*.32);
	float v = smoothstep(.467,.881,rim+grit*.38);
	float darkness = .088+.856*sweep+.455*floor_shadow+.152*v;
	float paper_ink = min(.951,darkness)+grit*.148;
	float slate = mix(paper_ink,.896+grit*.171,help);
	vec3 dye = vec3(.048,.058,.065)+dry.g*.013+fibres.r*.027;
	float spill = smoothstep(.391,.864,rim+grit*.54);
	float red = (shock*.67+low*.36)*spill;
	dye=mix(dye,vec3(.528,.039,.009)+.072*fibres.r,clamp(red*6.,0.,1.));
	float mask = max(veil*slate,max(red,landing*.35*smoothstep(.806,1.,p.y)));
	mask=max(mask,margin*(.873+.052*grit)*(1.-smoothstep(.294,.473,w)));
	mask=max(mask,caption*.68*smoothstep(.56,.967,p.x+grit*.06)*smoothstep(.621,.84,p.y));
	COLOR = vec4(dye,clamp(mix(mask,1.,fade),0.,1.));
}
