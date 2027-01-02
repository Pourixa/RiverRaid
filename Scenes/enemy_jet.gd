extends Area2D

var boatSpeed := 800
var maxPos: Vector2
var target
const SCORE = 800


func _ready() -> void:
	$Sprite2D.flip_h = target.x > position.x


func _physics_process(delta: float) -> void:
	position.x = move_toward(position.x, target.x, boatSpeed * delta)


func die():
	queue_free()
