shader_type spatial;
render_mode diffuse_burley, specular_disabled, shadows_disabled;
// Churning mass of snow or dust: displaced puffs, ragged at the rim. COLOR.r = phase, g = shade, b = density
global uniform vec3 amb_col;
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
	if(smoothstep(0.0,0.55,f)*COLOR.b < (1.0-k)*0.72+h(vec3(floor(FRAGCOORD.xy),1.7))*0.08) discard;
	float s = clamp(bump*0.75+k*0.6-0.25,0.0,1.0);
	vec3 c = mix(low.rgb,col.rgb,smoothstep(0.15,0.75,s))*COLOR.g; ALBEDO = c*0.62; ROUGHNESS = 1.0; EMISSION = c*amb_col*0.22;
}
