extends StaticBody2D
@export var width =100;
@export var height = 100;

func _ready() -> void:
	$ColorRect.size = Vector2(width,height)
	$CollisionShape2D.shape.size = Vector2(width,height)
