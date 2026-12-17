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
## While a trader who copies pages is in town (the Collegium's, K-48), an
## entry the copy does not yet show in full has a line to buy its page.
##
## Reads only view()["books"][book].
##
## The book of enchantments (desk build brief DS7; enchantments-book-
## requirements 3) is the third, on the same code: its view is
## Simulation.enchantments_view(), handed in as {"books": {"enchantments":
## ...}}. It has no entries and no plates. Its sections run in the order a
## reading goes, each from a new page, and section tabs stand down the edge
## in place of letter tabs. Besides the other books' rows it has a rune row
## (the rune's shape, drawn by ui/art/runes.gd as the glass draws it, its
## name and its line) and tables (the aspects, the grid, the ring), a block
## for each line of a table so a table runs on over the page. Every block
## the view gives an id is named "Entry_<id>", so the links, the indexes and
## the rune sheet's links (go_to) find it as they find an entry. Put away,
## it keeps the pages it was open at, and opens at them again.

## The clerk asks to buy an entry's copied page from a trader.
signal page_wanted(trader_id: String, book: String, id: String)
## A ribbon was laid in or taken out: `marks` holds each ribbon's block
## name, "" for one not in the book.
signal ribbons_moved(book: String, marks: Array)

const Runes := preload("res://ui/art/runes.gd")

const RIBBONS := 2
## Each ribbon's colour, and where it lies across the top margin.
const RIBBON_COLOURS := [Color("8f2a22"), Color("2f5d3a")]
const RIBBON_AT := [0.42, 0.54]
const RIBBON_SIZE := Vector2(18, 30)
## A letter tab, standing in the right margin.
const TAB_SIZE := Vector2(30, 24)
const PLATE_HEIGHT := 132.0
const ENCHANTMENTS := "enchantments"
## The sections with a tab of their own (requirements 3.1), then the index:
## the alchemy section's only while the book prints it (the bench on, K10).
const SECTION_TABS: Array[String] = ["aspects", "runes", "skills", "curses", "reading", "reagents", "alchemy"]
## A section tab, standing in the right margin: its word reads down it.
const SECTION_TAB_SIZE := Vector2(30, 84)
## A rune drawn beside its line, and a rune in a table's cell.
const RUNE_SIZE := 36.0
const CELL_RUNE_SIZE := 21.0

## "bestiary", "perils" or "enchantments".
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
## The book of enchantments, put away: the block its pages started with,
## to open at again.
var _left_at: String = ""


func _init(which: String = "bestiary") -> void:
	super("ledger")
	book = which
	name = {"bestiary": "Bestiary", "perils": "BookOfPerils", ENCHANTMENTS: "BookOfEnchantments"}.get(which, "BookOfPerils")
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
	var was_open := visible
	show_view(view)
	open()
	if not id.is_empty():
		go_to("Entry_" + id)
	elif not was_open and not _left_at.is_empty():
		go_to(_left_at)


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


## Put away, it forgets where go_to was turning. The book of enchantments
## keeps the pages it was open at.
func close() -> void:
	if book == ENCHANTMENTS and visible:
		_left_at = _first_block_shown()
	_settle_to = ""
	super()


## Writes the book from the view: on opening, and again while it is open.
func show_view(view: Dictionary) -> void:
	clear()
	_shown = ((view.get("books", {}) as Dictionary).get(book, {}) as Dictionary)
	campaign_over = bool(view.get("campaign_over", false))
	_contents()
	for section: Dictionary in _shown.get("sections", []):
		_section_pages(section)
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
	if book == ENCHANTMENTS:
		_section_tabs()
	else:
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
	if not str(_shown.get("subtitle", "")).is_empty():
		add_text(str(_shown["subtitle"]), "faint")
	add_section("Contents")
	for section: Dictionary in _shown.get("sections", []):
		add_block(_link(str(section["name"]), "Section_" + str(section["id"]), "ToSection_" + str(section["id"])))
	for index: Dictionary in _shown.get("indexes", []):
		if str(index.get("heading", "")).is_empty():
			continue
		add_block(_link(str(index["heading"]), "Index_" + str(index["id"]), "ToIndex_" + str(index["id"])))
	if not (_shown.get("rules", []) as Array).is_empty():
		add_block(_link("Rules", "Rules", "ToRules"))
	if (_shown.get("entries", []) as Array).is_empty() and (_shown.get("sections", []) as Array).is_empty():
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


