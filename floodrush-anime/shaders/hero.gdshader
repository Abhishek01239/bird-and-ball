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
// Riders, tubes and cars. kind: 0 cloth, 1 lacquer, 2 mirrored lens, 3 wet eye, 4 vinyl, 5 car paint, 6 window, 7 dark trim, 8 chrome, 9 lamp, 10 skin or fur. COLOR.a = open sky.
uniform int kind = 0; uniform float dim = 1.0;
void fragment(){
	vec3 c = pow(max(COLOR.rgb,vec3(0.0)),vec3(kind==10||kind==0?1.0:0.88)); vec3 n = NORMAL; vec3 sv = normalize((VIEW_MATRIX*vec4(sun_dir,0.0)).xyz); vec3 H = normalize(sv+VIEW); float nh = dot(n,H); float hi = 0.0; float rim = 0.55; float f = 1.0-clamp(dot(n,VIEW),0.0,1.0);
	c *= mix(vec3(0.70,0.66,0.80),vec3(1.0),band(0.52,COLOR.a,0.10)); // painted folds and creases
	vec3 up = normalize((VIEW_MATRIX*vec4(-0.25,0.9,0.35,0.0)).xyz);
	if(kind==1||kind==8){ hi = band(0.965,nh,0.006); if(kind==8) c = mix(c,vec3(0.85,0.92,1.0),band(0.1,dot(n,up),0.05)*0.5); }
	else if(kind==2){ c = mix(c*0.45,c*1.25+0.05,band(0.0,n.y+n.x*0.35,0.04)); hi = band(0.55,n.y-n.x*0.4,0.03)*(1.0-band(0.68,n.y-n.x*0.4,0.03)); rim = 0.3; }
	else if(kind==3){ hi = band(0.975,nh,0.01); rim = 0.2; }
	else if(kind==4){ c = mix(c,c*1.18+0.02,band(0.35,dot(n,up),0.04)); hi = band(0.968,dot(n,normalize(up+VIEW*0.8)),0.004); rim = 0.45; }
	else if(kind==5){ hi = band(0.93,dot(n,up),0.02)*0.45; rim = 0.4; }
	else if(kind==6){ vec3 wr = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.0)).xyz; c = mix(vec3(0.04,0.10,0.20),LN4(sky_hor).rgb,band(0.22,wr.y,0.05)*0.55+0.15); }
	ALBEDO = c; float o = COLOR.a*COLOR.a;
	vec3 sh = shade(c,1.0); if(kind==10) sh = mix(sh,c*vec3(0.74,0.44,0.44),0.45);
	EMISSION = (kind==9 ? c*1.2 : vec3(0.0))+dim*(sh+hi*vec3(0.85)*step(0.02,sun_e)+(LN4(sky_hor).rgb*0.30+LN4(sun_col).rgb*sun_e*0.55)*rimlight(n,VIEW,kind==4?0.24:0.40)*rim*o*band(-0.1,dot(n,sv)+0.25,0.1));

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
