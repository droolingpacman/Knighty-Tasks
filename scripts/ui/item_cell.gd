class_name ItemCell
extends CollectionTile
## A gear tile: the item in the border of its grade and stars (UITheme.gear_border) with its stars, "+N" enhance level
## and awakenings in the corner, an "E" badge when equipped, and its copies as a
## bar under the frame (full means it can merge). Locked items are dark silhouettes.
## A red dot marks a tile that can merge or beats the item equipped in its slot.

const SIZE := UITheme.GEAR_TILE * UITheme.PX
const ICON := 96 ## The 32 px icons at 3x.
const UNDER := 14 ## From the tile to its bar, past the border's foot.

var slot := ""
var rank := 0


func _init() -> void:
	super(SIZE)
	icon_rect.size = Vector2(ICON, ICON)
	icon_rect.position = Vector2((SIZE.x - ICON) / 2, 12)
	bottom.position.y = SIZE.y - 31
	bar_label.position.y += UNDER - bar_gap
	custom_minimum_size.y += UNDER - bar_gap
	bar_gap = UNDER


func show_item(state: PlayerState, item_slot: String, item_rank: int) -> void:
	slot = item_slot
	rank = item_rank
	var it = state.items.get(GearDB.item_id(slot, rank))
	frame_art = UITheme.gear_border(rank, UITheme.PX, it == null)
	queue_redraw()
	icon_rect.texture = GearDB.icon(slot, rank)
	bottom.text = GearDB.stars(rank)
	if it == null:
		icon_rect.modulate = Color(0, 0, 0, 0.75)
		bottom.modulate.a = 0.4
		corner.text = ""
		badge.text = ""
		dot.visible = false
		set_bar(-1.0)
		return
	icon_rect.modulate = Color.WHITE
	bottom.modulate.a = 1.0
	var aw: int = it.get("awaken", 0)
	corner.text = ("+%d" % it["level"] if it["level"] > 0 else "") + (" ✦%d" % aw if aw > 0 else "")
	var equipped: int = state.equipped[slot]
	badge.text = "E" if equipped == rank else ""
	if rank < Balance.RANKS - 1:
		set_bar(float(it["count"]) / Balance.MERGE_COST, "%d/%d" % [it["count"], Balance.MERGE_COST])
	else:
		set_bar(-1.0)
	var better := equipped < 0 or Armory.effect_of(state, slot, rank) > Armory.effect_of(state, slot, equipped)
	dot.visible = Armory.can_merge(state, slot, rank) or better
