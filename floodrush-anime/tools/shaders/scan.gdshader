shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
// Modelled rocks, trunks and cliffs with painted colour. COLOR = baked occlusion x instance tint.
global uniform float wet; global uniform float snowfall;
uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tn : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float gray = 0.0;
uniform vec3 top_col : source_color = vec3(0.9,0.93,0.97); uniform float top_amt = 0.0; uniform vec3 glow_col : source_color = vec3(0.0); uniform float glow = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 t = texture(tc,UV).rgb; vec3 m = texture(tn,UV,1.5).rgb; float l = dot(t,vec3(0.3,0.59,0.11));
	vec3 c = mix(t,vec3(l),gray)*tint*gain*COLOR.rgb*1.7; vec2 q = (m.xy*2.0-1.0)*0.8; vec3 nn = normalize(TANGENT*q.x+BINORMAL*q.y+NORMAL*sqrt(max(0.1,1.0-dot(q,q))));
	vec3 wn = (INV_VIEW_MATRIX*vec4(nn,0.0)).xyz; float cover = max(top_amt,snowfall); EMISSION = vec3(0.0);
	if(cover>0.01){ float k = tn2(wp.xz*1.7+wp.y); float s = band(0.86,wn.y+k*0.40-(1.0-cover)*0.7,0.03); c = mix(c,snowfall>top_amt?vec3(0.90,0.94,1.0):top_col,s); }
	if(glow>0.0){ float v = 1.0-smoothstep(0.015,0.035,abs(tn2(wp.xz*0.42+wp.y*0.35)-0.5)); EMISSION += glow_col*glow*v*smoothstep(0.6,0.0,wn.y)*smoothstep(70.0,20.0,-VERTEX.z); }
	EMISSION += shade(c,1.0); ALBEDO = c; NORMAL = nn;
}
