# Wizards are dealt from cards

2026-12-30, in use

**Why it came up.** Every war began with the same six wizards, and those found later were picked at random. Andrew asked for a setup more like a board game: a pile of cards for each school, one dealt from each, one chosen, and the rest a face-down deck that recruits are drawn from.

**Decision.** `Deck` has the piles and the rules of the deal, and knows nothing of the screen. A new game is made without wizards (`undealt`), and `College.open` takes the names that were dealt and keeps the rest as `College.deck`. The piles and the deck are shuffled with dice of their own, made from the war's seed, so who is dealt changes nothing else about the war. After a pile is shuffled, the first card that doesn't look like the top one is moved up to second place, because Andrew wanted the sixth wizard to be a new face. Everything below stays as it was shuffled, and so does the deck. `Realm.create` without `undealt` still has the same six at level 1, for the tests, the bots and the trials.

The cards are 3D objects. `PlayingCard` treats the free end of a card as a weight on a spring, and its shader rolls the card round a cylinder to fit, because paper bends but doesn't stretch. The faces are printed once from the character sheet's portrait, while the player reads the book, and only pictures are left on the table. The table is also drawn once behind the book, because drawing it for the first time leaves the screen black for a moment. Models are read in the background, so that the book doesn't stutter. Whoever closes the book too early waits at its last page (`HistoryPage.is_held`).

**What follows from it.** A wizard at level 0 may lack the attack of their class (`Wizard.has_attack`), so nothing should count on there being one. A game isn't saved until the cards are dealt, so there is no half-dealt game to load. `College.fill_deck` runs whenever a game is loaded. It gives older games a deck, and puts wizards who are added to the game later at the bottom of it.
