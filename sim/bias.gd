class_name Bias
extends RefCounted
## Every bias rule a member of staff can have, by id, as code. A staff record
## lists the rules that apply to that person; their story can switch one off
## (Staff.bias_off) without a change to the code. Any reading a rule pulls
## carries its reason (CON-1).
##
##   low_spirits        Sister Thole writes any hurt of the mind as "low
##                      spirits; rest and broth" and does not list it, unless
##                      the clerk names it in the request.
##   late_clearing      She signs someone fit infirmary.late_clearing_days
##                      after their last condition heals, or
##                      infirmary.late_clearing_bad_days after anything badly hurt.
##   no_temple_healing  Left to herself she treats with rest and care; temple
##                      healing only when the clerk orders it.
##   walkout_report     Anyone who walks out of a bed on their own is reported
##                      to the clerk the same day, by name.
##
## Exams (stage 2):
##   calls_distress     Hugh stops an exam the moment a candidate is hurt or
##                      asks to stop.
##   pushes_incomplete  Hugh asks one more question when a part's answer is
##                      incomplete: its margin at 0 or -1.
##   claim_on_file      In an exam he runs, a candidate who claimed a higher
##                      rank than they were first certified at (or than the
##                      rank on file, before any certification: D31) has a
##                      narrow pass made a narrow fail.
##   yard_calls         Jory calls a martial candidate at hurt, and a caster
##                      one round before: at the first round they lose.
##   never_call_brave   ...but a martial candidate with Courage 60 or more
##                      only at badly hurt.
##   generous_bout      In the bout, a brave martial candidate's narrow fail
##                      becomes a narrow pass.
##   pushes_brave       Jory asks for another round for a brave martial
##                      candidate who has not yet won the bout.
##   nerve              Thava: Courage 75 or more gains a margin step.
##   no_excuses         Thava: a candidate who explains loses a margin step.
##   never_calls        Thava stops C and B exams only at badly hurt, and A
##                      and S exams never.
##
## Attribute tests (rooms stage 4), from the Guild Staff doc:
##   charm_low          Hugh: anyone with Deception CHARM_DECEPTION_AT or more
##                      reads one band low on every Charisma test, and every
##                      report he writes on them says "pleasant manner;
##                      unverified".
##   tidy_high          Hugh: anyone with Discipline TIDY_DISCIPLINE_AT or
##                      more reads one band high on the Paper and the Oral.
##   file_lies          Hugh records a lie told in a test only when the file
##                      can prove it: "Said X. The file says otherwise."
##   glass              Jory goes by the class on file: he stops a caster's
##                      body test one step early, and writes their Strength
##                      and Constitution one band low.
##
## Party drills (rooms stage 6):
##   fighter_led        Jory's verdict on a drilled party leans a rank higher
##                      when a martial class (by the file) leads it.
##
## The Magic Room (rooms stage 7), from Mirabel's sheet:
##   borrowed_power     Every reading on a warlock says "borrowed; unreliable",
##                      their control on the Circle reads a band low, she
##                      trains one only on a stamped request (at skill 1),
##                      and a bargain-mark on the Lantern is a danger.
##   untutored_blood    On the Font she names a sorcerer's source exactly,
##                      then writes it up as a defect, "untutored
##                      blood-casting"; their control reads a band low.
##   collegium          Anyone who studied at the Collegium reads a band high
##                      for reserve on the Circle.
##   folk_working       Druids, clerics and bards she reads fairly, then
##                      dismisses in the margin: "folk working; sound enough".

const RULES: Array[String] = ["low_spirits", "late_clearing", "no_temple_healing", "walkout_report",
	"calls_distress", "pushes_incomplete", "claim_on_file", "yard_calls", "never_call_brave", "generous_bout",
	"pushes_brave", "nerve", "no_excuses", "never_calls", "charm_low", "tidy_high", "file_lies", "glass",
	"fighter_led", "borrowed_power", "untutored_blood", "collegium", "folk_working"]
