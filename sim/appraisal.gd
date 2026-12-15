class_name Appraisal
extends RefCounted
## Mirabel's appraisal of a thing laid in the circle in the Magic Room
## (CAR-10; R7): stamped, paid by the desk, and refused unless it lies there.
## What it does, and whether it is cursed, are known from then on. Moved out
## of Simulation, which keeps a thin appraise().
##
## With reading at the desk on (dispatch puzzle K3), a found piece still
## unread is read under the glass (Reading), not appraised; everything else
## is appraised as before, until K8 retires appraisal.


static func appraise(sim: Simulation, item_uid: int) -> Dictionary:
	sim._record("appraise", [item_uid])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	if not bool(sim.tuning.value("magic.enabled")):
		return sim._refuse("Nobody can appraise that yet.")
	var entry := sim.find_stored(item_uid)
	if entry.is_empty() or int(entry["lent"]) != 0 or bool(entry["lost"]):
		return sim._refuse("That is not in the guild's stores.")
	if Reading.is_unread(entry, sim.data):
		return sim._refuse("That one is read under the glass at the desk, not in the circle.")
	if str(entry.get("room", "")) != "magic_room":
		return sim._refuse("Lay it in the circle in the Magic Room first.")
	if bool(entry.get("appraised", false)):
		return sim._refuse("%s has appraised that already." % sim._name("warden", "called"))
	var cost := sim.tuning.get_int("money.appraise_cost")
	if not sim.money.can_afford(cost):
		return sim._refuse("The desk budget cannot cover an appraisal.")
	if not sim._stamp("appraise"):
		return sim._refuse(Simulation.NO_SLOTS)
	sim.money.spend(cost)
	sim._current_week().spending += cost
	entry["appraised"] = true
	var item := sim.data.item_def(str(entry["item"]))
	var said := words(item)
	CaseNotes.appraised(sim, item)
	sim._log("%s appraised %s: %s" % [sim._name("warden"), str(item.get("name", "")).to_lower(), said])
	return sim._done({"uid": item_uid, "words": said, "cursed": bool(item.get("cursed", false))})


## What an appraisal says a thing does.
static func words(item: Dictionary) -> String:
	if not bool(item.get("magical", false)):
		return "Nothing in it but what you see."
	var out := str(item.get("does", "It holds a working."))
	if bool(item.get("cursed", false)):
		out += " Cursed. Do not lend it."
	return out
