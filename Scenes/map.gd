extends Node2D


@export var randomSeed = 123
var rng = RandomNumberGenerator.new()
const SAVED = ["waterWidth", "waterTarget", "isNarrowing", "isGrandir",
	"isIsland", "islandWidth", "islandRow"]
func takeSnapshot() -> Dictionary:
	var data := {"state": rng.state}
	for key in SAVED:
		data[key] = get(key)
	return data

func restoreSnapshot(data: Dictionary) -> void:
	rng.state = data["state"]
	for key in SAVED:
		set(key, data[key])

var player
const playerSize = 50

# level texture
var terrain_image: Image
var terrain_texture: ImageTexture

# 0: grass, 1: water, 2: boat on the left,
# 3: boat on the right , 4: bridge
#
var jet: PackedScene = load("res://Scenes/jet.tscn")
var boat: PackedScene = load("res://Scenes/boat.tscn")
var bullet: PackedScene = load("res://Scenes/bullet.tscn")

# map constants
const mapWidth = 64
const halfWidth = mapWidth / 2
const mapHeight = 15
const miniMumWaters = 15
const startingWidth = 50
var waterWidth = startingWidth
var gameMap := []

var terrainSizeX: float
var terrainSizeY: float


# design
var isNarrowing = false
var isGrandir = false
const grandirChance = 0.15
const narrowChance = 0.3
var waterTarget

const narrowSpeed = 1
const boatChance = 0.15

var isIsland = false;
var islandWidth;
var islandRow;
const islandChance= 0.5;

var scrollOffset := 0.0
const scrollSpeed := 500.0
const scrollSpeedScale = scrollSpeed/2;

const bridgeInterval = 100
var currentBridgeInterval = 0;
var isBridging = false

func _ready() -> void:
	terrain_image = Image.create_empty(mapWidth, mapHeight, false, Image.FORMAT_RGBA8)
	terrain_texture = ImageTexture.create_from_image(terrain_image)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var window := get_viewport_rect()
	terrainSizeX = window.size.x / mapWidth
	terrainSizeY = window.size.y / (mapHeight - 1)

	rng.seed = randomSeed;
	if not Global.checkpoint.is_empty():
		restoreSnapshot(Global.checkpoint)
	gameMap = makeMap()
	player = jet.instantiate()
	player.position = Vector2(window.size.x / 2, window.size.y - 3.0 * playerSize / 4)
	player.died.connect(_onPlayerDeath)
	player.shot.connect(_onPlayerShot)
	add_child(player)
	drawMap(gameMap)
func makeLine(waters):
	var line = []
	line.resize(halfWidth)
	var walls = halfWidth - waters / 2

	for i in halfWidth:
		line[i] = 0 if i < walls else 1

	return line


func makeMap():
	var map = []
	map.resize(mapHeight)
	map[0] = makeLine(waterWidth)

	for i in range(1, mapHeight):
		map[i] = makeLine(waterWidth)

	return map


func narrowManger():
	if isNarrowing:
		waterWidth -= narrowSpeed

		if waterTarget >= waterWidth:
			isNarrowing = !isNarrowing
			 

			if rng.randf() < grandirChance:
				isGrandir = !isGrandir
				waterTarget = rng.randi_range(waterWidth, startingWidth)

	elif isGrandir:
		waterWidth += narrowSpeed

		if waterTarget <= waterWidth:
			isGrandir = !isGrandir
	else:
		if waterWidth <= miniMumWaters:
			if (rng.randf() < grandirChance):
				isGrandir = !isGrandir;
				waterTarget = rng.randi_range(waterWidth, startingWidth)
		if rng.randf() < narrowChance:
			isNarrowing = !isNarrowing
			waterTarget = randi_range(miniMumWaters, waterWidth)

func lineFiller(line):
	if (islandRow <=islandWidth/2):
		for i in range(islandRow):
			line[line.size() - 1 - i] = 0
		islandRow+=1;
	elif( islandRow< islandWidth && islandRow> islandWidth/2):
		for i in range(islandWidth - islandRow):
			line[line.size() - 1 - i] = 0
		islandRow+=1;
	else:
		isIsland = !isIsland
		
func islandManager(line):
	if (isIsland):
		lineFiller(line)
	else:
		if miniMumWaters < floor(waterWidth*.5) && rng.randf() < islandChance:
			var islandWater = rng.randi_range(miniMumWaters, floor(waterWidth*.5))
			isIsland = !isIsland
			islandWidth = waterWidth - 2 * islandWater;
			islandRow = 1;
			lineFiller(line)

