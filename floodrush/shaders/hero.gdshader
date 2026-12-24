shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Everything on the rider and tube that is not fur. kind: 0 woven cloth, 1 lacquer, 2 mirrored lens, 3 wet eye or skin, 4 inflated vinyl, 5 car paint, 6 window, 7 dark trim, 8 chrome, 9 lamp. COLOR.a = open sky.
global uniform vec4 sky_hor : source_color; global uniform vec3 amb_col; global uniform vec4 sun_col : source_color; global uniform vec3 sun_dir; global uniform float sun_e; global uniform float wet;
uniform int kind = 0; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform float dim = 1.0;
varying vec3 q;
void vertex(){ q = VERTEX; }
void fragment(){
	vec3 c = COLOR.rgb; c = max(mix(vec3(dot(c,vec3(0.3,0.59,0.11))),c,1.22),vec3(0.0))*0.74; float r = 0.7; float s = 0.4; float rim = 0.22; vec3 n = NORMAL; float g = texture(foam_t,q.xy*2.3+q.z).g;
	if(kind==0){ float w = sin(q.x*1150.0)*sin((q.y+q.z)*1150.0); c *= 0.94+0.07*w+0.14*(g-0.5); r = 0.62+0.1*w; s = 0.38; }
	else if(kind==1){ r = 0.16; s = 0.6; }
	else if(kind==2){ float f = 1.0-clamp(dot(n,VIEW),0.0,1.0); c = mix(c,c.gbr*1.2+0.05,f); METALLIC = 0.85; r = 0.06; s = 0.8; rim = 0.5; }
	else if(kind==3){ r = 0.10; s = 0.8; rim = 0.12; }
	else if(kind==5){ float f = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0); c *= 0.94+0.12*g; r = 0.10+0.06*g; s = 0.75; METALLIC = 0.12+0.35*f; rim = 0.10; }
	else if(kind==6){ float f = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0); r = 0.04; s = 0.95; METALLIC = 0.35+0.5*f; c = mix(c,vec3(0.70,0.80,0.90),0.10+0.6*f); rim = 0.0; }
	else if(kind==7){ r = 0.62; rim = 0.05; }
	else if(kind==8){ METALLIC = 0.95; r = 0.20; rim = 0.05; }
	else if(kind==9){ r = 0.08; s = 0.8; rim = 0.1; }
	else { // vinyl: glossy skin that lets a little sun through
		vec2 d = texture(foam_t,UV*vec2(1.3,0.7)).rg-0.5; n = normalize(n+(TANGENT*d.x+BINORMAL*d.y)*0.05); r = 0.13+0.10*g; s = 0.62; rim = 0.30; BACKLIGHT = c*0.35; }
	NORMAL = n; ALBEDO = c; ROUGHNESS = r; SPECULAR = s; AO = COLOR.a; AO_LIGHT_AFFECT = 0.3;
	float f = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.5); vec3 sv = normalize((VIEW_MATRIX*vec4(sun_dir,0.0)).xyz);
	EMISSION = (kind==9 ? COLOR.rgb*1.6 : vec3(0.0)) + dim*(c*amb_col*0.20*COLOR.a+f*rim*COLOR.a*(sky_hor.rgb*0.6+sun_col.rgb*sun_e*0.30*clamp(1.0-dot(sv,VIEW),0.0,1.0)));
}
