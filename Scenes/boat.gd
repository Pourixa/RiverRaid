extends Area2D

signal destroyed(row: int, col: int)

var row: int
var col: int
var boatSpeed := 100
var maxPos: Vector2
var origPos: Vector2
var target
var startMoving = false


func _ready() -> void:
	origPos = position
	target = maxPos


func _physics_process(delta: float) -> void:
	if startMoving:
		position.x = move_toward(position.x, target.x, boatSpeed * delta)
		if is_equal_approx(position.x, target.x) and $changeDirection.is_stopped():
			$changeDirection.start()


func die():
	queue_free()
	destroyed.emit(row, col)


func _on_change_direction_timeout() -> void:
	target = origPos if target == maxPos else maxPos
