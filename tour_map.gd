extends Control

var here := Vector3.ZERO
var ink := Color("3c4138")
var pen := Color("a2392b")
var paper := Color("ddcca6")

func _point(x:float,z:float) -> Vector2:
	return Vector2(100+x,244+z)

func _text(p:Vector2,word:String,sz:float,color:Color) -> void:
	var f := ThemeDB.fallback_font
	var weight := sz/40.0
	draw_set_transform(p,0,Vector2.ONE*weight)
	draw_string(f,Vector2(-f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x*.5,0),word,HORIZONTAL_ALIGNMENT_LEFT,-1,40,color)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var scale_factor := minf(size.x/200,size.y/320)
	var origin := (size-Vector2(200,320)*scale_factor)*.5
	# Render the map in a fixed design space, preserving north and the road scale.
	draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	draw_rect(Rect2(0,0,200,320),paper)
	draw_rect(Rect2(4,4,192,312),ink,false,.65)
	for line in [[-88,-36,88,-36],[-78,5,78,5],[-18,-148,-18,8],[18,-148,18,8],[-81,-107,81,-107],[-81,-148,81,-148],[0,-206,0,-148],[0,5,0,48],[-52,-59,52,-59]]:
		var a := _point(line[0],line[1])
		var b := _point(line[2],line[3])
		draw_line(a,b,ink,6)
		draw_line(a,b,Color("f7ead1"),4.9)
	for p in [Vector2(-81,-148),Vector2(81,-148),Vector2(-81,-107),Vector2(81,-107),Vector2(0,49),Vector2(83,-36),Vector2(-83,-36)]:
		var center := _point(p.x,p.y)
		draw_line(center-Vector2(3,3),center+Vector2(3,3),pen,1.5)
		draw_line(center-Vector2(3,-3),center+Vector2(3,-3),pen,1.5)
	var places := [[-40,-50,"DINER"],[0,-50,"LAUNDRY"],[38,-50,"STORAGE"],[-40,-21,"FUEL"],[0,-19,"MOTEL"],[37,-21,"GARAGE"],[66,-21,"YARD"],[-39,-97,"BAKERY"],[0,-98,"RX / VIDEO"],[32,-98,"GROCERY"],[58,-98,"HARDWARE"],[-38,-127,"FLATS"],[0,-127,"SQUARE"],[38,-127,"SHERIFF"],[-38,-168,"CHAPEL"],[-13,-168,"GRAVES"],[38,-168,"SCHOOL"],[13,-207,"PUMPS"]]
	for place in places:
		draw_rect(Rect2(_point(place[0],place[1])-Vector2(12,5),Vector2(24,10)),Color("aa9678"))
	var loc := _point(here.x,here.z)
	draw_circle(loc,3.4,pen)
	draw_circle(loc,1.1,paper)
	draw_arc(loc,5,0,TAU,24,pen,.6)
	_text(origin+Vector2(100,18)*scale_factor,"QUIET KNOLL   •   VISITOR GUIDE",7*scale_factor,ink)
	_text(origin+Vector2(177,32)*scale_factor,"N ↑",6*scale_factor,ink)
	for place in places: _text(origin+(_point(place[0],place[1])+Vector2(0,1.4))*scale_factor,place[2],4.1*scale_factor,ink)
	_text(origin+Vector2(53,209.5)*scale_factor,"LAKE ROAD",4.1*scale_factor,ink)
	_text(origin+Vector2(123,271)*scale_factor,"COUNTY RD",4.7*scale_factor,ink)
	_text(origin+Vector2(51,138.5)*scale_factor,"MAIN ST",4.1*scale_factor,ink)
	_text(origin+Vector2(51,97.5)*scale_factor,"ASH ST",4.1*scale_factor,ink)
	_text(origin+Vector2(74,37)*scale_factor,"WATER TOWER",4.6*scale_factor,ink)
	_text(origin+Vector2(123,54)*scale_factor,"OLD MILL RD",4.2*scale_factor,ink)
	_text(origin+Vector2(100,310)*scale_factor,"●  YOU ARE HERE       ×  BLOCKED",4.9*scale_factor,pen)
