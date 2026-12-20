extends StaticBody3D

# Reusable breakaway practice stand. Real opponents implement the same contact method.
var remaining:=60
var recovering:=false
var motion:Tween
var reset_time:=0.0
var neutral:=Vector3.ZERO

func receive_melee(damage:int,force:float,stomp:bool,source:Vector3) -> bool:
	if recovering: return false
	if motion and motion.is_valid(): motion.kill()
	motion=create_tween()
	var stand:Node3D=$Stand
	if stomp:
		recovering=true
		set_meta(&"dead",true)
		reset_time=2.25
		remove_from_group(&"enemies")
		motion.tween_property(stand,"position:y",.18,.065)
		motion.tween_property(stand,"position:y",.0,.13)
		return true
	remaining-=damage
	var away:Vector3=(global_position-source).normalized()
	var local:=global_basis.inverse()*away
	var axis:=Vector3(local.z,0,-local.x).normalized()
	if remaining<=0 or force>=60:
		set_meta("down",true)
		set_meta("aim_height",.25)
		reset_time=5.0
		motion.tween_property(stand,"quaternion",Quaternion(axis,1.41),.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		motion.tween_property(stand,"quaternion",Quaternion(axis,clampf(force*.009,.11,.5)),.085)
		motion.tween_property(stand,"quaternion",Quaternion.IDENTITY,.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true

func _physics_process(delta:float) -> void:
	if reset_time<=0: return
	reset_time-=delta
	if reset_time>0: return
	remaining=60
	recovering=false
	set_meta(&"dead",false)
	set_meta("down",false)
	set_meta("aim_height",1.23)
	if not is_in_group(&"enemies"): add_to_group(&"enemies")
	motion=create_tween()
	motion.tween_property($Stand,"quaternion",Quaternion.IDENTITY,.4)
