extends RefCounted
## Shared colours, fonts, the theme, and small builders for the interface.
## Paperwork is cream paper with dark ink on a wooden desk. Buttons that use a
## time slot are inked in stamp red; free ones in plain ink.

const UiArt := preload("res://ui/art/ui_art.gd")

const BODY_FONT := preload("res://ui/fonts/Vollkorn.ttf")
const HEADING_FONT := preload("res://ui/fonts/IMFellEnglishSC.ttf")

# On dark wood: light text.
const BACKGROUND := Color(0.169, 0.129, 0.094)
const PANEL := Color(0.227, 0.176, 0.133)
const PANEL_BORDER := Color(0.353, 0.275, 0.204)
const ROW := Color(0.282, 0.220, 0.165)
const TEXT := Color(0.957, 0.918, 0.835)
const TEXT_FAINT := Color(0.808, 0.741, 0.620)
const WARN := Color(0.949, 0.718, 0.302)
const DANGER := Color(0.949, 0.459, 0.373)

# Paperwork: slips, forms, and reports in dark ink.
const PAPER := Color(0.937, 0.894, 0.788)
const PAPER_DARK := Color(0.886, 0.835, 0.718)
const PAPER_BORDER := Color(0.663, 0.584, 0.427)
const INK := Color(0.157, 0.122, 0.090)
const INK_FAINT := Color(0.408, 0.341, 0.255)
const INK_WARN := Color(0.584, 0.333, 0.0)
const INK_DANGER := Color(0.639, 0.149, 0.102)
const STAMP_RED := Color(0.659, 0.149, 0.122)
const RULE := Color(0.651, 0.580, 0.451, 0.55)

const FONT_SIZE := 15
const SMALL_SIZE := 13
const TITLE_SIZE := 16
const HEADING_SIZE := 22
## The stage is half as big again as the sizes above were written for
## (UXD-8), and no text is smaller than this on screen.
const FONT_SCALE := 1.5
const SMALLEST_TEXT := 18


## A font size written for the old 1280 by 720 picture, as it is on the
## 1920 by 1080 stage: text reads the same size as it did.
static func fs(size: float) -> int:
	return maxi(roundi(size * FONT_SCALE), SMALLEST_TEXT)


## A length written for the old picture, on the stage.
static func px(length: float) -> float:
	return roundf(length * FONT_SCALE)

## The clerk's own hand (UXD-7): everything the clerk fills in on a paper.
const HAND_FONT := preload("res://ui/fonts/Caveat.ttf")
## Blue-black ink, for the clerk's hand.
const HAND_INK := Color(0.106, 0.133, 0.243)
## Faded brown, for what is printed on a form: labels, rules, boxes.
const PRINT_FADED := Color(0.541, 0.435, 0.302)

static var _bold: FontVariation
static var _hand: FontVariation
static var _italic: FontVariation


static func bold_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = BODY_FONT
		_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 680}
	return _bold


## Speech bubbles, one opaque style a side (UX-C2): parchment for whoever
## the clerk talks with, tan for the clerk.
const SPEECH_PAPER := Color("f6eedb")
const CLERK_PAPER := Color("cfbd9b")
const SPEECH_EDGE := Color("2a2118")

static func hand_font() -> Font:
	if _hand == null:
		_hand = FontVariation.new()
		_hand.base_font = HAND_FONT
		_hand.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	return _hand


## A line in the clerk's hand. Caveat runs small, so it is set larger than
## print of the same size.
static func hand(text: String, font_size: int = FONT_SIZE) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_font_override("font", hand_font())
	out.add_theme_font_size_override("font_size", fs(font_size * 1.25))
	out.add_theme_color_override("font_color", HAND_INK)
	return out


