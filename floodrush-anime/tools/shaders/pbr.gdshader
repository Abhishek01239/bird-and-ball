shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
// Painted surfaces on modelled geometry. UV in metres. tc = grey brushwork (or a coloured picture when full = 1). COLOR = tint x occlusion, a = visible sky.
global uniform float wet;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float grey = 0.0; uniform float tile = 0.5; uniform vec3 tint = vec3(1.0); uniform float full = 0.0; uniform float paint = 1.0; uniform float grime = 1.0; uniform float wetup = 1.0; uniform vec3 vein = vec3(0.0); uniform float lum = 0.0;
varying vec3 wp; varying vec3 wnrm;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wnrm = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 t = LNG(texture(tc,UV*tile),grey).rgb; vec3 v = max(COLOR.rgb,vec3(0.0)); vec3 c;
	if(full>0.5) c = t*tint*v;
	else { float k = smoothstep(0.07,0.42,t.r); c = tint*v*mix(vec3(1.0),mix(vec3(0.52,0.54,0.72),vec3(1.30,1.25,1.12),k),paint); }
	float w = tn2(wp.xz*0.16+wp.y*0.23)*0.65+tn2(vec2((wp.x+wp.z)*1.1,wp.y*0.35))*0.35; c *= mix(vec3(1.0),mix(vec3(0.86,0.88,0.97),vec3(1.08,1.06,1.0),band(0.5,w,0.16)),grime);
	float up = smoothstep(0.7,0.95,wnrm.y)*wet*wetup; c = mix(c,c*0.82+sky_hor.rgb*0.10,up*0.6*band(0.52,tn2(wp.xz*0.5),0.03));
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*lum;
	if(vein.x+vein.y>0.0){ float x = 1.0-smoothstep(0.02,0.045,abs(tn2(UV*0.42)*0.7+tn2(UV*1.3)*0.3-0.5)); EMISSION += vein*x*smoothstep(0.35,0.62,tn2(UV*0.09+7.0))*smoothstep(90.0,25.0,-VERTEX.z); }
}
