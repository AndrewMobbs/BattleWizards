class_name CampaignTest
extends TestCase
## The base of every test of the strategic game. Each gets a new campaign.

const YOU := Faction.PLAYER
const FOE := Faction.FOE
const HUNTERS := Faction.WITCHFINDERS
const NOBODY := Faction.NOBODY

var realm: Realm


func before() -> void:
	realm = Realm.create(1)
