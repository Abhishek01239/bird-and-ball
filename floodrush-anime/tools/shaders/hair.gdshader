shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
// Anime hair: flat locks, darker in the depth, one soft-edged band of light that follows the head, and swing that grows towards the tips (UV.x = metres from the root).
uniform vec3 bend = vec3(0.0); uniform float stir = 1.0;
varying vec3 q;
vec3 swinging(vec3 v, float l){ // never into the head
	float w = l*l*5.5*mix(0.16,1.0,smoothstep(-0.10,0.06,v.z)); vec3 p = v+bend*w+vec3(sin(TIME*7.0+v.y*16.0+v.x*9.0),sin(TIME*5.7+v.x*13.0)*0.5,cos(TIME*6.3+v.y*14.0))*w*0.045*stir;
	vec3 d = (p-vec3(0.0,0.172,0.0))/vec3(0.162,0.177,0.170); float r = length(d); return r<1.0 ? mix(p,vec3(0.0,0.172,0.0)+(p-vec3(0.0,0.172,0.0))/max(r,0.2)*(1.0+0.12*(1.0-r)),smoothstep(0.0,0.06,l)) : p; }
void vertex(){ q = VERTEX; VERTEX = swinging(VERTEX,UV.x); }
void fragment(){
	vec3 c = COLOR.rgb; c *= mix(vec3(0.62,0.60,0.80),vec3(1.0),band(0.45,COLOR.a,0.10));
	vec3 nh = normalize(q-vec3(0.0,0.172,0.0)); float z = abs(fract(atan(nh.x,-nh.z)*5.1)-0.5)*0.10; float ring = band(0.66+z,nh.y,0.012)*(1.0-band(0.80-z*0.8,nh.y,0.012))*step(length((q-vec3(0.0,0.172,0.0)).xz),0.26);
	c = mix(c,c*1.40+vec3(0.05,0.07,0.10),ring*0.8*smoothstep(0.75,0.95,dot(normalize(NORMAL),normalize((VIEW_MATRIX*vec4((MODEL_MATRIX*vec4(nh,0.0)).xyz,0.0)).xyz)))); ALBEDO = c; EMISSION = shade(c,1.0)+(sky_hor.rgb*0.25+sun_col.rgb*sun_e*0.55)*rimlight(NORMAL,VIEW,0.26)*0.30;
}
