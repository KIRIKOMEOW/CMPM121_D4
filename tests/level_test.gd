extends "res://tests/test_case.gd"


func test_all_levels_can_be_parsed() -> void:
	var count := 0

	for file in DirAccess.get_files_at("res://levels"):
		if file.get_extension() != "txt":
			continue

		var text := FileAccess.get_file_as_string("res://levels/" + file)
		var board := Level.parse(text)
		assert_true(board != null)
		count += 1

	assert_true(count >= 3)


func test_invalid_levels_are_rejected() -> void:
	assert_eq(Level.parse(""), null)
	assert_eq(Level.parse("####\n#.#"), null)
	assert_eq(Level.parse("####\n#x.#\n####"), null)


func test_all_levels_are_playable() -> void:
	for file in DirAccess.get_files_at("res://levels"):
		if file.get_extension() != "txt":
			continue

		var text := FileAccess.get_file_as_string("res://levels/" + file)
		var board := Level.parse(text)

		assert_true(board != null)
		if board == null:
			continue

		var session := Session.new(board.size, 12345, board)

		for cell in session.dragon.body:
			assert_true(not board.is_solid(cell))

		var head := session.dragon.body[0]
		assert_true(not board.is_solid(head + session.dragon.heading))
		assert_true(not board.is_solid(session.food))
		assert_true(not session.dragon.body.has(session.food))

		_check_connectivity(board, head)


func _check_connectivity(board: Board, start: Vector2i) -> void:
	var pending: Array[Vector2i] = [start]
	var visited := {}
	visited[start] = true

	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()

		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + direction

			if board.is_solid(next) or visited.has(next):
				continue

			visited[next] = true
			pending.append(next)

	for cell in board.tiles:
		if not board.is_solid(cell):
			assert_true(visited.has(cell))