func prepareBridge():
	isNarrowing = true
	waterTarget = miniMumWaters;
	isBridging = true;
	currentBridgeInterval = 0;
func BridgeManager(line):
	if isBridging && isNarrowing == false:
		var bridgeIndice = line.find(1);
		while(bridgeIndice < line.size() && line[bridgeIndice] == 1):
			line[bridgeIndice] = 4 
			bridgeIndice+=1;
		isBridging = false;
	if bridgeInterval <currentBridgeInterval:
		prepareBridge();
	
	
func lineDesign(line:Array):
	narrowManger();
	islandManager(line);
	BridgeManager(line);
	
	if rng.randf() < boatChance:
		var x = findARandomWaterSpaceOnLine(line)
		if x != -1:
			line[x] = rng.randi_range(2,3)

	return line


func findARandomWaterSpaceOnLine(line: Array) -> int:
	var availableSpaces: Array[int] = []

	for i in range(line.size()):
		if line[i] == 1:
			availableSpaces.append(i)

	if availableSpaces.is_empty():
		return -1

	return availableSpaces[rng.randi_range(0, availableSpaces.size() - 1)]

func expand(map):
	for i in range(map.size() - 1, 0, -1):
		map[i] = map[i - 1]

	map[0] = lineDesign(makeLine(waterWidth))


func drawMap(map):
	for y in mapHeight:
		for x in halfWidth:
			var cell = map[y][x]
			var color

			if cell == 0:
				color = Color.GREEN
			elif cell == 4:
				color = Color.GRAY
			else:
				color = Color.BLUE
			terrain_image.set_pixel(x, y, color)
			terrain_image.set_pixel(mapWidth - 1 - x, y, color)

			if cell == 2 || cell == 3:
				spawnBoat(y, x, cell == 3)

	terrain_texture.update(terrain_image)
	queue_redraw()


func _draw() -> void:
	var pos := Vector2(0, scrollOffset - terrainSizeY)
	var area := Vector2(get_viewport_rect().size.x, mapHeight * terrainSizeY)
	draw_texture_rect(terrain_texture, Rect2(pos, area), false)


func _process(delta: float) -> void:
	scrollOffset += delta * ( scrollSpeed + scrollSpeedScale * player.pedalDirection)
	if scrollOffset >= terrainSizeY:
		currentBridgeInterval +=1;
		scrollOffset -= terrainSizeY
		expand(gameMap)
		childRemover($Boats)
		drawMap(gameMap)
	
	$Boats.position.y = scrollOffset - terrainSizeY
	queue_redraw()


func spawnBoat(row, col, onRight):
	var boatIns = boat.instantiate()
	var screenCol = mapWidth - 1 - col if onRight else col

	boatIns.position = Vector2(
		(screenCol + 0.5) * terrainSizeX,
		(row + 0.5) * terrainSizeY
	)
	boatIns.row = row
	boatIns.col = col
	boatIns.body_entered.connect(_onBoatBodyEnter)
	boatIns.destroyed.connect(_onBoatDestroyed)
	$Boats.add_child(boatIns)


func childRemover(node):
	for child in node.get_children():
		child.queue_free()


func isBlockColor(pos: Vector2,color) -> bool:
	var x := int(pos.x / terrainSizeX)
	var y := int((pos.y - scrollOffset + terrainSizeY) / terrainSizeY)

	if x < 0 or x >= mapWidth or y < 0 or y >= mapHeight:
		return false

	if x >= halfWidth:
		x = mapWidth - 1 - x

	return gameMap[y][x] == color


func _physics_process(_delta: float) -> void:
	var h := playerSize / 2.0

	for corner in [Vector2(-h, -h), Vector2(h, -h), Vector2(-h, h), Vector2(h, h)]:
		if isBlockColor(player.position + corner,0) || isBlockColor(player.position+corner,4):
			player.die()
			break

	for b in $Bullets.get_children():
		if isBlockColor(b.position,0) || isBlockColor(b.position,4):
			b.queue_free()


func _onPlayerDeath():
	get_tree().reload_current_scene.call_deferred()


func _onBoatBodyEnter(body):
	body.die()


func _onPlayerShot(pos):
	var b = bullet.instantiate()
	b.position = pos
	$Bullets.add_child(b)


func _onBoatDestroyed(row, col):
	gameMap[row][col] = 1
