extends CharacterBody2D

var speed:float;
var direction;
var maxSpeed = 700

signal died

func _physics_process(delta: float) -> void:
	direction = Input.get_axis("left","right")
	speed = lerp(speed,direction*maxSpeed,.1)
	velocity = Vector2(speed,0)
	move_and_slide()

func die():
	queue_free()
	died.emit()
