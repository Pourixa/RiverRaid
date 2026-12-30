extends Node2D
# Draws, scrolls, spawns and checks collisions

@export var randomSeed = 123

@export_group("Scrolling")
@export var scrollSpeed := 500.0
@export var pedalSpeed := 250.0
var currentSpeed := scrollSpeed

const playerSize = 50
const halfWidth = MapGenerator.HALF_WIDTH
const mapWidth = halfWidth * 2
const mapHeight = 15
const needlePosX = 290.0
var jet: PackedScene = load("res://Scenes/jet.tscn")
var boat: PackedScene = load("res://Scenes/boat.tscn")
var bullet: PackedScene = load("res://Scenes/bullet.tscn")
var fuel: PackedScene = load("res://Scenes/fuel_depot.tscn")

var generator := MapGenerator.new()
var gameMap := []
var player

var terrain_image: Image
var terrain_texture: ImageTexture
var terrainSizeX: float
var terrainSizeY: float
var scrollOffset := 0.0


# ---------- setup ----------
func _ready() -> void:
	terrain_image = Image.create_empty(mapWidth, mapHeight, false, Image.FORMAT_RGBA8)
	terrain_texture = ImageTexture.create_from_image(terrain_image)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var window := get_viewport_rect()
	terrainSizeX = window.size.x / mapWidth
	terrainSizeY = window.size.y / (mapHeight - 1)

	#generator.rng.seed = randomSeed
	if not Global.checkpoint.is_empty():
		generator.restoreSnapshot(Global.checkpoint)
	gameMap = generator.startMap(mapHeight)

	player = jet.instantiate()
	player.position = Vector2(window.size.x / 2, window.size.y - 3.0 * playerSize / 4)
	player.died.connect(_onPlayerDeath)
	player.shot.connect(_onPlayerShot)
	add_child(player)
	drawMap()


# ---------- scrolling ----------
func _process(delta: float) -> void:
	if !is_instance_valid(player):
		return
	var target = (scrollSpeed + pedalSpeed * player.pedalDirection)
	currentSpeed = lerp(currentSpeed, target, 0.1)
	var step = currentSpeed * delta
	player.burnFuel(step)
	$UI/Control/ColorRect2.position.x = lerp(0.0, needlePosX, player.fuel / player.maxCap)
	scrollOffset += step
	if scrollOffset >= terrainSizeY:
		scrollOffset -= terrainSizeY
		expand()
		for x in halfWidth:
			var cell = gameMap[0][x]
			if cell == MapGenerator.BOAT_LEFT or cell == MapGenerator.BOAT_RIGHT:
				spawnBoat(x, cell == MapGenerator.BOAT_RIGHT)
			if cell == MapGenerator.FUEL_DEPOT_LEFT or cell == MapGenerator.FUEL_DEPOT_RIGHT:
				spawnFuelDepot(x, cell == MapGenerator.FUEL_DEPOT_RIGHT)
				gameMap[0][x] = MapGenerator.WATER
		drawMap()
	for b in $Boats.get_children():
		b.position.y += step
		if player.position.y - b.position.y <= terrainSizeY * 4:
			b.startMoving = true
		if b.position.y > get_viewport_rect().size.y + terrainSizeY:
			b.queue_free()
	for f in $Fuels.get_children():
		f.position.y += step
		if f.position.y > get_viewport_rect().size.y + terrainSizeY:
			f.queue_free()
	queue_redraw()


func expand() -> void:
	for i in range(mapHeight - 1, 0, -1):
		gameMap[i] = gameMap[i - 1]
	gameMap[0] = generator.nextLine()


# ---------- drawing and spawning ----------
func drawMap() -> void:
	for y in mapHeight:
		for x in halfWidth:
			var cell = gameMap[y][x]
			var color: Color = Color.BLUE
			if cell == MapGenerator.GRASS:
				color = Color.GREEN
			elif cell == MapGenerator.STREET:
				color = Color.WEB_GRAY
			elif cell == MapGenerator.BRIDGE:
				color = Color.GRAY

			terrain_image.set_pixel(x, y, color)
			terrain_image.set_pixel(mapWidth - 1 - x, y, color)

	terrain_texture.update(terrain_image)
	queue_redraw()


func _draw() -> void:
	var pos := Vector2(0, scrollOffset - terrainSizeY)
	var area := Vector2(get_viewport_rect().size.x, mapHeight * terrainSizeY)
	draw_texture_rect(terrain_texture, Rect2(pos, area), false)


