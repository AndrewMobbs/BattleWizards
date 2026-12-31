class_name Spells
extends RefCounted
## Every kind of ability, by the names that Abilities.KINDS and Abilities.ALL use.

static var _kinds: Dictionary[String, Spell] = {
	"attack": StrikeSpell.new(),
	"fire": FireSpell.new(),
	"lash": LashSpell.new(),
	"drain": DrainSpell.new(),
	"push": GustSpell.new(),
	"fright": FrightSpell.new(),
	"crows": CrowsSpell.new(),
	"heal": MendSpell.new(),
	"hearten": HeartenSpell.new(),
	"fly": FlySpell.new(),
	"blast": BlastSpell.new(),
	"break": BreakSpell.new(),
	"blight": BlightSpell.new(),
	"flame": FlameSpell.new(),
	"storm": StormSpell.new(),
	"fog": FogSpell.new(),
	"flood": FloodSpell.new(),
	"scry": ScrySpell.new(),
	"swamp": SwampSpell.new(),
	"double": DoubleSpell.new(),
	"fylgja": FylgjaSpell.new(),
	"raise": RaiseSpell.new(),
	"wisp": WispSpell.new(),
}


static func of(kind: String) -> Spell:
	return _kinds[kind]


static func names() -> Array[String]:
	return _kinds.keys()
