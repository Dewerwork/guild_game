class_name Clients
extends RefCounted
## Clients as people (town design 7, town-build-brief section 8). Every quest
## but those passing through names its client by id: a townsperson with the
## role client, who lives in town or in the country, and whose record says
## how the desk knows them (Quest.client_block).

## The bands a client greets the clerk in, by their view of the guild, as a
## tradesperson greets by standing.
const BANDS: Array[String] = ["warm", "friendly", "cool", "wary"]


## Every problem with a set of greetings by band: an object of band -> a list
## of lines, each band one of BANDS, each list with lines in it.
static func greeting_problems(greetings: Variant, where: String) -> Array[String]:
	var problems: Array[String] = []
	if not greetings is Dictionary:
		return ["%s must be an object of band -> lines." % where]
	for band: Variant in greetings:
		if not BANDS.has(str(band)):
			problems.append("%s have an unknown band, %s; a band is one of %s." % [where, band, ", ".join(BANDS)])
			continue
		var lines: Variant = greetings[band]
		if not lines is Array or (lines as Array).is_empty() \
				or (lines as Array).any(func(line: Variant) -> bool: return str(line).strip_edges().is_empty()):
			problems.append("%s for %s must be a list of lines." % [where, band])
	return problems
