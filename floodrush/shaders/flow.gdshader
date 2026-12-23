shader_type spatial;
#define Q 2
render_mode cull_back, depth_draw_always, specular_schlick_ggx, diffuse_burley, ambient_light_disabled;
// Flowing water over a photographed bed. One surface covers everything from a two centimetre film on slate to a deep flood.
// COLOR: r depth (0 film .. 1 deep), g current speed / 24 m/s, b foam, a visible sky (0 inside tunnels). UV = metres across, metres along.
// Q 2: screen-space reflections, refraction and contact foam. Q 1: shorter trace. Q 0: captured sky only.
global uniform vec3 sun_dir; global uniform vec3 amb_col; global uniform vec3 fog_col; global uniform float wind;
uniform sampler2D bed_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D bed_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wn : repeat_enable, filter_linear_mipmap; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
uniform sampler2D sa : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D sb : source_color, repeat_enable, filter_linear_mipmap;
uniform float ra = 0.0; uniform float rb = 0.0; uniform float k = 0.0; uniform float e = 1.0; uniform vec3 stint = vec3(1.0);
uniform float tile = 0.25; uniform vec3 bed_tint = vec3(1.0); uniform vec3 deep_col = vec3(0.020,0.045,0.046); uniform vec3 shallow_col = vec3(0.10,0.16,0.14); uniform float gloss = 1.0; uniform float ice = 0.0;
uniform vec3 lamp_col = vec3(0.0);
#if Q > 0
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture, repeat_disable, filter_nearest;
#endif
uniform vec3 lum = vec3(0.0);
varying float vd; varying vec3 wp; varying float wh;
float wave(vec2 p, float t){ return 0.17*sin(p.y*0.55-t*3.1+p.x*0.2)+0.10*sin(p.y*0.9+p.x*0.7-t*4.3)+0.07*sin(p.x*1.1-p.y*0.3+t*2.2); }
void vertex(){
	vd = COLOR.r; wh = 0.0; float a = smoothstep(0.25,0.8,vd)*(1.0-ice);
	if(a>0.0){ float t = TIME; vec2 p = UV; float h = wave(p,t); VERTEX.y += h*a; wh = h*a;
		float hx = wave(p+vec2(0.3,0.0),t)-h, hy = wave(p+vec2(0.0,0.3),t)-h; NORMAL = normalize(NORMAL-(TANGENT*hx+BINORMAL*hy)*a*3.3); }
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
vec3 sky(vec3 d){
	float y = max(d.y,0.0); float az = atan(d.x,-d.z)/TAU; float v = 1.0-pow(asin(clamp(y,0.0,1.0))/(PI*0.5),0.588);
	vec3 c = textureLod(sa,vec2(az+ra,v),1.5).rgb; if(k>0.004) c = mix(c,textureLod(sb,vec2(az+rb,v),1.5).rgb,k);
	c *= 3.0*stint*e; float l = dot(c,vec3(0.3,0.59,0.11)); c *= min(1.0,1.15/max(l,0.001)*0.5+0.5);
	return mix(c,fog_col,exp(-y*14.0)*0.7);
}
#if Q > 0
float zat(vec2 uv, mat4 ip){ float d = textureLod(dep,uv,0.0).r; if(d<0.00012) return -1000.0; vec4 q = ip*vec4(uv*2.0-1.0,d,1.0); return min(q.z/q.w,0.0); }
#endif
void fragment(){
	float dist = -VERTEX.z; float v = COLOR.g*24.0; float dp = COLOR.r;
	// two-phase flow map: patterns travel at the local current speed without stretching
	float T = 0.55; float p0 = fract(TIME/T), p1 = fract(TIME/T+0.5); float w = abs(p0*2.0-1.0);
	vec2 o0 = vec2(0.0,-v*(p0-0.5)*T), o1 = vec2(0.37,-v*(p1-0.5)*T+0.61);
	vec2 sc = mix(vec2(0.42,0.13),vec2(0.17,0.12),smoothstep(0.1,0.6,dp));
	vec3 a0 = texture(wn,(UV+o0)*sc).rgb, a1 = texture(wn,(UV+o1)*sc).rgb; vec2 r1 = mix(a0,a1,w).xy*2.0-1.0;
	vec3 b0 = texture(wn,(UV.yx+o0.yx)*sc.yx*3.7+0.3).rgb, b1 = texture(wn,(UV.yx+o1.yx)*sc.yx*3.7+0.3).rgb; vec2 r2 = mix(b0,b1,w).yx*2.0-1.0;
	float amp = mix(0.055,0.30,smoothstep(0.02,0.7,dp))*(0.55+0.9*min(COLOR.g*1.6,1.0)+COLOR.b*0.8)*(1.0-ice);
	amp *= mix(1.0,0.35,smoothstep(15.0,110.0,dist));
	vec2 rip = (r1*0.75+r2*0.45)*amp;
	// bed seen through the water
	vec2 bu = (UV+rip*dp*1.6)*tile; vec3 bc = texture(bed_c,bu).rgb*bed_tint; vec3 bn = texture(bed_n,bu).rgb;
	float macro = texture(foam_t,UV*0.021).g; bc *= 0.72+0.56*macro;
	float film = 1.0-smoothstep(0.02,0.22,dp); vec2 bq = (bn.xy*2.0-1.0)*film;
	// the film is not even: some slabs stand slightly proud and dull the mirror
	float puddle = smoothstep(0.30,0.62,macro+(texture(foam_t,UV*0.083+0.4).g-0.5)*0.5+0.12);
	vec3 N = normalize(NORMAL+TANGENT*rip.x+BINORMAL*rip.y+(TANGENT*bq.x+BINORMAL*bq.y)*mix(0.32,0.07,puddle)*(1.0-0.75*smoothstep(8.0,60.0,dist)));
	vec3 V = VIEW; float nv = max(dot(N,V),0.0);
	float thick = 1.0-exp(-dp*4.2/max(nv,0.25)*0.5);
	vec3 body = mix(bc*mix(0.46,0.62,1.0-puddle)*(1.0-dp*0.3),mix(shallow_col,deep_col,smoothstep(0.2,0.9,dp)),thick);
	float crest = clamp(wh*3.2+0.35+(r1.y+r2.y)*0.25,0.0,1.0)*smoothstep(0.3,0.8,dp); body += shallow_col*crest*crest*(0.22+0.40*pow(1.0-nv,2.0))*(0.4+0.6*COLOR.a); body *= mix(1.0,0.72+0.5*crest,smoothstep(0.3,0.8,dp));
	// foam: advected web, broken up where there is little of it
	float f0 = texture(foam_t,(UV+o0)*vec2(0.46,0.27)).r, f1 = texture(foam_t,(UV+o1)*vec2(0.46,0.27)).r; float web = mix(f0,f1,w); float fb = texture(foam_t,(UV+o0*0.5)*0.11+0.2).g;
	float fo = COLOR.b;
#if Q > 0
	// foam where something stands in the water: look for solids just above the surface around this point
	if(dist<45.0){ vec3 up = (VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz; float c = 0.0; float rd = mix(0.16,0.42,dp)*(0.7+0.6*web);
		for(int i=0;i<4;i++){ float an = float(i)*1.5708+0.6; vec3 q = VERTEX+(VIEW_MATRIX*vec4(cos(an)*rd,0.0,sin(an)*rd,0.0)).xyz+up*0.16; vec4 cl = PROJECTION_MATRIX*vec4(q,1.0); vec2 u = cl.xy/cl.w*0.5+0.5; float dz = zat(u,INV_PROJECTION_MATRIX)-q.z; c += step(0.07,dz)*step(dz,1.6); }
		fo = max(fo,min(max(c-1.0,0.0)*0.45,0.85)*smoothstep(0.05,0.3,dp)*(0.35+0.65*min(COLOR.g*1.6,1.0))*smoothstep(45.0,30.0,dist)*smoothstep(3.0,5.5,dist)); }
#endif
	float cap = smoothstep(0.60,0.98,texture(foam_t,(UV+o0*0.4)*0.053).g*0.75+fb*0.45)*smoothstep(0.35,0.9,dp)*min(COLOR.g*1.1,1.0)*0.62; fo = clamp(max(fo,cap),0.0,1.0);
	float foam = smoothstep(1.0-fo*0.95,1.25-fo*0.75,web*0.75+fb*0.55)*step(0.004,fo); foam *= mix(1.0,0.75,smoothstep(20.0,90.0,dist))*(1.0-ice*0.6);
	// reflection
	vec3 R = reflect(-V,N); vec3 Rw = normalize((INV_VIEW_MATRIX*vec4(R,0.0)).xyz); Rw.y = abs(Rw.y);
	float open = COLOR.a; vec3 refl = mix(lamp_col*0.10+vec3(0.016,0.018,0.018),sky(Rw),smoothstep(0.0,0.9,open));
#if Q > 0
	{
		float st = 0.35+dist*0.035; vec3 P = VERTEX+N*0.02; float hit = 0.0; vec2 hu = vec2(0.0); float dz = 0.0;
		float jit = fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715)))); P += R*st*jit*0.7;
		for(int i=0;i<(Q>1?20:11);i++){
			P += R*st; st *= (Q>1?1.24:1.45); vec4 c = PROJECTION_MATRIX*vec4(P,1.0); if(c.w<=0.0) break; vec2 u = c.xy/c.w*0.5+0.5; if(u.x<0.0||u.x>1.0||u.y<0.0||u.y>1.0) break;
			dz = zat(u,INV_PROJECTION_MATRIX)-P.z; if(dz>0.0){ if(dz<st*2.2+0.6){ vec3 A=P-R*st/1.24, B=P; for(int j=0;j<4;j++){ vec3 M=(A+B)*0.5; vec4 cm=PROJECTION_MATRIX*vec4(M,1.0); vec2 um=cm.xy/cm.w*0.5+0.5; if(zat(um,INV_PROJECTION_MATRIX)>M.z){B=M;u=um;}else A=M; } hit = 1.0; hu = u; } break; }
		}
		if(hit>0.5){ vec2 g = smoothstep(vec2(0.0),vec2(0.10,0.06),hu)*smoothstep(vec2(0.0),vec2(0.10,0.02),1.0-hu); refl = mix(refl,textureLod(scr,hu,1.0+amp*3.0).rgb,g.x*g.y); }
	}
