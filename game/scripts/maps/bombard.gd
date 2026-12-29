class_name Bombard
extends Piece
## A great iron gun on a bed of oak, brought up to batter a stronghold and too heavy
## to move again. It points along +z. When and at what it is fired is up to Gunnery.

const HP := 60
const BORE := 0.27
## The mouth of the barrel, from the ground beneath the middle of it.
const MOUTH := Vector3(0, 0.95, 1.55)
## Where the crew stand: behind it, to either side, and out of the way of the recoil.
const STATIONS: Array[Vector3] = [Vector3(-1.3, 0, -1.2), Vector3(1.3, 0, -1.2)]
const IRON := Color(0.17, 0.17, 0.19)

## Whether somebody has driven a nail into the touch-hole, so that it can't be fired.
var spiked := false


static func emplace(map: BattleMap, at: Transform3D) -> Bombard:
	var gun := Bombard.new()
	gun.called = "bombard"
	gun.hp = HP
	gun.whole = HP
	# Cast iron cracks as stone does.
	gun.stone = true
	gun.transform = at
	map.add_piece(gun)
	gun.add_block(Vector3(1.1, 1.3, 2.9), Vector3(0, 0.65, 0.05))
	gun.add_look(Masonry.shape("bombard", _draw), Masonry.material("scenery"))
	return gun


func muzzle() -> Vector3:
	return global_transform * MOUTH


func stations() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for at in STATIONS:
		places.append(global_transform * at)
	return places


## A barrel hooped like a cask, with a narrower chamber behind for the powder, laid on
## baulks and chocked with a post. Beside it are its shot and a keg.
static func _draw(m: Masonry) -> void:
	var tail := Vector3(0, 0.62, -1.15)
	var waist := Vector3(0, 0.74, -0.35)
	_tube(m, tail, waist, 0.21, IRON)
	_tube(m, waist, MOUTH, 0.36, IRON)
	for i in 7:
		var at := waist.lerp(MOUTH, i / 6.0)
		var along := (MOUTH - waist).normalized() * 0.05
		_tube(m, at - along, at + along, 0.42, IRON * 1.35)
	for i in 3:
		var at := tail.lerp(waist, i / 3.0)
		_tube(m, at, at + (waist - tail).normalized() * 0.08, 0.25, IRON * 1.35)
	var ahead := (MOUTH - waist).normalized()
	m.disc(BORE, Transform3D(Basis.looking_at(-ahead), MOUTH + ahead * 0.055), Masonry.CANVAS, Color(0.02, 0.02, 0.02))
	for x: float in [-0.42, 0.42]:
		m.beam(Vector3(x, 0.24, -1.45), Vector3(x, 0.34, 1.25), 0.24, 0.42)
	for z: float in [-1.1, -0.2, 0.8]:
		m.beam(Vector3(-0.62, 0.12, z), Vector3(0.62, 0.12, z), 0.24, 0.24)
	m.beam(Vector3(0, 0.0, -1.42), Vector3(0, 0.95, -1.42), 0.34, 0.2)
	for at: Vector3 in [Vector3(1.05, 0.2, 0.5), Vector3(1.05, 0.2, 0.93), Vector3(1.4, 0.2, 0.72), Vector3(1.16, 0.5, 0.7)]:
		m.ball(at, 0.22, Color(0.55, 0.53, 0.5))
	m.limb(Vector3(-1.15, 0, 0.5), Vector3(-1.15, 0.55, 0.5), 0.22, 0.22, 12, Masonry.OAK)


## A round bar with both its ends closed.
static func _tube(m: Masonry, from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	m.limb(from, to, radius, radius, 16, Masonry.CANVAS, tint)
	m.disc(radius, Transform3D(Basis.looking_at(from - to), to), Masonry.CANVAS, tint)
	m.disc(radius, Transform3D(Basis.looking_at(to - from), from), Masonry.CANVAS, tint)
