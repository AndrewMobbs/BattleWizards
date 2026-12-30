class_name Books
extends RefCounted
## The book that a warlock carries, shut and open. Reading is how it is held.

const BOARD := Color("4a241c")
const LEAVES := Color("cdbd94")
const BRASS := Color("a8843e")


## A library book bound in boards, with the chain that held it to the desk. It stands
## upright, with its spine towards +z.
static func shut() -> Node3D:
	var book := Node3D.new()
	Armoury.brick(book, Vector3(0.040, 0.225, 0.160), Vector3(0, 0, -0.004), LEAVES)
	Armoury.brick(book, Vector3(0.054, 0.240, 0.012), Vector3(0, 0, 0.082), BOARD)
	for side: float in [-1.0, 1.0]:
		Armoury.brick(book, Vector3(0.009, 0.240, 0.172), Vector3(side * 0.0245, 0, 0), BOARD)
		var boss := Armoury.ball(0.013, BRASS)
		boss.position = Vector3(side * 0.029, 0, 0)
		book.add_child(boss)
		for up: float in [-1.0, 1.0]:
			Armoury.brick(book, Vector3(0.012, 0.030, 0.030), Vector3(side * 0.0245, up * 0.106, -0.072), BRASS, true)
	Armoury.brick(book, Vector3(0.058, 0.018, 0.010), Vector3(0, 0.05, -0.088), BRASS, true)
	_chain(book, Vector3(0.024, -0.118, -0.06))
	return book


## The same book lying open on a hand, with the leaves upwards and the spine along z.
static func opened() -> Node3D:
	var book := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.rotation.z = side * 0.22
		book.add_child(half)
		Armoury.brick(half, Vector3(0.172, 0.009, 0.240), Vector3(side * 0.090, 0, 0), BOARD)
		Armoury.brick(half, Vector3(0.158, 0.022, 0.225), Vector3(side * 0.082, 0.014, 0), LEAVES)
		# Two columns of writing.
		for line in 9:
			for column: float in [0.048, 0.116]:
				Armoury.brick(half, Vector3(0.050, 0.002, 0.006), Vector3(side * column, 0.0255, -0.088 + line * 0.022), Color("3a2a2c"))
	Armoury.brick(book, Vector3(0.030, 0.010, 0.240), Vector3.ZERO, BOARD)
	Armoury.brick(book, Vector3(0.010, 0.002, 0.27), Vector3(0, 0.024, 0.02), Color("5b3a73"))
	_chain(book, Vector3(0.165, 0.030, -0.11))
	return book


## Links hanging from the board of a book, and the splinter of a desk at the end of them.
static func _chain(parent: Node3D, from: Vector3) -> void:
	for i in 8:
		var link := TorusMesh.new()
		link.inner_radius = 0.0060
		link.outer_radius = 0.0115
		link.rings = 10
		link.ring_segments = 5
		var ring := Armoury.piece(link, Color("6a6d70"), true)
		ring.basis = Basis(Vector3.UP, PI / 2 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.8, 1, 1.25))
		ring.position = from + Vector3(0, -0.019 * i, 0)
		parent.add_child(ring)
	Armoury.brick(parent, Vector3(0.022, 0.045, 0.014), from + Vector3(0, -0.175, 0), Color("6b4a2c"))
