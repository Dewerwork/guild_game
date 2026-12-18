extends Control
## The sheet card (desk build brief DB-5): a card 120 by 136 art pixels with
## a person's name, class and rank, and their skills with levels as the
## file's sheet writes them, proven in ink and claimed in the clerk's hand
## (K0). It is the face of a folder lying closed on the desk, and the thing
## that joins a party (DS6). Readable where it lies: it fits the desk.
##
## Reads adventurer_view() (file_view()) only.

const UiKit := preload("res://ui/ui_kit.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const P := preload("res://ui/art/palette.gd")

## The card's size in art pixels, and on screen.
const ART := Vector2i(120, 136)
const SIZE := Vector2(ART) * Pixel.SCALE
const MARGIN := 18.0
## In the party row each file lies over the right 13 art pixels of the file
## to its left (quest slip QB-12): the words keep 5 art pixels further in on
## the right, out from under it.
const UNDER := 5.0 * Pixel.SCALE
const PRINT := 15
## The red rule under the name, in art rows: below the name's line, never
## through it.
const RULE_ROW := 18

var adventurer_id: String = ""
var _lines: VBoxContainer


func _init() -> void:
	name = "SheetCard"
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var paper := TextureRect.new()
	paper.name = "Card"
	paper.texture = _plain()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	_lines = VBoxContainer.new()
	_lines.name = "Lines"
	_lines.position = Vector2(MARGIN, MARGIN)
	_lines.size = SIZE - Vector2(MARGIN, MARGIN) * 2.0 - Vector2(UNDER, 0)
	_lines.add_theme_constant_override("separation", 3)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lines)


static var _plain_card: Texture2D = null


## The card itself: a sheet with a red rule under where the name goes.
static func _plain() -> Texture2D:
	if _plain_card == null:
		var img := Pixel.blank(ART.x, ART.y)
		Pixel.blend_rect(img, 1, 1, ART.x - 1, ART.y - 1, Color(0, 0, 0, 0.28))
		Pixel.rect(img, 0, 0, ART.x - 1, ART.y - 1, DeskArt.PAPER)
		Pixel.hline(img, 0, ART.y - 2, ART.x - 1, DeskArt.PAPER_SHADE)
		Pixel.frame(img, 0, 0, ART.x - 1, ART.y - 1, DeskArt.PAPER_EDGE)
		Pixel.hline(img, 5, RULE_ROW, ART.x - 11, P.RED_1)
		_plain_card = Pixel.texture(Pixel.scaled(img))
	return _plain_card


## Writes the card from adventurer_view(): the name, the class and rank,
## then a line for each tag of skills with what the file knows of them.
func show_adventurer(adventurer: Dictionary) -> void:
	adventurer_id = str(adventurer.get("id", ""))
	UiKit.clear(_lines)
	var name_line := UiKit.label(str(adventurer.get("name", "")), UiKit.INK, 19)
	name_line.name = "Name"
	name_line.add_theme_font_override("font", UiKit.bold_font())
	name_line.clip_text = true
	name_line.custom_minimum_size.x = _lines.size.x
	_lines.add_child(name_line)
	var under_rule := Control.new()
	under_rule.custom_minimum_size = Vector2(0, 6)
	_lines.add_child(under_rule)
	var rank := str(adventurer.get("rank_on_file", ""))
	var standing := UiKit.label("%s, %s" % [adventurer.get("class", ""), rank if not rank.is_empty() else "unrated"],
		UiKit.STAMP_RED if bool(adventurer.get("examined", false)) else UiKit.INK_FAINT, PRINT)
	standing.name = "Standing"
	standing.clip_text = true
	standing.custom_minimum_size.x = _lines.size.x
	_lines.add_child(standing)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_lines.add_child(gap)
	for row: Dictionary in adventurer.get("skills", []):
		var known: Array = (row["skills"] as Array).filter(func(skill: Dictionary) -> bool:
			return str(skill["state"]) in ["proven", "claimed"])
		if known.is_empty():
			continue
		var tag := UiKit.label("%s:" % row["tag"], UiKit.INK_FAINT, PRINT - 2)
		_lines.add_child(tag)
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 9)
		line.custom_minimum_size.x = _lines.size.x
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for skill: Dictionary in known:
			var words := "%s %d" % [skill["name"], int(skill["level"])]
			var written := UiKit.label(words, UiKit.INK, PRINT) if str(skill["state"]) == "proven" else UiKit.hand(words, PRINT)
			written.name = "Skill_%s" % str(skill["name"]).validate_node_name()
			line.add_child(written)
		_lines.add_child(line)
