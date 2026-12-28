class_name MapGenerator
extends RefCounted
# Decides what each row of the river contains

# cell values
const GRASS = 0
const WATER = 1
const BOAT_LEFT = 2
const BOAT_RIGHT = 3
const BRIDGE = 4

# settings
const HALF_WIDTH = 32
const MIN_WATER = 15
const START_WIDTH = 50
const NARROW_SPEED = 1
const NARROW_CHANCE = 0.3
const GRANDIR_CHANCE = 0.15
const BOAT_CHANCE = 0.15
const ISLAND_CHANCE = 0.5
const BRIDGE_INTERVAL = 100
const BOAT_MARGIN = 3

const SAVED = [
	"waterWidth",
	"waterTarget",
	"isNarrowing",
	"isGrandir",
	"isIsland",
	"islandWidth",
	"islandRow",
	"isBridging",
	"rowsSinceBridge",
]

var rng := RandomNumberGenerator.new()

# river
var waterWidth := START_WIDTH
var waterTarget := START_WIDTH
var isNarrowing := false
var isGrandir := false

# island
var isIsland := false
var islandWidth := 0
var islandRow := 0

# bridge
var isBridging := false
var rowsSinceBridge := 0
var bridgeSnapshot := { } # state just before the last bridge row


# ---------- public ----------
func startMap(rows: int) -> Array:
	var map = []
	for i in rows:
		map.append(makeLine(waterWidth))
	return map


func nextLine() -> Array:
	var before := takeSnapshot()
	rowsSinceBridge += 1
	var line = makeLine(waterWidth)
	narrowManager()
	islandManager(line)
	if bridgeManager(line):
		bridgeSnapshot = before
	boatManager(line)
	return line


# ---------- checkpoints ----------
func takeSnapshot() -> Dictionary:
	var data := { "state": rng.state }
	for key in SAVED:
		data[key] = get(key)
	return data


func restoreSnapshot(data: Dictionary) -> void:
	rng.state = data["state"]
	for key in SAVED:
		set(key, data[key])


# ---------- row building ----------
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
	if isIsland:
		fillIsland(line)
	elif MIN_WATER < waterWidth / 2 and rng.randf() < ISLAND_CHANCE:
		var islandWater = rng.randi_range(MIN_WATER, waterWidth / 2)
		islandWidth = waterWidth - 2 * islandWater
		islandRow = 1
		isIsland = true
		fillIsland(line)


func fillIsland(line: Array) -> void:
	var size := 0
	if islandRow <= islandWidth / 2:
		size = islandRow
	elif islandRow < islandWidth:
		size = islandWidth - islandRow
	else:
		isIsland = false
		return

	for i in size:
		line[HALF_WIDTH - 1 - i] = GRASS
	islandRow += 1


# returns true if this row became a bridge
func bridgeManager(line: Array) -> bool:
	if rowsSinceBridge > BRIDGE_INTERVAL:
		prepareBridge()

	if not isBridging or isNarrowing:
		return false

	for i in HALF_WIDTH:
		if line[i] == WATER:
			line[i] = BRIDGE
	isBridging = false
	return true


func prepareBridge() -> void:
	isBridging = true
	isGrandir = false
	isNarrowing = true
	waterTarget = MIN_WATER
	rowsSinceBridge = 0


func boatManager(line: Array) -> void:
	if rng.randf() >= BOAT_CHANCE:
		return

	var free: Array[int] = []
	for i in line.size():
		if hasRoom(line, i):
			free.append(i)

	if not free.is_empty():
		var x = free[rng.randi_range(0, free.size() - 1)]
		line[x] = rng.randi_range(BOAT_LEFT, BOAT_RIGHT)


func hasRoom(line: Array, col: int) -> bool:
	for i in range(col - BOAT_MARGIN, col + BOAT_MARGIN + 1):
		if i < 0:
			return false
		var x = mini(i, HALF_WIDTH * 2 - 1 - i)
		if line[x] != WATER:
			return false
	return true
