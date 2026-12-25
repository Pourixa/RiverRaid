extends Node2D

@export var randomSeed = 123
var rng = RandomNumberGenerator.new()

var grass:PackedScene = load("res://Scenes/grass.tscn");
var water:PackedScene = load("res://Scenes/water.tscn");
var jet:PackedScene = load("res://Scenes/jet.tscn")
var pixelLine:PackedScene = load("res://Scenes/pixel_line.tscn")
const mapWidth = 16;
const mapHeight = 8;
const firstLine = [-1,-1,-1,-1,-1,0,0,0,0,0,0,-1,-1,-1,-1,-1]
var water0 = 6;
var water1 = 9;
var gameMap = []

const startPosX = 50;
const startPosY = 750;
const terrainSize = 100;

func makeLine() :
	var line = []
	line.resize(mapWidth)	
	var nbWater = rng.randi_range(-1,mapWidth-2 - water1 )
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
	map[0] = firstLine;
	
	#rng.seed = randomSeed;
	for i in range(1,mapHeight):
		map[i] = makeLine()
	return map

func drawMap(map) :
	for child in $Lines.get_children():
		child.queue_free()
	for i in map.size():
		var line = pixelLine.instantiate()
		for j in map[i].size():
			if map[i][j] == 0:
				var waterPixel = water.instantiate();
				waterPixel.position = Vector2(startPosX + j*terrainSize,startPosY - i * terrainSize)
				line.add_child(waterPixel);
			else:
				var grassPixel = grass.instantiate();
				grassPixel.position = Vector2(startPosX + j*terrainSize,startPosY - i * terrainSize)
				line.add_child(grassPixel);
		$Lines.add_child(line)

func expand(map) :
	for i in range(0,map.size()-1):
		map[i] = map[i+1]
	map[map.size()-1] = makeLine()

func _ready() -> void:
	gameMap = makeMap();
	drawMap(gameMap)
	var player = jet.instantiate();
	player.position = Vector2((startPosX + 16 * terrainSize) / 2 , startPosY)
	add_child(player)

func printMap(mapArray:Array):
	for i in range(mapHeight-1,-1,-1):
		print(mapArray[i]);

func _on_map_update_timer_timeout() -> void:
	expand(gameMap)
	drawMap(gameMap)
