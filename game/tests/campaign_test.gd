class_name CampaignTest
extends TestCase
## The base of every test of the strategic game. Each gets a new campaign.

const YOU := Realm.Faction.PLAYER
const FOE := Realm.Faction.FOE
const HUNTERS := Realm.Faction.WITCHFINDERS
const NOBODY := Realm.Faction.NOBODY

var realm: Realm


func before() -> void:
	realm = Realm.create(1)
