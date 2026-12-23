shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
global uniform vec4 sky_hor : source_color; global uniform vec4 sky_top : source_color; global uniform vec4 sun_col : source_color;
uniform vec3 deep : source_color = vec3(0.01,0.12,0.2); uniform vec3 shallow : source_color = vec3(0.1,0.5,0.55);
uniform float amp = 0.5; uniform float lava = 0.0; uniform float ice = 0.0;
varying vec2 w; varying float hh;
void vertex(){ w = UV; float t = TIME*(1.0-ice)*(1.0-lava*0.7);
	hh = sin(w.x*0.09+t*1.1)*0.5+sin(w.y*0.1047198*2.0+t*1.5+w.x*0.05)*0.35+sin((w.x*0.17+w.y*0.1047198*4.0)-t*1.9)*0.15;
	VERTEX.y += hh*amp; }
float n(vec2 q){ vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); 
	#define H(a) fract(sin(dot(a,vec2(27.1,61.7)))*4375.85)
	return mix(mix(H(i),H(i+vec2(1,0)),f.x),mix(H(i+vec2(0,1)),H(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	float t = TIME*(1.0-ice);
	float a = n(w*0.55+vec2(t*0.7,t*0.4)); float b = n(w*0.9-vec2(t*0.5,-t*0.6)+7.0);
	vec3 nn = normalize(NORMAL + (vec3(a-0.5,0.0,b-0.5))*mix(0.55,0.08,ice));
	if(lava>0.5){ float c = n(w*0.22+vec2(0.0,t*0.12))*0.6+a*0.4; float hot = smoothstep(0.35,0.62,c);
		ALBEDO = mix(vec3(0.05,0.015,0.01),vec3(0.8,0.15,0.0),hot); EMISSION = mix(vec3(0.25,0.02,0.0),vec3(2.6,0.75,0.08),hot*hot); ROUGHNESS=0.8; }
	else {
		float fr = 0.06+0.94*pow(1.0-clamp(dot(nn,VIEW),0.0,1.0),4.0);
		vec3 body = mix(deep,shallow,clamp(hh*0.5+0.35+a*0.2,0.0,1.0));
		float crack = ice*(1.0-smoothstep(0.0,0.03,abs(n(w*0.13)-0.5)))*0.5;
		float foam = (1.0-ice)*smoothstep(0.66,0.86,a*0.55+b*0.35+hh*0.25);
		ALBEDO = mix(body,vec3(0.9),foam*0.8+crack);
		EMISSION = mix(sky_hor.rgb,sky_top.rgb,0.35)*fr*0.65; NORMAL = nn; ROUGHNESS = 0.12+foam*0.5; SPECULAR=0.6; }
}
