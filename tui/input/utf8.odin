package input

parse_utf8_event :: proc(data: []u8) -> (Key_Event, bool) {
	event: Key_Event
	event.event_type = .Press

	bytes := data
	if len(bytes) > 1 && bytes[0] == 0x1B {
		event.modifiers |= u32(Key_Modifier.Alt)
		bytes = bytes[1:]
	}

	if len(bytes) == 0 {
		return event, false
	}

	codepoint, ok := decode_utf8(bytes)
	if !ok {
		return event, false
	}

	switch codepoint {
	case 0x1B:
		event.key = KEY_ESCAPE
	case 0x0D:
		event.key = KEY_ENTER
	case 0x09:
		event.key = KEY_TAB
	case 0x7F:
		event.key = KEY_BACKSPACE
	case 0x08:
		event.key = KEY_BACKSPACE
		event.modifiers |= u32(Key_Modifier.Ctrl)
	case 0x00:
		event.key = ' '
		event.modifiers |= u32(Key_Modifier.Ctrl)
	case 0x01 ..= 0x1A:
		event.key = 'a' + codepoint - 1
		event.modifiers |= u32(Key_Modifier.Ctrl)
	case 0x1C ..= 0x1F:
		event.key = '\\' + codepoint - 0x1C // \ ] ^ _
		event.modifiers |= u32(Key_Modifier.Ctrl)
	case 'A' ..= 'Z':
		event.key = codepoint + ('a' - 'A')
		event.shifted_key = codepoint
		event.modifiers |= u32(Key_Modifier.Shift)
	case:
		event.key = codepoint
	}

	event.base_key = event.key

	is_printable := codepoint >= 0x20 && codepoint != 0x7F
	if is_printable && (event.modifiers & u32(Key_Modifier.Alt | Key_Modifier.Ctrl)) == 0 {
		text := make([]u32, 1, context.temp_allocator)
		text[0] = codepoint
		event.text = text
	}

	return event, true
}

utf8_sequence_length :: proc(lead: u8) -> int {
	switch {
	case lead < 0x80:
		return 1
	case lead & 0xE0 == 0xC0:
		return 2
	case lead & 0xF0 == 0xE0:
		return 3
	case lead & 0xF8 == 0xF0:
		return 4
	}
	return 0
}

decode_utf8 :: proc(data: []u8) -> (u32, bool) {
	n := utf8_sequence_length(data[0])
	if n == 0 || len(data) != n {
		return 0, false
	}

	if n == 1 {
		return u32(data[0]), true
	}

	masks := [5]u8{0, 0x7F, 0x1F, 0x0F, 0x07}
	cp := u32(data[0] & masks[n])
	for i in 1 ..< n {
		if data[i] & 0xC0 != 0x80 {
			return 0, false
		}
		cp = (cp << 6) | u32(data[i] & 0x3F)
	}

	mins := [5]u32{0, 0, 0x80, 0x800, 0x10000}
	if cp < mins[n] || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF) {
		return 0, false
	}

	return cp, true
}
