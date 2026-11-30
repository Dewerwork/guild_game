extends GutTest
## Days, weeks, and time slots.

const H := preload("res://tests/helpers.gd")


func test_month_is_four_weeks_of_seven_days() -> void:
	var calendar := Calendar.new(H.brief_tuning())
	assert_eq(calendar.days_in_month, 28)
	assert_eq(calendar.weeks_in_month(), 4)
	var weeks := {}
	for day: int in range(1, 29):
		calendar.day = day
		weeks[day] = calendar.week()
	assert_eq(weeks[1], 1)
	assert_eq(weeks[7], 1)
	assert_eq(weeks[8], 2)
	assert_eq(weeks[21], 3)
	assert_eq(weeks[28], 4)


func test_week_ends_fall_on_days_7_14_21_and_28() -> void:
	var calendar := Calendar.new(H.brief_tuning())
	var ends: Array[int] = []
	for day: int in range(1, 29):
		calendar.day = day
		if calendar.is_week_end():
			ends.append(day)
	assert_eq(PackedInt32Array(ends), PackedInt32Array([7, 14, 21, 28]))


func test_eight_slots_a_day_and_a_ninth_stamp_is_refused() -> void:
	var calendar := Calendar.new(H.brief_tuning())
	for i: int in range(8):
		assert_true(calendar.spend(1), "stamp %d" % (i + 1))
	assert_false(calendar.spend(1), "ninth stamp")
	assert_eq(calendar.slots_left, 0)
	calendar.advance()
	assert_eq(calendar.slots_left, 8, "slots refill the next day")
	assert_eq(calendar.day, 2)
