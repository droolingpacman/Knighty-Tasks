class_name SpoilsFlight
extends Control
## What the sack over the battle held (SpoilsButton), shown as it's collected: coins and EXP orbs burst out of it and
## fly to the Gold counter and the EXP bar in the top bar, and the amounts stand where it was for a moment. It only shows:
## everything is already paid.

const COINS := 10
const ORBS := 6
const STAGGER := 0.05 ## Seconds between one and the next.
const POP := 0.25
const FLY := 0.45
const HOLD := 3.0 ## Seconds the amounts stay.
const FADE := 0.5

var _amounts: VBoxContainer


func _init() -> void:
	name = "SpoilsFlight"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play(paid: Dictionary, from: Vector2, sky: Rect2, roomy: bool, top: TopBar) -> void:
	Sound.play("chest")
	top.counter("gold").held += paid["gold"]
	for k in COINS:
		_send(LootPanel.COIN, from, k * STAGGER, func(): return top.counter("gold").global_position + Vector2.ONE * CurrencyChip.ICON / 2.0,
			func(): top.counter("gold").held -= paid["gold"] / COINS)
	for k in ORBS:
		_send(LootPanel.ORB, from, (k + 0.5) * STAGGER, top.exp_spot, Callable())
	_tell(paid, sky, roomy)


## One coin or orb: out of the sack, a moment's rest, then to wherever `target` says by then.
func _send(picture: Texture2D, from: Vector2, delay: float, target: Callable, landed: Callable) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = picture
	sprite.position = from
	add_child(sprite)
	var pop := from + Vector2(randf_range(-130, 130), randf_range(-60, 90))
	var t := create_tween()
	t.tween_property(sprite, "position", pop, POP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(delay)
	t.tween_method(func(part: float): sprite.position = pop.lerp(target.call(), part), 0.0, 1.0, FLY) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func():
		sprite.queue_free()
		Sound.play("coin")
		if landed.is_valid():
			landed.call())


## The amounts and the time they took, large, in the middle of the sky where the sack was.
func _tell(paid: Dictionary, sky: Rect2, roomy: bool) -> void:
	if is_instance_valid(_amounts):
		_amounts.queue_free()
	var box := VBoxContainer.new()
	_amounts = box
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2 if roomy else -4)
	var sizes := [48, 40, 26] if roomy else [30, 26, 22]
	var lines := [["+%s Gold" % Stats.short(paid["gold"]), UITheme.GOLD], ["+%s EXP" % Stats.short(paid["exp"]), UITheme.EXP.lightened(0.2)],
		["Fought on for %s" % Fireside.time_text(floorf(paid["seconds"] / 60.0) * 60.0), UITheme.TEXT]]
	for i in lines.size():
		var label := UITheme.outlined_label(lines[i][0], sizes[i], lines[i][1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	add_child(box)
	box.size = box.get_combined_minimum_size()
	box.position = Vector2(sky.get_center().x - box.size.x / 2.0, sky.position.y).round()
	var t := box.create_tween()
	t.tween_interval(HOLD)
	t.tween_property(box, "modulate:a", 0.0, FADE)
	t.tween_callback(box.queue_free)
