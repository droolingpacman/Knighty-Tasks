class_name LootPanel
extends HBoxContainer
## The loot tally at the top left of the battle: each kill's coin flies here and
## adds to "+gold". It fades out once nothing has come in for a moment, and the
## next kill starts a new tally.

const COIN := preload("res://assets/sprites/icons/coin.png")
const HOLD := 1.5 ## Seconds the tally stays after the last loot.
const FADE := 0.4

var total := 0.0
var _idle := 0.0
var _icon := TextureRect.new()
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_icon.texture = COIN
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.custom_minimum_size = Vector2(36, 36)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_label = UITheme.outlined_label("", 26, UITheme.GOLD)
	add_child(_label)
	modulate.a = 0.0


func add(gold: float) -> void:
	total += gold
	_idle = 0.0
	_label.text = "+" + Stats.short(total)
	modulate.a = 1.0


func clear() -> void:
	total = 0.0
	modulate.a = 0.0


## Where coins fly to: the middle of the coin icon, in the parent's coordinates.
func target() -> Vector2:
	return position + Vector2(18, size.y / 2.0)


func _process(delta: float) -> void:
	if total <= 0.0:
		return
	_idle += delta
	if _idle > HOLD:
		modulate.a = 1.0 - (_idle - HOLD) / FADE
		if modulate.a <= 0.0:
			modulate.a = 0.0
			total = 0.0
