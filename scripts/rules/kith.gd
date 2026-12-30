class_name Kith
extends RefCounted
## A creature in a lane.

var uid := 0
var card: CardData
## Ids of every form it has been, so all its cards reach the discard pile together.
var forms: Array[String] = []
var damage := 0
var shield := 0
var burn := 0
var rooted := false
var rooted_until := 0
var guarding := false
## One of CardData.POWERS, or NONE.
var power := CardData.Effect.NONE
## Extra damage for its next attack, from Infuse.
var boost := 0
var played_turn := 0
var evolved_turn := 0
var attacked_turn := 0


func health_left() -> int:
	return card.health - damage


func copy() -> Kith:
	var k := Kith.new()
	k.uid = uid
	k.card = card
	k.forms = forms.duplicate()
	k.damage = damage
	k.shield = shield
	k.burn = burn
	k.rooted = rooted
	k.rooted_until = rooted_until
	k.guarding = guarding
	k.power = power
	k.boost = boost
	k.played_turn = played_turn
	k.evolved_turn = evolved_turn
	k.attacked_turn = attacked_turn
	return k
