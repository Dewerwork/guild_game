extends GutTest
## NAM-2 (plot build brief, 9.1): the villain and its agents need names and
## ids of their own, against everyone the game already has; a shared family
## name is only a warning. And the sample's figures are figures the game draws.

const P := preload("res://tests/plot_helpers.gd")
const Figures := preload("res://ui/art/figures.gd")

const OWN := "a villain or agent needs a name of their own."

var _data: GameData


func before_all() -> void:
	_data = P.plot_data()


func _agent(content: Dictionary) -> Dictionary:
	return P.villain_in(content)["agents"][0]


## Name problems once the agent (or the villain) is changed.
func _names(change: Callable) -> Array[String]:
	return PlotChecks.name_problems(P.plot_content_with(change, _data))


func _assert_clash(change: Callable, message: String) -> void:
	var problems := _names(change)
	assert_has(problems, message)
	if not problems.has(message):
		gut.p("The name problems were:\n  " + "\n  ".join(problems))


func test_the_sample_clashes_with_nobody() -> void:
	assert_eq(PlotChecks.name_problems(_data), [] as Array[String])
	for line: String in PlotChecks.warnings(_data):
		assert_false(line.contains("family name"), line)


func test_a_name_of_the_cast() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "Bram Oxley",
		"Villain vesper_marlow: the agent absalom_grieve is named \"Bram Oxley\", which is the name of an adventurer (data/cast/bram_oxley.json); " + OWN)


func test_case_is_ignored() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "BRAM OXLEY",
		"Villain vesper_marlow: the agent absalom_grieve is named \"BRAM OXLEY\", which is the name of an adventurer (data/cast/bram_oxley.json); " + OWN)


func test_a_name_of_the_starting_six() -> void:
	_assert_clash(func(content: Dictionary) -> void: P.villain_in(content)["name"] = "Bryn Ashdown",
		"Villain vesper_marlow is named \"Bryn Ashdown\", which is the name of an adventurer (data/adventurers.json); " + OWN)


func test_a_name_of_the_staff() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "Hugh Tallis",
		"Villain vesper_marlow: the agent absalom_grieve is named \"Hugh Tallis\", which is the name of a member of staff (data/staff/hugh_tallis.json); " + OWN)


func test_wenna_is_staff_too() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["short_name"] = "Wenna",
		"Villain vesper_marlow: the agent absalom_grieve is called \"Wenna\", which is the name of a member of staff (data/staff/wenna_coll.json); " + OWN)


func test_a_short_name_of_the_staff() -> void:
	_assert_clash(func(content: Dictionary) -> void: P.villain_in(content)["short_name"] = "Sister Thole",
		"Villain vesper_marlow is called \"Sister Thole\", which is the name of a member of staff (data/staff/margery_thole.json); " + OWN)


func test_a_name_of_the_townsfolk() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "Abbot Simeon",
		"Villain vesper_marlow: the agent absalom_grieve is named \"Abbot Simeon\", which is the name of a townsperson (data/townsfolk/abbot_simeon.json); " + OWN)


func test_a_name_of_another_desk() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "Maud Kester",
		"Villain vesper_marlow: the agent absalom_grieve is named \"Maud Kester\", which is the name of another desk's clerk (data/desks.json); " + OWN)


func test_an_id_of_someone_else() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["id"] = "abbot_simeon",
		"Villain vesper_marlow: the agent abbot_simeon has the id abbot_simeon, which is the id of a townsperson (data/townsfolk/abbot_simeon.json); give them an id of their own.")
	_assert_clash(func(content: Dictionary) -> void: P.villain_in(content)["id"] = "bram_oxley",
		"Villain bram_oxley has the id bram_oxley, which is the id of an adventurer (data/cast/bram_oxley.json); give them an id of their own.")


func test_the_villain_and_agents_differ() -> void:
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["name"] = "Vesper Marlow",
		"Villain vesper_marlow: the agent absalom_grieve is named \"Vesper Marlow\", as vesper_marlow is; the villain and each agent need names of their own.")
	_assert_clash(func(content: Dictionary) -> void: _agent(content)["short_name"] = "Marlow",
		"Villain vesper_marlow: the agent absalom_grieve is called \"Marlow\", as vesper_marlow is; the villain and each agent need names of their own.")


func test_the_name_problems_reach_validate() -> void:
	var data := P.plot_content_with(func(content: Dictionary) -> void: _agent(content)["name"] = "Bram Oxley", _data)
	assert_true(PlotChecks.validate(data).any(func(line: String) -> bool: return line.contains("\"Bram Oxley\"")))


func _family_warnings(name: String) -> Array:
	var data := P.plot_content_with(func(content: Dictionary) -> void: _agent(content)["name"] = name, _data)
	return PlotChecks.warnings(data).filter(func(line: String) -> bool: return line.contains("family name"))


func test_a_shared_family_name_is_a_warning() -> void:
	assert_eq(_family_warnings("Absalom Oxley"), [
		"Villain vesper_marlow: the agent absalom_grieve's family name, Oxley, is also that of an adventurer (data/cast/bram_oxley.json); fine if they are kin, confusing if not."])
	assert_eq(_family_warnings("Absalom Ashgrove"), [
		"Villain vesper_marlow: the agent absalom_grieve's family name, Ashgrove, is also one of the desks' family names (data/desks.json); fine if they are kin, confusing if not."])
	assert_eq(_family_warnings("Absalom Applegate"), [
		"Villain vesper_marlow: the agent absalom_grieve's family name, Applegate, is also one of the town's family names (data/town/names.json); fine if they are kin, confusing if not."])
	var data := P.plot_content_with(func(content: Dictionary) -> void: _agent(content)["name"] = "Absalom Oxley", _data)
	assert_eq(PlotChecks.name_problems(data), [] as Array[String], "and not a problem")


func test_the_figures_are_drawn_by_the_game() -> void:
	var villain := PlotContent.villain(_data)
	assert_has(Figures.GRIDS, villain["figure"], "the villain's figure")
	for agent: Dictionary in villain["agents"]:
		assert_has(Figures.GRIDS, agent["figure"], "%s's figure" % agent["id"])
