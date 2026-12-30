class_name FireSpell
extends BoltSpell
## A firebolt. If it meets a building or scenery instead of a person it may set
## light to that, in one small place. How likely that is depends on what it is
## made of. It can be aimed at such things with nobody there.


func useless(cast: Cast) -> String:
	return "" if cast.battle.fires.touched(landing(cast)) >= 0 else "Choose an enemy, or something that would burn"


## One that misses flies on until it meets something, so that it can light that.
func wide(cast: Cast, to: Vector3) -> Vector3:
	return super(cast, to + cast.unit.eye().direction_to(to) * Rules.STRAY_BEYOND)


## Whoever is hit takes all of it.
func loose(cast: Cast, to: Vector3, hit: bool) -> void:
	await super(cast, to, hit and cast.target != null)
	if hit and cast.target:
		return
	var fires := cast.battle.fires
	var index := fires.touched(to)
	if index < 0:
		return
	if cast.battle.rng.randf() < likely(cast, index):
		fires.light(PackedInt32Array([index]), cast.unit.team)
	elif cast.target == null:
		cast.battle.hud.say("The %s doesn't catch" % fires.thing_of(index).called)
		cast.battle.fx.floating_text(to, "Didn't catch", Color("dddddd"))


## The chance that it lights a part, from 0 to 1. One that is almost spent seldom does.
func likely(cast: Cast, index: int) -> float:
	return Elements.FIREBOLT_LIGHTS[Kindling.surface_of(cast.battle.fires.kindling.parts[index].piece)] * cast.strength()


## What it might light, so that the player is warned if people live there.
func kindling(cast: Cast) -> PackedInt32Array:
	var index := cast.battle.fires.touched(landing(cast)) if cast.target == null else -1
	return PackedInt32Array() if index < 0 else PackedInt32Array([index])


func describe(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	var index := cast.battle.fires.touched(landing(cast))
	return "%d%% to set fire to the %s" % [roundi(likely(cast, index) * 100), cast.battle.fires.thing_of(index).called]