## The body face, slanted: the one use of italics in speech, for a line the
## clerk reads as a lie (a line's "mark", Honesty.mark_for).
static func italic_font() -> Font:
	if _italic == null:
		_italic = FontVariation.new()
		_italic.base_font = BODY_FONT
		_italic.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	return _italic


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = BODY_FONT
	theme.default_font_size = fs(FONT_SIZE)
	theme.set_color("font_color", "Label", INK)

	_button_type(theme, "Button", INK, PAPER_DARK)
	theme.set_type_variation("StampButton", "Button")
	_button_type(theme, "StampButton", STAMP_RED, PAPER)
	theme.set_type_variation("BrassButton", "Button")
	_brass_type(theme)

	# Tick boxes in ink.
	for type: String in ["CheckBox"]:
		theme.set_icon("checked", type, UiArt.tick_box(true))
		theme.set_icon("unchecked", type, UiArt.tick_box(false))
		theme.set_icon("checked_disabled", type, UiArt.tick_box(true, true))
		theme.set_icon("unchecked_disabled", type, UiArt.tick_box(false, true))
		var plain := StyleBoxFlat.new()
		plain.bg_color = Color(0, 0, 0, 0)
		plain.set_content_margin_all(4)
		var lit := plain.duplicate() as StyleBoxFlat
		lit.bg_color = Color(INK, 0.07)
		lit.set_corner_radius_all(3)
		for state: String in ["normal", "pressed", "disabled"]:
			theme.set_stylebox(state, type, plain)
		for state: String in ["hover", "hover_pressed"]:
			theme.set_stylebox(state, type, lit)
		theme.set_stylebox("focus", type, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			theme.set_color(state, type, INK)
		theme.set_color("font_disabled_color", type, INK_FAINT)
		theme.set_constant("h_separation", type, 8)

	# Thin ink scroll bars.
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(INK, 0.35)
	grabber.set_corner_radius_all(3)
	grabber.set_content_margin_all(5)
	var grabber_hot := grabber.duplicate() as StyleBoxFlat
	grabber_hot.bg_color = Color(INK, 0.55)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.08)
	track.set_corner_radius_all(3)
	track.set_content_margin_all(3)
	theme.set_stylebox("grabber", "VScrollBar", grabber)
	theme.set_stylebox("grabber_highlight", "VScrollBar", grabber_hot)
	theme.set_stylebox("grabber_pressed", "VScrollBar", grabber_hot)
	theme.set_stylebox("scroll", "VScrollBar", track)
	theme.set_stylebox("scroll_focus", "VScrollBar", track)

	# Notes are written on paper.
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color(0.976, 0.949, 0.886)
	sheet.border_color = PAPER_BORDER
	sheet.set_border_width_all(1)
	sheet.set_corner_radius_all(2)
	sheet.set_content_margin_all(8)
	theme.set_stylebox("normal", "TextEdit", sheet)
	var sheet_focus := sheet.duplicate() as StyleBoxFlat
	sheet_focus.border_color = INK_FAINT
	theme.set_stylebox("focus", "TextEdit", sheet_focus)
	theme.set_color("font_color", "TextEdit", INK)
	theme.set_color("font_placeholder_color", "TextEdit", Color(INK_FAINT, 0.75))
	theme.set_color("caret_color", "TextEdit", INK)
	theme.set_color("selection_color", "TextEdit", Color(0.749, 0.616, 0.380, 0.5))

	# Tooltips are little slips of paper.
	var tip := style(PAPER, PAPER_BORDER, 8)
	tip.shadow_color = Color(0, 0, 0, 0.35)
	tip.shadow_size = 4
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", INK)
	theme.set_font_size("font_size", "TooltipLabel", fs(SMALL_SIZE))
	return theme


static func _button_type(theme: Theme, type: String, ink: Color, fill: Color) -> void:
	var styles := button_styles(ink, fill)
	for state: String in styles:
		theme.set_stylebox(state, type, styles[state])
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	theme.set_color("font_color", type, ink)
	theme.set_color("font_hover_color", type, ink)
	theme.set_color("font_focus_color", type, ink)
	theme.set_color("font_pressed_color", type, PAPER)
	theme.set_color("font_hover_pressed_color", type, PAPER)
	theme.set_color("font_disabled_color", type, Color(ink, 0.35))
	theme.set_font("font", type, bold_font())


## The look of an inked button in each state: a rounded outline on paper that
## fills with ink when pressed and fades when switched off.
static func button_styles(ink: Color, fill: Color) -> Dictionary:
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = Color(ink, 0.85)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 2
	normal.content_margin_bottom = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.darkened(0.08)
	hover.border_color = ink
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(ink, 0.9)
	pressed.border_color = ink
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(fill, 0.35)
	disabled.border_color = Color(ink, 0.25)
	return {"normal": normal, "hover": hover, "pressed": pressed, "hover_pressed": pressed, "disabled": disabled}


