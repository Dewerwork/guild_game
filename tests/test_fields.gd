extends GutTest
## Filling in a form with no widgets (UXD-7): options ringed in ink, ticks
## in printed squares, a row of amounts, a line to write on and a page of
## notes, by mouse and by keys.

const Choices := preload("res://ui/paper/choices.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")
const AmountRow := preload("res://ui/paper/amount_row.gd")
const Blank := preload("res://ui/paper/blank.gd")
const NotesPage := preload("res://ui/paper/notes_page.gd")
const MainScene := preload("res://ui/main.tscn")


func _click(control: Control, at: Vector2 = Vector2(4, 4)) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = control.global_position + at
		control._gui_input(click)


func _type(control: Control, code: Key, letter: String = "") -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	if not letter.is_empty():
		key.unicode = letter.unicode_at(0)
	control._gui_input(key)


func _choices() -> Choices:
	var out := Choices.new("Rooms")
	out.add_item("Bunks", "bunks", "Room_bunks")
	out.add_item("Yard", "yard", "Room_yard")
	out.add_item("Library", "library", "Room_library")
	add_child_autofree(out)
	return out


# --- Choices ---

func test_choices_are_plain_buttons_with_no_list_widget() -> void:
	var choices := _choices()
	assert_eq(choices.item_count, 3)
	assert_eq(choices.find_children("*", "OptionButton", true, false).size(), 0)
	assert_eq(choices.find_children("*", "PopupMenu", true, false).size(), 0)
	assert_not_null(choices.get_node_or_null("Room_yard"), "each option keeps the name it is given")
	assert_eq(choices.selected, -1, "nothing is ringed to begin with")
	assert_null(choices.selected_id())


func test_clicking_an_option_rings_it_and_says_which() -> void:
	var choices := _choices()
	watch_signals(choices)
	(choices.get_node("Room_yard") as Button).pressed.emit()
	assert_eq(choices.selected, 1)
	assert_eq(choices.selected_id(), "yard")
	assert_signal_emitted_with_parameters(choices, "chosen", ["yard"])
	assert_signal_emitted_with_parameters(choices, "item_selected", [1])
	assert_true((choices.get_node("Room_yard/Ring") as Control).visible, "the ring is drawn round it")
	assert_false((choices.get_node("Room_bunks/Ring") as Control).visible)


func test_clicking_another_option_moves_the_ring() -> void:
	var choices := _choices()
	(choices.get_node("Room_yard") as Button).pressed.emit()
	(choices.get_node("Room_library") as Button).pressed.emit()
	assert_eq(choices.selected_id(), "library")
	assert_false((choices.get_node("Room_yard/Ring") as Control).visible, "one ring only")
	assert_true((choices.get_node("Room_library/Ring") as Control).visible)


func test_a_disabled_option_cannot_be_ringed() -> void:
	var choices := _choices()
	choices.set_item_disabled(2, true)
	assert_true((choices.get_node("Room_library") as Button).disabled)
	assert_true(choices.is_item_disabled(2))
	watch_signals(choices)
	choices.choose(2)
	assert_eq(choices.selected, -1)
	assert_signal_not_emitted(choices, "chosen")
	choices.disabled = true
	choices.choose(0)
	assert_eq(choices.selected, -1, "nor any option of a disabled row")
	choices.disabled = false
	choices.choose(0)
	assert_eq(choices.selected, 0)


func test_selecting_from_code_rings_without_saying_so() -> void:
	var choices := _choices()
	watch_signals(choices)
	choices.select(1)
	assert_eq(choices.selected_id(), "yard")
	assert_true(choices.select_id("bunks"))
	assert_eq(choices.selected, 0)
	assert_false(choices.select_id("cellar"), "no such option")
	assert_eq(choices.selected, 0)
	assert_signal_not_emitted(choices, "chosen")
	choices.select(-1)
	assert_null(choices.selected_id())


