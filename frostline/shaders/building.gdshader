shader_type spatial;
global uniform vec4 sky_hor : source_color; global uniform vec4 sky_top : source_color; global uniform float night;
uniform sampler2D wall : source_color, repeat_enable, filter_linear_mipmap;
varying float seedv;
float h(vec2 q){ return fract(sin(dot(q, vec2(12.9898,78.233)))*43758.5453); }
void vertex(){ seedv = INSTANCE_CUSTOM.x*91.7; }
// UV in metres; COLOR.a<1 = solid (no windows), COLOR.a in (0.9..1) = facade
void fragment(){
	vec3 base = COLOR.rgb;
	if(COLOR.a < 0.5){ ALBEDO = base*texture(wall,UV*0.12).rgb*2.2; ROUGHNESS=0.9; }
	else {
		vec2 cell = UV/vec2(2.4,3.3); vec2 f = fract(cell); vec2 id = floor(cell);
		vec2 fw = fwidth(cell); float lod = clamp(max(fw.x,fw.y)*1.6,0.0,1.0);
		float win = smoothstep(0.10,0.10+fw.x,f.x)*smoothstep(0.90,0.90-fw.x,f.x)*smoothstep(0.22,0.22+fw.y,f.y)*smoothstep(0.92,0.92-fw.y,f.y);
		win = mix(win,0.55,lod);
		float r = h(id+seedv);
		float lit = step(0.52, r)*mix(0.35,1.0,night); lit = mix(lit,0.35,lod);
		float fr = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0);
		vec3 refl = mix(sky_hor.rgb,sky_top.rgb,clamp(UV.y/90.0,0.0,1.0))*(0.30+0.6*fr);
		vec3 wallc = base*texture(wall,UV*0.12).rgb*2.0;
		ALBEDO = mix(wallc, vec3(0.03,0.05,0.08), win);
		vec3 lamp = mix(vec3(1.0,0.72,0.36), vec3(0.6,0.85,1.0), step(0.86,r));
		EMISSION = win*(refl*(1.0-lit*0.7) + lamp*lit*(0.25+1.0*night)*(0.5+0.5*h(id*1.7+seedv)));
		ROUGHNESS = mix(0.85,0.2,win);
	}
}
