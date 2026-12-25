extends Node2D

@export var randomSeed = 123
var rng = RandomNumberGenerator.new()

var grass:PackedScene = load("res://grass.tscn");
var water:PackedScene = load("res://water.tscn");

const mapWidth = 16;
const mapHeight = 8;
const firstLine = [-1,-1,-1,-1,-1,0,0,0,0,0,0,-1,-1,-1,-1,-1]
var water0 = 6;
var water1 = 9;
var gameMap = []

const startPosX = 50;
const startPosY = 750;
const terrainSize = 100;

func makeMap() :
	var map= [];
	map.resize(mapHeight)
	map[0] = firstLine;
	
	rng.seed = randomSeed;
	for i in range(1,mapHeight):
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
		map[i] = line
	return map

func _ready() -> void:
	gameMap = makeMap();
	printMap(gameMap)
	for i in gameMap.size():
		for j in gameMap[i].size():
			if gameMap[i][j] == 0:
				var waterPixel = water.instantiate();
				waterPixel.position = Vector2(startPosX + j*terrainSize,startPosY - i * terrainSize)
				$CanvasLayer/waters.add_child(waterPixel);
			else:
				var grassPixel = grass.instantiate();
				grassPixel.position = Vector2(startPosX + j*terrainSize,startPosY - i * terrainSize)
				$CanvasLayer/waters.add_child(grassPixel);
				

func printMap(mapArray:Array):
	for i in range(mapHeight-1,-1,-1):
		print(mapArray[i]);
# Called every frame. 'delta' is the elapsed time since the previous frame.
