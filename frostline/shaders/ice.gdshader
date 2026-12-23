shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Glacier ice and crystal: clear reflective skin, cloudy fractured inside, light bleeding through thin edges.
// Mapped by object position so fractures run continuously across faces.
uniform sampler2D tn : repeat_enable, filter_linear_mipmap; uniform sampler2D tx : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.10,0.30,0.42); uniform vec3 edge : source_color = vec3(0.62,0.80,0.88); uniform float inner = 0.12; uniform float frost = 1.0;
varying vec3 lp; varying vec3 ln;
void vertex(){ lp = VERTEX; ln = NORMAL; }
void fragment(){
	vec3 q = abs(ln); vec2 u = (q.y>max(q.x,q.z)?lp.xz:(q.x>q.z?lp.zy:lp.xy)+lp.yy*vec2(0.35,0.0))*0.17; vec3 a = texture(tn,u).rgb; float s = texture(tx,u*0.7+a.xy*0.12).g; vec3 vd = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz);
	float s2 = texture(tx,u*1.6-vd.xz*0.16+a.yx*0.1).g; float fr = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.5);
	float cr = smoothstep(0.42,0.15,s2)*0.4; float up = (INV_VIEW_MATRIX*vec4(NORMAL,0.0)).y;
	vec3 c = mix(deep*(0.5+s2),edge,clamp(fr*0.8+cr*0.35+s*0.25,0.0,1.0)); float sn = frost*smoothstep(0.35,0.8,up+s*0.5); c = mix(c,vec3(0.80,0.85,0.92),sn);
	ALBEDO = c; ROUGHNESS = mix(0.10+s*0.22,0.8,sn); SPECULAR = 0.7; NORMAL_MAP = vec3(a.xy,1.0); NORMAL_MAP_DEPTH = 0.8; EMISSION = c*inner*(0.4+fr); BACKLIGHT = edge*0.5;
}