func test_choices_answer_as_a_list_did() -> void:
	var choices := _choices()
	choices.set_item_metadata(1, {"cost": 3})
	choices.select(1)
	assert_eq(choices.get_item_text(1), "Yard")
	assert_eq(choices.get_item_id(1), "yard")
	assert_eq(choices.get_item_metadata(1), {"cost": 3})
	assert_eq(choices.get_selected_metadata(), {"cost": 3})
	var plain := Choices.new()
	add_child_autofree(plain)
	plain.add_item("One")
	assert_eq(plain.get_item_id(0), "One", "without an id, the words are the id")
	assert_false(plain.is_long())
	for i: int in 9:
		plain.add_item("More %d" % i)
	assert_true(plain.is_long(), "more than eight goes on a page of its own")


# --- TickBox ---

func test_a_tick_box_ticks_and_crosses_out() -> void:
	var box := TickBox.new("Buy the lot", "BuyLoot")
	add_child_autofree(box)
	assert_eq(str(box.name), "BuyLoot")
	assert_eq(box.text, "Buy the lot")
	assert_false(box.is_class("CheckBox"))
	assert_true(box.toggle_mode)
	watch_signals(box)
	box.button_pressed = true
	assert_signal_emitted_with_parameters(box, "toggled", [true])
	box.button_pressed = false
	assert_signal_emitted_with_parameters(box, "toggled", [false])
	assert_true(box._was_ticked, "the tick stays, crossed out")


func test_a_tick_box_is_ticked_by_a_click() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(400, 200)
	add_child_autofree(port)
	var box := TickBox.new("Lead")
	port.add_child(box)
	box.position = Vector2(20, 20)
	box.size = box.get_combined_minimum_size()
	await wait_process_frames(2)
	var at := box.position + Vector2(8, 8)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		port.push_input(click)
	assert_true(box.button_pressed)


func test_a_tick_boxs_words_wrap_beside_the_square() -> void:
	var box := TickBox.new("A long line of words that will not fit the narrow width it is given here")
	add_child_autofree(box)
	box.size = Vector2(200, 0)
	await wait_process_frames(2)
	var words := box.get_node("Words") as Label
	assert_true(words.position.x >= TickBox.BOX, "the words start after the square")
	assert_true(words.get_line_count() > 1)
	assert_true(box.get_combined_minimum_size().y >= words.get_combined_minimum_size().y, "the box is as tall as its words")


# --- AmountRow ---

func test_an_amount_row_rings_one_of_its_steps() -> void:
	var row := AmountRow.new("ShareBox", [0, 5, 10, 15], "%")
	add_child_autofree(row)
	assert_false(row.is_class("SpinBox"))
	assert_eq(row.item_count, 4)
	assert_eq(row.get_item_text(2), "10%")
	assert_eq(row.min_value, 0.0)
	assert_eq(row.max_value, 15.0)
	watch_signals(row)
	row.value = 10
	assert_eq(row.value, 10.0)
	assert_signal_not_emitted(row, "value_changed")
	row.choose(3)
	assert_eq(row.value, 15.0)
	assert_signal_emitted_with_parameters(row, "value_changed", [15.0])
	row.set_value_no_signal(6.0)
	assert_eq(row.value, 5.0, "the nearest step is ringed")


# --- Blank ---

func _blank(limit: int = 0) -> Blank:
	var blank := Blank.new("Label", limit)
	blank.size = Vector2(300, Blank.LINE_HEIGHT)
	add_child_autofree(blank)
	return blank


func test_a_blank_holds_no_text_box() -> void:
	var blank := _blank()
	assert_false(blank.is_class("LineEdit"))
	assert_eq(blank.get_child_count(), 0)
	assert_true(blank.is_in_group("writing"))


