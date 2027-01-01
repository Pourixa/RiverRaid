extends CharacterBody2D

var speed: float
var direction
const maxSpeed = 700
var pedalDirection = 0
signal died
signal shot
var fuel := 7500.0
const maxCap := 7500.0
const fuelCost = 200 # per 1000 pixel

var turnTexture = load("res://Sprites/bankLeftJet.png")
var straightTexture = load("res://Sprites/straightJet.png")
var thrustTexuture = load("res://Particles/engineThrust.png")
var idleTexuture = load("res://Particles/engineIdle.png")
var brakeTexture = load("res://Particles/engineBrake.png")


func _physics_process(delta: float) -> void:
	direction = Input.get_axis("left", "right")
	if direction < 0:
		$Sprite2D.texture = turnTexture
		$engine.visible = false
		$Sprite2D.flip_h = true
	elif direction > 0:
		$Sprite2D.texture = turnTexture
		$engine.visible = false
		$Sprite2D.flip_h = false
	else:
		$engine.visible = true
		$Sprite2D.texture = straightTexture

	pedalDirection = Input.get_axis("brake", "thrust")
	if (pedalDirection > 0):
		$engine.texture = thrustTexuture
	elif (pedalDirection < 0):
		$engine.texture = brakeTexture
	else:
		$engine.texture = idleTexuture
	if (fuel <= 0):
		die()
	speed = lerp(speed, direction * maxSpeed, .1)
	velocity = Vector2(speed, 0)
	move_and_slide()


func burnFuel(distance: float) -> void:
	fuel = max(fuel - fuelCost * distance / 1000.0, 0.0)


func die():
	Global.HP -= 1
	queue_free()
	died.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		shot.emit(global_position)
