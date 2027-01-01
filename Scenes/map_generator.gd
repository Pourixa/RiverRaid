class_name MapGenerator
extends RefCounted
# Decides what each row of the river contains

# cell values
const GRASS = 0
const WATER = 1
const BOAT_LEFT = 2
const BOAT_RIGHT = 3
const BRIDGE = 4
const STREET = 5
const FUEL_DEPOT_LEFT = 6
const FUEL_DEPOT_RIGHT = 7
const HELICOPTER_LEFT = 8
const HELICOPTER_RIGHT = 9

# settings
const HALF_WIDTH = 32
const MIN_WATER = 15
const START_WIDTH = 50
const NARROW_SPEED = 1
var NARROW_CHANCE = 0.1
var GRANDIR_CHANCE = 0.02
var BOAT_CHANCE = 0.05
var HELICOPTER_CHANCE = 0.03
static var JET_INTERVAL = 1000
var MOVING_ENEMY = 0.2
var ISLAND_CHANCE = 0.01
var MIN_CHANNEL = 7
var BRIDGE_INTERVAL = 100
var BOAT_MARGIN = 3
var FUEL_CHANCE = 0.1

static var sections := []
const GRASS_COLORS = [
	Color.GREEN,
	Color.DARK_GREEN,
	Color("c2a35a"), # sand
]

const SCORE_DIFFICULTY_INCREASE_RATIO = 100000
const SCORE_BRIDGE_INCREASE_RATIO = 1000

const SAVED = [
	"waterWidth",
	"waterTarget",
	"isNarrowing",
	"isGrandir",
	"islandSize",
	"islandRowsLeft",
	"isBridging",
	"rowsSinceBridge",
	"sections",
]

var rng := RandomNumberGenerator.new()

# river
var waterWidth := START_WIDTH
var waterTarget := START_WIDTH
var isNarrowing := false
var isGrandir := false

# island
var islandSize := 0
var islandRowsLeft := 0

# bridge
var isBridging := false
var rowsSinceBridge := 0
var bridgeSnapshot := { } # state just before the last bridge row

#jet
var sinceLastJet = 0


# ---------- public ----------
func startMap(rows: int) -> Array:
	var map = []
	for i in rows:
		map.append(makeLine(waterWidth))
	var row = map[rows - rows / 2]
	for i in HALF_WIDTH:
		if row[i] == GRASS:
			row[i] = STREET
	return map


func applyDifficulty() -> void:
	var bonus = Global.score / 100000.0
	NARROW_CHANCE = minf(NARROW_CHANCE + bonus, 0.2)
	BOAT_CHANCE = minf(BOAT_CHANCE + bonus, 0.15)
	HELICOPTER_CHANCE = minf(HELICOPTER_CHANCE + bonus, 0.15)
	JET_INTERVAL = maxi(JET_INTERVAL - bonus, 10)
	MOVING_ENEMY = minf(MOVING_ENEMY + bonus, 0.8)
	ISLAND_CHANCE = minf(ISLAND_CHANCE + bonus, 0.05)
	BRIDGE_INTERVAL = mini(100 + Global.score / 1000, 200)
	GRANDIR_CHANCE = maxf(GRANDIR_CHANCE - bonus, 0.01)
	FUEL_CHANCE = maxf(FUEL_CHANCE - bonus, 0.03)


func nextLine() -> Array:
	applyDifficulty()
	rowsSinceBridge += 1
	sinceLastJet += 1
	var line = makeLine(waterWidth)
	narrowManager()
	islandManager(line)
	var isBridge = bridgeManager(line)
	fuelManager(line)
	boatManager(line)
	helicopterMangaer(line)
	if isBridge:
		bridgeSnapshot = takeSnapshot()
	return line


# ---------- checkpoints ----------
func takeSnapshot() -> Dictionary:
	var data := { "state": rng.state }
	for key in SAVED:
		data[key] = get(key)
	data["sections"] = sections.duplicate()
	return data


func restoreSnapshot(data: Dictionary) -> void:
	rng.state = data["state"]
	for key in SAVED:
		set(key, data[key])
	sections = data["sections"].duplicate()

