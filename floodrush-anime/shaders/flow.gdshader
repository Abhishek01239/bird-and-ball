shader_type spatial;
#define Q 2
render_mode cull_back, depth_draw_always, specular_disabled, ambient_light_disabled;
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
// Anime water: turquoise shallows into deep blue, bands of light that travel with the current, crisp foam lines, glints and the painted sky on top.
// COLOR: r depth (0 film .. 1 deep), g current speed / 24 m/s, b foam, a visible sky (0 inside tunnels). UV = metres across, metres along.
// Q 2: mirror images and contact foam. Q 1: shorter trace. Q 0: painted sky only.
global uniform vec3 fog_col; global uniform float wind;
uniform float grey = 0.0; uniform sampler2D bed_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wn : repeat_enable, filter_linear_mipmap; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
uniform sampler2D sa : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D sb : source_color, repeat_enable, filter_linear_mipmap;
uniform float ra = 0.0; uniform float rb = 0.0; uniform float k = 0.0; uniform float e = 1.0;
uniform float tile = 0.25; uniform vec3 bed_tint = vec3(1.0); uniform vec3 deep_col = vec3(0.01,0.20,0.45); uniform vec3 shallow_col = vec3(0.10,0.60,0.66); uniform float gloss = 1.0; uniform float ice = 0.0; uniform float full = 0.0; // full: painted depth of thin water
#if Q > 0
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture, repeat_disable, filter_nearest;
#endif
uniform vec3 lum = vec3(0.0);
varying float vd; varying vec3 wp; varying float wh;
global uniform float tide; // the game's own clock: what floats and what is drawn always agree, also after a pause
float wave(vec2 p, float t){ return 0.17*sin(p.y*0.55-t*3.1+p.x*0.2)+0.10*sin(p.y*0.9+p.x*0.7-t*4.3)+0.07*sin(p.x*1.1-p.y*0.3+t*2.2); }
void vertex(){
	vd = COLOR.r; wh = 0.0; float a = smoothstep(0.25,0.8,vd)*(1.0-ice);
	if(a>0.0){ float t = tide; vec2 p = UV; float h = wave(p,t); VERTEX.y += h*a; wh = h*a;
		float hx = wave(p+vec2(0.3,0.0),t)-h, hy = wave(p+vec2(0.0,0.3),t)-h; NORMAL = normalize(NORMAL-(TANGENT*hx+BINORMAL*hy)*a*3.3); }
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
vec3 sky(vec3 d){
	float y = max(d.y,0.0); float az = atan(d.x,-d.z)/TAU; float v = 1.0-pow(asin(clamp(y,0.0,1.0))/(PI*0.5),0.588);
	vec3 c = LN4(textureLod(sa,vec2(az+ra,v),1.0)).rgb; if(k>0.004) c = mix(c,LN4(textureLod(sb,vec2(az+rb,v),1.0)).rgb,k);
	return mix(c*e,fog_col,exp(-y*14.0)*0.6);
}
#if Q > 0
float zat(vec2 uv, mat4 ip){ float d = textureLod(dep,uv,0.0).r; if(d<0.00012) return -1000.0; vec4 q = ip*vec4(uv*2.0-1.0,d,1.0); return min(q.z/q.w,0.0); }
#endif
void fragment(){
	float dist = -VERTEX.z; float v = COLOR.g*24.0; float real = COLOR.r; float dp = max(real,full);
	// two-phase flow: patterns travel at the local current speed without stretching
	float T = 0.55; float p0 = fract(TIME/T), p1 = fract(TIME/T+0.5); float w = abs(p0*2.0-1.0);
	vec2 o0 = vec2(0.0,-v*(p0-0.5)*T), o1 = vec2(0.37,-v*(p1-0.5)*T+0.61);
	vec2 sc = vec2(0.17,0.075);
	vec2 r1 = mix(texture(wn,(UV+o0)*sc).rg,texture(wn,(UV+o1)*sc).rg,w)*2.0-1.0;
	vec2 r2 = mix(texture(wn,(UV.yx+o0.yx)*sc.yx*3.1+0.3).gr,texture(wn,(UV.yx+o1.yx)*sc.yx*3.1+0.3).gr,w)*2.0-1.0;
	float far = smoothstep(18.0,120.0,dist); float amp = (0.10+0.12*min(COLOR.g*1.6,1.0)+COLOR.b*0.10)*(1.0-ice)*mix(1.0,0.35,far); vec2 rip = (r1*0.8+r2*0.35)*amp;
	vec3 N = normalize(NORMAL+TANGENT*rip.x+BINORMAL*rip.y); vec3 V = VIEW; float nv = max(dot(N,V),0.0);
	// bed under thin water
	float open = COLOR.a; vec3 bc = bed_tint*mix(vec3(0.60,0.66,0.80),vec3(1.15),smoothstep(0.07,0.42,LNG(texture(bed_c,(UV+rip*2.0)*tile),grey).r));
	float lay = clamp(dp*1.05+(texture(foam_t,UV*0.031).g-0.5)*0.35+wh*0.5-r1.y*0.08,0.0,1.0);
	vec3 body = mix(shallow_col*1.12+0.02,shallow_col,band(0.22,lay,0.10)); body = mix(body,mix(shallow_col,deep_col,0.55),band(0.46,lay,0.06)); body = mix(body,deep_col,band(0.72,lay,0.08));
	body = mix(mix(bc,body,0.30),body,smoothstep(0.02,0.42,dp));
	// bands of light and shade lying on the surface, drawn out along the current
	float s0 = texture(foam_t,(UV+o0)*vec2(0.30,0.050)).g, s1 = texture(foam_t,(UV+o1)*vec2(0.30,0.050)).g; float st = mix(s0,s1,w)+r1.y*0.10+wh*0.45; float calm = mix(1.0,0.55,far);
	body *= mix(1.0,0.80,(1.0-band(0.40,st,0.025))*calm); body += (shallow_col*0.42+0.03)*band(0.60,st,0.02)*calm*(0.4+0.6*open);
	// foam: moving lace with a hard edge, a pale inner tone, thin caustic lines where it is calm
	float web = mix(texture(foam_t,(UV+o0)*vec2(0.40,0.21)).r,texture(foam_t,(UV+o1)*vec2(0.40,0.21)).r,w); float fb = texture(foam_t,(UV+o0*0.5)*0.11+0.2).g; float fo = COLOR.b;
#if Q > 0
	if(dist<45.0){ vec3 up = (VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz; float c = 0.0; float rd = 0.40*(0.7+0.6*web);
		for(int i=0;i<4;i++){ float an = float(i)*1.5708+0.6; vec3 q = VERTEX+(VIEW_MATRIX*vec4(cos(an)*rd,0.0,sin(an)*rd,0.0)).xyz+up*0.16; vec4 cl = PROJECTION_MATRIX*vec4(q,1.0); vec2 u = cl.xy/cl.w*0.5+0.5; float dz = zat(u,INV_PROJECTION_MATRIX)-q.z; c += step(0.07,dz)*step(dz,1.6); }
		fo = max(fo,min(max(c-1.0,0.0)*0.5,0.95)*smoothstep(45.0,30.0,dist)*smoothstep(3.0,5.5,dist)); }
#endif
	float cap = smoothstep(0.78,1.05,texture(foam_t,(UV+o0*0.4)*0.053).g*0.75+fb*0.45)*min(COLOR.g*1.2,1.0)*0.55; fo = clamp(max(fo,cap),0.0,1.0);
	float fx = web*0.75+fb*0.55; float th0 = 1.14-fo*0.66; float fw = 0.035+0.06*far; float foam = band(th0,fx,fw)*step(0.02,fo); float pale = band(th0-0.13,fx,fw)*step(0.02,fo); float ln = (1.0-smoothstep(0.018,0.045,abs(web-0.52)))*(1.0-foam)*mix(0.30,0.0,far)*open;
	foam *= 1.0-ice*0.6;
	vec3 R = reflect(-V,N); vec3 Rw = normalize((INV_VIEW_MATRIX*vec4(R,0.0)).xyz); Rw.y = abs(Rw.y); vec3 refl = mix(shallow_col*0.25+0.03,sky(Rw),smoothstep(0.0,0.9,open));
#if Q > 0
	{
		float stp = 0.35+dist*0.035; vec3 P = VERTEX+N*0.02; float hit = 0.0; vec2 hu = vec2(0.0); float dz = 0.0;
		float jit = fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); P += R*stp*jit*0.7;
		for(int i=0;i<(Q>1?20:11);i++){
			P += R*stp; stp *= (Q>1?1.24:1.45); vec4 c = PROJECTION_MATRIX*vec4(P,1.0); if(c.w<=0.0) break; vec2 u = c.xy/c.w*0.5+0.5; if(u.x<0.0||u.x>1.0||u.y<0.0||u.y>1.0) break;
			dz = zat(u,INV_PROJECTION_MATRIX)-P.z; if(dz>0.0){ if(dz<stp*2.2+0.6){ vec3 A=P-R*stp/1.24, B=P; for(int j=0;j<4;j++){ vec3 M=(A+B)*0.5; vec4 cm=PROJECTION_MATRIX*vec4(M,1.0); vec2 um=cm.xy/cm.w*0.5+0.5; if(zat(um,INV_PROJECTION_MATRIX)>M.z){B=M;u=um;}else A=M; } hit = 1.0; hu = u; } break; }
		}
		if(hit>0.5){ vec2 g = smoothstep(vec2(0.0),vec2(0.10,0.06),hu)*smoothstep(vec2(0.0),vec2(0.10,0.02),1.0-hu); refl = mix(refl,textureLod(scr,hu,2.0).rgb,g.x*g.y*0.85); }
	}
#endif
	float F = (0.10+0.62*smoothstep(0.42,0.0,nv)+0.10*band(0.60,st,0.02))*gloss*(1.0-foam)*(1.0-pale*0.5);
	if(ice>0.5){ float cr = 1.0-smoothstep(0.0,0.06,abs(texture(foam_t,UV*0.045).r-0.55)); body = mix(shallow_col,vec3(0.86,0.96,1.0),cr*0.7+band(0.55,fb,0.03)*0.3); }
	vec3 c = mix(body,mix(body,vec3(0.72,0.93,0.97),0.65),pale*0.7); c = mix(c,vec3(0.90,0.97,1.0),ln); c = mix(c,vec3(0.97,0.99,1.0),foam);
	// glints: small bright flecks towards the sun
	vec3 sv = normalize((VIEW_MATRIX*vec4(sun_dir,0.0)).xyz); vec2 gp = (UV+mix(o0,o1,step(0.5,p0))*0.9)*vec2(3.2,1.5); vec2 gi = floor(gp); vec2 gf = fract(gp)-0.5; float gr = th(gi); float gl = step(0.955,gr)*smoothstep(0.42,0.12,length(gf*vec2(1.0,2.6)))*(0.5+0.5*sin(TIME*9.0+gr*700.0))*smoothstep(70.0,18.0,dist)*step(0.02,sun_e)*open; gl += band(0.93,dot(reflect(-sv,N),V),0.012)*open*step(0.02,sun_e)*0.8;
	ALBEDO = c*(1.0-F); NORMAL = normalize(NORMAL+vec3(0.0)); EMISSION = shade(c,open)*(1.0-F)+refl*F+vec3(1.0,0.98,0.90)*gl*(1.0-foam)*0.9;
	EMISSION += lum*(foam*0.9+ln*2.0+band(0.60,st,0.02)*0.4)*smoothstep(0.2,0.6,dp); ALPHA = 1.0;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
