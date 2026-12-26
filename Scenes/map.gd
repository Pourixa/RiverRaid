extends Node2D
#signals

#variables
@export var randomSeed = 123
var rng = RandomNumberGenerator.new()
var period = 0 
const periodLImit = 5;
var player;
const playerSize = 50;

#level texture
var terrain_image: Image
var terrain_texture: ImageTexture

"""
	0: water
	1:grass
	2:boat
"""
var jet:PackedScene = load("res://Scenes/jet.tscn")
var boat:PackedScene = load("res://Scenes/boat.tscn")
var bullet:PackedScene = load("res://Scenes/bullet.tscn")

#map array constants
const mapWidth = 64;
const mapHeight = 8;
const miniMumWaters =15;
const startingWidth =50;
var waterWidth = startingWidth;
var gameMap: = []

#map draw variables
var startPosX;
var startPosY;
var terrainSizeY;
var terrainSizeX;


#design variables and constants
const treeChance = .5
var isNarrowing = false;

const narrowChance = 0.3;

const fuelChance = 0.5;

const islandChance = 0.3;
const maxIslandHeight = 50
var islandW;
var islandHeight;

var isIslandActive = false;
const boatChance = 0.3;

# waterIndices
var waterStart;
var waterEnd;
var spaceForStuff;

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
    waterStart = walls
    waterEnd = walls+waters -1
    return line

func makeMap() :
    var map= [];
    map.resize(mapHeight)
    map[0] = makeLine(waterWidth)
    
    #rng.seed = randomSeed;
    for i in range(1,mapHeight):
        var line = makeLine(waterWidth)
        map[i] = lineDesign(line)
    return map

func drawMap(map):
    var pointsLeft: PackedVector2Array = []
    var pointsRight: PackedVector2Array = []
    for y in range(mapHeight):
        for x in range(mapWidth):
            if map[y][x] > 0 :
                terrain_image.set_pixel(x, y, Color.BLUE)
                if map[y][x] == 2:
                    var boatIns = boat.instantiate();
                    boatIns.position = Vector2(x * terrainSizeX ,  y * terrainSizeY )
                    boatIns.row = y;
                    boatIns.col = x;
                    boatIns.body_entered.connect(_onBoatBodyEnter)
                    boatIns.destroyed.connect(_onBoatDestroyed)
                    $Boats.add_child(boatIns)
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
    var line = makeLine(waterWidth)
    map[0] = lineDesign(line)
    

func _ready() -> void:
    terrain_image = Image.create_empty(
    mapWidth,
    mapHeight,
    false,
    Image.FORMAT_RGBA8)
    
    terrain_texture = ImageTexture.create_from_image(terrain_image)
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    
    var window = get_viewport_rect()
    var playerScale = window.size.y/playerSize/2
    
    
    terrainSizeY = window.size.y / (mapHeight - 1)   # height / 7    
    terrainSizeX = window.size.x/mapWidth; 
    startPosX = terrainSizeX / 2;
    startPosY = window.size.y - 3*playerSize/4
    spaceForStuff = playerSize / terrainSizeX
    gameMap = makeMap();
    player = jet.instantiate();
    player.position = Vector2(startPosX + (window.size.x) / 2 , startPosY)
    player.died.connect(_onPlayerDeath)
    player.shot.connect(_onPlayerShot)
    add_child(player)
    drawMap(gameMap)
func printMap(mapArray:Array):
    for i in range(mapHeight-1,-1,-1):
        print(mapArray[i]);

func _draw() -> void:
    var pos := Vector2(0, scrollOffset - terrainSizeY)
    var area := Vector2(get_viewport_rect().size.x, mapHeight * terrainSizeY)
    draw_texture_rect(terrain_texture, Rect2(pos, area), false)
    #debug
    #var center = Vector2(player.position.x,player.position.y)
    #draw_circle(Vector2((center.x+(playerSize/2)),(center.y-(playerSize/2))),4,Color.RED)
    #draw_circle(Vector2((center.x-(playerSize/2)),(center.y+(playerSize/2))),4,Color.RED)
    #draw_circle(Vector2((center.x+(playerSize/2)),(center.y+(playerSize/2))),4,Color.RED)
    #draw_circle(Vector2((center.x-(playerSize/2)),(center.y-(playerSize/2))),4,Color.RED)

func childRemover(node):
    for child in node.get_children():
        child.queue_free()

var scrollOffset := 0.0
const scrollSpeed := 100.0  # pixels per second

func _process(delta: float) -> void:
    scrollOffset += scrollSpeed * delta
    if scrollOffset >=terrainSizeY:
        scrollOffset -= terrainSizeY
        expand(gameMap)
        childRemover($Boats)
        drawMap(gameMap)
    $Boats.position.y = scrollOffset
    queue_redraw()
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
    for bullet in $Bullets.get_children():
        var bPos = Vector2(bullet.position.x/terrainSizeX,bullet.position.y/terrainSizeY)
        if gameMap[bPos.y][bPos.x] == 0:
            bullet.queue_free()
        
func _onPlayerDeath():
    get_tree().reload_current_scene.call_deferred()
    
func findARandomWaterSpaceOnLine(line):
    var x = rng.randi_range(waterStart+spaceForStuff,waterEnd-spaceForStuff)
    while line[x] != 1 :
        x = rng.randi_range(waterStart+spaceForStuff,waterEnd-spaceForStuff)
    return x;
func lineDesign(line):
    var chance = rng.randf_range(0,1);
    if !isNarrowing && chance  < narrowChance:
        isNarrowing = true;
        waterWidth = rng.randi_range(miniMumWaters,waterWidth);
    elif isNarrowing && chance > narrowChance:
        isNarrowing = false;
        waterWidth = rng.randi_range(miniMumWaters,startingWidth);
    #boat spawn
    if rng.randf_range(0,1) < boatChance:
        var x = findARandomWaterSpaceOnLine(line)
        line[x] = 2;

    return line

func _onBoatBodyEnter(player):
    player.die()
func _onPlayerShot(pos):
    var b = bullet.instantiate();
    b.position = pos;
    $Bullets.add_child(b)
func _onBoatDestroyed(row,col):
    gameMap[row][col] = 1