func test_a_click_takes_the_keys_and_letters_write() -> void:
	var blank := _blank()
	assert_false(blank.is_writing())
	_click(blank)
	assert_true(blank.is_writing())
	watch_signals(blank)
	_type(blank, KEY_H, "H")
	_type(blank, KEY_I, "i")
	assert_eq(blank.text, "Hi")
	assert_signal_emit_count(blank, "text_changed", 2)
	_type(blank, KEY_BACKSPACE)
	assert_eq(blank.text, "H", "Backspace rubs out")
	_type(blank, KEY_BACKSPACE)
	_type(blank, KEY_BACKSPACE)
	assert_eq(blank.text, "")
	_type(blank, KEY_O, "o")
	_type(blank, KEY_ENTER)
	assert_false(blank.is_writing(), "Enter finishes")
	assert_signal_emitted_with_parameters(blank, "text_submitted", ["o"])


func test_keys_do_nothing_until_the_line_is_clicked() -> void:
	var blank := _blank()
	_type(blank, KEY_A, "a")
	assert_eq(blank.text, "")
	blank.editable = false
	_click(blank)
	assert_false(blank.is_writing(), "a line that cannot be written on takes no keys")


func test_a_click_elsewhere_finishes_the_writing() -> void:
	var blank := _blank()
	_click(blank)
	_type(blank, KEY_A, "a")
	watch_signals(blank)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = blank.global_position + Vector2(900, 600)
	blank._input(click)
	assert_false(blank.is_writing())
	assert_signal_emitted_with_parameters(blank, "text_submitted", ["a"])


func test_a_blank_keeps_to_its_length() -> void:
	var blank := _blank(5)
	_click(blank)
	for letter: String in "abcdefgh":
		_type(blank, KEY_A, letter)
	assert_eq(blank.text, "abcde")
	blank.text = "far too long a label"
	assert_eq(blank.text.length(), 5)


func test_escape_finishes_too() -> void:
	var blank := _blank()
	_click(blank)
	_type(blank, KEY_ESCAPE)
	assert_false(blank.is_writing())


# --- NotesPage ---

func _notes() -> NotesPage:
	var notes := NotesPage.new()
	notes.size = Vector2(360, Blank.LINE_HEIGHT * NotesPage.PAGE_LINES)
	add_child_autofree(notes)
	return notes


func test_a_notes_page_is_ruled_and_enter_starts_a_new_line() -> void:
	var notes := _notes()
	assert_false(notes.is_class("TextEdit"))
	assert_eq(str(notes.name), "Notes")
	assert_eq(notes.lines, NotesPage.PAGE_LINES)
	assert_eq(notes.get_combined_minimum_size().y, Blank.LINE_HEIGHT * NotesPage.PAGE_LINES)
	_click(notes)
	_type(notes, KEY_A, "a")
	_type(notes, KEY_ENTER)
	_type(notes, KEY_B, "b")
	assert_eq(notes.text, "a\nb")
	assert_true(notes.is_writing(), "Enter does not finish a page of notes")
	assert_eq(Array(notes.written_lines()), ["a", "b"])
	_type(notes, KEY_ESCAPE)
	assert_false(notes.is_writing())


func test_notes_wrap_to_the_width_and_say_when_the_page_is_full() -> void:
	var notes := _notes()
	notes.text = "one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen"
	var lines := notes.written_lines()
	assert_gt(lines.size(), 1, "long notes wrap")
	assert_eq(" ".join(lines), notes.text, "no word is lost in the wrapping")
	assert_false(notes.is_full())
	var many: Array[String] = []
	for i: int in NotesPage.PAGE_LINES:
		many.append("line %d" % i)
	notes.text = "\n".join(many)
	assert_true(notes.is_full())


# --- The screen ---

func test_the_screen_knows_when_the_clerk_is_writing() -> void:
	var main: Node = MainScene.instantiate()
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	await wait_process_frames(2)
	assert_false(main._typing())
	var blank := Blank.new("Scratch")
	blank.size = Vector2(300, Blank.LINE_HEIGHT)
	main.add_child(blank)
	blank.start()
	assert_true(blank.has_focus())
	assert_true(main._typing(), "the keys are the line's while it is written on")
	blank.finish()
	assert_false(main._typing())
