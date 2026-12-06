extends "res://ui/paper/paper.gd"
## The outgoing clerk's crib book (onboarding build brief 8.3): one page for
## each thing she taught, in order, in her hand and not the clerk's. It lies
## in the drawer under the desk from the first day, gains pages as lessons
## finish, and stays for good once she has gone.

## Her writing: the body face slanted, at the size of the clerk's hand.
const HAND_SIZE := PRINT_SIZE * 1.25
const HER_INK := Color("3b2f55")


func _init() -> void:
	super("ledger")
	name = "CribBookPaper"


## Opens the book on the pages of onboarding_view()["crib"].
func open_book(pages: Array) -> void:
	show_pages(pages)
	open()


## Writes the book: on opening, and again while it lies open.
func show_pages(pages: Array) -> void:
	var at := page
	clear()
	if pages.is_empty():
		body.add_child(_written("Nothing written yet.", UiKit.INK_FAINT, HAND_SIZE))
	for i: int in range(pages.size()):
		var entry: Dictionary = pages[i]
		if i > 0:
			start_page()
		var title := _written(str(entry["title"]), HER_INK, HAND_SIZE * 1.3)
		title.name = "CribTitle_%d" % i
		body.add_child(title)
		body.add_child(rule())
		for paragraph: String in str(entry["text"]).split("\n", false):
			var text := _written(paragraph, HER_INK, HAND_SIZE)
			text.add_to_group(Page.FLOWS)
			body.add_child(text)
		# How it is done, a step to a line, so the book is a how-to once
		# she has gone.
		var steps: Array = entry.get("steps", [])
		for line_at: int in range(steps.size()):
			var step := _written("%d. %s" % [line_at + 1, str(steps[line_at])], UiKit.INK, HAND_SIZE * 0.9)
			step.name = "CribStep_%d_%d" % [i, line_at]
			step.add_to_group(Page.FLOWS)
			body.add_child(step)
	if visible:
		lay_out()
		turn_to(at)


func _written(text: String, ink: Color, font_size: float) -> Label:
	var out := UiKit.wrapped(text, ink, 0)
	out.add_theme_font_override("font", UiKit.italic_font())
	out.add_theme_font_size_override("font_size", UiKit.fs(font_size))
	return out
