shader_type canvas_item;
render_mode unshaded;
uniform sampler2D boundary : filter_linear,repeat_disable;
uniform sampler2D wear : filter_linear,repeat_disable;
uniform sampler2D track_bed : filter_linear,repeat_disable;
uniform vec2 panel;
uniform bool paper_ink = false;
uniform int site;
uniform float shoulder;
uniform float lower_crop;
uniform vec2 drain;
uniform vec2 pulse;
uniform vec4 deck_rect;
uniform float wave_dir = 1.;
uniform bool hooked = false;
uniform float seconds = 0.;
uniform float flood = 0.;
uniform vec4 wash_l = vec4(0.);
uniform vec4 wash_r = vec4(0.);
uniform vec4 slab_l;
uniform vec4 slab_r;
// left and right physical heights, then their warning intensities
uniform vec4 slabs = vec4(1.,1.,0.,0.);

// Each illustration is full height. Clamp to the panel's own texels even
// in the route preview. Nothing distorts a landmark inside the arena.
vec3 illustration(sampler2D sheet, vec2 coord) {
	vec2 p = clamp(coord, vec2(.007,.002),vec2(.993,.998));
	return texture(sheet,vec2((panel.x+p.x)/panel.y,p.y)).rgb;
}

// Lift each district's own painted paving at its two fault lines. The front
// face inherits the stone colour, seams and scorch marks of the actual road.
vec3 fault(sampler2D sheet, vec3 floor_color, vec2 pos, vec4 slab, float height, float heat) {
	vec2 q = pos-slab.xy;
	float r = slab.w;
	if (height <= 0. || abs(q.x)>slab.z+r+26. || abs(q.y)>r+58.) return floor_color;
	float z = height * (15.+.29*r);
	float f = q.x+.18*abs(q.y)+slab.x*.443+slab.y*.572;
	float fracture = sin(f*.47+sin(f*.353))*1.24+sin(f*.115)*1.78+sin(f*1.738)*.33;
	float bevel = max(abs(q.x)-slab.z,0.);
	float profile = sqrt(max(r*r-bevel*bevel,0.));
	float cut = fracture + floor(1.7*sin(f*.148))*.92;
	float bottom = profile+cut*.58;
	float top = -profile-z*.64+fracture;
	float width = r-bevel + .7*sin(q.y*.76)+.75*sin(q.y*.156);
	float shade = max(max(-width-3.,top-q.y-1.),q.y-bottom-3.);
	vec3 result = floor_color*(1.-.58*(1.-smoothstep(.0,10.,shade)));
	float lip = bottom-z;
	float edge = min(width,min(q.y-top,bottom-q.y));
	if (edge< -1.0) return result;
	float wall = smoothstep(lip-1.,lip+.5,q.y);
	vec2 src = pos + vec2(0.,min(z*.65,bottom-q.y));
	vec3 stone = illustration(sheet,src/vec2(720.,1016.));
	float seam = abs(fract((q.x+q.y*.26)*.046+.026*sin(f*.89)+.01*cut)-.5);
	float crack = 1.-.28*(1.-smoothstep(.02,.095,seam));
	vec3 front = stone*(.46+.041*cut+.095*sin(f*.41))*crack;
	front += vec3(.05,.035,.028)*crack;
	vec3 cap = stone*vec3(1.2,1.17,1.12);
	float glint = (1.-smoothstep(.15,1.93,abs(q.y-lip+1.)))+.55*(1.-smoothstep(.7,2.,edge));
	vec3 colour = mix(cap,front,wall)+glint*vec3(.28,.22,.14);
	colour += heat*(vec3(.53,.12,.037)+vec3(.65,.28,.04)*glint);
	return mix(result,colour,smoothstep(-1.,.6,edge));
}

