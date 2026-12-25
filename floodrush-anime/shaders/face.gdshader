shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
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
// The one light every surface shares: a lit tone, a coloured shadow tone and a narrow soft edge between them.
global uniform vec3 amb_col; global uniform vec3 sun_dir; global uniform vec4 sun_col : source_color; global uniform float sun_e; global uniform vec4 sky_hor : source_color;
const vec3 INDOOR = vec3(0.20,0.23,0.34);
// shadow tone of a colour; open = share of sky seen (0 inside tunnels)
vec3 shade(vec3 c, float open){ float l = dot(c,vec3(0.3,0.59,0.11)); vec3 a = mix(INDOOR,amb_col,smoothstep(0.0,0.55,open)); float al = dot(a,vec3(0.3,0.59,0.11)); float warm = smoothstep(0.05,0.45,c.r-min(c.b,c.g*0.9)); a = mix(a,al*vec3(1.55,0.98,0.95),warm*0.75); return max(mix(vec3(l),c,1.12),vec3(0.0))*a; }
float band(float a, float x, float w){ return smoothstep(a-w,a+w,x); }
float rimlight(vec3 n, vec3 v, float w){ return smoothstep(1.0-w,1.0-w*0.55,1.0-clamp(dot(n,v),0.0,1.0)); }
float th(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5); }
float tn2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(th(i),th(i+vec2(1,0)),f.x),mix(th(i+vec2(0,1)),th(i+vec2(1,1)),f.x),f.y); }
void light(){
	float l = dot(NORMAL,LIGHT);
	if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR/PI*smoothstep(0.01,0.09,l)*smoothstep(0.30,0.62,ATTENUATION);
	else { float a = ATTENUATION*(0.35+0.65*max(l,0.0)); DIFFUSE_LIGHT += LIGHT_COLOR/PI*(smoothstep(0.03,0.06,a)*0.10+smoothstep(0.14,0.19,a)*0.16+a*0.35); }
}
// The face is drawn, not textured: eyes, brows and mouth are shapes with settings, so expressions can blend. Metres in head space, looking along -z.
uniform vec3 iris : source_color = vec3(0.1,0.5,0.9); uniform vec3 line : source_color = vec3(0.16,0.09,0.13); uniform vec3 brow_col : source_color = vec3(0.12,0.16,0.4);
uniform float open = 1.0; uniform float glad = 0.0; uniform float hurt = 0.0; uniform vec2 look = vec2(0.0); uniform float brow = 0.0; uniform float lift = 0.0; uniform float gape = 0.0; uniform float smile = 0.6; uniform float lash = 0.0;
varying vec3 q;
void vertex(){ q = VERTEX; }
float el(vec2 p, vec2 r){ return (length(p/r)-1.0)*min(r.x,r.y); }
void fragment(){
	vec3 sk = COLOR.rgb; vec3 c = sk; float w = max(fwidth(q.x)+fwidth(q.y),0.0006)*0.6; float front = smoothstep(-0.03,-0.06,q.z);
	#define P(d) (1.0-smoothstep(-w,w,(d)))
	float s = q.x<0.0?-1.0:1.0; vec2 e = vec2(abs(q.x)-0.066,q.y-0.130)*0.84;
	// blush, nose
	c = mix(c,vec3(1.0,0.42,0.40),(0.30+0.25*glad)*smoothstep(1.0,0.35,length((vec2(abs(q.x)-0.098,q.y-0.088))/vec2(0.030,0.017)))*front);
	c = mix(c,sk*vec3(0.78,0.42,0.42),P(el(vec2(q.x-0.002,q.y-0.099),vec2(0.0045,0.0026)))*front*0.8);
	// open eye
	float o = clamp(open,0.0,1.25); float hh = 0.046*max(o,0.02); float narrow = 1.0-0.18*smoothstep(0.0,-0.04,e.y); vec2 ep = vec2(e.x/narrow+e.y*0.06,e.y); float eye = el(ep,vec2(0.0385,hh)); float use = (1.0-smoothstep(0.4,0.6,glad))*(1.0-smoothstep(0.4,0.6,hurt));
	vec3 k = mix(vec3(1.0),vec3(0.70,0.74,0.92),smoothstep(0.012*o,0.030*o,e.y+0.004)); // white, shaded by the lid
	vec2 ip = vec2(q.x-s*0.066-look.x*0.012+s*0.004,q.y-0.128-look.y*0.010)*0.84; vec2 ir = vec2(0.0292,0.0400)*(1.0-0.22*hurt); float id = el(ip,ir);
	vec3 ic = mix(LN3(iris)*1.55+0.06,LN3(iris)*0.30,smoothstep(-0.026,0.018,ip.y)); ic = mix(ic,LN3(iris)*2.1+0.12,P(el(ip-vec2(0.0,-0.018),vec2(0.016,0.011)))*0.75); ic = mix(ic,vec3(0.015,0.015,0.04),P(el(ip-vec2(0.0,0.002),vec2(0.0115,0.0165)))); ic = mix(ic,vec3(0.02,0.02,0.06),P(abs(id+0.0014)-0.0019));
	k = mix(k,ic,P(id)); k = mix(k,vec3(1.0),P(el(ip-vec2(-0.010,0.0145),vec2(0.0085,0.0100)))); k = mix(k,vec3(1.0),P(el(ip-vec2(0.0105,-0.0150),vec2(0.0045,0.0052)))*0.95);
	c = mix(c,k,P(eye)*use*front);
	float lid = max(abs(eye-0.001)-mix(0.0009,0.0054,smoothstep(-0.2*hh,0.75*hh,e.y))-0.0012*smoothstep(0.0,0.03,e.x),-(e.y+0.10*hh)); float wing = max(el(vec2(e.x-0.041,e.y-0.55*hh-(e.x-0.041)*0.5),vec2(0.013+0.006*lash,0.0042)),-e.x+0.030);
	c = mix(c,LN3(line),P(min(lid,mix(1.0,wing,step(0.25,o))))*use*front); c = mix(c,mix(sk*vec3(0.6,0.3,0.32),LN3(line),lash*0.5),P(max(abs(eye-0.0008)-0.0011,max(e.y+0.6*hh,abs(e.x)-0.020)))*use*front);
	// eyes shut in a smile, eyes squeezed shut
	float arc = max(abs(e.y-0.010+16.0*e.x*e.x)-0.0040*(1.0-0.5*abs(e.x)/0.038),abs(e.x)-0.036); c = mix(c,LN3(line),P(arc)*smoothstep(0.4,0.6,glad)*front);
	float vv = max(abs(abs(e.y)-0.62*(e.x+0.024))-0.0036,abs(e.x)-0.027); c = mix(c,LN3(line),P(vv)*smoothstep(0.4,0.6,hurt)*(1.0-smoothstep(0.4,0.6,glad))*front);
	// brows
	float by = e.y-0.063-lift*0.010+e.x*(brow*0.55+0.10)*-1.0+e.x*e.x*5.0; float br = max(abs(by)-0.0040*(1.0-0.55*smoothstep(-0.02,0.036,e.x)),abs(e.x)-0.030); c = mix(c,LN3(brow_col),P(br)*front);
	// mouth
	vec2 m = vec2(q.x,q.y-0.0665); float mw = 0.024+0.008*gape; float cv = m.y-smile*(m.x*m.x*13.0-0.004); float shut = max(abs(cv)-0.0019*(1.0-0.5*abs(m.x)/mw),abs(m.x)-mw);
	float gh = 0.030*gape; float top = cv-0.004; float bowl = max(top,-(m.y+gh*sqrt(max(1.0-pow(m.x/mw,2.0),0.0))+0.002)); bowl = max(bowl,abs(m.x)-mw);
	vec3 mc = mix(vec3(0.45,0.05,0.07),vec3(0.95,0.36,0.36),P(el(m-vec2(0.0,-gh*0.95),vec2(0.015,0.011)))); mc = mix(mc,vec3(1.0),band(-0.0035,cv,0.0006));
	c = mix(c,LN3(line),P(shut)*(1.0-step(0.12,gape))*front); c = mix(c,mc,P(bowl)*step(0.12,gape)*front); c = mix(c,LN3(line),P(abs(bowl)-0.0013)*step(0.12,gape)*front);
	float o2 = COLOR.a; float fringe = band(0.215+0.012*sin(q.x*70.0),q.y,0.004)*front; vec3 b = c*mix(vec3(0.80,0.55,0.58),vec3(1.0),(1.0-fringe*0.75)*mix(0.45,1.0,band(0.36,o2,0.08)));
	ALBEDO = b; EMISSION = mix(shade(b,1.0),b*vec3(0.80,0.52,0.52),0.42)+(LN4(sun_col).rgb*sun_e*0.5)*rimlight(NORMAL,VIEW,0.30)*0.4;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
