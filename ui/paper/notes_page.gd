extends "res://ui/paper/blank.gd"
## A ruled page of notes in the clerk's hand (UXD-7), as in a file. It is a
## Blank with many lines; a file with more notes than a page holds lays a
## second one after it (notes_pages()).

const PAGE_LINES := 12


func _init(node_name: String = "Notes", limit: int = 0) -> void:
	super(node_name, limit)
	lines = PAGE_LINES


## Whether the text has reached the foot of this page.
func is_full() -> bool:
	return written_lines().size() >= lines
