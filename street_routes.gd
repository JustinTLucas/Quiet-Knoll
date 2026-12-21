extends RefCounted

# Local outdoor routing for the single playtest creature. Only static fixtures
# in the character's vertical clearance band matter, not curbs or roofs.
const CELL:=.4
const PAD:=.405
const RADIUS:=60
var grid:=AStarGrid2D.new()
var obstacles:Array[Rect2i]=[]
var center:=Vector2i(9999,9999)

func scan(street:Node3D) -> void:
	obstacles.clear()
	for col:CollisionShape3D in street.find_children("*","CollisionShape3D",true,false):
		if col.disabled or not col.get_parent() is StaticBody3D: continue
		var size:=Vector3.ZERO
		if col.shape is BoxShape3D: size=col.shape.size
		elif col.shape is CylinderShape3D: size=Vector3(col.shape.radius*2,col.shape.height,col.shape.radius*2)
		else: continue
		var bounds:=col.global_transform*AABB(-size*.5,size)
		if bounds.end.y<.18 or bounds.position.y>1.84: continue
		var start:=Vector2i(ceili((bounds.position.x-PAD)/CELL),ceili((bounds.position.z-PAD)/CELL))
		var end:=Vector2i(floori((bounds.end.x+PAD)/CELL),floori((bounds.end.z+PAD)/CELL))
		obstacles.append(Rect2i(start,end-start+Vector2i.ONE))
	center=Vector2i(9999,9999)

func _cell(p:Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/CELL),roundi(p.z/CELL))

func _build(at:Vector2i) -> void:
	center=at
	grid.region=Rect2i(center-Vector2i.ONE*RADIUS,Vector2i.ONE*(RADIUS*2+1))
	grid.cell_size=Vector2.ONE*CELL
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for rect in obstacles:
		if grid.region.intersects(rect): grid.fill_solid_region(grid.region.intersection(rect))

func _open(p:Vector2i) -> Vector2i:
	if not grid.is_point_solid(p): return p
	for r in range(1,5):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var q:=p+Vector2i(x,y)
				if grid.region.has_point(q) and not grid.is_point_solid(q): return q
	return p

func path(start:Vector3,goal:Vector3) -> PackedVector3Array:
	var a:=_cell(start)
	var b:=_cell(goal)
	if center.distance_squared_to(a)>400 or not grid.region.has_point(b): _build(a)
	b=b.clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	a=_open(a)
	b=_open(b)
	var route:=PackedVector3Array()
	if grid.is_point_solid(a) or grid.is_point_solid(b): return route
	var cells:=grid.get_id_path(a,b,true)
	for i in cells.size():
		if i>0 and i+1<cells.size() and cells[i]-cells[i-1]==cells[i+1]-cells[i]: continue
		var point:=Vector3(cells[i].x*CELL,0,cells[i].y*CELL)
		if i==0 and Vector2(point.x-start.x,point.z-start.z).length()<.3: continue
		route.append(point)
	return route
