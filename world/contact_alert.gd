extends Panel
# Enemy contact alert (playtest 2026-11-28 #4): a thin red frame flashes round the screen when an
# enemy is first seen. Not saved: after a load, enemies in sight are reported again.

const QUIET_SECONDS := 10.0 # A column arriving one by one is one alert.

var seen := {}
var quiet := 0.0
var alerts := 0

func _init() -> void:
	name = "ContactAlert"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100 # Above the top bar, which would hide the frame's top edge.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = Color("#ff3b30")
	frame.set_border_width_all(4)
	add_theme_stylebox_override("panel",frame)
	modulate.a = 0.0

# Returns true when this call raised an alert.
func check(contacts: Array, delta: float) -> bool:
	quiet = maxf(0.0,quiet-delta)
	var fresh := false
	for contact: Dictionary in contacts:
		if not seen.has(contact.id):
			seen[contact.id] = true
			fresh = true
	if not fresh or quiet > 0.0: return false
	quiet = QUIET_SECONDS
	alerts += 1
	var tween := create_tween()
	for pulse in 2:
		tween.tween_property(self,"modulate:a",1.0,0.12)
		tween.tween_property(self,"modulate:a",0.0,0.5)
	return true
