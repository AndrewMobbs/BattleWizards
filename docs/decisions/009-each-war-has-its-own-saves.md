# Each war has its own saved games

2026-12-29, in use

**Why it came up.** There was one save and one autosave for everything, so a new campaign wrote over the last. Andrew asked for saves like those of Total War: two autosaves, the latest and the previous, and weeks saved by number, under the name of the war.

**Decision.** Each campaign is a war with a name, `Realm.war`, taken from where the Foe strikes first. `Shelf` keeps a folder for each in `user://wars`, with `latest.realm`, `previous.realm` and a `week_N.realm` for each week that the player chose to save. When the game saves itself, the latest becomes the previous, unless nothing has changed.

**What follows from it.** What is in the list is read from the files themselves, so there is no index to go wrong, and a folder can be copied or deleted by hand. The Foe's first attack has to be planned when the campaign is made. The name is chosen without the campaign's own dice, so that the same seed still gives the same campaign. Games from before this get a name from their seed, and are moved to the new folders when the opening screen is shown. A new war avoids the names of those already on the shelf, until they run out.
