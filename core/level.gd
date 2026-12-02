## Converts text layouts into boards.
class_name Level
extends RefCounted

const LEGEND := {
	".": "floor",
	"#": "wall",
}


static func parse(text: String) -> Board:
	var rows := text.replace("\r\n", "\n").strip_edges().split("\n")
	var width := rows[0].length()

	if width == 0:
		return null

	var board := Board.new()
	board.size = Vector2i(width, rows.size())

	for y in rows.size():
		var row := rows[y]

		if row.length() != width:
			return null

		for x in width:
			var symbol := row[x]

			if not LEGEND.has(symbol):
				return null

			board.tiles[Vector2i(x, y)] = LEGEND[symbol]

	return board
