shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// What drifts through the air of each place. kind: 0 blossom petal, 1 leaf, 2 maple leaf, 3 snowflake, 4 ember, 5 glowing spore, 6 dust
uniform int kind = 0; uniform vec3 a0 : source_color = vec3(1.0,0.72,0.82); uniform vec3 a1 : source_color = vec3(1.0,0.42,0.60); uniform vec3 b0 : source_color = vec3(1.0,0.72,0.82); uniform vec3 b1 : source_color = vec3(1.0,0.42,0.60); uniform float bright = 1.0;
varying flat float id;
void vertex(){
	id = float(INSTANCE_ID);
	if(kind<3){ float a = TIME*3.1+id*2.3; float b = TIME*2.3+id*1.1; mat3 m = mat3(vec3(cos(a),sin(a),0.0),vec3(-sin(a)*cos(b),cos(a)*cos(b),sin(b)),vec3(sin(a)*sin(b),-cos(a)*sin(b),cos(b))); VERTEX = m*VERTEX; }
	else { float s = length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2]*s,MODEL_MATRIX[3]); VERTEX.y *= VERTEX.x==0.0?1.0:1.5; }
}
void fragment(){
	vec2 p = UV*2.0-1.0; bool odd = fract(id*0.618)>0.5; vec3 c = odd?(FRONT_FACING?b0:b1):(FRONT_FACING?a0:a1); float d = length(vec2(p.x*(1.0+0.25*p.x),p.y));
	if(kind==0&&(d>1.0||(p.x>0.72&&abs(p.y)<0.16))) discard;
	if(kind==1&&(abs(p.y)>0.85*(1.0-p.x*p.x)||abs(p.y)<0.06)) discard;
	if(kind==2){ float a = atan(p.y,p.x); if(length(p)>0.42+0.55*pow(abs(cos(a*2.5)),3.0)) discard; }
	if(kind>2){ d = length(p); if(d>1.0) discard; c = mix(a1,odd?a0:b0,step(d,0.55)); if(kind>3&&kind<6) c *= bright*(0.65+0.35*sin(TIME*5.0+id*3.0)); }
	if(-VERTEX.z<3.5&&fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>smoothstep(1.8,3.5,-VERTEX.z)) discard; // never a big one in front of the player's eyes
	ALBEDO = c;
}