## Courage at or above which Jory counts a fighter brave.
const BRAVE_AT := 60
## Courage at or above which Thava's nerve rule gains a step.
const NERVE_AT := 75
## Deception at or above which Hugh reads someone a band low on Charisma.
const CHARM_DECEPTION_AT := 2
## Discipline at or above which Hugh reads someone a band high on the Paper and the Oral.
const TIDY_DISCIPLINE_AT := 75
## The formats tidy_high applies to.
const TIDY_FORMATS: Array[String] = ["paper", "oral"]
## The attributes glass reads low.
const GLASS_ATTRIBUTES: Array[String] = ["strength", "constitution"]


## True if this rule applies to them today.
static func has(staff: Staff, rule: String) -> bool:
	if staff == null or staff.bias_off.has(rule):
		return false
	for entry: Variant in staff.def.get("bias", []):
		if entry is Dictionary and str((entry as Dictionary).get("rule", "")) == rule:
			return true
	return false


## True if the rule holds for this person: their story may have switched it
## off for some people only (R8; Mirabel's talk with Nessa).
static func has_for(staff: Staff, rule: String, adventurer: Adventurer) -> bool:
	if not has(staff, rule):
		return false
	return adventurer == null or not (staff.bias_off_for.get(rule, []) as Array).has(adventurer.id)


## True if a hurt of the mind goes unlisted: low spirits, unless the clerk
## named it (a kind, "mind", or the condition's own id).
static func hides_mind(staff: Staff, cond: Dictionary, look_for: String) -> bool:
	if str(cond["kind"]) != "mind" or not has(staff, "low_spirits"):
		return false
	return look_for != "mind" and look_for != str(cond["id"])


## Days after the last condition heals before they are signed fit.
static func clearing_days(staff: Staff, bad: bool, tuning: Tuning) -> int:
	if not has(staff, "late_clearing"):
		return 0
	return tuning.get_int("infirmary.late_clearing_bad_days" if bad else "infirmary.late_clearing_days")


## Martial by the class on file, which is what staff go by, and as this member
## of staff sees it: the guild's list (ClassRoles), except that someone whose
## sheet says "counts_partly_martial": false does not count the partly martial.
## Jory does not count a Rogue; everyone else not martial is "glass" to him.
static func is_martial(adventurer: Adventurer, staff: Staff) -> bool:
	return ClassRoles.is_martial(adventurer.adventurer_class, counts_partly_martial(staff))


## False if this member of staff does not count the partly martial (a Rogue)
## as martial. True for anyone whose sheet does not say, and for nobody.
static func counts_partly_martial(staff: Staff) -> bool:
	return staff == null or bool(staff.def.get("counts_partly_martial", true))


## A martial candidate with the courage Jory will not stop.
static func is_brave_fighter(adventurer: Adventurer, staff: Staff, tuning: Tuning) -> bool:
	return is_martial(adventurer, staff) and adventurer.temperament("courage", tuning) >= BRAVE_AT


## True if this member of staff stops the exam now, by their rules.
## worst: the worst harm so far in the run, 0 none, 1 hurt, 2 badly hurt.
## lost_now: the candidate lost the round just played.
static func calls(staff: Staff, adventurer: Adventurer, run_rank: int, worst: int, lost_now: bool,
		asked_to_stop: bool, data: GameData) -> bool:
	if staff == null:
		return false
	if has(staff, "never_calls"):
		return run_rank <= data.rank_value("B") and worst >= 2
	if has(staff, "yard_calls"):
		if is_martial(adventurer, staff):
			if has(staff, "never_call_brave") and is_brave_fighter(adventurer, staff, data.tuning):
				return worst >= 2
			return worst >= 1
		return lost_now or worst >= 1
	if has(staff, "calls_distress"):
		return worst >= 1 or asked_to_stop
	return false