// Break the water along the player's motion, restricted to the surveyed
// liquid. This does not alter the dry banks or the wheel.
float whitewater(vec2 p, vec4 wash) {
	vec2 q = p - wash.xy;
	float speed = length(wash.zw);
	if (speed<.03 || dot(q,q)>10100.) return 0.;
	vec2 facing = wash.zw / speed;
	float behind = -dot(q,facing);
	float spread = abs(dot(q,vec2(facing.y,-facing.x)));
	float tail = (1.-smoothstep(18.,89.,behind))*smoothstep(-13.,6.,behind);
	float foam = spread-13.-.26*behind-2.*sin(.21*behind-seconds*14.+spread*.09);
	float flecks = .55+.45*sin(q.x*.33+seconds*21.+sin(q.y*.54));
	float rill=spread-4.6-sin(.21*behind-seconds*11.)*1.95;
	float froth=(1.-smoothstep(0.,4.8,abs(rill)))*(.42+.41*flecks);
	float stream=froth*smoothstep(24.,42.,behind)*(1.-smoothstep(58.,94.,behind));
	float bow=tail*(.62*(1.-smoothstep(0.,6.,abs(foam)))+.47*flecks*(1.-smoothstep(0.,14.,abs(foam+6.))));
	return speed*max(bow,stream);
}

