extends Area2D

var boatSpeed := 100
var maxPos: Vector2
var origPos: Vector2
var target
var startMoving = false
const SCORE = 100


func _ready() -> void:
	origPos = position
	target = maxPos
	$Sprite2D.flip_h = target.x < position.x


func _physics_process(delta: float) -> void:
	if startMoving:
		position.x = move_toward(position.x, target.x, boatSpeed * delta)
		if is_equal_approx(position.x, target.x) and $changeDirection.is_stopped():
			$changeDirection.start()


func die():
	queue_free()


func _on_change_direction_timeout() -> void:
	target = origPos if target == maxPos else maxPos
	$Sprite2D.flip_h = target.x < position.x
