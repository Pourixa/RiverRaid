extends CharacterBody2D

var speed: float
var direction
const maxSpeed = 700
var pedalDirection = 0
signal died
signal shot
var fuel = 7500
const fuelCost = 70 # per 1000 pixel


func _physics_process(delta: float) -> void:
	direction = Input.get_axis("left", "right")
	pedalDirection = Input.get_axis("brake", "thrust")
	if (fuel <= 0):
		die()
	fuel -= (fuelCost * abs(speed)) / 1000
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
