class_name Wizard
extends RefCounted
## One of the college's wizards, who lives on from battle to battle.

const NAMES := {
	"magus": ["Isolde", "Ruy", "Leonor", "Anselm"],
	"druid": ["Bran", "Oonagh", "Cormac", "Maeve"],
	"sea_witch": ["Muirne", "Gudrun", "Senara", "Old Nell"],
	"augur": ["Faolan", "Sibyl", "Corbin", "Tamsin"],
	"warlock": ["Doctor Vane", "Hester", "Crispin", "Mother Shade"],
}
const LOOKS := {"magus": ["lady", "mercenary"], "druid": ["herdsman", "hillwoman"], "sea_witch": ["fishwife"], "augur": ["falconer", "seeress"], "warlock": ["scholar", "masker"]}

var title := ""
var class_id := ""
var look := ""
## Days until they can fight again.
var recovery := 0.0
## Anything worth knowing: in a coma, or taken by the enemy.
var note := ""


static func create(id: String, index: int) -> Wizard:
	var wizard := Wizard.new()
	wizard.class_id = id
	wizard.title = NAMES[id][index % NAMES[id].size()]
	if index >= NAMES[id].size():
		wizard.title += " the Younger"
	wizard.look = LOOKS[id][index % LOOKS[id].size()]
	return wizard


func is_fit() -> bool:
	return recovery <= 0.0


func describe() -> String:
	var kind: String = Rules.CLASSES[class_id]["title"]
	if is_fit():
		return "%s, %s" % [title, kind]
	var weeks := ceili(recovery / 7.0)
	return "%s, %s: %s, %d %s" % [title, kind, note if note else "wounded", weeks, "week" if weeks == 1 else "weeks"]