# --- The book of enchantments' sections ----------------------------------------------

## A section: its name on a new page, its opening paragraph, then its rows.
func _section_pages(section: Dictionary) -> void:
	var id := str(section["id"])
	start_page()
	_anchor(add_section(str(section["name"])), "Section_" + id)
	if not str(section.get("intro", "")).is_empty():
		add_text(str(section["intro"]), "small")
	var rows: Array = section.get("rows", [])
	for i: int in rows.size():
		var row: Dictionary = rows[i]
		match str(row.get("kind", "")):
			"heading":
				var heading := add_section(str(row["text"]))
				if row.has("id"):
					_anchor(heading, "Entry_" + str(row["id"]))
			"rune":
				_add_as(_rune_row(row), "RuneRow_%s_%d" % [id, i], row)
			"table":
				_table(id, i, row)
			_:
				_add_as(_row(id, i, row), "Row_%s_%d" % [id, i], row)


## A block under the name of the view's id for it, "Entry_<id>", or its own.
func _add_as(block: Control, own_name: String, row: Dictionary) -> void:
	block.name = "Entry_" + str(row["id"]) if row.has("id") else own_name
	_add_named(block)


## A rune's line: its shape, its name, and what it is.
func _rune_row(row: Dictionary) -> Control:
	var block := UiKit.hbox(9)
	block.add_child(_rune(str(row["rune"]), RUNE_SIZE))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.custom_minimum_size.x = page_width() - RUNE_SIZE - 9.0
	var named := UiKit.title(str(row.get("name", "")), UiKit.INK, SMALL_PRINT + 1)
	named.name = "RuneName"
	words.add_child(named)
	var said := UiKit.wrapped(str(row["text"]), UiKit.INK, SMALL_PRINT)
	said.name = "Print"
	words.add_child(said)
	var links: Array = row.get("links", [])
	if not links.is_empty():
		var flow := HFlowContainer.new()
		flow.name = "Links"
		for link: Dictionary in links:
			flow.add_child(_link(str(link["name"]), "Entry_" + str(link["id"]), "Link_" + str(link["id"])))
		words.add_child(flow)
	block.add_child(words)
	return block


## A rune's shape in a box, drawn as the glass draws it (ui/art/runes.gd).
func _rune(rune: String, wide: float) -> Control:
	var out := Control.new()
	out.name = "Rune_" + rune
	out.custom_minimum_size = Vector2(wide, wide)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strokes := Runes.shape(rune)
	out.draw.connect(func() -> void:
		out.draw_rect(Rect2(Vector2.ZERO, out.size), Color(UiKit.PRINT_FADED, 0.6), false, 1.0)
		var edge := maxf(3.0, roundf(wide / 6.0))
		Runes.draw(out, strokes, Rect2(Vector2.ONE * edge, out.size - Vector2.ONE * edge * 2.0), UiKit.INK,
			Runes.WIDTH if wide >= RUNE_SIZE else 2.0))
	return out


## A table: its columns' heads, then a block for each line, so it runs on
## over the page as it must.
func _table(section_id: String, index: int, table: Dictionary) -> void:
	var columns: Array = table.get("columns", [])
	var wide := (page_width() - 6.0 * (columns.size() - 1)) / maxf(1.0, columns.size())
	var head := UiKit.vbox(2)
	head.name = "TableHead_%s_%d" % [section_id, index]
	head.set_meta(Page.KEEP_WITH_NEXT, true)
	var heads := UiKit.hbox(6)
	for column: Variant in columns:
		var said := UiKit.wrapped(str(column), UiKit.PRINT_FADED, SMALL_PRINT)
		said.custom_minimum_size.x = wide
		heads.add_child(said)
	head.add_child(heads)
	head.add_child(rule())
	add_block(head)
	var rows: Array = table.get("rows", [])
	for i: int in rows.size():
		var line: Dictionary = rows[i]
		var block := UiKit.hbox(6)
		for cell: Variant in line.get("cells", []):
			block.add_child(_cell(cell, wide))
		_add_as(block, "TableRow_%s_%d_%d" % [section_id, index, i], line)


