extends GutTest
## The layout record (SIM-1, SIM-2): where things are put is looks only. A
## month played twice, once with every layout entry (folder order, stamp
## marks, slips on the board, things' places in the stores, the stores'
## labels, and furnishings' spots in your room) shuffled each day, ends in
## the same simulation. Each phase that
## adds a key to the layout adds it to the shuffle here.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const Layout := preload("res://ui/layout.gd")
const OwnRoomView := preload("res://ui/views/own_room_view.gd")


func _play(shuffle: bool) -> Dictionary:
	var main := MainScene.instantiate() as Main
	main.start_seed = 23
	main.start_data = H.content_data({"living.enabled": true})
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child(main)
	var player := RandomPlayer.new(23)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for day: int in range(28):
		if main.sim.campaign_over:
			break
		if shuffle:
			for section: String in ["roster", "away", "closed"]:
				var ids: Array = main.sim.files_view().filter(func(r: Dictionary) -> bool: return r["section"] == section).map(
					func(r: Dictionary) -> String: return str(r["id"]))
				for i: int in range(ids.size() - 1, 0, -1):
					var j := rng.randi_range(0, i)
					var kept: Variant = ids[i]
					ids[i] = ids[j]
					ids[j] = kept
				main.layout.folders[section] = ids
			# Every mark kept on a lasting paper, moved somewhere else on it.
			for paper: String in main.layout.stamps:
				for mark: Dictionary in main.layout.stamps[paper]:
					mark["x"] = rng.randf_range(0.0, 400.0)
					mark["y"] = rng.randf_range(0.0, 300.0)
					mark["tilt"] = rng.randf_range(-10.0, 10.0)
			main.layout.add_stamp("file:%d" % day, "D", Vector2(rng.randf_range(0, 300), rng.randf_range(0, 300)))
			# Every slip and notice on the board, moved, re-pinned and re-piled.
			main.refresh()
			for id: String in main.layout.slips:
				var entry: Dictionary = main.layout.slips[id]
				entry["x"] = rng.randf_range(0.0, 800.0)
				entry["y"] = rng.randf_range(0.0, 400.0)
				entry["order"] = rng.randi_range(-50, 50)
				entry["pin"] = rng.randi_range(0, 4)
			# Every thing the guild owns, kept in some other store's slot, and
			# every plate labelled afresh; then a walk into each store.
			for entry: Dictionary in main.sim.armoury:
				var store: String = ["armoury", "cellar"][rng.randi_range(0, 1)]
				var spots := StoreView.spots_of(store)
				var spot: Dictionary = spots[rng.randi_range(0, spots.size() - 1)]
				main.layout.place_item(int(entry["uid"]), str(spot["key"]), rng.randi_range(0, 30))
			for store: String in ["armoury", "cellar"]:
				for spot: Dictionary in StoreView.spots_of(store):
					main.layout.set_label(str(spot["key"]), "Label %d" % rng.randi_range(0, 999))
			# Every furnishing in your room, on some other spot (L7).
			var spots: Array = OwnRoomView.SPOTS.keys()
			for owned: Dictionary in main.sim.furnishings:
				main.layout.place_furnishing(int(owned["uid"]), str(spots[rng.randi_range(0, spots.size() - 1)]))
			await main.go_to_shelf()
			main.view_manager.back()
		# Both runs walk into a store each day: looking in is the simulation's
		# business, and the same either way.
		await main.go_to_hallway(true)
		await main.enter_room(["armoury", "cellar", "stairs"][day % 3])
		main.view_manager.back()
		main.view_manager.back()
		player.play_day(main.sim)
		main.refresh()
	var snapshot := main.sim.snapshot()
	main.queue_free()
	return snapshot


func test_shuffling_the_layout_changes_nothing_in_the_simulation() -> void:
	var plain := await _play(false)
	var shuffled := await _play(true)
	assert_eq(shuffled, plain, "the same month, whatever the layout")


func test_the_layout_record_round_trips() -> void:
	var layout := Layout.new()
	layout.move_folder("roster", ["a", "b", "c"], "c", 0)
	var copy := Layout.new()
	copy.from_dict(layout.to_dict())
	assert_eq(copy.folder_order("roster", ["a", "b", "c"]), ["c", "a", "b"] as Array[String])
	assert_eq(copy.folder_order("roster", ["a", "b", "c", "d"]), ["c", "a", "b", "d"] as Array[String],
		"a new file joins at the end")
