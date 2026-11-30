extends RefCounted
## Shared colours, sizes, and small builders for the placeholder interface.
## Plain panels and Godot's default font, until the pixel art arrives.

# The desk: dark wood panels with light text.
const BACKGROUND := Color(0.169, 0.129, 0.094)
const PANEL := Color(0.227, 0.176, 0.133)
const PANEL_BORDER := Color(0.353, 0.275, 0.204)
const ROW := Color(0.282, 0.220, 0.165)
const TEXT := Color(0.937, 0.902, 0.827)
const TEXT_FAINT := Color(0.725, 0.663, 0.549)
const WARN := Color(0.878, 0.643, 0.227)
const DANGER := Color(0.878, 0.388, 0.310)

# Paperwork: slips, forms, and reports in dark ink.
const PAPER := Color(0.918, 0.875, 0.776)
const PAPER_BORDER := Color(0.718, 0.643, 0.486)
const INK := Color(0.165, 0.129, 0.094)
const INK_FAINT := Color(0.420, 0.353, 0.263)
const INK_WARN := Color(0.604, 0.357, 0.0)
const INK_DANGER := Color(0.639, 0.149, 0.102)

const FONT_SIZE := 14
const SMALL_SIZE := 12
const TITLE_SIZE := 16
const HEADING_SIZE := 18


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	return theme


static func style(color: Color, border: Color, margin: int = 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.set_content_margin_all(margin)
	return box


static func panel(color: Color = PANEL, border: Color = PANEL_BORDER, margin: int = 8) -> PanelContainer:
	var container := PanelContainer.new()
	container.add_theme_stylebox_override("panel", style(color, border, margin))
	return container


static func paper(margin: int = 8) -> PanelContainer:
	return panel(PAPER, PAPER_BORDER, margin)


static func label(text: String, color: Color = TEXT, font_size: int = 0) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_color_override("font_color", color)
	if font_size > 0:
		out.add_theme_font_size_override("font_size", font_size)
	return out


## A label that wraps to the width of its container.
static func wrapped(text: String, color: Color = TEXT, font_size: int = 0) -> Label:
	var out := label(text, color, font_size)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


static func heading(text: String) -> Label:
	return label(text, TEXT, HEADING_SIZE)


static func button(text: String, node_name: String = "") -> Button:
	var out := Button.new()
	out.text = text
	if not node_name.is_empty():
		out.name = node_name
	return out


static func vbox(separation: int = 6) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", separation)
	return out


static func hbox(separation: int = 8) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", separation)
	return out


static func spacer() -> Control:
	var out := Control.new()
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


## A vertical scroll area whose single child is a VBoxContainer that fills its width.
static func scroll_list(separation: int = 6) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := vbox(separation)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return scroll


## Removes and frees every child straight away, so rebuilt content never overlaps old.
static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func days(count: int) -> String:
	return "%d day" % count if count == 1 else "%d days" % count


static func condition_color(condition: String, on_paper: bool = false) -> Color:
	match condition:
		"Hurt":
			return INK_WARN if on_paper else WARN
		"Badly hurt":
			return INK_DANGER if on_paper else DANGER
	return INK_FAINT if on_paper else TEXT_FAINT


## A client's mood word in a colour that shows how close they are to leaving.
static func mood_color(mood: String, on_paper: bool = false) -> Color:
	match mood:
		"Restless":
			return INK_WARN if on_paper else WARN
		"Losing patience":
			return INK_DANGER if on_paper else DANGER
	return INK_FAINT if on_paper else TEXT_FAINT


## The facts printed on a posted quest slip, one line each.
static func slip_facts(slip: Dictionary, today: int) -> Array[String]:
	var lines: Array[String] = []
	lines.append("For %s  ·  Party of %d recommended  ·  %s each way  ·  %s of work" % [
		slip["client_name"], slip["recommended_party_size"], days(int(slip["distance_days"])), days(int(slip["work_days"]))])
	lines.append("Client's estimate %s  ·  Tags: %s" % [slip["claimed_rank"], ", ".join(PackedStringArray(slip["visible_tags"]))])
	lines.append("Fee %d copper  ·  %s  ·  Back in about %s" % [
		slip["reward"], deadline_text(slip, today), days(int(slip["trip_days"]))])
	return lines


## What the clerk wrote down from the client's own words, one line each.
static func note_lines(notes: Array) -> Array[String]:
	var lines: Array[String] = []
	for note: Variant in notes:
		lines.append("Noted: \"%s\"" % note)
	return lines


static func deadline_text(slip: Dictionary, today: int) -> String:
	if slip["deadline_day"] == null:
		return "No deadline"
	var deadline := int(slip["deadline_day"])
	var left := deadline - today
	if left == 0:
		return "Due today (day %d)" % deadline
	return "Due by day %d (%s left)" % [deadline, days(left)]


## What a debrief has taught you about a quest, or "" if it has not been debriefed.
static func known_truth(slip: Dictionary) -> String:
	if not slip.has("true_rank"):
		return ""
	var hazards: Array = slip["hidden_hazards"]
	var hazard_text := "no hidden hazard"
	if not hazards.is_empty():
		hazard_text = "hidden hazard: %s" % ", ".join(PackedStringArray(hazards))
	return "From the debrief: really %s-rank, %s, a job for %d." % [slip["true_rank"], hazard_text, slip["true_party_size"]]
