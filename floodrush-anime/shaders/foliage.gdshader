shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled, ambient_light_disabled;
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
// Painted leaf clusters. Normals point out of the crown, so a tree is shaded as soft clumps in three tones. COLOR.rgb = tint x depth in the crown, a = sway.
global uniform float wind; global uniform float snowfall; global uniform vec4 pusher;
uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D tn : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float gray = 0.0; uniform float flat_col = 0.0;
uniform vec3 top_col : source_color = vec3(0.9,0.93,0.97); uniform float top_amt = 0.0;
uniform float sway = 0.35; uniform float flutter = 0.05; uniform float back = 0.45; uniform float cut = 0.42;
uniform vec3 glow_col : source_color = vec3(0.0); uniform float glow = 0.0;
varying float k0; varying vec3 gn;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz; float w = COLOR.a; k0 = fract(o.x*0.37+o.z*0.71);
	float g = 0.55+0.45*sin(TIME*0.55+o.x*0.035-o.z*0.03); float a = (sin(TIME*1.25+k0*6.3+o.x*0.1)*0.6+0.5)*g;
	VERTEX.x += a*w*w*sway*wind; VERTEX.z += sin(TIME*0.95+k0*9.0)*g*w*w*sway*0.45*wind;
	VERTEX += vec3(sin(TIME*4.1+VERTEX.y*2.3+VERTEX.x*1.7),sin(TIME*3.3+VERTEX.z*2.1)*0.6,cos(TIME*3.7+VERTEX.x*2.0))*flutter*w*(0.3+g)*wind;
	vec3 d = VERTEX-pusher.xyz; float r = length(d.xz); float p = smoothstep(pusher.w,pusher.w*0.25,r)*smoothstep(pusher.w*1.4,0.0,abs(d.y)); VERTEX.xz += normalize(d.xz+0.001)*p*w*2.6; VERTEX.y -= p*w*1.1;
	if(flat_col<0.5) NORMAL = normalize(vec3(VERTEX.x-o.x,1.2,VERTEX.z-o.z)*vec3(0.5,1.0,0.5)+NORMAL*0.35);
	gn = NORMAL;
}
void fragment(){
	vec4 t = LN4(texture(tc,UV)); vec2 ts = vec2(textureSize(tc,0)); vec2 dx=dFdx(UV)*ts, dy=dFdy(UV)*ts; float mip = max(0.0,0.5*log2(max(dot(dx,dx),dot(dy,dy))));
	if(t.a*(1.0+mip*0.16)<cut) discard;
	float l = dot(t.rgb,vec3(0.3,0.59,0.11)); vec3 c = flat_col>0.5 ? LN3(tint)*COLOR.rgb*mix(0.80,1.18,band(0.30,l,0.08)) : mix(t.rgb,vec3(l),gray)*LN3(tint)*gain*COLOR.rgb*1.5;
	float cover = max(top_amt,snowfall*0.8); if(cover>0.01){ float s = band(0.62,gn.y*0.62+l*0.7+k0*0.12-(1.0-cover)*0.8,0.03); c = mix(c,top_amt>0.0?LN3(top_col):vec3(0.88,0.92,1.0),s); }
	ALBEDO = c; NORMAL = normalize((VIEW_MATRIX*vec4(gn,0.0)).xyz); EMISSION = shade(c,1.0)+LN3(glow_col)*glow*l*COLOR.g;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
void light(){ // the light side, a middle tone and leaves lit from behind
	float l = dot(NORMAL,LIGHT)*0.5+0.5; float s = LIGHT_IS_DIRECTIONAL ? smoothstep(0.25,0.7,ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR/PI*s*(smoothstep(0.44,0.52,l)*0.55+smoothstep(0.66,0.74,l)*0.55+back*0.35*pow(max(dot(-VIEW,LIGHT),0.0),3.0));
}