## True if this member of staff asks for another round at the end of a part.
static func pushes(staff: Staff, adventurer: Adventurer, part_margin: int, extra_in_part: int, tuning: Tuning) -> bool:
	if staff == null:
		return false
	if has(staff, "pushes_brave") and is_brave_fighter(adventurer, staff, tuning) and part_margin <= 0:
		return true
	return has(staff, "pushes_incomplete") and extra_in_part == 0 and (part_margin == 0 or part_margin == -1)



## True if Hugh would call someone a charmer (charm_low).
static func is_charmer(staff: Staff, adventurer: Adventurer) -> bool:
	return has(staff, "charm_low") and FieldSkills.rating(adventurer, "deception") >= CHARM_DECEPTION_AT


## How a proctor's rules move a test's reading, in whole bands, with the
## reason each writes (CON-1): {"shift", "reasons"}.
## formats: every format played in the test.
static func test_shift(staff: Staff, adventurer: Adventurer, formats: Array, attribute_name: String,
		kind: String, tuning: Tuning) -> Dictionary:
	var shift := 0
	var reasons: Array[String] = []
	if attribute_name == "charisma" and is_charmer(staff, adventurer):
		shift -= 1
		reasons.append("Pleasant manner; unverified. Read a band low.")
	if has(staff, "tidy_high") and formats.any(func(format_id: Variant) -> bool: return TIDY_FORMATS.has(str(format_id))) \
			and adventurer.temperament("discipline", tuning) >= TIDY_DISCIPLINE_AT:
		shift += 1
		reasons.append("Neat, ordered answers. Read a band high.")
	if has(staff, "glass") and kind == "body" and not is_martial(adventurer, staff) and GLASS_ATTRIBUTES.has(attribute_name):
		shift -= 1
		reasons.append("A caster, by the file. Casters are glass: read a band low.")
	return {"shift": shift, "reasons": reasons}


## True if this proctor stops a caster's body test a step early: after a
## step they only just managed (glass).
static func stops_glass_early(staff: Staff, adventurer: Adventurer, kind: String, scraped_through: bool) -> bool:
	return has(staff, "glass") and kind == "body" and not is_martial(adventurer, staff) and scraped_through


## The classes folk_working dismisses.
const FOLK_CLASSES: Array[String] = ["Druid", "Cleric", "Bard"]


## A warlock, by the file or by what they are: Mirabel can tell.
static func is_warlock(adventurer: Adventurer) -> bool:
	return adventurer.adventurer_class == "Warlock" or adventurer.class_best == "Warlock"


static func is_sorcerer(adventurer: Adventurer) -> bool:
	return adventurer.adventurer_class == "Sorcerer" or adventurer.class_best == "Sorcerer"


## The margins Mirabel writes on any reading of someone, by her rules, with
## the Font's own when font is true.
static func reading_margins(staff: Staff, adventurer: Adventurer, font: bool) -> Array[String]:
	var out: Array[String] = []
	if has_for(staff, "borrowed_power", adventurer) and is_warlock(adventurer):
		out.append("borrowed; unreliable.")
	if font and has(staff, "untutored_blood") and adventurer.class_best == "Sorcerer":
		out.append("untutored blood-casting.")
	if has(staff, "folk_working") and FOLK_CLASSES.has(adventurer.adventurer_class):
		out.append("folk working; sound enough.")
	return out


## How Mirabel's rules move a Circle reading, in whole bands, with reasons:
## {"reserve", "control", "reasons"}.
static func circle_shift(staff: Staff, adventurer: Adventurer) -> Dictionary:
	var reserve := 0
	var control := 0
	var reasons: Array[String] = []
	if has(staff, "collegium") and bool(adventurer.sheet.get("collegium", false)):
		reserve += 1
		reasons.append("Collegium-taught. Reserve read a band high.")
	if has_for(staff, "borrowed_power", adventurer) and is_warlock(adventurer):
		control -= 1
		reasons.append("Borrowed power. Control read a band low.")
	if has(staff, "untutored_blood") and is_sorcerer(adventurer):
		control -= 1
		reasons.append("Untutored blood. Control read a band low.")
	return {"reserve": reserve, "control": control, "reasons": reasons}
