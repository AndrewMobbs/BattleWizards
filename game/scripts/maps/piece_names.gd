class_name PieceNames
extends RefCounted
## What each piece of a map is called in saved games, so that damage can be put
## back where it was. It goes by where a piece is, and not by when it was made, so
## things can be added to a map, taken away or made in another order, and only what
## has gone loses its damage.
##
## A part of a building is named after the building and its place in that: "barn: 20
## 0 45" is 2 m along its front and 4.5 m back. If a place has only one barn it
## keeps its damage even when it is moved. Where there are several of a kind, their
## place on the map tells them apart. Anything else goes by its place on the map.

## Places are told apart to a tenth of a metre. Most lie on a multiple of that or
## halfway between two, so this keeps them from being rounded one way today and the
## other way tomorrow.
const FINE := 10.0
const OFF_CENTRE := 0.1


static func give(map: BattleMap) -> void:
	var alike := {}
	for building in map.buildings:
		alike[building.called] = alike.get(building.called, 0) + 1
	var given := {}
	for piece in map.pieces:
		var id := _place_of(piece, alike)
		# Several can stand on one spot, such as the storeys of a tower.
		given[id] = given.get(id, 0) + 1
		piece.id = id if given[id] == 1 else "%s, %d" % [id, given[id]]


static func _place_of(piece: Piece, alike: Dictionary) -> String:
	if piece.building == null:
		return "%d %d" % [_rounded(piece.position.x), _rounded(piece.position.z)]
	var place := piece.building.place
	var within := place.affine_inverse() * piece.position
	var home := piece.building.called
	if alike[home] > 1:
		home += " at %d %d" % [_rounded(place.origin.x), _rounded(place.origin.z)]
	return "%s: %d %d %d" % [home, _rounded(within.x), _rounded(within.y), _rounded(within.z)]


static func _rounded(metres: float) -> int:
	return roundi(metres * FINE + OFF_CENTRE)
