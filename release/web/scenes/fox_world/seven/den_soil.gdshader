shader_type canvas_item;
varying vec2 p;
uniform float grain_strength=1.;
float hash(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float field(vec2 q){vec2 k=floor(q),f=fract(q);f=f*f*(3.-2.*f);return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),mix(hash(k+vec2(0,1)),hash(k+1.),f.x),f.y);}
void vertex(){p=VERTEX;}
void fragment(){
	float light=smoothstep(-200.,400.,p.x)*.64+smoothstep(-125.,100.,p.y)*.21;
	float broad=field(p*.019),fine=field(p*vec2(.16,.51));
	vec3 clay=mix(vec3(.34,.28,.22),vec3(.78,.69,.51),light+.10*broad);
	float bed=p.y*.055+1.9*sin(p.x*.014)+.65*broad;
	float strata=pow(.5+.5*cos(bed),12.);
	clay+=(broad-.5)*.1+((fine-.5)*.055-strata*.038)*grain_strength;
	// Separate deposits with feathered footprints leave uninterrupted surface between them.
	vec2 chamber=(p-vec2(-28.,-50.))/vec2(165.,124.);
	float loam=1.-smoothstep(.27,1.02,length(chamber)+.17*(broad-.5));
	float runway=exp(-pow((p.y+.45*p.x-13.)/32.,2.))*smoothstep(65.,185.,p.x);
	clay=mix(vec3(.62,.48,.33),clay,.63);
	COLOR=vec4(clay,.82*loam+.22*runway*(1.-loam));
}
