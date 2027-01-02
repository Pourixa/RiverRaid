extends Node2D
# Draws, scrolls, spawns and checks collisions

@export var randomSeed = 69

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
var enemyJet: PackedScene = load("res://Scenes/enemy_jet.tscn")
var boat: PackedScene = load("res://Scenes/boat.tscn")
var helicopter: PackedScene = load("res://Scenes/helicopter.tscn")
var bullet: PackedScene = load("res://Scenes/bullet.tscn")
var fuel: PackedScene = load("res://Scenes/fuel_depot.tscn")
var explosion: PackedScene = preload("res://Scenes/explosion.tscn")
var streetTexture: Texture = preload("res://Sprites/street.png")
var bridgeTexture: Texture = preload("res://Sprites/bridge.png")
var explosionSound = preload("res://Music/explosion.wav")
# 0: light , 1 : dark , 2 : sand
const lightDecorations = [
	preload("res://Textures/treeLight.png"),
	preload("res://Textures/rock.png"),
	preload("res://Textures/bushLight.png"),
]

const darkDecorations = [
	preload("res://Textures/treeDark.png"),
	preload("res://Textures/rock.png"),
	preload("res://Textures/bushDark.png"),
]

const desertDecorations = [
	preload("res://Textures/treeDesert.png"),
	preload("res://Textures/rock.png"),
	preload("res://Textures/bushDesert.png"),
]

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

	generator.rng.seed = randomSeed
	generator.sections.resize(mapHeight)
	generator.sections.fill(0)

	if not Global.checkpoint.is_empty():
		generator.restoreSnapshot(Global.checkpoint)
		generator.sections.fill(generator.sections[0])
	gameMap = generator.startMap(mapHeight)

	player = jet.instantiate()
	player.position = Vector2(window.size.x / 2, window.size.y - 3.0 * playerSize / 4)
	player.died.connect(_onPlayerDeath)
	player.shot.connect(_onPlayerShot)
	add_child(player)

	drawMap()
	for row in mapHeight:
		spawnDecor(row)


# ---------- scrolling ----------
func _process(delta: float) -> void:
	if !is_instance_valid(player):
		return
	var target = (scrollSpeed + pedalSpeed * player.pedalDirection)
	currentSpeed = lerp(currentSpeed, target, 0.1)
	var step = currentSpeed * delta
	player.burnFuel(step)
	$UI/ColorRect/ColorRect2.position.x = lerp(5.5, needlePosX - 5.5, player.fuel / player.maxCap)

	scrollOffset += step

	for b in $Boats.get_children():
		b.position.y += step
		if player.position.y - b.position.y <= terrainSizeY * 4:
			b.startMoving = true
		if b.position.y > get_viewport_rect().size.y + terrainSizeY:
			b.queue_free()
	for j in $Jets.get_children():
		j.position.y += step
		if j.position.y > get_viewport_rect().size.y + terrainSizeY:
			j.queue_free()
	for d in $Decor.get_children():
		d.position.y += step
		if d.position.y > get_viewport_rect().size.y + terrainSizeY:
			d.queue_free()
	for f in $Fuels.get_children():
		f.position.y += step
		if !f.get_node("AudioStreamPlayer2D").playing && f.position.y > get_viewport_rect().size.y + terrainSizeY:
			f.queue_free()
	for f in $Particles.get_children():
		f.position.y += step
		if f.position.y > get_viewport_rect().size.y + terrainSizeY:
			f.queue_free()
	for f in $BridgeDecor.get_children():
		f.position.y += step
		if f.position.y > get_viewport_rect().size.y + terrainSizeY:
			f.queue_free()

	if scrollOffset >= terrainSizeY:
		scrollOffset -= terrainSizeY
		expand()
		for x in halfWidth:
			var cell = gameMap[0][x]
			if cell == MapGenerator.BOAT_LEFT or cell == MapGenerator.BOAT_RIGHT:
				spawnBoat(x, cell == MapGenerator.BOAT_RIGHT)
			if cell == MapGenerator.HELICOPTER_LEFT or cell == MapGenerator.HELICOPTER_RIGHT:
				spawnHelicopter(x, cell == MapGenerator.HELICOPTER_RIGHT)
			if cell == MapGenerator.FUEL_DEPOT_LEFT or cell == MapGenerator.FUEL_DEPOT_RIGHT:
				spawnFuelDepot(x, cell == MapGenerator.FUEL_DEPOT_RIGHT)
				gameMap[0][x] = MapGenerator.WATER
		spawnJet()
		drawMap()
	queue_redraw()


