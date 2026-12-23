shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// COLOR: r = biome mix A->B, g = macro tint, b = rockiness
uniform sampler2D ga : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D gan : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D ra : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D gb : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rb : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tb : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 gca : source_color; uniform vec3 rca : source_color; uniform vec3 tca : source_color;
uniform vec3 gcb : source_color; uniform vec3 rcb : source_color; uniform vec3 tcb : source_color;
uniform vec3 glow_a : source_color; uniform vec3 glow_b : source_color;
uniform int style_a = 0; uniform int style_b = 0;
uniform bool blend = false;
varying vec2 p; varying float ny;
void vertex(){ p = UV; ny = NORMAL.y; }
float line(float x, float c, float w){ return 1.0 - smoothstep(w*0.6, w, abs(x-c)); }
float h21(vec2 q){ return fract(sin(dot(q, vec2(41.3,289.1)))*43758.5); }
// track decoration: returns colour multiplier in rgb, emission strength in a
vec4 deco(int st, vec2 q, vec3 glow, float rough_noise){
	float ax = abs(q.x);
	if(st==0){ float g = 0.93+0.07*sin(q.x*14.0); return vec4(vec3(g),0.0); }
	if(st==1){ // road
		float dash = step(0.5, fract(q.y/10.0));
		float l = max(line(ax,2.3,0.11)*dash, line(ax,6.7,0.13));
		vec3 c = mix(vec3(1.0), vec3(5.5,5.3,4.8), l*(0.55+0.45*rough_noise));
		c *= 1.0-0.16*(line(ax,1.2,0.6)+line(ax,3.6,0.6)+line(ax,5.4,0.6));
		return vec4(c,0.0); }
	if(st==2){ float r = line(ax,2.2,1.3); return vec4(vec3(1.0-0.22*r),0.0); }
	if(st==3){ float r = sin(q.y*2.1+sin(q.x*0.8)*1.5+q.x*0.5); return vec4(vec3(0.95+0.07*r),0.0); }
	if(st==4){ float g = step(0.04, fract(q.y*1.0)); float e = line(ax,8.0,0.25); return vec4(vec3(0.62+0.38*g)*(0.9+0.2*h21(vec2(floor(q.y),3.0)))+e*0.5,0.0); }
	if(st==5){ // alien veins
		float v = abs(sin(q.x*0.9+sin(q.y*0.2094395*2.0)*1.3)*cos(q.y*0.3141593+q.x*0.35));
		float e = (1.0-smoothstep(0.0,0.07,v))*0.75 + line(ax,7.2,0.12)*1.4; return vec4(vec3(1.0),e); }
	float v = abs(sin(q.x*0.75+sin(q.y*0.4188790)*0.9)*sin(q.y*0.5235988+q.x*0.6)); // lava cracks
	float hot = (1.0-smoothstep(0.0,0.045,v))*0.9; return vec4(vec3(1.0-hot*0.5),hot);
}
void fragment(){
	float onT = 1.0-smoothstep(8.0,9.4,abs(p.x)+COLOR.g*0.6-0.3);
	float rock = clamp(smoothstep(0.80,0.62,ny)+COLOR.b,0.0,1.0);
	vec2 u = p/10.0;
	vec3 g = texture(ga,u*2.0).rgb*gca*2.0; float rn = g.g;
	vec3 r = texture(ra,u).rgb*rca*2.0;
	vec3 t = texture(ta,u*2.0).rgb*tca*2.0;
	vec4 d = deco(style_a,p,glow_a,rn);
	vec3 a = mix(mix(g,r,rock*(1.0-onT)), t*d.rgb, onT);
	vec3 em = glow_a*d.a*onT;
	if(blend){
		vec3 g2 = texture(gb,u*2.0).rgb*gcb*2.0;
		vec3 r2 = texture(rb,u).rgb*rcb*2.0;
		vec3 t2 = texture(tb,u*2.0).rgb*tcb*2.0;
		vec4 d2 = deco(style_b,p,glow_b,g2.g);
		float m = smoothstep(0.25,0.75,COLOR.r+(rn-0.4)*0.5);
		a = mix(a, mix(mix(g2,r2,rock*(1.0-onT)), t2*d2.rgb, onT), m);
		em = mix(em, glow_b*d2.a*onT, m);
	}
	ALBEDO = a*(0.78+0.44*COLOR.g);
	EMISSION = em*2.2;
	NORMAL_MAP = texture(gan,u*2.0).rgb; NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.92; SPECULAR = 0.25;
}
