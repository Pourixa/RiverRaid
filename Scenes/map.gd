extends Node2D

@export var randomSeed = 123
var rng = RandomNumberGenerator.new()

var grass:PackedScene = load("res://Scenes/grass.tscn");
var water:PackedScene = load("res://Scenes/water.tscn");
var jet:PackedScene = load("res://Scenes/jet.tscn")
var pixelLine:PackedScene = load("res://Scenes/pixel_line.tscn")

const mapWidth = 16;
const mapHeight = 8;
const narrowSpace = 2
const waters = 6;

var water0 = 6;
var water1 = 9;

var gameMap = []

var startPosX = 50;
var startPosY = 750;
var terrainSizeY = 100;
var terrainSizeX = 100;

func createFirstLine(waters):
	var line = []
	line.resize(mapWidth) 
	var walls = (mapWidth - waters) /2
	for i in walls:
		line[i] = -1;
	for i in range(walls , walls + waters):
		line[i] = 0;
	for i in range(walls+waters,mapWidth):
		line[i] = -1
	water0 = walls
	water1 = walls+waters-1
	return line

func makeLine(narrowSpace) :
	var line = []
	line.resize(mapWidth)	
	var nbWater = rng.randi_range(-narrowSpace,mapWidth-2 - water1 )
	water1 += nbWater
	water0 -= nbWater
	for j in range(0,water0):
		line[j] = -1;
	for j in range(water0 , water1+1):
		line[j] = 0;
	for j in range(water1+1,mapWidth):
		line[j] = -1
	return line

func makeMap() :
	var map= [];
	map.resize(mapHeight)
	map[0] = createFirstLine(waters)
	
	#rng.seed = randomSeed;
	for i in range(1,mapHeight):
		map[i] = makeLine(narrowSpace)
	return map

func drawMap(map) :
	for child in $Lines.get_children():
		child.queue_free()
	for i in map.size():
		var line = pixelLine.instantiate()
		for j in map[i].size():
			if map[i][j] == 0:
				var waterPixel = water.instantiate();
				waterPixel.width = terrainSizeX
				waterPixel.height = terrainSizeY
				waterPixel.position = Vector2(startPosX + j*terrainSizeX,startPosY - i * terrainSizeY)
				line.add_child(waterPixel);
			else:
				var grassPixel = grass.instantiate();
				grassPixel.width = terrainSizeX
				grassPixel.height = terrainSizeY
				grassPixel.position = Vector2(startPosX + j*terrainSizeX,startPosY - i * terrainSizeY)
				line.add_child(grassPixel);
		$Lines.add_child(line)

func expand(map) :
	for i in range(0,map.size()-1):
		map[i] = map[i+1]
	map[map.size()-1] = makeLine(narrowSpace)

func _ready() -> void:
	var window = get_viewport_rect()
	terrainSizeY = window.size.y/mapHeight; 
	terrainSizeX = window.size.x/mapWidth; 
	startPosX = terrainSizeX / 2;
	startPosY = window.size.y - terrainSizeY / 2
	gameMap = makeMap();
	drawMap(gameMap)
	var player = jet.instantiate();
	player.position = Vector2(startPosX + (window.size.x) / 2 , startPosY)
	add_child(player)

func printMap(mapArray:Array):
	for i in range(mapHeight-1,-1,-1):
		print(mapArray[i]);

func _on_map_update_timer_timeout() -> void:
	expand(gameMap)
	drawMap(gameMap)
