shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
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
// Sheets of fire. UV.x runs along the sheet in metres, UV.y from the root to the tips.
uniform vec4 col : source_color = vec4(1.0,0.38,0.06,1.0); uniform float amt = 1.0; uniform float speed = 2.6; uniform float dens = 1.0; uniform float len = 1.0;
float h(vec2 p){ p = fract(p*vec2(0.1031,0.1137)); p += dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*7.13); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	float v = UV.y; vec2 p = vec2(UV.x*0.75*dens+COLOR.r*17.0, v*len*1.5-TIME*speed);
	float a = n(p)*0.55+n(p*2.3+vec2(3.1,-TIME*speed*0.7))*0.30+n(p*5.1+vec2(7.7,-TIME*speed*1.3))*0.15;
	float sd = COLOR.g*2.0-1.0; float s = (1.0-v)*0.80+(a-0.5)*1.9; s = s-sd*sd*(0.95-0.25*v); s = s*COLOR.a+(COLOR.a-1.0)*0.4;
	float e = smoothstep(0.30,0.36,s)*smoothstep(0.0,0.06,v)*amt;
	float hot = smoothstep(0.86,0.92,s);
	vec3 c = mix(LN4(col).rgb*vec3(0.75,0.35,0.35),LN4(col).rgb*1.35,smoothstep(0.52,0.58,s)); c = mix(c,mix(LN4(col).rgb,vec3(1.0,0.93,0.72),0.62)*1.45,hot);
	ALBEDO = c; ALPHA = clamp(e*0.88,0.0,1.0);

#ifdef OLD_GL
	ALBEDO = enc(ALBEDO);
#endif
}
