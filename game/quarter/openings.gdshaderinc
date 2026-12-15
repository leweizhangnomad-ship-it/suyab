// World-space skylight entering the four openings. Each rectangle is built
// from the same survey as the walls, so the light stays at the threshold.
uniform vec4 portals[4]; // x, z, outward direction x, z
uniform vec4 halls[4];   // half-width of opening, height, depth, roof level

vec2 doorway(vec3 point, vec3 normal, float cover) {
	float fill=0.;
	float overhead=cover;
	if(cover>.01){
		for(int i=0;i<4;i++){
			vec2 axis=portals[i].zw;
			vec2 delta=portals[i].xy-point.xz;
			float depth=dot(delta,axis);
			float side=abs(dot(delta,vec2(-axis.y,axis.x)));
			vec4 size=halls[i];
			if(depth> -2.5 && depth<size.z+1.5 && side<size.x+8.){
				overhead*=1.-smoothstep(size.w-.12,size.w+.73,point.y);
				float d=max(0.,depth);
				float edge=1.-smoothstep(size.x*.71,size.x+.94+d*.572,side);
				float head=1.-smoothstep(size.y*.691,size.y+.54+.381*d,point.y);
				vec3 towards=normalize(vec3(delta.x,max(.22,size.y*.617-point.y),delta.y));
				float facing=.374+.626*max(0.,dot(normal,towards));
				float falloff=exp(-d*(.96/size.y));
				fill=max(fill,edge*head*facing*falloff*smoothstep(-1.8,.37,depth));
			}
		}
	}
	return vec2(overhead,fill*overhead);
}
