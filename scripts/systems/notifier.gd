class_name Notifier
extends RefCounted
## Sends a Reminders plan to the phone through the KnightlyNotify Android plugin
## (native/android-notify). On desktop, and in tests, there is no plugin and
## every call does nothing.

const SINGLETON := "KnightlyNotify"


static func available() -> bool:
	return Engine.has_singleton(SINGLETON)


## Replaces every scheduled reminder with `plan` (from Reminders.plan).
static func sync(plan: Array, now_unix: int) -> void:
	if not available():
		return
	var n := Engine.get_singleton(SINGLETON)
	for id in Reminders.all_ids():
		n.cancel(id)
	for r in plan:
		n.schedule(r["id"], r["title"], r["body"], maxi(r["at"] - now_unix, 1))


static func cancel_all() -> void:
	if available():
		for id in Reminders.all_ids():
			Engine.get_singleton(SINGLETON).cancel(id)


## Android 13+ asks before an app may post notifications.
static func has_permission() -> bool:
	return not available() or Engine.get_singleton(SINGLETON).hasPermission()


static func request_permission() -> void:
	if available():
		Engine.get_singleton(SINGLETON).requestPermission()


## Posts a sample reminder in a few seconds (Settings › Test).
static func test(seconds := 5) -> void:
	if available():
		Engine.get_singleton(SINGLETON).schedule(Reminders.LOOT_ID + 1, "Knightly Tasks",
			"Reminders are on. See you this evening!", seconds)
