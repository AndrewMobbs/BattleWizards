extends Node
## Loaded with the game. Draws no more frames than the screen can show.
##
## The window uses "mailbox" vsync (see project.godot). Ordinary vsync kept
## falling to half the screen's rate on the reference machine, and stayed there
## even when each frame was ready in time. Mailbox shows the newest frame at each
## refresh and never tears, but by itself would keep the graphics card busy with
## frames that nobody sees.


func _ready() -> void:
	follow_screen()
	get_window().size_changed.connect(follow_screen)


func follow_screen() -> void:
	var rate := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	# Some systems can't tell. Then there is no limit.
	Engine.max_fps = roundi(rate) if rate > 0.0 else 0


## For measuring how fast the game could go.
func uncap() -> void:
	get_window().size_changed.disconnect(follow_screen)
	Engine.max_fps = 0
