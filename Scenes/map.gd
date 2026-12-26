extends Node2D

@export var randomSeed = 123
var rng = RandomNumberGenerator.new()
var period = 0 
const periodLImit = 5;
var player;
const playerSize = 90;

var terrain_image: Image
var terrain_texture: ImageTexture

var jet:PackedScene = load("res://Scenes/jet.tscn")

const mapWidth = 16;
const mapHeight = 8;
const waters =8;

var gameMap: = []

var startPosX;
var startPosY;
var terrainSizeY;
var terrainSizeX;

func makeLine(waters):
	var line = []
	line.resize(mapWidth) 
	var walls = (mapWidth - waters) /2
	for i in walls:
		line[i] = 0;
	for i in range(walls , walls + waters):
		line[i] = 1;
	for i in range(walls+waters,mapWidth):
		line[i] = 0
	return line

func makeMap() :
	var map= [];
	map.resize(mapHeight)
	map[0] = makeLine(waters)
	
	#rng.seed = randomSeed;
	for i in range(1,mapHeight):
		map[i] = makeLine(waters)
	return map

func drawMap(map):
	var pointsLeft: PackedVector2Array = []
	var pointsRight: PackedVector2Array = []
	for y in range(mapHeight):
		for x in range(mapWidth):
			if map[y][x] == 1:
				terrain_image.set_pixel(x, y, Color.BLUE)
			else:
				if mapWidth - 1 >x && x>1 &&  map[y][x-1] == 0 && map[y][x+1] == 1 :
					pointsLeft.append(Vector2(startPosX + x * terrainSizeX,startPosY + y * terrainSizeY))
				elif mapWidth - 1>x && x>1 && map[y][x+1] == 0 && map[y][x-1] == 1:
					pointsRight.append(Vector2(startPosX + x * terrainSizeX,startPosY + y * terrainSizeY))
				terrain_image.set_pixel(x, y, Color.GREEN)
	
	terrain_texture.update(terrain_image)
	queue_redraw()



func expand(map):
	for i in range(map.size() - 1, 0, -1):
		map[i] = map[i - 1] 
	map[0] = makeLine(randi_range(1, 3))  
	

func _ready() -> void:
	terrain_image = Image.create_empty(
	mapWidth,
	mapHeight,
	false,
	Image.FORMAT_RGBA8)
	terrain_texture = ImageTexture.create_from_image(terrain_image)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var window = get_viewport_rect()
	terrainSizeY = window.size.y/mapHeight; 
	terrainSizeX = window.size.x/mapWidth; 
	startPosX = terrainSizeX / 2;
	startPosY = window.size.y - terrainSizeY / 2
	gameMap = makeMap();
	
	drawMap(gameMap)
	player = jet.instantiate();
	player.position = Vector2(startPosX + (window.size.x) / 2 , startPosY)
	player.died.connect(_onPlayerDeath)
	add_child(player)

func printMap(mapArray:Array):
	for i in range(mapHeight-1,-1,-1):
		print(mapArray[i]);

func _draw() -> void:
	draw_texture_rect(terrain_texture,Rect2(Vector2.ZERO,get_viewport_rect().size),false)
	var center = Vector2(player.position.x,player.position.y)
	
	#debug
	#draw_circle(Vector2((center.x+(playerSize/2)),(center.y-(playerSize/2))),4,Color.RED)
	#draw_circle(Vector2((center.x-(playerSize/2)),(center.y+(playerSize/2))),4,Color.RED)
	#draw_circle(Vector2((center.x+(playerSize/2)),(center.y+(playerSize/2))),4,Color.RED)
	#draw_circle(Vector2((center.x-(playerSize/2)),(center.y-(playerSize/2))),4,Color.RED)

func _on_map_update_timer_timeout() -> void:
	expand(gameMap)
	drawMap(gameMap)
func _physics_process(delta: float) -> void:
	var center = Vector2(player.position.x,player.position.y)
	var topRight = Vector2(floor((center.x+(playerSize/2))/(terrainSizeX)),floor((center.y-(playerSize/2))/(terrainSizeY)))
	var topLeft = Vector2(floor((center.x-(playerSize/2))/(terrainSizeX)),floor((center.y-(playerSize/2))/(terrainSizeY)))
	var botRight = Vector2(floor((center.x+(playerSize/2))/(terrainSizeX)),floor((center.y+(playerSize/2))/(terrainSizeY)))
	var botLeft = Vector2(floor((center.x-(playerSize/2))/(terrainSizeX)),floor((center.y+(playerSize/2))/(terrainSizeY)))
	if(gameMap[topRight.y][topRight.x] == 0
		|| gameMap[topLeft.y][topLeft.x] == 0
		|| gameMap[botLeft.y][botLeft.x] == 0
		|| gameMap[botRight.y][botRight.x] == 0):
		player.die()

func _onPlayerDeath():
	get_tree().reload_current_scene()
