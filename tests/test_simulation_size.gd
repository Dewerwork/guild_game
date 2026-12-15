extends GutTest
## sim/simulation.gd does not grow (game-scope 5.3): new work goes in its own
## file, with at most a thin function left in Simulation. Lower LIMIT when
## code moves out; raising it needs a reason in the commit.

## Raised once, by 20 in phase 3, for the table of kinds of the class's own
## variables; lowered in phase 5 as the clerk's knowledge questions moved out,
## again as the trip events moved out to make room for gossip, as the
## overrules moved out to make room for reputation, as making a condition
## known moved out to make room for honesty, as the summaries' figures
## moved out to make room for the career, as closing the day's debriefs
## moved out to make room for letting finished talks go, as the file's
## yard log moved out, and as the desk's morning visits moved out to make
## room for the town (405 lines out, 370 off the limit: the town's steps
## and switches get thin functions here), as the Magic Room's appraisal
## moved out to make room for reading at the desk, as the rooms' refusals
## were shared (Requests.refusal_reason) to make room for stones and trials,
## and as the infirmary's morning round moved out (Infirmary.round) to make
## room for the rooms that run themselves.
## moved out to make room for reading at the desk, and as the rooms' refusals
## were shared (Requests.refusal_reason) to make room for stones and trials,
## and as the story beats' conditions moved out (BeatConditions) to
## make room for what is on their mind (K9).
const LIMIT := 10170


func test_simulation_gd_is_no_longer_than_its_limit() -> void:
	var lines := FileAccess.get_file_as_string("res://sim/simulation.gd").split("\n").size()
	assert_lte(lines, LIMIT, "sim/simulation.gd has %d lines; put new work in its own file" % lines)
	assert_gt(lines, LIMIT - 400, "it has shrunk a good deal: lower LIMIT to keep it so")
