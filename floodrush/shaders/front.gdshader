shader_type spatial;
render_mode diffuse_burley, specular_disabled, shadows_disabled;
// Churning mass of snow or dust: displaced puffs, ragged at the rim. COLOR.r = phase, g = shade, b = density
global uniform vec3 amb_col;
uniform vec4 col : source_color = vec4(0.9,0.94,1.0,1.0); uniform float churn = 1.0; uniform float wrap = 0.45;
varying float bump; varying vec3 lp;
float h(vec3 p){ p = fract(p*vec3(0.1031,0.1137,0.0973)); p += dot(p,p.yzx+33.33); return fract((p.x+p.y)*p.z); }
float n(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fb(vec3 p){ return n(p)*0.6+n(p*2.3)*0.28+n(p*5.1)*0.12; }
void vertex(){
	vec3 q = VERTEX*2.1+vec3(COLOR.r*61.0,-TIME*0.9*churn,TIME*0.35*churn+COLOR.r*17.0);
	float a = fb(q); vec3 t = normalize(cross(NORMAL,vec3(0.31,0.9,0.2))); vec3 b = cross(NORMAL,t);
	float ax = fb(q+t*0.32), ay = fb(q+b*0.32); bump = a; lp = VERTEX;
	VERTEX += NORMAL*(a-0.45)*0.85; NORMAL = normalize(NORMAL-t*(ax-a)*2.6-b*(ay-a)*2.6);
}
void fragment(){
	float f = abs(dot(normalize(NORMAL),VIEW)); float k = n(lp*7.0+vec3(COLOR.r*31.0,-TIME*1.6,0.0));
	if(smoothstep(0.03,0.5,f)*COLOR.b < k*0.62+h(vec3(floor(FRAGCOORD.xy),1.7))*0.10) discard;
	vec3 c = col.rgb*mix(0.42,1.12,smoothstep(0.25,0.7,bump))*COLOR.g; ALBEDO = c; ROUGHNESS = 1.0; EMISSION = c*amb_col*0.34; BACKLIGHT = c*wrap;
}
