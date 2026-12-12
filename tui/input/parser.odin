package input

import "core:time"

ESC_TIMEOUT_MS :: 50
ESC_TIMEOUT :: ESC_TIMEOUT_MS * time.Millisecond

Sequence_Type :: enum {
	None,
	CSI,
	SS3,
	Kitty,
}

Parser :: struct {
	buffer:        [256]u8,
	count:         int,
	sequence_type: Sequence_Type,
	esc_pending:   bool,
	esc_time:      time.Tick,
}


parse_decimal :: proc(data: []u8) -> (u32, bool) {
	value: u32 = 0
	for i in 0 ..< len(data) {
		b := data[i]

		if b < 48 || b > 57 {
			return 0, false
		}

		value = value * 10 + u32(b - 48)

	}
	return value, true
}

split :: proc(data: []u8, sep: u8) -> [][]u8 {
	count := 1
	for cur in 0 ..< len(data) {
		if data[cur] == sep {
			count += 1
		}
	}

	res := make([][]u8, count, context.temp_allocator)
	start := 0
	i := 0

	for start < len(data) {
		end := start

		for end < len(data) && data[end] != sep {
			end += 1
		}

		if end > start {
			res[i] = data[start:end]
		}

		i += 1
		start = end + 1
	}

	return res
}


reset :: proc(parser: ^Parser) {
	parser.count = 0
	parser.sequence_type = .None
	parser.esc_pending = false
}

push :: proc(parser: ^Parser, b: u8) -> bool {
	if parser.count >= len(parser.buffer) {
		return false
	}
	parser.buffer[parser.count] = b
	parser.count += 1
	return true
}

escape_event :: proc() -> Key_Event {
	return Key_Event{key = KEY_ESCAPE, base_key = KEY_ESCAPE, event_type = .Press}
}

feed :: proc(parser: ^Parser, b: u8) -> (Key_Event, bool) {
	event: Key_Event

	switch parser.sequence_type {
	case .CSI, .Kitty:
		if !push(parser, b) {
			reset(parser)
			return event, false
		}

		if b < 0x40 || b > 0x7E {
			return event, false
		}

		data := parser.buffer[:parser.count]
		reset(parser)

		if b == 'u' {
			return parse_kitty_event(data[:len(data) - 1])
		}
		return parse_csi_event(data)

	case .SS3:
		parser.buffer[0] = b
		data := parser.buffer[:1]
		reset(parser)
		return parse_ss3_event(data)

	case .None:
	}


	if parser.esc_pending {
		switch b {
		case '[':
			parser.esc_pending = false
			parser.sequence_type = .CSI
			parser.count = 0
			return event, false
		case 'O':
			parser.esc_pending = false
			parser.sequence_type = .SS3
			parser.count = 0
			return event, false
		case 0x1B:
			parser.esc_time = time.tick_now()
			return escape_event(), true
		case:
			parser.esc_pending = false
			parser.count = 0
			push(parser, 0x1B)
		}
	} else if b == 0x1B {
		reset(parser)
		parser.esc_pending = true
		parser.esc_time = time.tick_now()
		return event, false
	}


	if !push(parser, b) {
		reset(parser)
		return event, false
	}

	start := 0
	if parser.buffer[0] == 0x1B {
		start = 1
	}

	expected := utf8_sequence_length(parser.buffer[start])
	if expected == 0 {
		reset(parser)
		return event, false
	}


	if parser.count - start < expected {
		return event, false
	}

	data := parser.buffer[:parser.count]
	reset(parser)
	return parse_utf8_event(data)
}

waiting_for_timeout :: proc(parser: ^Parser) -> bool {
	return parser.esc_pending || (parser.sequence_type != .None && parser.count == 0)
}

check_timeout :: proc(parser: ^Parser) -> (Key_Event, bool) {
	event: Key_Event

	if !waiting_for_timeout(parser) || time.tick_since(parser.esc_time) < ESC_TIMEOUT {
		return event, false
	}

	if parser.esc_pending {
		reset(parser)
		return escape_event(), true
	}

	parser.buffer[0] = 0x1B
	parser.buffer[1] = parser.sequence_type == .SS3 ? 'O' : '['
	data := parser.buffer[:2]
	reset(parser)
	return parse_utf8_event(data)
}
