extends GutTest
## sim/simulation.gd does not grow (game-scope 5.3): new work goes in its own
## file, with at most a thin function left in Simulation. Lower LIMIT when
## code moves out; raising it needs a reason in the commit.

## 11130 since phase 3: the class has to list the kind of each of its own
## variables (FIELD_KINDS), which is declaration, not new work.
const LIMIT := 11130


func test_simulation_gd_is_no_longer_than_its_limit() -> void:
	var lines := FileAccess.get_file_as_string("res://sim/simulation.gd").split("\n").size()
	assert_lte(lines, LIMIT, "sim/simulation.gd has %d lines; put new work in its own file" % lines)
	assert_gt(lines, LIMIT - 400, "it has shrunk a good deal: lower LIMIT to keep it so")
