class_name FavorsDialog
extends AcceptDialog
## Vesper's Favors, opened from her lantern over the battle (FavorButton), in the look of the other pop-ups
## (DetailDialog): her story about the current favor, or her thanks once it's done (VesperTales), then the favor on a
## slab with its progress, where to go for it and its pay, and Claim. It stays open after a claim only while the next
## one can be claimed too.

const WIDTH := 620.0
const PAD := 16
const SPEECH_WIDTH := WIDTH - 96.0 - 36.0 ## Beside her portrait in its socket.

var speech: Label ## Her story about the favor, or her thanks (VesperTales).
var hint: Label ## Where to go for it.
var _slab: PanelContainer
var _goal: Label
var _count: Label
var _bar: ProgressBar
var _stars: Label
var _scrolls: Label
var _place: Label
var _claim: Button


static func open(parent: Node) -> FavorsDialog:
	var d := FavorsDialog.new()
	parent.add_child(d)
	d.popup_centered()
	return d


func _init() -> void:
	ok_button_text = "Close"
	# Not exclusive, so a tap outside reaches the backdrop and closes it.
	exclusive = false
	transient = true
	var box := UITheme.frame_dialog(self)
	Scrim.attach(self, true)
	box.custom_minimum_size.x = WIDTH
	box.add_child(UITheme.title_band("Vesper's Favors"))

	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", 18)
	box.add_child(talk)
	var socket := PanelContainer.new()
	socket.add_theme_stylebox_override("panel", UITheme.piece("socket", 9))
	socket.add_child(VesperSays.face(2))
	socket.size_flags_vertical = Control.SIZE_SHRINK_BEGIN # square, however long the story
	talk.add_child(socket)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	talk.add_child(words)
	_place = UITheme.label("", 22, UITheme.DIM)
	words.add_child(_place)
	speech = UITheme.label("", 24)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size.x = SPEECH_WIDTH # or it's first measured 1 px wide, and tall
	words.add_child(speech)

	_slab = PanelContainer.new()
	box.add_child(_slab)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 12)
	_slab.add_child(lines)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	lines.add_child(top)
	_goal = UITheme.label("", 26)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.custom_minimum_size.x = 440.0
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_goal)
	_count = UITheme.label("", 24, UITheme.DIM)
	top.add_child(_count)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 16)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	lines.add_child(_bar)
	hint = UITheme.label("", 22, UITheme.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = WIDTH - PAD * 2
	lines.add_child(hint)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	lines.add_child(foot)
	var pays := UITheme.label("Reward", 22, UITheme.DIM)
	pays.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(pays)
	_stars = _pay(foot, "stars")
	_stars.custom_minimum_size.x = 34 # sets the two apart
	_scrolls = _pay(foot, "scrolls")

	_claim = UITheme.accent(UITheme.button("Claim", 26))
	_claim.custom_minimum_size = Vector2(240, 68)
	_claim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_claim.pressed.connect(_on_claim)
	box.add_child(_claim)
	visibility_changed.connect(func():
		if not visible:
			queue_free())


func _ready() -> void:
	Game.changed.connect(refresh)
	refresh()


## A reward's icon and amount.
func _pay(parent: Control, currency: String) -> Label:
	var icon := TextureRect.new()
	icon.texture = CurrencyChip.icon_of(currency)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(32, 32)
	parent.add_child(icon)
	var l := UITheme.label("", 24)
	parent.add_child(l)
	return l


func refresh() -> void:
	var s := Game.state
	var step := VesperFavors.current(s)
	if step.is_empty():
		return
	var done := VesperFavors.is_done(step, s, Game.journal)
	speech.text = VesperTales.line(s.errand, done)
	hint.text = VesperFavors.HINTS[VesperFavors.way(step, s, Game.journal, DayKey.today())["hint"]]
	hint.visible = not done
	_goal.text = VesperFavors.text(step)
	_count.text = "Done" if done else "%d/%d" % [VesperFavors.progress(step, s, Game.journal), step[2]]
	_bar.value = float(VesperFavors.progress(step, s, Game.journal)) / float(step[2])
	_stars.text = str(step[3])
	_scrolls.text = str(step[4])
	_place.text = "Favor %d of %d" % [s.errand + 1, VesperFavors.count()]
	_count.add_theme_color_override("font_color", UITheme.GOLD if done else UITheme.DIM)
	_slab.add_theme_stylebox_override("panel", UITheme.row(PAD, UITheme.GOLD, 0.12) if done else UITheme.row(PAD))
	_claim.visible = done
	reset_size()


func _on_claim() -> void:
	Game.claim_favor()
	if not VesperFavors.can_claim(Game.state, Game.journal):
		hide()
