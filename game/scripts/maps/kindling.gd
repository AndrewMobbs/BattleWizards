class_name Kindling
extends RefCounted
## Knows what on a map burns, how fast, and what each part of it could set
## alight. Parts go by their number on the map, because they are gone once they
## have burned down.

## Scenery that burns, by what it is called, and what it is made of. Living trees
## are too green to, and bridges too wet.
const SCENERY := {
	"hay": Elements.Surface.STRAW, "hayrick": Elements.Surface.STRAW, "beehives": Elements.Surface.STRAW,
	"hen house": Elements.Surface.WICKER, "stall": Elements.Surface.WICKER, "creels": Elements.Surface.WICKER, "nets": Elements.Surface.WICKER,
	"woodpile": Elements.Surface.PLANKS, "cart": Elements.Surface.PLANKS, "barrel": Elements.Surface.PLANKS, "crates": Elements.Surface.PLANKS,
	"beast pens": Elements.Surface.PLANKS, "sheepfold": Elements.Surface.PLANKS, "drying rack": Elements.Surface.PLANKS,
	"boat": Elements.Surface.PLANKS, "upturned boat": Elements.Surface.PLANKS, "longship": Elements.Surface.PLANKS,
	"peat stack": Elements.Surface.DAMP, "driftwood": Elements.Surface.DAMP, "fallen tree": Elements.Surface.DAMP,
}
## Scenery made of these burns quickly, and the rest slowly.
const LIGHT_STUFF := [Elements.Surface.STRAW, Elements.Surface.WICKER]
## Parts are looked up by squares of the map this wide, in metres.
const SQUARE := 5.0
## Fire climbs, so whatever is above it counts as this much nearer.
const CLIMBS := 0.6


## One part of something that burns.
class Part:
	var piece: Piece
	var tinder := Elements.Tinder.SLOW
	var middle := Vector3.ZERO
	## The box round everything solid in it, in its own space, and the way there.
	var box := AABB()
	var inwards := Transform3D()
	## The number of the part that it stands on, or -1.
	var support := -1
	## Health that it loses in each turn that it burns.
	var loss := 0
	## How far nodes of the walkable area round it are from it, in metres, for which
	## part of the grid, and the version of the walkable area that it is true for.
	var heat: Dictionary[int, float] = {}
	var heated := Rect2i()
	var heat_version := -1


	## Metres from a point to the nearest of it.
	func gap_to(p: Vector3) -> float:
		var local := inwards * p
		return local.distance_to(local.clamp(box.position, box.end))


## Everything that is left of what burns, by number.
var parts: Dictionary[int, Part] = {}
## The numbers of those in each building, or of one piece of scenery on its own.
var things: Dictionary[Object, PackedInt32Array] = {}
var _squares: Dictionary[Vector2i, PackedInt32Array] = {}
## What each part could set alight, as numbers with how far away they are.
var _beside: Dictionary[int, Dictionary] = {}


func _init(map: BattleMap) -> void:
	for piece in map.pieces:
		var tinder := of(piece)
		if tinder == Elements.Tinder.NONE:
			continue
		var part := Part.new()
		part.piece = piece
		part.tinder = tinder
		part.inwards = piece.global_transform.affine_inverse()
		var first := true
		for child in piece.get_children():
			var shape := child as CollisionShape3D
			if shape and shape.shape is BoxShape3D:
				var extent := (shape.shape as BoxShape3D).size
				var box := shape.transform * AABB(-extent / 2.0, extent)
				part.box = box if first else part.box.merge(box)
				first = false
		part.middle = piece.global_transform * part.box.get_center()
		part.support = piece.support.index if piece.support else -1
		part.loss = ceili(float(piece.whole) / Elements.FIRE_LASTS[tinder])
		parts[piece.index] = part
		var thing: Object = piece.building if piece.building else piece
		if thing not in things:
			things[thing] = PackedInt32Array()
		things[thing].append(piece.index)
		var square := _square(part.middle)
		if square not in _squares:
			_squares[square] = PackedInt32Array()
		_squares[square].append(piece.index)


## How well a piece burns.
static func of(piece: Piece) -> Elements.Tinder:
	if piece.unbreakable:
		return Elements.Tinder.NONE
	if piece.building or piece is Door:
		return piece.tinder
	if piece.called not in SCENERY:
		return Elements.Tinder.NONE
	return Elements.Tinder.QUICK if SCENERY[piece.called] in LIGHT_STUFF else Elements.Tinder.SLOW


## What the outside of a piece that burns is made of.
static func surface_of(piece: Piece) -> Elements.Surface:
	return piece.surface if piece.building or piece is Door else SCENERY[piece.called]


static func _square(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / SQUARE), floori(p.z / SQUARE))


## Those whose middles might be this near.
func _around(p: Vector3, reach: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var from := _square(p - Vector3(reach, 0, reach))
	var to := _square(p + Vector3(reach, 0, reach))
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			found.append_array(_squares.get(Vector2i(x, z), PackedInt32Array()))
	return found


## Everything within `reach` of any of these points.
func near(points: PackedVector3Array, reach: float) -> PackedInt32Array:
	const LARGEST := 3.5
	var found := {}
	for p in points:
		for i in _around(p, reach + LARGEST):
			if i in parts and i not in found and parts[i].gap_to(p) <= reach:
				found[i] = true
	return PackedInt32Array(found.keys())


## Every part that one could set alight in a turn, with how far it is.
func beside(index: int) -> Dictionary:
	if index not in _beside:
		var found := {}
		var middle := parts[index].middle
		var furthest: float = Elements.FIRE_SPREADS.values().max()
		for i in _around(middle, furthest):
			if i == index or i not in parts:
				continue
			var way := parts[i].middle - middle
			if way.y > 0.0:
				way.y *= CLIMBS
			if way.length() <= Elements.FIRE_SPREADS[parts[i].tinder]:
				found[i] = way.length()
		_beside[index] = found
	return _beside[index]


## Leaves out what has been destroyed.
func forget(index: int) -> void:
	parts.erase(index)
	_beside.erase(index)