#endif
	float F = mix(0.028,0.11,puddle*(1.0-smoothstep(0.1,0.4,dp)))+0.89*pow(1.0-nv,3.3); F *= gloss*mix(mix(0.62,1.0,puddle),1.0,smoothstep(0.05,0.3,dp)); F = mix(F,F*0.25,foam);
	if(ice>0.5){ float cr = 1.0-smoothstep(0.0,0.10,abs(texture(foam_t,UV*0.045).r-0.55)); body = mix(vec3(0.10,0.24,0.30),vec3(0.55,0.70,0.78),cr*0.6+fb*0.35); }
	vec3 fcol = vec3(0.80,0.85,0.88)*(0.72+0.4*web); vec3 alb = mix(body*(1.0-F),fcol,foam);
	ALBEDO = alb; NORMAL = N; ROUGHNESS = mix(mix(mix(0.30,0.10,puddle),0.17,smoothstep(0.2,0.6,dp)),0.85,foam); SPECULAR = 0.45*(1.0-foam)*smoothstep(0.1,0.6,open); METALLIC = 0.0;
	vec3 amb = amb_col*open*open+vec3(0.075,0.078,0.072)*(1.0-open);
	EMISSION = alb*amb+refl*F*(1.0-foam*0.8);
	EMISSION += lum*(foam*0.9+smoothstep(0.62,0.95,web*0.6+fb*0.55)*0.35)*smoothstep(0.2,0.6,dp);
	ALPHA = 1.0;
}
