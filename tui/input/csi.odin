package input

KEY_ESCAPE :: 27
KEY_ENTER :: 13
KEY_TAB :: 9
KEY_BACKSPACE :: 127
KEY_INSERT :: 57348
KEY_DELETE :: 57349
KEY_LEFT :: 57350
KEY_RIGHT :: 57351
KEY_UP :: 57352
KEY_DOWN :: 57353
KEY_PAGE_UP :: 57354
KEY_PAGE_DOWN :: 57355
KEY_HOME :: 57356
KEY_END :: 57357
KEY_MENU :: 57363
KEY_F1 :: 57364 // F1..F35 are adjacents
KEY_KP_ENTER :: 57414
KEY_KP_BEGIN :: 57427

key_from_final :: proc(final: u8) -> (u32, bool) {
	switch final {
	case 'A':
		return KEY_UP, true
	case 'B':
		return KEY_DOWN, true
	case 'C':
		return KEY_RIGHT, true
	case 'D':
		return KEY_LEFT, true
	case 'E':
		return KEY_KP_BEGIN, true
	case 'H':
		return KEY_HOME, true
	case 'F':
		return KEY_END, true
	case 'P':
		return KEY_F1, true
	case 'Q':
		return KEY_F1 + 1, true
	case 'R':
		return KEY_F1 + 2, true
	case 'S':
		return KEY_F1 + 3, true
	}
	return 0, false
}

key_from_tilde :: proc(number: u32) -> (u32, bool) {
	switch number {
	case 2:
		return KEY_INSERT, true
	case 3:
		return KEY_DELETE, true
	case 5:
		return KEY_PAGE_UP, true
	case 6:
		return KEY_PAGE_DOWN, true
	case 1, 7:
		return KEY_HOME, true
	case 4, 8:
		return KEY_END, true
	case 11 ..= 15:
		return KEY_F1 + number - 11, true // F1-F5
	case 17 ..= 21:
		return KEY_F1 + number - 12, true // F6-F10
	case 23 ..= 26:
		return KEY_F1 + number - 13, true // F11-F14
	case 28 ..= 29:
		return KEY_F1 + number - 14, true // F15-F16
	case 31 ..= 34:
		return KEY_F1 + number - 15, true // F17-F20
	}
	return 0, false
}

parse_csi_event :: proc(data: []u8) -> (Key_Event, bool) {
	event: Key_Event
	event.event_type = .Press

	if len(data) == 0 {
		return event, false
	}

	final := data[len(data) - 1]
	params := data[:len(data) - 1]

	if len(params) > 0 && (params[0] < '0' || params[0] > '9') && params[0] != ';' {
		return event, false
	}

	parts := split(params, ';')

	number: u32 = 1
	if len(parts[0]) > 0 {
		key_part := split(parts[0], ':')
		ok: bool
		number, ok = parse_decimal(key_part[0])
		if !ok {
			return event, false
		}
	}

	if len(parts) > 1 {
		event.modifiers, event.event_type = split_modifiers_and_type(parts[1])
	}

	if len(parts) > 2 {
		event.text = split_codepoints(parts[2])
	}

	switch final {
	case '~':
		if number == 27 && len(parts) > 2 {
			code, ok := parse_decimal(parts[2])
			if !ok {
				return event, false
			}
			event.key = code
			event.text = nil
		} else {
			key, ok := key_from_tilde(number)
			if !ok {
				return event, false
			}
			event.key = key
		}
	case 'Z':
		event.key = KEY_TAB
		event.modifiers |= u32(Key_Modifier.Shift)
	case:
		key, ok := key_from_final(final)
		if !ok {
			return event, false
		}
		event.key = key
	}

	event.base_key = event.key
	return event, true
}
