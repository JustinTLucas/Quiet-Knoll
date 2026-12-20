shader_type spatial;
render_mode specular_disabled;
varying vec3 world;
varying flat vec3 face;
varying flat float kind;
varying flat vec3 pigment;
float hash(vec2 p){vec3 r=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));r+=dot(r,r.yzx+33.33);return fract((r.x+r.y)*r.z);}
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=abs(normalize(mat3(MODEL_MATRIX)*NORMAL));
 kind=round(INSTANCE_CUSTOM.r*10.);
 pigment=COLOR.rgb;
 vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 if(clip.w>.15 && PROJECTION_MATRIX[3][3]==0.){
 vec2 scale=VIEWPORT_SIZE*.5;vec2 p=clip.xy*scale/clip.w;
 clip.xy=mix(p,floor(p+.5),.24)*clip.w/scale;}
 POSITION=clip;
}
void fragment(){
 vec2 q=face.y>.7?world.xz:vec2(face.z>face.x?world.x:world.z,world.y);
 vec2 p=floor(q*24.)/24.;
 float fleck=hash(floor(p*24.));
 float patch=hash(floor(p*2.));
 float wear=0.84+.27*fleck+.09*patch;
 if(kind==1.){
  float seam=abs(sin(p.x*1.75+sin(p.y*1.3)*.6+sin(p.y*4.)*.21+fleck*.21));
  if(seam<.07 && patch<.48)wear*=.46;
  wear*=.85+.27*hash(floor(p*.6))+.14*fleck;
 }else if(kind==2.){
  vec2 tile=fract(p/1.55);
  if(min(tile.x,tile.y)<.035)wear*=.47;
  wear*=.83+.25*hash(floor(p/1.55));
 }else if(kind==3.){
  vec2 brick=p*vec2(1.8,4.6);brick.x+=.5*mod(floor(brick.y),2.);
  wear*=.69+.48*hash(floor(brick));
  if(fract(brick.y)<.12||fract(brick.x)<.06)wear=.51;
  wear*=.65+.35*smoothstep(.0,1.45,world.y);
 }else if(kind==4.){
  wear*=.78+.28*hash(vec2(floor(p.x*5.),0.));
  if(fract(p.x*4.)<.15)wear*=.56;
 }else if(kind==5.){
  wear*=.65+.32*fleck+.14*patch;
  if(patch<.17)wear*=.53;
 }else if(kind==6.){
  EMISSION=pigment*2.8;
 }else if(kind==7.){
  wear*=.68+.3*hash(floor(p*5.));
 }
 if(kind==9.){
  vec2 weave=fract(vec2(q.x+q.y,q.x-q.y)*3.4);
  if(min(weave.x,weave.y)>.074) discard;
 }
 ALBEDO=pigment*wear;ROUGHNESS=.96;
 if(kind==8.){
  float sheen=.5+.5*sin(39.*p.y+2.2*sin(p.x*6.)+sin(TIME*1.2+p.x));
  EMISSION=vec3(.048,.069,.09)*(.44+.56*sheen)*(.5+.5*fleck);
  ROUGHNESS=.23;
 }
}