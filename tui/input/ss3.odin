package input

parse_ss3_event :: proc(data: []u8) -> (Key_Event, bool) {
	event: Key_Event
	event.event_type = .Press

	if len(data) != 1 {
		return event, false
	}

	final := data[0]

	if final == 'M' {
		event.key = KEY_KP_ENTER
	} else {
		key, ok := key_from_final(final)
		if !ok {
			return event, false
		}
		event.key = key
	}

	event.base_key = event.key
	return event, true
}
