## Engine adapter: keeps the clock, passes keys to the Session, and draws what it holds.
## It never decides rules: those live in core/session.gd.
extends Node3D

const GRID := Vector2i(48, 48)  # your call: bigger grids make the dragon feel finer
const TICK_SECONDS := 0.1
const CAMERA_HEIGHT := 18.0
const CAMERA_MARGIN := 1.2
const WASD := {
	KEY_W: Vector2i.UP,
	KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN,
	KEY_D: Vector2i.RIGHT,
}
const DIRECTIONS := {
	"ui_up": Vector2i.UP,
	"ui_down": Vector2i.DOWN,
	"ui_left": Vector2i.LEFT,
	"ui_right": Vector2i.RIGHT,
}

var session: Session
var level_files: PackedStringArray = []
var level_index := 0
var level_name := "Default Arena"
var stage: Node3D
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var score_label := Label.new()
var status_label := Label.new()
var food_instance := MeshInstance3D.new()
var _clock := 0.0


func _ready() -> void:
	_load_levels()
	session = _create_session()
	_connect_sounds()
	meshes = Stage.load_kit()
	add_child(camera)
	_build_stage()
	get_viewport().size_changed.connect(_frame_board)
	_build_ui()
	food_instance.mesh = meshes["food"]
	add_child(food_instance)
	_draw_dragon()
	_draw_food()


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if WASD.has(event.keycode):
				session.turn(WASD[event.keycode])
				return

			if event.keycode == KEY_R:
				_restart()
				return

			if event.keycode == KEY_N and not level_files.is_empty():
				level_index = (level_index + 1) % level_files.size()
				_restart()
				return

	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.turn(DIRECTIONS[action])


func _process(delta: float) -> void:
	if session.started and not session.game_over:
		_clock += delta
		while _clock >= TICK_SECONDS and not session.game_over:
			_clock -= TICK_SECONDS
			session.tick()
			_draw_dragon()
			_draw_food()

	_update_ui()


## Sky, light, and tiles live in app/stage.gd.
func _build_stage() -> void:
	if is_instance_valid(stage):
		remove_child(stage)
		stage.queue_free()

	stage = Stage.new(session.board.tiles, meshes)
	add_child(stage)
	_frame_board()


## Fit the entire board in a top-down view.
func _frame_board() -> void:
	var board_size := session.board.size
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x, 1.0) / maxf(viewport_size.y, 1.0)

	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.position = Vector3(board_size.x / 2.0, CAMERA_HEIGHT, board_size.y / 2.0)
	camera.rotation_degrees = Vector3(-90, 0, 0)
	camera.size = maxf(board_size.y, board_size.x / aspect) * CAMERA_MARGIN


func _draw_dragon() -> void:
	var body := session.dragon.body
	while segments.size() < body.size():
		var segment := MeshInstance3D.new()
		add_child(segment)
		segments.append(segment)
	var placed := Kit.layout(body)
	for i in segments.size():
		var segment := segments[i]
		segment.visible = i < body.size()
		if not segment.visible:
			continue
		var cell := body[i]
		segment.mesh = meshes[Kit.Piece.keys()[placed[i][0]].to_lower()]
		segment.position = _center(cell)
		segment.rotation.y = placed[i][1] * PI / 2


func _draw_food() -> void:
	food_instance.visible = session.food != Vector2i(-1, -1)
	food_instance.position = _center(session.food)


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)


## Game UI
func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	ui.add_child(score_label)
	score_label.position = Vector2(20, 20)
	score_label.add_theme_font_size_override("font_size", 28)

	ui.add_child(status_label)
	status_label.position = Vector2(20, 60)
	status_label.add_theme_font_size_override("font_size", 24)

	_update_ui()


func _update_ui() -> void:
	score_label.text = "Score: %d | %s" % [session.score, level_name]

	if session.game_over:
		status_label.text = (
			"Game Over\nFinal Score: %d\nPress R to restart\nPress N for next level" % session.score
		)
	elif not session.started:
		status_label.text = "Use WASD or arrow keys to start and steer\nPress N for next level"
	else:
		status_label.text = ""


func _restart() -> void:
	session = _create_session()
	_connect_sounds()
	_clock = 0.0
	_build_stage()
	_draw_dragon()
	_draw_food()
	_update_ui()


func _load_levels() -> void:
	for file in DirAccess.get_files_at("res://levels"):
		if file.get_extension() == "txt":
			level_files.append(file)

	level_files.sort()


func _create_session() -> Session:
	if not level_files.is_empty():
		var file := level_files[level_index]
		var text := FileAccess.get_file_as_string("res://levels/" + file)
		var board := Level.parse(text)

		if board != null:
			level_name = file.get_basename().replace("_", " ").capitalize()
			return Session.new(board.size, 12345, board)

	level_name = "Default Arena"
	push_error("Could not load a text level.")
	return Session.new(GRID)


func _connect_sounds() -> void:
	session.run_started.connect($PowerOn.play)
	session.energy_collected.connect($Recharge.play)
	session.crashed.connect($Crash.play)
