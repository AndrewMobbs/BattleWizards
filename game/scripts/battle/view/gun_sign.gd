class_name GunSign
extends HangingSign
## What hangs over the enemy's bombard: whether it is about to be fired, and how much
## of it is left.

var _guns: Gunnery


func _init(guns: Gunnery) -> void:
	super(2.3)
	_guns = guns
	modulate = Color("f0a080")


func _process(_delta: float) -> void:
	if _guns.gun:
		text = "Bombard: %s" % _guns.describe() + ("\n%d/%d" % [_guns.gun.hp, _guns.gun.whole] if _guns.gun.hp < _guns.gun.whole else "")