func spawnBoat(col: int, onRight: bool) -> void:
	var boatIns = boat.instantiate()
	var screenCol = mapWidth - 1 - col if onRight else col
	var y = scrollOffset - terrainSizeY / 2
	boatIns.position = Vector2((screenCol + 0.5) * terrainSizeX, y)
	boatIns.maxPos = boatIns.position # stays still by default
	if generator.rng.randf() < generator.MOVING_ENEMY:
		var direction = 1 if generator.rng.randf() > 0.5 else -1
		var target = screenCol
		while isWaterColumn(target + direction * MapGenerator.BOAT_MARGIN):
			target += direction
		boatIns.maxPos.x = (target + 0.5) * terrainSizeX

	boatIns.body_entered.connect(_onBoatBodyEnter)
	$Boats.add_child(boatIns)


func spawnFuelDepot(col: int, onRight: bool) -> void:
	var fuelIns = fuel.instantiate()
	var screenCol = mapWidth - 1 - col if onRight else col
	var y = scrollOffset - terrainSizeY / 2
	fuelIns.fuel = (generator.rng.randi_range(fuelIns.minAmount, fuelIns.maxCap))
	fuelIns.position = Vector2((screenCol + 0.5) * terrainSizeX, y)
	$Fuels.add_child(fuelIns)


func isWaterColumn(col: int) -> bool:
	if col < 0 or col >= mapWidth:
		return false
	var x = col if col < halfWidth else mapWidth - 1 - col
	return gameMap[0][x] == MapGenerator.WATER


func childRemover(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


# ---------- collisions ----------
# screen position -> (column on screen, row)
func cellAt(pos: Vector2) -> Vector2i:
	var x := floori(pos.x / terrainSizeX)
	var y := floori((pos.y - scrollOffset + terrainSizeY) / terrainSizeY)
	return Vector2i(x, y)


func isBlock(pos: Vector2, value: int) -> bool:
	var cell := cellAt(pos)
	if cell.x < 0 or cell.x >= mapWidth or cell.y < 0 or cell.y >= mapHeight:
		return false
	var x := cell.x if cell.x < halfWidth else mapWidth - 1 - cell.x
	return gameMap[cell.y][x] == value


func _physics_process(_delta: float) -> void:
	if !is_instance_valid(player):
		return
	checkJet()
	checkBullets()


func checkJet() -> void:
	var h := playerSize / 2.0
	for corner in [Vector2(-h, -h), Vector2(h, -h), Vector2(-h, h), Vector2(h, h)]:
		var p: Vector2 = player.position + corner
		if (
			isBlock(p, MapGenerator.STREET) or isBlock(p, MapGenerator.GRASS)
			or isBlock(p, MapGenerator.BRIDGE)
		):
			player.die()
			return


func checkBullets() -> void:
	for b in $Bullets.get_children():
		if isBlock(b.position, MapGenerator.BRIDGE):
			destroyBridge(cellAt(b.position).y)
			b.queue_free()
		elif isBlock(b.position, MapGenerator.STREET) || isBlock(b.position, MapGenerator.GRASS):
			b.queue_free()


func destroyBridge(row: int) -> void:
	for col in halfWidth:
		if gameMap[row][col] == MapGenerator.BRIDGE:
			gameMap[row][col] = MapGenerator.WATER
	Global.checkpoint = generator.bridgeSnapshot

	drawMap()


# ---------- signals ----------
func _onPlayerDeath() -> void:
	if Global.HP <= 0:
		for c in $Bullets.get_children():
			c.queue_free()

		var VBox = VBoxContainer.new()
		var gameOverText = Label.new()
		gameOverText.text = "GAME OVER"
		gameOverText.add_theme_font_size_override("font_size", 72)
		gameOverText.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pressR = Label.new()
		pressR.text = "PRESS SPACE TO RESTART"
		pressR.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		VBox.add_child(gameOverText)
		VBox.add_child(pressR)
		$UI.remove_child($UI/HBoxContainer)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.add_child(VBox)
		$UI.add_child(center)
		return
	get_tree().reload_current_scene.call_deferred()


func _input(event: InputEvent) -> void:
	if !is_instance_valid(player) && event.is_action_pressed("shoot"):
		restartWholeGame()
		get_tree().reload_current_scene.call_deferred()


func _onBoatBodyEnter(body) -> void:
	body.die()


func _onPlayerShot(pos: Vector2) -> void:
	var b = bullet.instantiate()
	b.position = pos
	b.scoreUpdate.connect($UI._updateScore)
	$Bullets.add_child(b)


func restartWholeGame():
	Global.score = 0
	Global.checkpoint = { }
	Global.HP = 5
