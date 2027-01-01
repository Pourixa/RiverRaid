extends Area2D

@export var radius := 2.0
@export var height := 10.0 # total height, including the round ends

const yTransfom = 4.5

@export var speed := 600.0

signal scoreUpdate
signal bulletExplosion(pos)


func _physics_process(delta: float) -> void:
	position.y -= speed * delta
	if position.y < 0:
		queue_free()


func _draw() -> void:
	var half := height / 2 - radius
	draw_circle(Vector2(0, -half + yTransfom), radius, Color.WHITE)
	draw_circle(Vector2(0, half + yTransfom), radius, Color.WHITE)
	draw_rect(Rect2(-radius, -half + yTransfom, radius * 2, half * 2), Color.WHITE)


func _on_area_entered(area: Area2D) -> void:
	area.die()
	Global.score += area.SCORE
	scoreUpdate.emit()
	bulletExplosion.emit(position)
	queue_free()