## Makes a stamp button slimmer than usual, for tight spots such as board notes.
static func slim(target: Button) -> void:
	var styles := button_styles(STAMP_RED, PAPER)
	for state: String in styles:
		var box: StyleBoxFlat = styles[state]
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 0
		box.content_margin_bottom = 1
		target.add_theme_stylebox_override(state, box)


## The brass button on the wooden beam: End Day and the month summary.
static func _brass_type(theme: Theme) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("c8902e")
	normal.border_color = Color("4a2f12")
	normal.set_border_width_all(2)
	normal.border_width_bottom = 4
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("e0aa45")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("a8741f")
	pressed.border_width_bottom = 2
	pressed.content_margin_top = 4
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("6e5a3a")
	disabled.border_color = Color("3a2a18")
	theme.set_stylebox("normal", "BrassButton", normal)
	theme.set_stylebox("hover", "BrassButton", hover)
	theme.set_stylebox("pressed", "BrassButton", pressed)
	theme.set_stylebox("hover_pressed", "BrassButton", pressed)
	theme.set_stylebox("disabled", "BrassButton", disabled)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "BrassButton", Color("2a1a0c"))
	theme.set_color("font_disabled_color", "BrassButton", Color("a8987a"))
	theme.set_font("font", "BrassButton", bold_font())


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


## A sheet of paper with a soft shadow, as if lying on the desk.
static func paper_style(margin: int = 8, color: Color = PAPER) -> StyleBoxFlat:
	var box := style(color, PAPER_BORDER, margin)
	box.set_corner_radius_all(2)
	box.shadow_color = Color(0, 0, 0, 0.32)
	box.shadow_size = 3
	box.shadow_offset = Vector2(1, 2)
	return box


static func paper(margin: int = 8) -> PanelContainer:
	var container := PanelContainer.new()
	container.add_theme_stylebox_override("panel", paper_style(margin))
	return container


static func label(text: String, color: Color = INK, font_size: int = 0) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_color_override("font_color", color)
	if font_size > 0:
		out.add_theme_font_size_override("font_size", fs(font_size))
	return out


## A label that wraps to the width of its container.
static func wrapped(text: String, color: Color = INK, font_size: int = 0) -> Label:
	var out := label(text, color, font_size)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


## A title in bold ink.
static func title(text: String, color: Color = INK, font_size: int = TITLE_SIZE) -> Label:
	var out := wrapped(text, color, font_size)
	out.add_theme_font_override("font", bold_font())
	return out


## A heading in the old-print face.
static func heading(text: String, color: Color = INK) -> Label:
	var out := label(text, color, HEADING_SIZE)
	out.add_theme_font_override("font", HEADING_FONT)
	return out


static func button(text: String, node_name: String = "") -> Button:
	var out := Button.new()
	out.text = text
	out.focus_mode = Control.FOCUS_NONE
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


## A pixel-art picture shown at its own size, crisp.
static func picture(texture: Texture2D) -> TextureRect:
	var out := TextureRect.new()
	out.texture = texture
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.stretch_mode = TextureRect.STRETCH_KEEP
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


## A thin ruled line across paper.
static func rule() -> Control:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## Removes and frees every child straight away, so rebuilt content never overlaps old.
static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func days(count: int) -> String:
	return "%d day" % count if count == 1 else "%d days" % count


static func condition_color(condition: String, on_paper: bool = true) -> Color:
	match condition:
		"Hurt":
			return INK_WARN if on_paper else WARN
		"Badly hurt":
			return INK_DANGER if on_paper else DANGER
	return INK_FAINT if on_paper else TEXT_FAINT


## "claims D", "on file E, claims D", or either with ", certified" once an
## exam has certified the rank on file.
static func rank_text(adventurer: Dictionary) -> String:
	var out := "claims %s" % adventurer["claimed_rank"]
	var on_file := str(adventurer.get("rank_on_file", ""))
	if not on_file.is_empty() and on_file != adventurer["claimed_rank"]:
		out = "on file %s, claims %s" % [on_file, adventurer["claimed_rank"]]
	if adventurer.get("examined", false):
		out += ", certified"
	return out


