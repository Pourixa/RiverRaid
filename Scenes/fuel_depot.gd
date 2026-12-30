extends Area2D

var fuel
const maxCap = 200
const minAmount = 50
const SCORE = 0


func die():
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	body.fuel += fuel # Replace with function body.
