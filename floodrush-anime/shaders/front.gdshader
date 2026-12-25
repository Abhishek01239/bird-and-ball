shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, shadows_disabled;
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
// Churning mass of snow or dust: displaced puffs, ragged at the rim. COLOR.r = phase, g = shade, b = density
uniform vec4 col : source_color = vec4(0.9,0.94,1.0,1.0); uniform vec4 low : source_color = vec4(0.45,0.55,0.70,1.0); uniform float churn = 1.0;
varying float bump; varying vec3 lp;
float h(vec3 p){ p = fract(p*vec3(0.1031,0.1137,0.0973)); p += dot(p,p.yzx+33.33); return fract((p.x+p.y)*p.z); }
float n(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
float puff(vec3 p){ return 1.0-abs(n(p)*2.0-1.0); }
float fb(vec3 p){ return puff(p)*0.6+puff(p*2.1+7.0)*0.3+n(p*4.3)*0.1; }
void vertex(){
	vec3 q = VERTEX*1.5+vec3(COLOR.r*61.0,-TIME*0.8*churn,TIME*0.3*churn+COLOR.r*17.0);
	float a = fb(q); vec3 t = normalize(cross(NORMAL,vec3(0.31,0.9,0.2))); vec3 b = cross(NORMAL,t);
	float ax = fb(q+t*0.22), ay = fb(q+b*0.22); bump = a; lp = VERTEX+vec3(COLOR.r*31.0,0.0,COLOR.r*13.0);
	VERTEX += NORMAL*(a-0.55)*0.62; NORMAL = normalize(NORMAL-t*(ax-a)*2.2-b*(ay-a)*2.2);
}
void fragment(){
	float f = abs(dot(normalize(NORMAL),VIEW)); vec3 p = lp*4.5+vec3(0.0,-TIME*1.3*churn,0.0);
	float d1 = puff(p), d2 = puff(p*2.7+3.0), d3 = n(p*7.0);
	float k = d1*0.5+d2*0.3+d3*0.2;
	if(smoothstep(0.0,0.55,f)*COLOR.b < (1.0-k)*0.72+0.04) discard;
	float s = clamp(bump*0.75+k*0.6-0.25,0.0,1.0);
	vec3 c = mix(LN4(low).rgb,LN4(col).rgb,band(0.45,s,0.05)*0.6+band(0.68,s,0.04)*0.4)*COLOR.g; ALBEDO = c; EMISSION = shade(c,1.0);

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