## A client's or applicant's mood word in a colour that shows how close they are to leaving:
## faint ink when patient, amber when restless, red when about to go.
static func mood_color(mood: String, on_paper: bool = true) -> Color:
	match mood:
		"Restless", "Fidgeting", "Prickly":
			return INK_WARN if on_paper else WARN
		"Losing patience", "Losing heart", "Fed up":
			return INK_DANGER if on_paper else DANGER
	return INK_FAINT if on_paper else TEXT_FAINT


## How warmly a tradesperson greets you: dark ink when warm, faint when
## friendly, amber when cool, red when wary.
static func attitude_color(attitude: String) -> Color:
	match attitude:
		"Warm":
			return INK
		"Cool":
			return INK_WARN
		"Wary":
			return INK_DANGER
	return INK_FAINT


## A tick box with a line of words, for picking things off a list on a form.
## A hover names a thing and nothing more (UX-F2): its first line, cut to
## forty characters.
static func tip(text: String) -> String:
	var line := text.get_slice("\n", 0).strip_edges()
	return line if line.length() <= 40 else line.left(39).strip_edges() + "\u2026"


static func tick(text: String, node_name: String, tooltip: String = "") -> BaseButton:
	var out: BaseButton = (load("res://ui/paper/tick_box.gd") as GDScript).new(text, node_name)
	out.tooltip_text = tip(tooltip)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


## A small caption in bold faint ink, over a list on a form.
## Where a thing lies, in words, for the stock ledger and hover lines (SIM-9).
static func room_name(room: String) -> String:
	return str({"desk": "On the desk", "counter": "On the counter", "armoury": "Armoury", "cellar": "Cellar",
		"magic_room": "Magic Room", "infirmary": "Infirmary", "own_room": "Your room"}.get(room, room.capitalize()))


static func caption(text: String) -> Label:
	var out := label(text, INK_FAINT, SMALL_SIZE)
	out.add_theme_font_override("font", bold_font())
	return out


## How an item behaves, in words: lent and returned, used up, or for selling.
static func item_kind_text(kind: String) -> String:
	match kind:
		"gear":
			return "Gear, lent and returned"
		"consumable":
			return "Used up on one quest"
		"healing":
			return "Healing, used up only if needed"
		"limb":
			return "A limb, fitted in the infirmary"
		"reagent":
			return "A reagent, used up reading under the glass"
	return "Loot, for selling"


