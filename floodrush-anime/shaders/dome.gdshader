shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OLD_GL
#endif
#ifdef OLD_GL
vec3 dec(vec3 c){ return c*(c*(c*0.305306011+0.682171111)+0.012522878); }
vec4 dec4(vec4 c){ return vec4(dec(c.rgb),c.a); }
vec3 enc(vec3 c){ return max(1.055*pow(max(c,vec3(0.0)),vec3(0.416666667))-0.055,vec3(0.0)); }
#define LN3(c) dec(c)
#define LN4(c) dec4(c)
#define LNG(c,g) mix(dec4(c),c,g)
#else
#define LN3(c) c
#define LN4(c) c
#define LNG(c,g) c
#endif
// Painted skies (elevation stored non-linearly). Clouds drift by advecting the painting; stars, planet, aurora and lightning are layered on top.
uniform sampler2D sa : source_color, filter_linear, repeat_enable; uniform sampler2D sb : source_color, filter_linear, repeat_enable;
uniform float ra = 0.0; uniform float rb = 0.0; uniform float k = 0.0; uniform float e = 1.0;
uniform vec3 tint = vec3(1.0); uniform vec3 fogc = vec3(0.5); uniform float veil = 0.0; uniform float drift = 1.0;
uniform float stars = 0.0; uniform float aurora = 0.0; uniform float planet = 0.0; uniform float disc = 1.0; uniform float flash = 0.0; uniform vec3 fdir = vec3(0.0,0.3,-1.0);
global uniform vec3 sun_dir; global uniform vec4 sun_col : source_color;
varying vec3 dir;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ return n(p)*0.5+n(p*2.1+3.1)*0.27+n(p*4.3+7.7)*0.15+n(p*8.9)*0.08; }
vec3 get(sampler2D s, vec2 u, float o1, float o2, float w){ return LN3(mix(textureLod(s,u+vec2(o1,0.0),0.0).rgb,textureLod(s,u+vec2(o2,0.0),0.0).rgb,w)); }
void vertex(){ dir = VERTEX; }
void fragment(){
	vec3 d = normalize(dir); float y = max(d.y,0.0);
	float az = atan(d.x,-d.z)/TAU; float el = asin(clamp(y,0.0,1.0))/(PI*0.5); float v = 1.0-pow(el,0.588);
	float sd = max(dot(d,sun_dir),0.0);
	float amp = 0.012*drift*(1.0-smoothstep(0.93,0.985,sd))*smoothstep(0.0,0.2,el);
	float c1 = fract(TIME*0.006), c2 = fract(c1+0.5); float w = abs(c1*2.0-1.0);
	vec3 c = get(sa,vec2(az+ra,v),(c1-0.5)*amp*2.0,(c2-0.5)*amp*2.0,w);
	if(k>0.004) c = mix(c,get(sb,vec2(az+rb,v),(c1-0.5)*amp*2.0,(c2-0.5)*amp*2.0,w),k);
	float lum = dot(c,vec3(0.3,0.59,0.11));
	c *= tint*e;
	if(stars>0.01){ vec2 q = d.xz/(y+0.35)*110.0; float s = h(floor(q)); vec2 f=fract(q)-0.5; c += stars*step(0.982,s)*smoothstep(0.32,0.0,length(f))*(0.6+0.4*sin(TIME*3.0+s*900.0))*smoothstep(0.03,0.3,y)*(0.4+s*0.6); }
	if(planet>0.01){
		vec3 pd = normalize(vec3(-0.30,0.36,-0.88)); float a = dot(d,pd); float R=0.965;
		if(a>R){ vec3 rt=normalize(cross(vec3(0,1,0),pd)); vec3 upv=cross(pd,rt); vec2 q=vec2(dot(d,rt),dot(d,upv))/sqrt(1.0-R*R); float z=sqrt(max(0.0,1.0-dot(q,q))); vec3 nn=vec3(q,z);
			float bands = fbm(vec2(q.x*0.8,q.y*9.0+fbm(q*4.0)*1.6)); vec3 pc = mix(vec3(0.42,0.25,0.22),vec3(0.86,0.70,0.55),bands)*(0.8+0.4*fbm(q*vec2(6.0,22.0)));
			c = mix(c, pc*(0.02+0.9*max(0.0,dot(nn,normalize(vec3(0.75,0.35,0.45)))))+c*0.55, planet*smoothstep(0.0,0.10,z)); }
		vec3 md = normalize(vec3(0.42,0.55,-0.72)); float m=dot(d,md); c = mix(c, vec3(0.62,0.62,0.60)*(0.35+0.7*fbm(d.xy*70.0)), planet*smoothstep(0.99805,0.9983,m)); }
	if(aurora>0.01){ vec2 q=d.xz/(y+0.25); float s = fbm(vec2(q.x*1.6+sin(q.y+TIME*0.06),q.y*0.35+TIME*0.03)); float b = pow(1.0-abs(s-0.5)*2.0,9.0);
		c += aurora*b*mix(vec3(0.05,0.62,0.35),vec3(0.3,0.15,0.6),smoothstep(0.25,0.8,y))*0.55*smoothstep(0.05,0.3,y); }
	c += LN4(sun_col).rgb*disc*(smoothstep(0.9990,0.9992,sd)*1.2+smoothstep(0.990,0.9905,sd)*0.10+pow(sd,60.0)*0.30);
	if(flash>0.01){ float s = pow(max(dot(d,normalize(fdir)),0.0),14.0); c += vec3(0.75,0.82,1.0)*flash*(0.12+s*(0.5+lum)); 
		vec2 q = vec2(atan(d.x,-d.z)-atan(fdir.x,-fdir.z),d.y); float path = (n(vec2(q.y*14.0,fdir.x*91.0))-0.5)*0.16+(n(vec2(q.y*60.0,fdir.x*37.0))-0.5)*0.035; float bolt = smoothstep(0.0035,0.0,abs(q.x-path)); c += vec3(1.6,1.7,2.0)*bolt*step(0.6,flash)*smoothstep(0.42,0.36,q.y); }
	c = mix(c,fogc,clamp(veil+(1.0-veil)*exp(-y*26.0)*0.55,0.0,1.0));
	c += (h(FRAGCOORD.xy)-0.5)/200.0;
	ALBEDO = max(c,vec3(0.0));

#ifdef OLD_GL
	ALBEDO = enc(ALBEDO);
#endif
}
