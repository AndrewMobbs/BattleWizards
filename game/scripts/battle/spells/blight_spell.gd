class_name BlightSpell
extends GroundSpell
## Rots whatever stands there. Doors, trees, carts and field walls soon fall to bits, but
## it does little to a house and less to a castle. It doesn't touch people.

const ROT := Color("4d5a34")
## How much of it tells on a building, by what the wall is made of.
const ON_TIMBER := 0.4
const ON_STONE := 0.15
## What it is worth to an enemy to strike at a door that keeps them all out, and to take
## away what a wizard is hiding behind, in health.
const AGAINST_A_DOOR := 60.0
const AGAINST_COVER := 56.0
## How near to a wizard something must stand to be their cover, and how much of them it
## has to hide.
const SHELTER := 2.5
const HIDDEN := 0.5


func unfit(cast: Cast) -> String:
	return "There is nothing to rot there" if _touched(cast).is_empty() else ""


func happen(cast: Cast) -> void:
	var battle := cast.battle
	await battle.fx.bolts.loose("dread", cast.unit.eye(), cast.point, cast.point, true)
	battle.fx.burst(cast.point, ROT, 40, 2.0, 0.3, 1.2)
	battle.watch.noise(cast.point, Senses.BLAST_NOISE, cast.point)
	var fallen: Array[Piece] = []
	var touched := _touched(cast)
	for piece in touched:
		piece.hp -= _damage(piece, cast)
		if piece.hp <= 0:
			fallen.append(piece)
		else:
			piece.strike(cast.point)
	var named := _named(fallen if not fallen.is_empty() else touched)
	battle.hud.say("%s blights the %s%s" % [cast.unit.title, named, ", which falls to pieces" if not fallen.is_empty() else ""])
	await battle.harm.bring_down(battle.map.fell(fallen), cast.point, cast.data["radius"])
	await battle.get_tree().create_timer(0.4).timeout


func describe(cast: Cast) -> String:
	return "Rots the %s" % _named(_touched(cast))


func falling(cast: Cast) -> Array[Piece]:
	return _touched(cast).filter(func(piece: Piece) -> bool: return piece.hp <= _damage(piece, cast))


static func _named(pieces: Array[Piece]) -> String:
	for piece in pieces:
		if piece.called:
			return piece.called
	return "wall" if pieces.any(func(piece: Piece) -> bool: return piece.building != null) else "cover"


static func _damage(piece: Piece, cast: Cast) -> int:
	var share := 1.0 if piece.building == null else ON_STONE if piece.is_stone() else ON_TIMBER
	return roundi(cast.data["structure_damage"] * share)


## Scenery, doors, and the walls of buildings.
static func _touched(cast: Cast) -> Array[Piece]:
	var radius: float = cast.data["radius"]
	return cast.battle.map.pieces.filter(func(piece: Piece) -> bool:
		return not piece.unbreakable and not piece is Bombard and (piece.building == null or piece.can_crack()) \
				and piece.global_position.distance_to(cast.point) <= piece.reach + radius and piece.gap_to(cast.point) < radius)


## The door that keeps them out comes first. Otherwise it is for whatever hides a wizard.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	var eye := cast.unit.eye()
	if cast.battle.siege.target and cast.battle.siege.is_shut_out(cast.unit):
		var door := cast.battle.siege.target
		var hit := _met(cast, eye, door.global_transform * Vector3(0, minf(1.3, door.tall / 2.0), 0))
		if hit.get("collider") == door:
			found.append(cast.at(hit["position"]).valued(AGAINST_A_DOOR))
	for wizard in wizards:
		if cast.battle.aim.exposure_of(eye, wizard) > HIDDEN:
			continue
		var chest := wizard.global_position + Vector3.UP * 0.7
		var hit := _met(cast, eye, chest)
		var cover := hit.get("collider") as Piece
		if cover and cover.building == null and not cover is Door and chest.distance_to(hit["position"]) < SHELTER and cover.hp <= _damage(cover, cast) and not cover.unbreakable:
			found.append(cast.at(hit["position"]).valued(AGAINST_COVER))
	return found


static func _met(cast: Cast, from: Vector3, to: Vector3) -> Dictionary:
	return cast.battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
