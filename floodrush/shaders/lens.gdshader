shader_type canvas_item;
render_mode unshaded;
// The camera's lens, top graphics level only: motion blur that grows towards the edges with speed, a little sharpening, a soft vignette.
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform float rush = 0.0; uniform vec2 eye = vec2(0.5,0.36); uniform float edge = 0.22;
void fragment(){
	vec2 u = SCREEN_UV; vec2 d = u-eye; float r = length(d*vec2(0.8,1.0)); float k = rush*smoothstep(0.24,0.80,r)*0.085;
	vec3 c = texture(scr,u).rgb;
	if(k>0.0015){ float j = fract(sin(dot(FRAGCOORD.xy,vec2(12.98,78.23)))*43758.5)*0.8; for(int i=1;i<7;i++) c += texture(scr,u-d*k*(float(i)-j)/6.0).rgb; c /= 7.0; }
	else { vec2 p = SCREEN_PIXEL_SIZE; vec3 b = texture(scr,u+vec2(p.x,0.0)).rgb+texture(scr,u-vec2(p.x,0.0)).rgb+texture(scr,u+vec2(0.0,p.y)).rgb+texture(scr,u-vec2(0.0,p.y)).rgb; c = max(c+(c-b*0.25)*0.35,vec3(0.0)); }
	c *= 1.0-edge*smoothstep(0.45,1.0,length((u-0.5)*vec2(1.0,1.15))*1.25);
	COLOR = vec4(c,1.0);
}
