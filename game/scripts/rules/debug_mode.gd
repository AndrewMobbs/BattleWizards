class_name DebugMode
extends RefCounted
## Whether the game was started for testing, with `play.cmd --debug`. What only helps
## to test the game asks this first, so that players never come across it.

const FLAG := "--debug"

## Tests may change this.
static var on := FLAG in OS.get_cmdline_user_args()
