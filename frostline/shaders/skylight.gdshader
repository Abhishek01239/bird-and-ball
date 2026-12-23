shader_type sky;
// Same captured sky, used only for image-based ambient light and reflections. The lower half stands in for light bounced off the ground.
uniform sampler2D sa : source_color, filter_linear, repeat_enable; uniform sampler2D sb : source_color, filter_linear, repeat_enable;
uniform float ra = 0.0; uniform float rb = 0.0; uniform float k = 0.0; uniform float e = 1.0; uniform vec3 tint = vec3(1.0); uniform vec3 ground = vec3(0.2);
void sky(){
	vec3 d = EYEDIR; float y = max(d.y,0.0); float az = atan(d.x,-d.z)/TAU; float v = 1.0-pow(asin(clamp(y,0.0,1.0))/(PI*0.5),0.588);
	vec3 c = textureLod(sa,vec2(az+ra,v),0.0).rgb*3.0; if(k>0.004) c = mix(c,textureLod(sb,vec2(az+rb,v),0.0).rgb*3.0,k);
	COLOR = mix(c*tint*e,ground,smoothstep(0.02,-0.12,d.y));
}
