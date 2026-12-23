shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// COLOR: r = biome mix A->B, g = macro tint, b = rockiness, a = water depth / dampness
global uniform float wet; global uniform float night; global uniform float snowfall;
uniform sampler2D ga : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D gan : repeat_enable, filter_linear_mipmap;
uniform sampler2D ra : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D ran : repeat_enable, filter_linear_mipmap;
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D tan_ : repeat_enable, filter_linear_mipmap;
uniform sampler2D gb : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D rb : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tb : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 gca : source_color; uniform vec3 rca : source_color; uniform vec3 tca : source_color;
uniform vec3 gcb : source_color; uniform vec3 rcb : source_color; uniform vec3 tcb : source_color;
uniform vec3 glow_a : source_color; uniform vec3 glow_b : source_color;
uniform int style_a = 0; uniform int style_b = 0; uniform bool blend = false;
varying vec2 p; varying float ny; varying float hy; varying float sx;
void vertex(){ p = UV; ny = NORMAL.y; hy = VERTEX.y; sx = NORMAL.x; }
float line(float x, float c, float w){ return 1.0 - smoothstep(w*0.6, w, abs(x-c)); }
float h21(vec2 q){ return fract(sin(dot(q, vec2(41.3,289.1)))*43758.5); }
float vn(vec2 q){ vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
// track wear and markings: colour multiplier in rgb, emission in a
vec4 deco(int st, vec2 q, float l){
	float ax = abs(q.x);
	if(st==1){ float dash = step(0.5, fract(q.y/10.0)); float m = max(line(ax,2.3,0.09)*dash, line(ax,6.7,0.10))*smoothstep(0.015,0.07,l);
		vec3 c = mix(vec3(1.0-0.13*(line(ax,1.2,0.7)+line(ax,3.6,0.7)+line(ax,5.4,0.7))), vec3(9.0,8.8,8.2), m*0.85); return vec4(c,0.0); }
	if(st==5){ float v = abs(sin(q.x*0.9+sin(q.y*0.418879)*1.3)*cos(q.y*0.3141593+q.x*0.35)); return vec4(vec3(1.0),(1.0-smoothstep(0.0,0.022,v))*smoothstep(0.20,0.03,l)*0.8+line(ax,7.2,0.06)*0.8); }
	if(st==6){ float v = abs(sin(q.x*0.75+sin(q.y*0.4188790)*0.9)*sin(q.y*0.5235988+q.x*0.6)); float hot = (1.0-smoothstep(0.0,0.026,v+l*0.16)); return vec4(vec3(1.0-hot*0.6),hot); }
	float rut = line(ax,2.4,1.5)+line(ax,5.6,0.8)*0.5; return vec4(vec3(1.0-0.14*rut),0.0);
}
void fragment(){
	float mac = vn(p*vec2(0.11,0.1)); float dist = -VERTEX.z; float edge = abs(p.x)+COLOR.g*1.6-0.8+(vn(p*0.8)-0.5)*1.2;
	float onT = 1.0-smoothstep(7.6,9.2,edge);
	if(style_a==1) onT = step(abs(p.x),9.0); if(style_a==4) onT = 1.0-step(8.6,abs(p.x));
	float rock = clamp(smoothstep(0.86,0.66,ny+(mac-0.5)*0.12)+COLOR.b,0.0,1.0)*(1.0-onT);
	vec2 u = p*0.3; float far = smoothstep(18.0,70.0,dist);
	// ground at two scales hides repetition
	vec3 g = texture(ga,u).rgb; vec3 g3 = texture(ga,u.yx*0.223+0.37).rgb; g = mix(g,g3,0.25+0.5*far)*gca*2.0;
	vec3 gn = texture(gan,u).rgb;
	// cliffs are mapped from the side that faces the viewer so strata stay level
	vec2 ru = (abs(sx)>0.35 || style_a==1) ? vec2(p.y,-hy)*0.1 : vec2(p.x+p.y*0.4,-hy-p.y*0.35)*0.1; 
	vec3 r = texture(ra,ru).rgb; vec3 rn = texture(ran,ru).rgb; r = mix(r,texture(ra,ru*0.31).rgb,0.35)*rca*2.0;
	vec2 tu = style_a==4 ? p.yx*vec2(0.25,0.2) : p*0.25; vec3 tr = texture(ta,tu).rgb; vec3 tn = texture(tan_,tu).rgb;
	float tl = dot(tr,vec3(0.33)); vec4 d = deco(style_a,p,tl); vec3 t = mix(tr,texture(ta,tu.yx*0.27+0.2).rgb,style_a==4?0.0:0.35)*tca*2.0*d.rgb;
	float gl = dot(g,vec3(0.33)); rock = smoothstep(0.25,0.75,rock+(dot(r,vec3(0.33))-gl)*0.4);
	vec3 a = mix(mix(g,r,rock),t,onT); vec3 m = mix(mix(gn,rn,rock),tn,onT); vec3 em = glow_a*d.a*onT;
	if(blend){
		vec3 g2 = texture(gb,u).rgb*gcb*2.0; vec3 r2 = texture(rb,ru).rgb*rcb*2.0; vec3 t2r = texture(tb,p*0.25).rgb; vec4 d2 = deco(style_b,p,dot(t2r,vec3(0.33)));
		float on2 = style_b==1 ? step(abs(p.x),9.0) : 1.0-smoothstep(7.6,9.2,edge);
		float k = smoothstep(0.3,0.7,COLOR.r+(mac-0.5)*0.5+(gl-0.3)*0.4);
		a = mix(a,mix(mix(g2,r2,rock),t2r*tcb*2.0*d2.rgb,on2),k); em = mix(em,glow_b*d2.a*on2,k);
	}
	if(style_a==1 || (blend && style_b==1)){ vec2 lq = vec2(abs(p.x)-7.6,mod(p.y,30.0)-15.0)/vec2(6.0,8.0); float cityk = style_a==1 ? (blend&&style_b!=1?1.0-COLOR.r:1.0) : COLOR.r; em += a*vec3(1.0,0.70,0.40)*exp(-dot(lq,lq)*1.6)*night*2.2*cityk; } // street-lamp pools
	a *= 0.80+0.26*COLOR.g+0.20*(mac-0.5);
	float ro = m.b; vec2 q = m.xy*2.0-1.0;
	// damp shore, rain and puddles
	float damp = clamp(max(COLOR.a,wet*0.75),0.0,1.0); float pud = wet*smoothstep(0.55,0.72,vn(p*vec2(0.45,0.16)+3.0)+(0.35-tl)*0.35)*smoothstep(0.985,0.998,ny)*mix(0.7,1.0,onT);
	a *= 1.0-damp*0.45; ro = mix(ro,ro*0.45,damp); ro = mix(ro,0.04,pud); a = mix(a,a*0.55,pud); q *= 1.0-pud*0.96;
	float sn = snowfall*smoothstep(0.55,0.85,ny+(gl-0.3)*0.4+mac*0.3)*(1.0-onT*0.6); a = mix(a,vec3(0.80,0.84,0.90),sn);
	NORMAL_MAP = vec3(q*0.5+0.5,1.0); NORMAL_MAP_DEPTH = mix(1.25,0.5,far);
	ALBEDO = a; EMISSION = em*2.4; ROUGHNESS = clamp(ro,0.04,1.0); SPECULAR = mix(0.35,0.6,pud);
}
