class_name FinishedTalks
extends RefCounted
## Talks the day is done with: a debrief still open at night is over, and
## conversations that are over and will never be shown again are let go of
## at the start of each new day.
##
## Two kinds of talk take a new key every time: a client's interview at the
## desk ("intake:<quest id>", and every month's quests have new ids) and a
## party's debrief ("debrief:<party id>"). Kept, they would pile up all
## campaign: at version 1's scale, about 800 conversations and 12,000 lines
## of transcript by the year's end, about 11 MB. Once over, nothing reads
## them: an interview is read only while its client waits at the desk, and
## everything that looks up a debrief treats one that is gone as one that is
## over. What they led to is kept where it belongs: the quest, the party's
## report and the minutes, the Journal and what people remember.
##
## A plot's visitor ("visit:<beat>", or "visit:held_<agent>") is let go of
## the same way once over: nothing reads a visit after the visitor has gone.
##
## Every other kind (a chat in the hall, a sign-up, a request, a story, a
## trader's or a member of staff's talk) has one key per person, so a new
## talk replaces the old one and nothing piles up.


## At the end of the day, any debrief still open is over, and the loot on
## offer in it is settled.
static func close_debriefs(sim: Simulation) -> void:
	for party: Party in sim.parties:
		var key := Simulation.debrief_key(party.id)
		var debrief_talk: Conversation = sim.conversations.get(key)
		if debrief_talk != null and debrief_talk.is_open():
			debrief_talk.finish("day_over")
			sim._settle_bargain(key)


## Lets go of every interview that is over and whose client has left the
## desk, and every debrief that is over, with the F3 overlay's trace of each.
static func forget(sim: Simulation) -> void:
	for key: Variant in sim.conversations.keys():
		var text := str(key)
		var conversation: Conversation = sim.conversations[key]
		if not conversation.ended:
			continue
		if text.begins_with("debrief:") or text.begins_with(PlotVisits.KEY) \
				or (text.begins_with("intake:") and not sim.intake.has(text.trim_prefix("intake:"))):
			sim.conversations.erase(key)
			sim.talk_traces.erase(key)
