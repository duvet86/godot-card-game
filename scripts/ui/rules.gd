extends Control
## The rules page. Numbers come from the rules themselves, so they can't go out of date.


func _ready() -> void:
	var beats: PackedStringArray = []
	for element: CardData.Element in CardData.BEATS:
		beats.append("%s beats %s" % [CardData.colored_element(element), CardData.colored_element(CardData.BEATS[element])])
	for element: CardData.Element in CardData.BEATS:
		%Text.text = %Text.text.replace("(%s)" % CardData.ELEMENT_NAMES[element], "(%s)" % CardData.colored_element(element))
	%Text.text = %Text.text.format({
		health = MatchState.START_HEALTH, start = MatchState.START_SPARK, most = MatchState.MAX_SPARK,
		bonus = MatchState.ELEMENT_BONUS, beats = "\n".join(beats), size = DeckData.SIZE,
		infuse_cost = MatchState.INFUSE_COST, infuse = MatchState.INFUSE_DAMAGE, copies = DeckData.MAX_COPIES, firsts = DeckData.MIN_FIRST_FORMS,
	})
