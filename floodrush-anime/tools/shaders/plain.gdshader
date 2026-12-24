shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
// Flat painted colour: paint, cloth, plastic, metal, glass. COLOR.a = visible sky.
uniform float rough = 0.6; uniform float metal = 0.0; uniform float glow = 0.0; uniform float wear = 0.3; uniform float spec = 0.5; uniform float glassy = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 c = pow(max(COLOR.rgb,vec3(0.0)),vec3(0.82)); vec3 wn = (INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz; vec3 V = (INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz;
	float hi = 0.0;
	if(glassy>0.5){ // window: sky colour in slanted bands
		vec3 R = reflect(-V,wn); float d = fract((wp.x+wp.z)*0.35+wp.y*0.42); float b = step(0.30,d)*step(d,0.52)+step(0.60,d)*step(d,0.66);
		c = mix(vec3(0.05,0.13,0.26)+c*0.35,sky_hor.rgb,(0.22+0.42*clamp(R.y,0.0,1.0))*(0.75+0.6*b)*smoothstep(0.0,0.4,COLOR.a)); }
	else { vec3 H = normalize(sun_dir+V); hi = band(mix(0.985,0.90,rough),dot(wn,H),0.006)*(1.0-smoothstep(0.45,0.62,rough))*step(0.02,sun_e)*COLOR.a; }
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*glow+hi*vec3(0.75,0.75,0.70)*(0.4+metal*0.4);
}
