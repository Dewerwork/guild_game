class_name Appraisal
extends RefCounted
## Mirabel's appraisal of a thing laid in the circle in the Magic Room
## (CAR-10; R7): stamped, paid by the desk, and refused unless it lies there.
## What it does, and whether it is cursed, are known from then on. Moved out
## of Simulation, which keeps a thin appraise().
##
## With reading at the desk on (dispatch puzzle K3), a found piece still
## unread is read under the glass (Reading), not appraised. With the rooms
## automatic (K8) she appraises only what nothing else can tell: a piece a
## plot's evidence lies in (plot_fact), whose appraisal teaches its fact, and
## a magical piece with no enchantment, such as grave goods. Anything else is
## refused, free.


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
	var retired := refusal(sim, sim.data.item_def(str(entry["item"])))
	if not retired.is_empty():
		return sim._refuse(retired)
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


## With the rooms automatic (K8), why she will not appraise a thing, or ""
## (and always "" with the switch off): the armoury row shows it, and the
## appraisal order gives it in place of the seal.
static func refusal(sim: Simulation, item: Dictionary) -> String:
	if not Infirmary.on(sim.tuning) or still_appraised(item):
		return ""
	return str((Infirmary.words_of(sim.data).get("refused", {}) as Dictionary).get("appraise", "")).format(
		{"warden": sim._name("warden", "called")})


## An armoury row's part (K8): "no_appraisal", why she will not appraise a
## thing not yet appraised, only when she will not.
static func row(sim: Simulation, item: Dictionary, appraised: bool) -> Dictionary:
	var why := "" if appraised else refusal(sim, item)
	return {} if why.is_empty() else {"no_appraisal": why}


## With the rooms automatic (K8), whether she still appraises a thing: a
## plot's evidence, or a magical piece with no enchantment.
static func still_appraised(item: Dictionary) -> bool:
	return not str(item.get("plot_fact", "")).is_empty() \
		or (bool(item.get("magical", false)) and Enchant.of_item(item).is_empty())


## What an appraisal says a thing does.
static func words(item: Dictionary) -> String:
	if not bool(item.get("magical", false)):
		return "Nothing in it but what you see."
	var out := str(item.get("does", "It holds a working."))
	if bool(item.get("cursed", false)):
		out += " Cursed. Do not lend it."
	return out