## One small square button in thin ink, for picking a rank or a number on a
## form. The chosen one is dark ink with an amber letter. It never toggles
## itself: forms are redrawn from the simulation after every click.
static func rank_box(target: Button, chosen: bool) -> void:
	target.custom_minimum_size = Vector2(26, 0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := style(Color(1, 1, 1, 0.3), Color(INK, 0.6), 0)
		if chosen:
			box = style(INK, WARN, 0)
			box.set_border_width_all(2)
		elif state == "hover" or state == "hover_pressed" or state == "pressed":
			box.bg_color = Color(INK, 0.12)
		elif state == "disabled":
			box.border_color = Color(INK, 0.25)
		box.content_margin_left = 6
		box.content_margin_right = 6
		box.content_margin_top = 1
		box.content_margin_bottom = 2
		target.add_theme_stylebox_override(state, box)
	var ink := WARN if chosen else INK
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		target.add_theme_color_override(state, ink)
	target.add_theme_color_override("font_disabled_color", WARN if chosen else Color(INK, 0.35))


## The facts printed on a posted quest slip, one line each.
static func slip_facts(slip: Dictionary, today: int) -> Array[String]:
	var lines: Array[String] = []
	lines.append("For %s  ·  Party of %d recommended  ·  %s each way  ·  %s of work" % [
		slip["client_name"], slip["recommended_party_size"], days(int(slip["distance_days"])), days(int(slip["work_days"]))])
	lines.append("Client's estimate %s  ·  Tags: %s" % [slip["claimed_rank"], ", ".join(PackedStringArray(slip["visible_tags"]))])
	if not str(slip.get("road", "")).is_empty():
		lines.append(str(slip["road"]))
	lines.append("Fee %d copper  ·  %s  ·  Back in about %s" % [
		slip["reward"], deadline_text(slip, today), days(int(slip["trip_days"]))])
	return lines


## What the clerk wrote down from the client's own words, one line each.
static func note_lines(notes: Array) -> Array[String]:
	var lines: Array[String] = []
	for note: Variant in notes:
		lines.append("Noted: “%s”" % note)
	return lines


static func deadline_text(slip: Dictionary, today: int) -> String:
	if slip["deadline_day"] == null:
		return "No deadline"
	var deadline := int(slip["deadline_day"])
	var left := deadline - today
	if left == 0:
		return "Due today (day %d)" % deadline
	return "Due by day %d (%s left)" % [deadline, days(left)]


## What a debrief has taught you about a quest, each part on its own so the
## read slip prints it beside what it corrects (quest slip brief QS3,
## QB-11): "rank" ("really D-rank"), "party" ("a job for 3") and "hazards"
## (what was said of hidden hazards, a sentence), each "" until known;
## "hazard_list", the hidden hazards found.
static func truth_parts(slip: Dictionary) -> Dictionary:
	var out := {"rank": "", "party": "", "hazards": "", "hazard_list": []}
	if slip.has("true_rank"):
		out["rank"] = "really %s-rank" % slip["true_rank"]
	if slip.has("hidden_hazards"):
		var hazards: Array = slip["hidden_hazards"]
		out["hazard_list"] = hazards
		if not slip.get("hazards_reported", true):
			out["hazards"] = "Nothing said about any hazard."
		elif hazards.is_empty():
			out["hazards"] = "No hidden hazard."
		else:
			out["hazards"] = "Hidden hazard: %s." % ", ".join(PackedStringArray(hazards))
	if slip.has("true_party_size"):
		out["party"] = "a job for %d" % slip["true_party_size"]
	return out


## What a debrief has taught you about a quest, or "" if it has told you
## nothing yet. Each fact shows once the party was asked about it.
static func known_truth(slip: Dictionary) -> String:
	var parts: Array[String] = []
	if slip.has("true_rank"):
		parts.append("really %s-rank" % slip["true_rank"])
	if slip.has("hidden_hazards"):
		var hazards: Array = slip["hidden_hazards"]
		if not slip.get("hazards_reported", true):
			parts.append("nothing said about any hazard")
		elif hazards.is_empty():
			parts.append("no hidden hazard")
		else:
			parts.append("hidden hazard: %s" % ", ".join(PackedStringArray(hazards)))
	if slip.has("true_party_size"):
		parts.append("a job for %d" % slip["true_party_size"])
	if parts.is_empty():
		return ""
	return "From the debrief: %s." % ", ".join(PackedStringArray(parts))


## Words someone says, in curly quotes. Any title they quote inside it gets
## single quotes, so the marks never double up.
static func speech(text: String) -> String:
	var out := ""
	var opening := true
	for character: String in text:
		if character == "\"":
			out += "‘" if opening else "’"
			opening = not opening
		else:
			out += character
	return "“%s”" % out


## The text with a line break wherever the next word would pass `wide`, at
## this size on the stage (already through fs()). For a label that must know
## its own size at once: one that wraps itself cannot say its height before
## it has its width.
static func in_lines(text: String, wide: float, stage_size: int, font: Font = BODY_FONT) -> String:
	var lines := PackedStringArray()
	for paragraph: String in text.split("\n"):
		var line := ""
		for word: String in paragraph.split(" "):
			var longer := word if line.is_empty() else "%s %s" % [line, word]
			if not line.is_empty() and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, stage_size).x > wide:
				lines.append(line)
				line = word
			else:
				line = longer
		lines.append(line)
	return "\n".join(lines)


## The space a label leaves between its lines, set on every label whose
## height is worked out from the font before it is shown.
const LINE_SPACING := 3


## How tall words stand when wrapped to a width in a label: the font's own
## measure, and the space the label leaves between lines, which the font's
## measure leaves out (so the last of many lines would pass the foot).
static func wrapped_height(text: String, font: Font, stage_size: int, wide: float) -> float:
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, stage_size).y
	var lines := maxi(1, roundi(tall / maxf(1.0, font.get_height(stage_size))))
	return ceilf(tall) + float((lines - 1) * LINE_SPACING)


## A dark band behind a line of narration, so it reads over any backdrop
## and is plainly not a speech bubble: no border, no corners, no tail.
static func narration_band() -> StyleBoxFlat:
	var band := StyleBoxFlat.new()
	band.bg_color = Color(0.09, 0.06, 0.04, 0.8)
	band.content_margin_left = 12
	band.content_margin_right = 12
	band.content_margin_top = 5
	band.content_margin_bottom = 5
	return band
