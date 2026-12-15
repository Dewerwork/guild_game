extends "res://ui/paper/paper.gd"
## One of the clerk's two books at the desk (dispatch puzzle K5b; brief
## 10.5): the Bestiary or the Book of Perils, a book of facing pages, kept
## in the drawer under the desk beside the tracking book and its field notes.
##
## The first page is the book's title and its contents. Then a page for each
## entry, in order of name, with an empty plate at the top and the entry's
## name under it, then its rows: what the copy printed in book type, what the
## clerk learned in the clerk's hand with the day and where from in small
## writing under it, and a ruled blank for each field the copy does not show
## yet. Then the indexes (names, signs, and in the Book of Perils places),
## every line a link to the entries it names; in the Bestiary, the rules for
## turning a client's facts into lines come last.
##
## Letter tabs stand down the right edge, one for each letter a name starts
## with, each turning to that letter's first page. Two ribbon bookmarks lie
## in the top margin: one not in the book is laid in at the pages shown; one
## in the book turns to its pages; one in the pages shown is taken out.
## Where they lie is kept in the layout record by Main (`ribbons`), by the
## name of the block its pages start with, so a ribbon holds as the book
## grows.
##
## While a trader who copies pages is in town (the Collegium's, K-37), an
## entry the copy does not yet show in full has a line to buy its page.
##
## Reads only view()["books"][book].

## The clerk asks to buy an entry's copied page from a trader.
signal page_wanted(trader_id: String, book: String, id: String)
## A ribbon was laid in or taken out: `marks` holds each ribbon's block
## name, "" for one not in the book.
signal ribbons_moved(book: String, marks: Array)

const RIBBONS := 2
## Each ribbon's colour, and where it lies across the top margin.
const RIBBON_COLOURS := [Color("8f2a22"), Color("2f5d3a")]
const RIBBON_AT := [0.42, 0.54]
const RIBBON_SIZE := Vector2(18, 30)
## A letter tab, standing in the right margin.
const TAB_SIZE := Vector2(30, 24)
const PLATE_HEIGHT := 132.0

## "bestiary" or "perils".
var book: String = ""
## The book as last shown, from the view.
var _shown: Dictionary = {}
## Block name -> the block, for links, tabs and ribbons.
var _anchors: Dictionary = {}
## Letter -> the name of the first entry under it.
var _letters: Dictionary = {}
## Each ribbon's block name, "" when it is not in the book.
var _ribbon_marks: Array = ["", ""]
var _tabs: Control
var _ribbons: Array[Button] = []
## With the campaign over, nothing is bought.
var campaign_over: bool = false
## The block go_to last turned to: until the pages settle (a book written
## this frame is measured again over the next few), each laying out turns
## to it again, unless the clerk turns a page by hand meanwhile.
var _settle_to: String = ""
var _turning: bool = false


func _init(which: String = "bestiary") -> void:
	super("ledger")
	book = which
	name = "Bestiary" if which == "bestiary" else "BookOfPerils"
	_tabs = Control.new()
	_tabs.name = "LetterTabs"
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tabs)
	for i: int in RIBBONS:
		var ribbon := Button.new()
		ribbon.name = "Ribbon%d" % i
		ribbon.focus_mode = Control.FOCUS_NONE
		ribbon.custom_minimum_size = RIBBON_SIZE
		ribbon.size = RIBBON_SIZE
		ribbon.pressed.connect(_on_ribbon.bind(i))
		add_child(ribbon)
		_ribbons.append(ribbon)
	page_turned.connect(func(_index: int) -> void:
		if not _turning:
			_settle_to = ""
		_show_ribbons())
	body.laid_out.connect(_on_laid_out)


## Opens the book at its first pages, or at `id`'s page.
func open_book(view: Dictionary, id: String = "") -> void:
	show_view(view)
	open()
	if not id.is_empty():
		go_to("Entry_" + id)


