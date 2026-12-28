class_name Nerve
extends RefCounted
## How much heart somebody has left for a fight. Morale decides what frightens and
## steadies them, and what they do about it.

var left := Rules.WIZARD_NERVE
var most := Rules.WIZARD_NERVE
## The share of any fright that they don't feel.
var calm := 0.0
## Whether nothing frightens them.
var fearless := false
## Whether they have lost it, and will run.
var broken := false


## Starts them off with all of it.
func fill(amount: float) -> void:
	most = amount
	left = amount


func is_shaken() -> bool:
	return left < most * Rules.SHAKEN
