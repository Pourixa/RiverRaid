extends Area2D

signal destroyed(row: int, col: int)

var row: int
var col: int
var boatSpeed := 100
var maxPos: Vector2


func _physics_process(delta: float) -> void:
	position.x = move_toward(position.x, maxPos.x, delta * boatSpeed)


func die():
	queue_free()
	destroyed.emit(row, col)
