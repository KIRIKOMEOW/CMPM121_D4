## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted

signal run_started
signal energy_collected
signal crashed

var board: Board
var dragon: Dragon
var food := Vector2i(-1, -1)
var score := 0
var started := false
var game_over := false

var rng := RandomNumberGenerator.new()


func _init(grid_size: Vector2i, seed: int = 12345, level_board: Board = null) -> void:
	board = level_board if level_board != null else Board.bordered(grid_size)
	dragon = Dragon.new(board.size)
	rng.seed = seed
	place_food()


## Place energy food on a free, non-solid cell.
func place_food() -> void:
	var free_cells: Array[Vector2i] = []

	for x in board.size.x:
		for y in board.size.y:
			var cell := Vector2i(x, y)
			if not board.is_solid(cell) and not dragon.body.has(cell):
				free_cells.append(cell)

	if free_cells.is_empty():
		food = Vector2i(-1, -1)
		return

	food = free_cells[rng.randi_range(0, free_cells.size() - 1)]


func turn(direction: Vector2i) -> void:
	if game_over:
		return
	if not started:
		started = true
		run_started.emit()
	dragon.turn(direction)


## Advance the dragon, check collisions, and collect energy.
func tick() -> void:
	if not started or game_over:
		return

	var old_tail: Vector2i = dragon.body.back()
	var old_heading := dragon.heading
	dragon.tick()
	var head := dragon.body[0]

	if board.is_solid(head) or dragon.body.find(head, 1) != -1:
		game_over = true
		dragon.body.pop_front()
		dragon.body.append(old_tail)
		dragon.heading = old_heading
		crashed.emit()
		return

	if head == food:
		dragon.body.append(old_tail)
		score += 1
		place_food()
		energy_collected.emit()