func spawnJet():
	if not generator.sinceLastJet >= generator.JET_INTERVAL:
		return
		# 0:left , 1 :right
	var startPos = generator.rng.randi_range(0, 1)
	var jetIns = enemyJet.instantiate()
	var maxX = get_viewport_rect().size.x + 47.5
	if startPos == 0:
		jetIns.position.x = -47.5
		jetIns.position.y = 0.5
		jetIns.target = Vector2(maxX, 0.5)
	elif startPos == 1:
		jetIns.position.x = maxX
		jetIns.position.y = 0.5
		jetIns.target = Vector2(0, 0.5)
	jetIns.body_entered.connect(_onBoatBodyEnter)
	generator.sinceLastJet = 0
	$Jets.add_child(jetIns)


func expand() -> void:
	for i in range(mapHeight - 1, 0, -1):
		gameMap[i] = gameMap[i - 1]
		generator.sections[i] = generator.sections[i - 1]
	gameMap[0] = generator.nextLine()
	if MapGenerator.BRIDGE in gameMap[0]:
		generator.sections[0] = (generator.sections[0] + 1) % generator.GRASS_COLORS.size()
		generator.bridgeSnapshot["sections"] = generator.sections.duplicate()
	spawnDecor(0)


# ---------- drawing and spawning ----------
func drawMap() -> void:
	for y in mapHeight:
		for x in halfWidth:
			var cell = gameMap[y][x]
			var color: Color = Color.BLUE
			if cell == MapGenerator.GRASS:
				color = generator.GRASS_COLORS[generator.sections[y]]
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
		while isWaterColumn(target + direction * generator.BOAT_MARGIN):
			target += direction
		boatIns.maxPos.x = (target + 0.5) * terrainSizeX

	boatIns.body_entered.connect(_onBoatBodyEnter)
	$Boats.add_child(boatIns)


func spawnHelicopter(col: int, onRight: bool) -> void:
	var helicopterIns = helicopter.instantiate()
	var screenCol = mapWidth - 1 - col if onRight else col
	var y = scrollOffset - terrainSizeY / 2
	helicopterIns.position = Vector2((screenCol + 0.5) * terrainSizeX, y)
	helicopterIns.maxPos = helicopterIns.position # stays still by default
	if generator.rng.randf() < generator.MOVING_ENEMY:
		var direction = 1 if generator.rng.randf() > 0.5 else -1
		var target = screenCol
		while isWaterColumn(target + direction * generator.BOAT_MARGIN):
			target += direction
		helicopterIns.maxPos.x = (target + 0.5) * terrainSizeX

	helicopterIns.body_entered.connect(_onBoatBodyEnter)
	$Boats.add_child(helicopterIns)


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
			var s = explosion.instantiate()
			s.position = b.position
			s.finished.connect(s.queue_free)
			$Particles.add_child(s)
			var sound = AudioStreamPlayer2D.new()
			sound.stream = explosionSound
			sound.autoplay = true
			sound.finished.connect(sound.queue_free)
			$Sounds.add_child(sound)
			s.emitting = true
			b.queue_free()
		elif isBlock(b.position, MapGenerator.STREET) || isBlock(b.position, MapGenerator.GRASS):
			b.queue_free()


func destroyBridge(row: int) -> void:
	for col in halfWidth:
		if gameMap[row][col] == MapGenerator.BRIDGE:
			gameMap[row][col] = MapGenerator.WATER
	Global.checkpoint = generator.bridgeSnapshot
	for d in $BridgeDecor.get_children():
		d.queue_free()
	drawMap()