## Where the ribbons lie, as the layout record keeps them.
func set_ribbons(marks: Array) -> void:
	_ribbon_marks = ["", ""]
	for i: int in mini(marks.size(), RIBBONS):
		_ribbon_marks[i] = str(marks[i])
	_show_ribbons()


func ribbons() -> Array:
	return _ribbon_marks.duplicate()


## Empties the book, as a paper empties, with what pointed into it. A
## block go_to is turning to is looked for again in the book written next.
func clear() -> void:
	super()
	_anchors.clear()
	_letters.clear()


## Put away, it forgets where go_to was turning.
func close() -> void:
	_settle_to = ""
	super()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear()
	_shown = ((view.get("books", {}) as Dictionary).get(book, {}) as Dictionary)
	campaign_over = bool(view.get("campaign_over", false))
	_contents()
	for entry: Dictionary in _shown.get("entries", []):
		_entry_page(entry)
	for index: Dictionary in _shown.get("indexes", []):
		_index_pages(index)
	var rules: Array = _shown.get("rules", [])
	if not rules.is_empty():
		start_page()
		_anchor(add_section("Rules"), "Rules")
		for line: Variant in rules:
			add_text(str(line), "small")
	_letter_tabs()
	_show_ribbons()


## Turns to the pages that hold a block, by its name. Returns whether it is
## in the book.
func go_to(block_name: String) -> bool:
	var block: Control = _anchors.get(block_name)
	if block == null:
		return false
	_settle_to = block_name
	lay_out()
	_turn_quietly(body.page_of(block))
	return true


func _on_laid_out() -> void:
	var block: Control = _anchors.get(_settle_to) if not _settle_to.is_empty() else null
	if block != null and is_instance_valid(block) and body.page_of(block) >= 0 and body.page_of(block) != page:
		_turn_quietly.call_deferred(body.page_of(block))
	_show_ribbons()


func _turn_quietly(index: int) -> void:
	_turning = true
	turn_to(index)
	_turning = false


## The pages a block lies on, or -1.
func page_of_block(block_name: String) -> int:
	var block: Control = _anchors.get(block_name)
	if block == null:
		return -1
	return body.page_of(block)


# --- The pages ------------------------------------------------------------------------

func _contents() -> void:
	_anchor(add_heading(str(_shown.get("title", ""))).get_parent() as Control, "Contents")
	add_section("Contents")
	for index: Dictionary in _shown.get("indexes", []):
		if str(index.get("heading", "")).is_empty():
			continue
		add_block(_link(str(index["heading"]), "Index_" + str(index["id"]), "ToIndex_" + str(index["id"])))
	if not (_shown.get("rules", []) as Array).is_empty():
		add_block(_link("Rules", "Rules", "ToRules"))
	if (_shown.get("entries", []) as Array).is_empty():
		add_text("Nothing is entered yet.", "faint")


## An entry's page: the plate, the name, and its rows.
func _entry_page(entry: Dictionary) -> void:
	start_page()
	var id := str(entry["id"])
	var head := UiKit.vbox(6)
	head.name = "Entry_" + id
	head.set_meta(Page.KEEP_WITH_NEXT, true)
	head.add_child(_plate(id))
	var title := UiKit.title(str(entry["name"]), UiKit.INK, 15)
	title.name = "EntryName_" + id
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	add_block(head)
	_anchors[head.name] = head
	var letter := str(entry.get("letter", ""))
	if not letter.is_empty() and not _letters.has(letter):
		_letters[letter] = head.name
	var rows: Array = entry.get("rows", [])
	for i: int in rows.size():
		_add_named(_row(id, i, rows[i]))
	var page: Dictionary = entry.get("page", {})
	if not page.is_empty():
		_add_named(_page_offer(id, page))


