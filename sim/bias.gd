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

const RULES: Array[String] = ["low_spirits", "late_clearing", "no_temple_healing", "walkout_report"]


## True if this rule applies to them today.
static func has(staff: Staff, rule: String) -> bool:
	if staff == null or staff.bias_off.has(rule):
		return false
	for entry: Variant in staff.def.get("bias", []):
		if entry is Dictionary and str((entry as Dictionary).get("rule", "")) == rule:
			return true
	return false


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
