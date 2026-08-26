package tracker

import rl "vendor:raylib"


Event :: enum {
	MoveFocusDown,
	MoveFocusUp,
	MoveFocusRight,
	MoveFocusLeft,
	PlayToggle,
}

_EVENTS: [dynamic]Event

init_event_manager :: proc() {
	_EVENTS = make([dynamic]Event, 0, 16)
}

destroy_event_manager :: proc() {
	delete(_EVENTS)
}

clear_events :: proc() {
	clear(&_EVENTS)
}

event_happen :: proc(event: Event) -> bool {
	for ev in _EVENTS {
		if ev == event {
			return true
		}
	}
	return false
}

process_inputs :: proc() {
	clear_events()
	if rl.IsKeyDown(rl.KeyboardKey.LEFT_SHIFT) || rl.IsKeyDown(rl.KeyboardKey.RIGHT_SHIFT) {

	} else {
		if rl.IsKeyPressed(rl.KeyboardKey.SPACE) {
			append(&_EVENTS, Event.PlayToggle)
		}
		if rl.IsKeyPressed(rl.KeyboardKey.DOWN) {
			append(&_EVENTS, Event.MoveFocusDown)
		}
		if rl.IsKeyPressed(rl.KeyboardKey.UP) {
			append(&_EVENTS, Event.MoveFocusUp)
		}
		if rl.IsKeyPressed(rl.KeyboardKey.RIGHT) {
			append(&_EVENTS, Event.MoveFocusRight)
		}
		if rl.IsKeyPressed(rl.KeyboardKey.LEFT) {
			append(&_EVENTS, Event.MoveFocusLeft)
		}
	}
}
