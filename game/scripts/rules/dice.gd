class_name Dice
extends RefCounted
## Chances that are used in more than one place.


## One of the keys of `weights`, each as likely as what it holds is great, or
## `none` if there are none. A number is drawn even then, so that what comes
## after in a campaign doesn't depend on it.
static func weighted(weights: Dictionary, rng: RandomNumberGenerator, none: Variant) -> Variant:
	var pick: float = rng.randf() * weights.values().reduce(func(sum: float, weight: float) -> float: return sum + weight, 0.0)
	var last: Variant = none
	for what: Variant in weights:
		last = what
		pick -= weights[what]
		if pick <= 0.0:
			break
	return last
