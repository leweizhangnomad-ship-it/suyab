shader_type sky;
// A low-frequency, static source for the convolution maps. A strip of
// broken roofline, sand bounce below, blue skylight and the last warm rays.
// A separate distant dome can move clouds without re-baking reflections.
uniform vec3 sun;
void sky(){
	vec3 v=EYEDIR;
	float h=v.y;
	float ridge=.18+.15*sin(v.x*19.+v.z*16.)+.06*sin(34.*v.z-18.*v.x);
	float skyview=smoothstep(ridge-.04,ridge+.04,h);
	vec3 ground=mix(vec3(.418,.351,.273),vec3(.229,.19,.168),smoothstep(-.8,-.05,h));
	vec3 upper=mix(vec3(.673,.881,1.214),vec3(.253,.527,1.131),smoothstep(.24,.875,h));
	float cosine=max(.0,dot(sun,v));
	upper+=vec3(1.113,.594,.17)*pow(cosine,13.);
	upper+=vec3(4.,2.16,.581)*pow(cosine,438.);
	COLOR=mix(ground,upper,skyview);
}
