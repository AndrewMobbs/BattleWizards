# A spirit is bound to its wizard

2026-12-30, in use

**Why it came up.** Andrew asked for a spell that raises a spirit to fight beside its wizard. It has to move, strike, be hurt and be hunted like a person, but it isn't one of the squad: it has no place in the campaign, nobody mourns it, and it goes when its wizard does.

**Decision.** The spell puts a `RaisedSpirit` among the things that stay (`battle/lasting`), and that holds an ordinary `Unit`, whose `bound_to` is the wizard. The unit is in `battle.units`, so moving, striking, cover and the enemy's thinking treat it like anyone else. The lasting spell takes its energy each turn and ends it. Both listen for `Unit.gone`, so nothing else has to remember to end a spirit when a wizard falls.

What a spirit is lies in `Beings.SPIRITS`, and what it can be raised from in `Wellspring`, which the player's clicks and the enemy's search both ask. What hurts it is a number beside each ability and weapon, `to_spirits`: 0 for wood and fists, more than 1 for silver. `Unit.harm_from` is the one place that reads it.

**What follows from it.** `battle.living` includes spirits and `battle.real` leaves them and doubles out. Use `real` for whatever is about people: who is left, who has fled, who speaks. Anything that counts the squad through `battle.units` after a battle should leave out `is_conjured()`. A spirit's team is its wizard's, so a battle isn't lost while its wizard stands, and it is gone if they don't.
