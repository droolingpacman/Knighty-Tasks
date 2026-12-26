class_name CurrencyChip
extends HBoxContainer
## A resource's icon with how much the player holds: four in the top bar (TopBar.COUNTERS), Hearts and Crystals
## beside the training that spends them. Keeps itself up to date.

const ICON := 32
## currency key -> icon; "gold" is PlayerState.gold, the rest live in PlayerState.currencies.
const ICONS := {"gold": "coin", "stars": "star", "ingots": "ingot", "scrolls": "scroll", "hearts": "heart",
	"crystals": "crystal", "exp": "exp"}

var key := "gold"
var amount: Label
var held := 0.0: ## Already paid but still flying here (SpoilsFlight), so not shown yet.
	set(value):
		held = maxf(value, 0.0)
		refresh()
var _icon: TextureRect


func _init(currency := "gold", font_size := 24) -> void:
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	amount = UITheme.outlined_label("0", font_size)
	amount.add_theme_constant_override("outline_size", 6)
	add_child(amount)
	key = currency
	_icon.texture = icon_of(currency)
	tooltip_text = "Gold" if currency == "gold" else Journal.CURRENCY_NAMES[currency]


func _ready() -> void:
	Game.changed.connect(refresh)
	refresh()


static func icon_of(currency: String) -> Texture2D:
	return load("res://assets/sprites/icons/%s.png" % ICONS[currency])


func refresh() -> void:
	var s := Game.state
	amount.text = Stats.short(maxf((s.gold if key == "gold" else float(s.currencies[key])) - held, 0.0))
	# Digits differ in width, and 4 is the widest. Room for all 4s keeps what stands beside it still while Gold counts up.
	var widest := amount.text
	for digit in "012356789":
		widest = widest.replace(digit, "4")
	amount.custom_minimum_size.x = amount.get_theme_font("font").get_string_size(widest,
		HORIZONTAL_ALIGNMENT_LEFT, -1, amount.get_theme_font_size("font_size")).x
