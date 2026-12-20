extends Control

var stage := 0
var ink := Color.WHITE
var clock := 0.0

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	clock+=delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1416"))
	var step := size.y/6.0
	if step<=0: return
	for x in range(0,int(size.x),maxi(1,roundi(step))): draw_line(Vector2(x,0),Vector2(x,size.y),Color(ink,.08))
	for i in 7: draw_line(Vector2(0,i*step),Vector2(size.x,i*step),Color(ink,.09))
	var line := PackedVector2Array()
	var rate := [1.05,1.32,1.61,1.91][stage] as float
	for i in 401:
		var x := i/400.0
		var p := fposmod((x*2.4+clock)*rate,1.0)
		var y := .054*exp(-pow((p-.16)*30,2))-.09*exp(-pow((p-.295)*68,2))+.41*exp(-pow((p-.33)*61,2))-.21*exp(-pow((p-.37)*52,2))+.11*exp(-pow((p-.61)*14,2))
		line.append(Vector2(x*size.x,(.55-y)*size.y))
	draw_polyline(line,Color(ink,.15),size.y*.076,true)
	draw_polyline(line,ink,maxf(1.6,size.y*.026),true)
