shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#define OWN_LIGHT
#include "res://shaders/toon.gdshaderinc"
// Distant ranges painted in a few flat tones that pale with distance.
global uniform vec4 haze : source_color;
uniform sampler2D tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_col : source_color = vec3(0.5); uniform vec3 top_col : source_color = vec3(0.9); uniform vec3 low_col : source_color = vec3(0.3);
uniform float snow_h = 120.0; uniform float veg = 0.0; uniform float dens = 0.0011; uniform float vis = 1.0;
varying float hh; varying float dist; varying vec3 rad;
void vertex(){ hh = VERTEX.y; rad = normalize(vec3(VERTEX.x,0.0,VERTEX.z)); dist = length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); }
void fragment(){
	vec3 m = texture(tn,UV,1.0).rgb; vec2 q = m.xy*2.0-1.0; float up = sqrt(max(0.02,1.0-dot(q,q))); vec3 r = normalize(rad); vec3 side = vec3(-r.z,0.0,r.x); vec3 nw = normalize(side*q.x+r*q.y+vec3(0.0,up,0.0));
	vec3 c = mix(rock_col,low_col,veg*band(0.74,up,0.05)); float s = band(0.5,(hh-snow_h)/90.0+(up-0.62)*2.4,0.06); c = mix(c,top_col,s*step(snow_h,900.0));
	float l = dot(nw,sun_dir); c = shade(c,1.0)+c*sun_col.rgb*sun_e*(band(0.42,l,0.05)*0.75+band(0.72,l,0.05)*0.25);
	float f = 1.0-exp(-dist*dens*mix(1.6,0.7,clamp(hh/260.0,0.0,1.0))); ALBEDO = mix(c,haze.rgb,clamp(f+(1.0-vis),0.0,1.0));
}
