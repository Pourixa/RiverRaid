extends CanvasLayer

var heartTexture: Texture = load("res://Sprites/Item 3-1.png.png")


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for i in Global.HP:
		var heart = TextureRect.new()
		heart.texture = heartTexture
		$HBoxContainer.add_child(heart)
	$MarginContainer/Label.text = str(Global.score)


func _updateScore():
	$MarginContainer/Label.text = str(Global.score)
