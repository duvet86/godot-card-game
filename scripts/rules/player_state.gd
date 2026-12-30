class_name PlayerState
extends RefCounted
## One side of a match. `deck`, `hand` and `discard` hold card ids.

var name := ""
var health := 0
var spark := 0
var spark_cap := 0
var fatigue := 0
var shifted := false
## Whether it has used Infuse this turn.
var infused := false
## Spark it goes without on its next turn.
var ebbed := 0
var deck: Array[String] = []
var hand: Array[String] = []
var discard: Array[String] = []
var lanes: Array[Kith] = [null, null, null]
## Card id of the face-down trap in each lane, or "".
var traps: Array[String] = ["", "", ""]


func copy() -> PlayerState:
	var p := PlayerState.new()
	p.name = name
	p.health = health
	p.spark = spark
	p.spark_cap = spark_cap
	p.fatigue = fatigue
	p.shifted = shifted
	p.infused = infused
	p.ebbed = ebbed
	p.deck = deck.duplicate()
	p.hand = hand.duplicate()
	p.discard = discard.duplicate()
	p.traps = traps.duplicate()
	for i in lanes.size():
		p.lanes[i] = lanes[i].copy() if lanes[i] else null
	return p
