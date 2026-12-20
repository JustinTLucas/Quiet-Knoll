extends Node

signal died
const STATUS := ["Fine", "Caution", "Injured", "Critical", "Dead"]
const COLORS := ["87d4a8","dfc470","e98e52","ef6056","9a9087"]
var hp := 100
var stage: int:
	get: return 4 if hp==0 else floori((100-hp)/25.0)
var impact := 0.0
var recoil := Vector3.ZERO
var injury := 0.0
var collapse := 0.0
var stains := 0.0
var actor: CharacterBody3D

func _ready() -> void:
	actor=get_parent()

# The source is a world position; hits without a position come from the front.
func damage(amount:int,source:=Vector3.INF) -> void:
	if hp==0 or amount<=0 or get_tree().paused or not actor.is_physics_processing(): return
	hp=maxi(0,hp-amount)
	stains=minf(1.0,stains+amount*.013)
	var direction := Vector3.BACK
	if source.is_finite():
		direction=actor.model.to_local(source)
		direction.y=0
		if direction.is_zero_approx(): direction=Vector3.BACK
	direction=direction.normalized()
	recoil=Vector3(-direction.z,.35*direction.x,direction.x)
	impact=1.0
	if hp==0: died.emit()

func heal(amount:int) -> bool:
	if hp==0 or hp>=100 or amount<=0: return false
	hp=mini(100,hp+amount)
	return true

func _physics_process(delta:float) -> void:
	impact=move_toward(impact,0.0,delta*2.2)
	injury=move_toward(injury,[0.0,.19,.55,1.0,1.0][stage],delta*2.5)
	if hp==0: collapse=minf(1.0,collapse+delta*.68)
