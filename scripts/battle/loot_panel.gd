class_name LootPanel
extends VBoxContainer
## The loot tally at the top left of the battle: each kill's coin flies here and
## adds to "+gold", and its EXP orb to "+EXP" below. It fades out once nothing has
## come in for a moment, and the next kill starts a new tally.

const COIN := preload("res://assets/sprites/icons/coin.png")
const ORB := preload("res://assets/sprites/icons/exp.png")
const HOLD := 1.5 ## Seconds the tally stays after the last loot.
const FADE := 0.4
const ICON := 34.0
const EXP_ICON := 28.0

var total := 0.0
var exp_total := 0.0
var _idle := 0.0
var _label: Label
var _exp_label: Label
var _exp_row: HBoxContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_label = _row(COIN, ICON, UITheme.outlined_label("", 26, UITheme.GOLD)).get_child(1)
	_exp_row = _row(ORB, EXP_ICON, UITheme.outlined_label("", 22, UITheme.EXP.lightened(0.2)))
	_exp_row.add_theme_constant_override("separation", 9) # line the smaller orb's text up with the coin's
	_exp_label = _exp_row.get_child(1)
	_exp_row.get_child(0).custom_minimum_size.x = ICON - 3
	modulate.a = 0.0


func _row(tex: Texture2D, icon_size: float, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_child(label)
	add_child(row)
	return row


func add(gold: float) -> void:
	total += gold
	_label.text = "+" + Stats.short(total)
	_show()


func add_exp(amount: float) -> void:
	exp_total += amount
	_exp_label.text = "+%s EXP" % Stats.short(exp_total)
	_show()


func _show() -> void:
	_idle = 0.0
	modulate.a = 1.0
	_exp_row.modulate.a = 1.0 if exp_total > 0.0 else 0.0


func clear() -> void:
	total = 0.0
	exp_total = 0.0
	_label.text = ""
	_exp_label.text = ""
	modulate.a = 0.0


## Where coins fly to: the middle of the coin icon, in the parent's coordinates.
func target() -> Vector2:
	return position + Vector2(ICON / 2.0, ICON / 2.0)


## Where EXP orbs fly to: the middle of the orb icon on the second row.
func exp_target() -> Vector2:
	return position + Vector2(ICON / 2.0, ICON + EXP_ICON / 2.0)


func _process(delta: float) -> void:
	if total <= 0.0 and exp_total <= 0.0:
		return
	_idle += delta
	if _idle > HOLD:
		modulate.a = 1.0 - (_idle - HOLD) / FADE
		if modulate.a <= 0.0:
			modulate.a = 0.0
			total = 0.0
			exp_total = 0.0
