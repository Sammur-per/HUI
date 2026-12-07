shader_type canvas_item;
#include "res://scenes/fox_world/seven/environmental_wind.gdshaderinc"
uniform sampler2D soil_fields : filter_linear, repeat_disable;
uniform sampler2D plate_den : filter_linear, repeat_disable;
uniform sampler2D plate_trail : filter_linear, repeat_disable;
uniform sampler2D plate_meadow : filter_linear, repeat_disable;
uniform sampler2D plate_birdwood : filter_linear, repeat_disable;
uniform sampler2D plate_grove : filter_linear, repeat_disable;
uniform sampler2D plate_creek : filter_linear, repeat_disable;
uniform sampler2D plate_slope : filter_linear, repeat_disable;
varying vec2 ground_point;
float cell_hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(cell_hash(i),cell_hash(i+vec2(1,0)),f.x),
		mix(cell_hash(i+vec2(0,1)),cell_hash(i+1.),f.x),f.y);
}
uniform vec2 sites[7];
float habitat(vec2 p, vec2 anchor) {
	vec2 d=(p-anchor)/vec2(1230.,780.);
	return exp(-dot(d,d));
}
void vertex(){ground_point=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
void fragment(){
	vec2 p=ground_point;
	float soil=grain(p*.003+grain(p*.009)*.6);
	float fiber=grain(p*vec2(.17,.38))-.5;
	float wet=exp(-dot((p-vec2(1750.,715.))/vec2(570.,1130.),(p-vec2(1750.,715.))/vec2(570.,1130.)));
	vec3 paper=mix(vec3(.926,.89,.797),vec3(.805,.795,.665),smoothstep(.25,.78,soil));
	vec3 field=texture(soil_fields,(p+vec2(6500.,2300.))/vec2(12500.,4500.)).rgb;
	float rim=field.r+.13*(grain(p*.026)-.5)+.18*(soil-.5);
	float shoulder=smoothstep(.10,.43,rim)*(1.-smoothstep(.51,.93,rim));
	float earth=(1.-smoothstep(.08,.60,rim))*(.58+.42*soil);
	paper=mix(paper,vec3(.885,.80,.663),earth*.49);
	paper=mix(paper,vec3(.747,.765,.589),(.34*field.g+.21*shoulder)*(.63+.37*grain(p*.034)));
	float seam=abs(grain(p*vec2(.013,.049))-.5);
	paper-=vec3(.025,.023,.018)*(1.-smoothstep(.004,.025,seam))*shoulder;
	paper=mix(paper,vec3(.752,.75,.648),field.b*.20);
	vec3 den_paper=paper;
	// Deposit boundaries meander across habitat and road boundaries in world space.
	vec2 bank=p+vec2(soil-.5,grain(p*.004+.7)-.5)*250.;
	float den=habitat(bank,sites[0]),trail=habitat(bank,sites[1]),glade=habitat(bank,sites[2]);
	float wood=habitat(bank,sites[3]),root=habitat(bank,sites[4]),stream=habitat(bank,sites[5]),rock=habitat(bank,sites[6]);
	float sum=max(.001,den+trail+glade+wood+root+stream+rock);
	vec3 local=(den*vec3(.74,.58,.40)+trail*vec3(.78,.66,.47)+glade*vec3(.69,.75,.50)
		+wood*vec3(.52,.57,.38)+root*vec3(.64,.53,.36)+stream*vec3(.61,.69,.58)+rock*vec3(.68,.65,.58))/sum;
	float deposit=smoothstep(.17,.83,soil+.22*grain(p*.025));
	paper=mix(paper,local,.29+.50*deposit);
	float grit=grain(p*vec2(.38,.51));
	float chip=grain(p*vec2(.083,.17));
	float mat=grain(p*vec2(.042,.022));
	float grass=(glade+.45*trail)/sum;
	float moss=(wood+.6*root+wet)/sum;
	float litter=(trail+.7*wood+.43*den)/sum;
	float mud=(stream+den*.40)/sum;
	float shale=rock/sum;
	// Fine pores in bare soil, soft clods in mud, tapered litter and axial grass fibers.
	paper-=vec3(.13,.096,.061)*smoothstep(.77,.94,grit)*(.45+earth);
	paper+=vec3(.08,.061,.044)*(chip-.5)*mud;
	paper=mix(paper,vec3(.69,.52,.32),litter*smoothstep(.72,.86,grain(p*vec2(.075,.23)+mat))*.69);
	paper-=vec3(.085,.06,.08)*grass*smoothstep(.64,.82,grain(p*vec2(.26,.042)+mat*2.));
	paper=mix(paper,vec3(.48,.53,.33),clamp(moss,0.,1.)*smoothstep(.49,.79,mat)*(.28+.34*grit));
	// Fractures, gravel facets, root channels and intermittent wet-bank silt.
	float fracture=1.-smoothstep(.008,.048,abs(grain(p*vec2(.014,.032)+mat*.17)-.5));
	paper-=vec3(.105,.09,.075)*(shale+root/sum*.7)*fracture;
	paper+=vec3(.12,.115,.10)*shale*smoothstep(.71,.85,chip);
	paper=mix(paper,vec3(.47,.53,.45),wet*deposit*.42);
	// Mirror at the edges to keep the illustrated material continuous in world coordinates.
	vec2 uv=1.-abs(mod((p+vec2(230.,170.))/vec2(42.,32.),2.)-1.);
	vec3 illustrated=(texture(plate_den,uv).rgb*den+texture(plate_trail,uv).rgb*trail+texture(plate_meadow,uv).rgb*glade+texture(plate_birdwood,uv).rgb*wood+texture(plate_grove,uv).rgb*root+texture(plate_creek,uv).rgb*stream+texture(plate_slope,uv).rgb*rock)/sum;
	float lane=1.-smoothstep(.14,.56,rim);
	paper=mix(paper,illustrated,(.16+.16*deposit)*(1.-lane));
	vec3 packed_soil=vec3(.86,.77,.61)+vec3(.032,.027,.018)*(soil-.5);
	paper=mix(paper,packed_soil,lane*.86);
	float den_blend=1.-smoothstep(720.,1250.,distance(p,sites[0]));
	// Broad meadow contours and a quiet ochre track share the surveyed road mask.
	float contour=grain(p*vec2(.0041,.007)+soil*.42);
	float turf=smoothstep(.22,.76,contour+.11*mat);
	vec3 meadow=mix(vec3(.89,.88,.75),vec3(.73,.76,.59),turf);
	meadow+=vec3(.025,.024,.016)*(chip-.5);
	float worn=1.-smoothstep(.10,.54,rim+.06*(mat-.5));
	meadow=mix(meadow,vec3(.88,.80,.66)+.026*(soil-.5),worn);
	meadow+=.009*wind_wave(p,TIME)*turf*(1.-worn);
	vec3 turf_plate=mix(vec3(.76,.80,.43),illustrated,.19)+vec3(.055,.047,.018)*(soil-.5);
	float light=.88+.19*soil+.08*contour+.012*wind_wave(p,TIME);
	vec3 turf_color=turf_plate*light;
	vec3 road_color=vec3(.94,.81,.55)+.045*(chip-.5);
	COLOR=vec4(mix(turf_color,road_color,worn*.94)+fiber*.022,1.);
}