## The empty plate at the top of a page, for a drawing to come.
func _plate(id: String) -> Control:
	var plate := Panel.new()
	plate.name = "Plate_" + id
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(UiKit.PAPER_DARK, 0.5)
	frame.border_color = Color(UiKit.PRINT_FADED, 0.8)
	frame.set_border_width_all(2)
	plate.add_theme_stylebox_override("panel", frame)
	plate.custom_minimum_size = Vector2(0, PLATE_HEIGHT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return plate


## One row: in print, or in the clerk's hand with when and where from; a
## field not yet known is its label and a ruled blank.
func _row(id: String, index: int, row: Dictionary) -> Control:
	var block := UiKit.vbox(0)
	block.name = "Row_%s_%d" % [id, index]
	if bool(row.get("blank", false)):
		var blank := UiKit.wrapped("%s: ________" % row["label"], UiKit.INK_FAINT, SMALL_PRINT)
		blank.name = "Blank"
		block.add_child(blank)
		return block
	var said: Label = UiKit.hand(str(row["text"])) if bool(row.get("hand", false)) \
		else UiKit.wrapped(str(row["text"]), UiKit.INK, SMALL_PRINT)
	said.name = "Hand" if bool(row.get("hand", false)) else "Print"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block.add_child(said)
	var links: Array = row.get("links", [])
	if not links.is_empty():
		var flow := HFlowContainer.new()
		flow.name = "Links"
		for link: Dictionary in links:
			flow.add_child(_link(str(link["name"]), "Entry_" + str(link["id"]), "Link_" + str(link["id"])))
		block.add_child(flow)
	if not str(row.get("note", "")).is_empty():
		var note := UiKit.wrapped(str(row["note"]), UiKit.INK_FAINT, SMALL_PRINT)
		note.name = "Learned"
		block.add_child(note)
	return block


## The line to buy an entry's copied page: the offer in print, wrapping as
## it must, and the word to buy it; or why it cannot be bought now.
func _page_offer(id: String, page: Dictionary) -> Control:
	var block := UiKit.vbox(0)
	block.name = "PageOffer_" + id
	block.add_child(UiKit.wrapped(str(page.get("text", "")), UiKit.INK, SMALL_PRINT))
	var buy := UiKit.button("Buy the page", "BuyPage")
	buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var refused := str(page.get("refused", ""))
	buy.disabled = not refused.is_empty() or campaign_over
	buy.pressed.connect(func() -> void: page_wanted.emit(str(page["trader"]), book, id))
	block.add_child(buy)
	if not refused.is_empty():
		block.add_child(UiKit.wrapped(refused, UiKit.INK_FAINT, SMALL_PRINT))
	return block


## An index: its heading on a new page, then a line for each name, sign or
## place, each a link to the entries it names.
func _index_pages(index: Dictionary) -> void:
	var id := str(index.get("id", ""))
	start_page()
	_anchor(add_section(str(index.get("heading", ""))), "Index_" + id)
	var lines: Array = index.get("lines", [])
	if lines.is_empty():
		add_text("Nothing written here yet.", "faint")
	for i: int in lines.size():
		var line: Dictionary = lines[i]
		var links: Array = line.get("links", [])
		var names := ", ".join(PackedStringArray(links.map(func(link: Dictionary) -> String: return str(link["name"]))))
		var text := str(line["text"])
		if not text.ends_with(": " + names):
			# A name, or a folk name ("hooter, see owlbear"): the line is the link.
			var only := HFlowContainer.new()
			only.name = "IndexLine_%s_%d" % [id, i]
			only.add_child(_link(text, "Entry_" + str(links[0]["id"]), "Link_" + str(links[0]["id"])))
			_add_named(only)
			continue
		# "words: one, other": the words in print, wrapping as they must, and
		# under them each entry's name a link.
		var row := UiKit.vbox(0)
		row.name = "IndexLine_%s_%d" % [id, i]
		row.add_child(UiKit.wrapped(text.left(text.length() - names.length() - 2) + ":", UiKit.INK, SMALL_PRINT))
		var under := MarginContainer.new()
		under.add_theme_constant_override("margin_left", 18)
		var flow := HFlowContainer.new()
		flow.name = "Links"
		for link: Dictionary in links:
			flow.add_child(_link(str(link["name"]), "Entry_" + str(link["id"]), "Link_" + str(link["id"])))
		under.add_child(flow)
		row.add_child(under)
		_add_named(row)


## A name written as a link: pressed, the book turns to the block it names.
func _link(text: String, to: String, node_name: String) -> Button:
	var out := UiKit.button(text, node_name)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.tooltip_text = UiKit.tip("Turn to %s" % text)
	out.pressed.connect(func() -> void: go_to(to))
	return out


func _anchor(block: Control, block_name: String) -> void:
	block.name = block_name
	_anchors[block_name] = block


## A block added under its own name, for a ribbon to mark.
func _add_named(block: Control) -> void:
	add_block(block)
	_anchors[str(block.name)] = block


# --- Tabs and ribbons --------------------------------------------------------------

## A tab for each letter a name starts with, down the right margin.
func _letter_tabs() -> void:
	UiKit.clear(_tabs)
	var letters: Array = _letters.keys()
	letters.sort()
	var sheet := sheet_size()
	var top := top_margin()
	var room := sheet.y - top - bottom_margin() - 36.0
	var step := minf(TAB_SIZE.y + 2.0, room / maxf(1.0, letters.size()))
	for i: int in letters.size():
		var letter := str(letters[i])
		var tab := UiKit.button(letter, "Tab_" + letter)
		tab.custom_minimum_size = TAB_SIZE
		tab.size = TAB_SIZE
		tab.position = Vector2(sheet.x - TAB_SIZE.x - 3.0, top + i * step)
		tab.add_theme_font_override("font", UiKit.HEADING_FONT)
		tab.add_theme_font_size_override("font_size", UiKit.fs(SMALL_PRINT))
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var face := StyleBoxFlat.new()
			face.bg_color = UiKit.PAPER_DARK if state != "hover" else UiKit.PAPER
			face.border_color = Color(UiKit.PRINT_FADED, 0.9)
			face.set_border_width_all(1)
			tab.add_theme_stylebox_override(state, face)
		tab.tooltip_text = UiKit.tip("Turn to %s" % letter)
		var to := str(_letters[letter])
		tab.pressed.connect(func() -> void: go_to(to))
		_tabs.add_child(tab)


## Draws each ribbon in the top margin: bright and long when it is in the
## book, faint when it is not.
func _show_ribbons() -> void:
	var sheet := sheet_size()
	for i: int in _ribbons.size():
		var ribbon := _ribbons[i]
		var mark := str(_ribbon_marks[i])
		var placed := not mark.is_empty() and _anchors.has(mark)
		var here := placed and page_of_block(mark) == page
		var face := StyleBoxFlat.new()
		face.bg_color = Color(RIBBON_COLOURS[i], 1.0 if placed else 0.35)
		face.border_color = Color(UiKit.INK, 0.4)
		face.set_border_width_all(1)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			ribbon.add_theme_stylebox_override(state, face)
		ribbon.position = Vector2(round(sheet.x * float(RIBBON_AT[i])), 2.0)
		if not placed:
			ribbon.tooltip_text = UiKit.tip("Lay the ribbon in at these pages")
		elif here:
			ribbon.tooltip_text = UiKit.tip("Take the ribbon out")
		else:
			ribbon.tooltip_text = UiKit.tip("Turn to the ribboned pages")


func _on_ribbon(index: int) -> void:
	var mark := str(_ribbon_marks[index])
	if not mark.is_empty() and _anchors.has(mark):
		if page_of_block(mark) == page:
			_ribbon_marks[index] = ""
		else:
			go_to(mark)
			return
	else:
		_ribbon_marks[index] = _first_block_shown()
	_show_ribbons()
	ribbons_moved.emit(book, _ribbon_marks.duplicate())


## The name of the first block on the pages shown.
func _first_block_shown() -> String:
	lay_out()
	for child: Node in body.get_children():
		var block := child as Control
		if block != null and _anchors.get(str(block.name)) == block and body.page_of(block) == page:
			return str(block.name)
	return "Contents"
