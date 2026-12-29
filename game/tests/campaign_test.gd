class_name CampaignTest
extends TestCase
## The base of every test of the strategic game. Each gets a new campaign.

const YOU := Faction.PLAYER
const FOE := Faction.FOE
const HUNTERS := Faction.WITCHFINDERS
const NOBODY := Faction.NOBODY

var realm: Realm


## Gives the college exactly this much support all over a county.
func set_consent(county: int, amount: float) -> void:
	for i: int in Atlas.hundreds_of(county):
		Allegiance.sway(realm.hundreds[i].support, YOU, amount - realm.hundreds[i].support[YOU])


func before() -> void:
	# The player's own saved games are never touched.
	# Each run has its own folder, since several may be going at once.
	Shelf.folder = "user://test_wars_%d" % OS.get_process_id()
	realm = Realm.create(1)


## Throws away whatever a test has saved.
func clear_shelf() -> void:
	for series in Shelf.wars():
		for entry in series.entries:
			Shelf.delete(entry)
	DirAccess.remove_absolute(Shelf.folder)