## One cell of a table: its runes, then its words, a link where it names a
## block of the book, in the clerk's hand where the clerk wrote it in.
func _cell(cell: Dictionary, wide: float) -> Control:
	var box := UiKit.hbox(3)
	box.custom_minimum_size.x = wide
	var runes: Array = cell.get("runes", [])
	for rune: Variant in runes:
		box.add_child(_rune(str(rune), CELL_RUNE_SIZE))
	var text := str(cell.get("text", ""))
	if text.is_empty():
		return box
	var room := maxf(24.0, wide - runes.size() * (CELL_RUNE_SIZE + 3.0))
	var link := str(cell.get("link", ""))
	if not link.is_empty():
		var named := _link(text, "Entry_" + link, "Link_" + link)
		named.add_theme_font_size_override("font_size", UiKit.fs(PRINT_SIZE))
		box.add_child(named)
		return box
	var words := UiKit.vbox(0)
	words.custom_minimum_size.x = room
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var said: Label = UiKit.hand(text, PRINT_SIZE) if bool(cell.get("hand", false)) \
		else UiKit.wrapped(text, UiKit.INK_FAINT if bool(cell.get("faint", false)) else UiKit.INK, SMALL_PRINT)
	said.name = "Hand" if bool(cell.get("hand", false)) else "Print"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(said)
	if not str(cell.get("note", "")).is_empty():
		var note := UiKit.wrapped(str(cell["note"]), UiKit.INK_FAINT, SMALL_PRINT)
		note.name = "Learned"
		words.add_child(note)
	box.add_child(words)
	return box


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
		if links.is_empty():
			# A line that names nothing in the book: a maker's mark, in the
			# clerk's hand, with where it was read.
			var said := _row(id, i, line)
			said.name = "IndexLine_%s_%d" % [id, i]
			_add_named(said)
			continue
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
		var tab := _tab(letter, "Tab_" + letter, str(_letters[letter]))
		tab.custom_minimum_size = TAB_SIZE
		tab.size = TAB_SIZE
		tab.position = Vector2(sheet.x - TAB_SIZE.x - 3.0, top + i * step)


## The book of enchantments' tabs, one for each section that has one and
## one for the index, down the right margin: each word reads down its tab
## (requirements 3.1).
func _section_tabs() -> void:
	UiKit.clear(_tabs)
	var tabs: Array = []
	for section: Dictionary in _shown.get("sections", []):
		if SECTION_TABS.has(str(section["id"])):
			tabs.append([str(section["name"]), "Tab_" + str(section["id"]), "Section_" + str(section["id"])])
	var indexes: Array = _shown.get("indexes", [])
	if not indexes.is_empty():
		tabs.append([str(_shown.get("index_name", "")), "Tab_index", "Index_" + str(indexes[0]["id"])])
	var sheet := sheet_size()
	var top := top_margin()
	var room := sheet.y - top - bottom_margin() - 36.0
	var step := minf(SECTION_TAB_SIZE.y + 2.0, room / maxf(1.0, tabs.size()))
	for i: int in tabs.size():
		var tab := _tab(str(tabs[i][0]), str(tabs[i][1]), str(tabs[i][2]))
		# Laid along, then stood up in the margin, turned a quarter.
		tab.custom_minimum_size = Vector2(SECTION_TAB_SIZE.y, SECTION_TAB_SIZE.x)
		tab.size = tab.custom_minimum_size
		tab.rotation = PI / 2.0
		tab.position = Vector2(sheet.x - 3.0, top + i * step)


## A tab in the margin that turns to a block.
func _tab(text: String, node_name: String, to: String) -> Button:
	var tab := UiKit.button(text, node_name)
	tab.add_theme_font_override("font", UiKit.HEADING_FONT)
	tab.add_theme_font_size_override("font_size", UiKit.fs(SMALL_PRINT))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = UiKit.PAPER_DARK if state != "hover" else UiKit.PAPER
		face.border_color = Color(UiKit.PRINT_FADED, 0.9)
		face.set_border_width_all(1)
		tab.add_theme_stylebox_override(state, face)
	tab.tooltip_text = UiKit.tip("Turn to %s" % text)
	tab.pressed.connect(func() -> void: go_to(to))
	_tabs.add_child(tab)
	return tab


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