void fragment() {
	vec2 p = UV*vec2(720.,1016.);
	float side = step(360.,p.x);
	float x = min(p.x,720.-p.x);
	float row = (side+.5)/3.;
	vec4 edge = texture(boundary,vec2(((p.y+x)*511./1400.+.5)/512.,row));
	float length_px = texture(boundary,vec2(.999,row)).g;
	float roof = texture(boundary,vec2((UV.x*511.+.5)/512.,2.5/3.)).r;
	float d = x-edge.x;
	float gap = d*(edge.z+edge.w);
	float arc = edge.y+d*(edge.z-edge.w);
	float outlet = 1.-smoothstep(drain.y*.52,drain.y+10.,abs(p.x-drain.x));
	vec3 scene = illustration(TEXTURE,UV);
	// Fade between two samples rather than distorting a tall object
	// across the return. The inner half of the picture remains untouched.
	if (lower_crop>0.) {
		float cut=smoothstep(shoulder-114.,shoulder-51.,p.y)*(1.-smoothstep(86.,170.,x));
		vec2 floor_uv=vec2(mix(.24,.76,side)+(x-50.)/720.,UV.y);
		scene=mix(scene,illustration(TEXTURE,floor_uv),cut);
	}
	if (site==9) {
		scene=fault(TEXTURE,scene,p,slab_l,slabs.x,slabs.z);
		scene=fault(TEXTURE,scene,p,slab_r,slabs.y,slabs.w);
	}
	if (site<2) {
		vec3 bed = texture(track_bed,UV).rgb;
		float water = max(bed.b,max(bed.r,bed.g));
		float boost = max(0.,flood*(bed.g-bed.r));
		if (site==1 && water>.015) {
			float foam = whitewater(p,bed.r>bed.g?wash_l:wash_r);
			scene=mix(scene,vec3(.89,1.,.995),foam*smoothstep(0.,.25,water));
		}
		float wave = sin(p.x*.11+p.y*.18+sin(p.y*.27+p.x*.23+seconds*2.)-seconds*(2.6+boost*4.));
		scene += water*smoothstep(.76,1.,wave)*vec3(.085,.105,.115)+boost*vec3(.0,.22,.25);
	}
	// Wakes are an in-plane light on exposed timber. The hatch, bollards,
	// buildings and open sea never receive the foam pass.
	if (site==2) {
		float phase = mod(seconds,6.);
		vec2 side_room = min(p-deck_rect.xy,deck_rect.zw-p);
		float within = smoothstep(0.,24.,side_room.x)*smoothstep(0.,28.,side_room.y);
		float planks = (1.-smoothstep(.03,.57,texture(track_bed,UV).r))*within;
		float along = wave_dir>0. ? p.x-deck_rect.x : deck_rect.z-p.x;
		float front = (phase-3.65)/2.26*(deck_rect.z-deck_rect.x);
		float surge = sin(p.y*.094+seconds*4.)*6.+sin(p.y*.26+seconds*5.)*2.;
		float dist = front-along+surge;
		float foam = (1.-smoothstep(1.,9.,abs(dist)))*.66+(1.-smoothstep(1.,6.,abs(dist-19.)))*.26;
		float trail = smoothstep(-15.,4.,dist)*(1.-smoothstep(3.,115.,dist));
		float flash = smoothstep(.02,.96,sin(p.x*.3+seconds*4.+sin(p.y*.48+seconds*3.)));
		vec3 hue = hooked ? vec3(.54,1.,.90) : vec3(.65,.87,1.);
		scene = mix(scene,hue,planks*(foam*(.19+flash*.32)+trail*.135));
	}
	vec2 traffic = texture(wear,UV).rg;
	float worn = max(traffic.x,traffic.y);
	float light = dot(scene,vec3(.24,.62,.14));
	float flecks = sin(p.x*.49+sin(p.y*.82))*sin(.58*p.y+p.x*.18);
	float grain = (light-.46)*.43+flecks*.063;
	bool grove = site==0 || site==5;
	vec3 grit = grove ? vec3(.75,.57,.30) : mix(scene,vec3(light*1.38,light*1.14,light*.89),.6);
	float wear_amount = smoothstep(.15,.96,worn+grain*worn);
	scene = mix(scene,grit*(light+.53+grain*.35),wear_amount*(grove?.64:.32));
	scene *= 1.-smoothstep(.0,.83,worn)*.088;
	// Only the continuation below the shoulder is remapped. Roll the same
	// native side material under the paddles along the actual return contour.
	float corner = smoothstep(shoulder-31.,shoulder+58.,p.y);
	float wall = corner*(1.-smoothstep(15.,84.,gap))*(1.-outlet*smoothstep(shoulder+35.,980.,p.y));
	float u = (.047 + gap/720.);
	float v = mix(max(shoulder/1016.,lower_crop),.99,clamp((arc-shoulder)/(length_px-shoulder),0.,1.));
	vec2 rim_uv = vec2(mix(u,1.-u,side),v);
	vec3 rim = illustration(TEXTURE,rim_uv);
	if (lower_crop>0.) rim=scene;
	// Keep the original foreground texture beyond the rail instead of
	// stretching a column of pixels into the lower corners.
	// The pond deck and hull return over water. Continue the original
	// water from the edge so a second vertical rail cannot survive the turn.
	vec3 outer = scene*.56;
	bool pond = site==5 && panel.y>2.5 && panel.x==1.;
	if ((pond || site==2) && gap<0. && p.y>shoulder-28.) {
		// Fold only the open strip of water. A small phase displacement
		// breaks repetitions without stretching any reflections.
		float a=x*.62+p.y*.24+3.6*sin(p.y*.13+seconds*.45)+sin(x*.4);
		float b=p.y+.16*x+3.*sin(x*.094-p.y*.138+seconds*.58)+.87*sin(p.y*.37);
		float sample_x=(6.+abs(mod(a,24.)-12.))/720.;
		float sample_y=pond?.557+abs(mod(b,94.)-47.)/1016.:.014+abs(mod(b,266.)-133.)/1016.;
		vec3 sample_water=illustration(TEXTURE,vec2(pond?sample_x:mix(sample_x,1.-sample_x,side),sample_y));
		float depth=1.-smoothstep(18.,118.,-gap);
		float glint=dot(sample_water,vec3(.26,.57,.17));
		vec3 hue=pond?vec3(.034,.36,.38):vec3(.047,.213,.354);
		vec3 reflected=hue*(.39+.60*glint+.21*depth)+glint*glint*vec3(.055,.112,.15);
		outer=mix(outer,reflected*(.65+.22*depth),smoothstep(shoulder-28.,shoulder+28.,p.y));
	}
	rim = mix(outer,rim,smoothstep(-34.,-14.,gap));
	scene = mix(scene,rim,wall);
	scene *= 1.-wall*(.18*(1.-smoothstep(-3.,43.,gap))+.27*(1.-smoothstep(-50.,1.,gap)));
	scene *= .87+.13*smoothstep(-20.,30.,p.y-roof);
	scene *= 1.-.55*outlet*smoothstep(shoulder+72.,1016.,p.y);
	float touch = mix(pulse.x,pulse.y,side)*smoothstep(shoulder-12.,shoulder+15.,p.y);
	scene += wall*touch*vec3(.22,.18,.09)*(1.-smoothstep(0.,39.,abs(gap)));
	if (paper_ink) {
		float luma = dot(scene,vec3(.24,.63,.13));
		scene = mix(scene,vec3(1.,.84,.57)*luma,.45);
	}
	COLOR = vec4(scene,1.);
}
