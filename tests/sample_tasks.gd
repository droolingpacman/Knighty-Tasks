class_name SampleTasks
extends RefCounted
## A few everyday tasks for tests and screenshots. A real new game starts with none.


static func journal(today: String) -> Journal:
	var j := Journal.new()
	add_to(j, today)
	return j


static func add_to(j: Journal, today: String) -> void:
	for t in [
		["Let the dogs out", "care", 0], ["Fed the dogs dinner", "care", 0],
		["Went to work", "work", 2], ["Took a shower", "health", 0],
		["Did the dishes", "chores", 1], ["Worked out", "health", 1], ["Read", "personal", 1],
	]:
		j.add_task(t[0], t[1], t[2], today)