# ---------- row building ----------


func fuelManager(line: Array) -> void:
	if rng.randf() >= FUEL_CHANCE:
		return
	var free := findFreeSpaces(line)
	if free.is_empty():
		return
	line[free[rng.randi_range(0, free.size() - 1)]] = rng.randi_range(
		FUEL_DEPOT_LEFT,
		FUEL_DEPOT_RIGHT,
	)


func makeLine(waters: int) -> Array:
	var line = []
	line.resize(HALF_WIDTH)
	var walls = HALF_WIDTH - waters / 2
	for i in HALF_WIDTH:
		line[i] = GRASS if i < walls else WATER
	return line


func narrowManager() -> void:
	if isNarrowing:
		waterWidth = maxi(waterWidth - NARROW_SPEED, waterTarget)
		if waterWidth == waterTarget:
			isNarrowing = false
			if rng.randf() < GRANDIR_CHANCE:
				startWidening()
	elif isGrandir:
		waterWidth = mini(waterWidth + NARROW_SPEED, waterTarget)
		if waterWidth == waterTarget:
			isGrandir = false
	elif waterWidth <= MIN_WATER and rng.randf() < GRANDIR_CHANCE:
		startWidening()
	elif rng.randf() < NARROW_CHANCE:
		isNarrowing = true
		waterTarget = rng.randi_range(MIN_WATER, waterWidth)


func startWidening() -> void:
	isGrandir = true
	waterTarget = rng.randi_range(waterWidth, START_WIDTH)


func islandManager(line: Array) -> void:
	var maxSize = maxi(waterWidth / 2 - MIN_CHANNEL, 0)

	if isBridging:
		islandRowsLeft = 0

	if islandSize == 0 and islandRowsLeft == 0:
		if isBridging or maxSize == 0 or rng.randf() >= ISLAND_CHANCE:
			return
		islandRowsLeft = rng.randi_range(15, 40)
	if islandRowsLeft > 0:
		islandRowsLeft -= 1
		islandSize = maxi(islandSize + rng.randi_range(-1, 1), 1)
	else:
		islandSize = maxi(islandSize - 1, 0)

	islandSize = mini(islandSize, maxSize)
	for i in islandSize:
		line[HALF_WIDTH - 1 - i] = GRASS


func bridgeManager(line: Array) -> bool:
	if rowsSinceBridge > BRIDGE_INTERVAL:
		prepareBridge()

	if not isBridging or isNarrowing or islandSize > 0:
		return false

	for i in HALF_WIDTH:
		if line[i] == GRASS:
			line[i] = STREET
		elif line[i] == WATER:
			line[i] = BRIDGE
	isBridging = false
	return true


func prepareBridge() -> void:
	isBridging = true
	isGrandir = false
	isNarrowing = true
	waterTarget = MIN_WATER
	rowsSinceBridge = 0


func findFreeSpaces(line: Array) -> Array[int]:
	var free: Array[int] = []
	for i in line.size():
		if line[i] == WATER && hasRoom(line, i):
			free.append(i)
	return free


func boatManager(line: Array) -> void:
	if rng.randf() >= BOAT_CHANCE:
		return
	var free := findFreeSpaces(line)
	if not free.is_empty():
		var x = free[rng.randi_range(0, free.size() - 1)]
		line[x] = rng.randi_range(HELICOPTER_LEFT, HELICOPTER_RIGHT)


func helicopterMangaer(line: Array) -> void:
	if rng.randf() >= HELICOPTER_CHANCE:
		return
	var free := findFreeSpaces(line)
	if not free.is_empty():
		var x = free[rng.randi_range(0, free.size() - 1)]
		line[x] = rng.randi_range(BOAT_LEFT, BOAT_RIGHT)


func hasRoom(line: Array, col: int) -> bool:
	if col - BOAT_MARGIN < 0:
		return false

	var last = mini(col + BOAT_MARGIN, HALF_WIDTH - 1)
	for x in range(col - BOAT_MARGIN, last + 1):
		if line[x] == GRASS:
			return false
	return true
