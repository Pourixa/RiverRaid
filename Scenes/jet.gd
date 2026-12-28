extends CharacterBody2D

var speed: float
var direction
var maxSpeed = 700
var pedalDirection = 0
signal died
signal shot


func _physics_process(delta: float) -> void:
	direction = Input.get_axis("left", "right")
	pedalDirection = Input.get_axis("brake", "thrust")
	speed = lerp(speed, direction * maxSpeed, .1)
	velocity = Vector2(speed, 0)
	move_and_slide()


func die():
	queue_free()
	died.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		shot.emit(global_position)


func refuel():
	pass