# ---------- signals ----------
func _onPlayerDeath() -> void:
	var s = explosion.instantiate()
	s.position = player.position
	var sound = AudioStreamPlayer2D.new()
	sound.stream = explosionSound
	sound.autoplay = true
	$Sounds.add_child(sound)
	s.finished.connect(s.queue_free)
	$Particles.add_child(s)
	s.emitting = true
	for c in $Bullets.get_children():
		c.queue_free()
	if Global.HP <= 0:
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
	await get_tree().create_timer(1).timeout
	get_tree().reload_current_scene.call_deferred()


func _input(event: InputEvent) -> void:
	if Global.HP <= 0 && !is_instance_valid(player) && event.is_action_pressed("shoot"):
		restartWholeGame()
		get_tree().reload_current_scene.call_deferred()


func _onBoatBodyEnter(body) -> void:
	body.die()


func _onPlayerShot(pos: Vector2) -> void:
	var b = bullet.instantiate()
	b.position = pos
	b.scoreUpdate.connect($UI._updateScore)
	b.bulletExplosion.connect(_onBulletExplosion)
	$Bullets.add_child(b)


func restartWholeGame():
	Global.score = 0
	Global.checkpoint = { }
	Global.HP = 5


func spawnDecor(row: int) -> void:
	if gameMap[row][0] == MapGenerator.STREET:
		for x in halfWidth:
			if gameMap[row][x] == MapGenerator.STREET:
				for col in [x, mapWidth - 1 - x]:
					var s := Sprite2D.new()
					s.texture = streetTexture
					s.position = Vector2(
						(col + 0.5) * terrainSizeX,
						scrollOffset + (row - 0.5) * terrainSizeY,
					)
					s.scale = Vector2(terrainSizeX / 16, terrainSizeY / 16)
					$Decor.add_child(s)
			elif gameMap[row][x] == MapGenerator.BRIDGE:
				for col in [x, mapWidth - 1 - x]:
					var s := Sprite2D.new()
					s.texture = bridgeTexture
					s.position = Vector2(
						(col + 0.5) * terrainSizeX,
						scrollOffset + (row - 0.5) * terrainSizeY,
					)
					s.scale = Vector2(terrainSizeX / 16, terrainSizeY / 16)
					$BridgeDecor.add_child(s)
		return
	for x in halfWidth - 2:
		# grass here and 2 cells further, so nothing hangs over the water
		if (
			gameMap[row][x] != MapGenerator.GRASS or gameMap[row][x + 2] != MapGenerator.GRASS
			or (x > halfWidth / 2 && gameMap[row][x - 2] != MapGenerator.GRASS)
		):
			continue
		for col in [x, mapWidth - 1 - x]: # both banks
			if generator.rng.randf() > 0.04: # density
				continue
			var s := Sprite2D.new()
			if generator.sections[row] == 0:
				s.texture = lightDecorations[
					generator.rng.randi_range(0, lightDecorations.size() - 1)
				]
			elif generator.sections[row] == 1:
				s.texture = darkDecorations[
					generator.rng.randi_range(0, darkDecorations.size() - 1)
				]
			elif generator.sections[row] == 2:
				s.texture = desertDecorations[
					generator.rng.randi_range(0, desertDecorations.size() - 1)
				]
			s.position = Vector2(
				(col + 0.5) * terrainSizeX,
				scrollOffset + (row - 0.5) * terrainSizeY,
			)
			s.scale = Vector2(3, 3)
			$Decor.add_child(s)


func _onBulletExplosion(pos):
	var s = explosion.instantiate()
	var sound = AudioStreamPlayer2D.new()
	sound.stream = explosionSound
	sound.autoplay = true
	sound.finished.connect(sound.queue_free)
	$Sounds.add_child(sound)
	s.position = pos
	s.finished.connect(s.queue_free)
	$Particles.add_child(s)
	s.emitting = true
