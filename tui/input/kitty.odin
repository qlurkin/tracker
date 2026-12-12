package input


import "core:fmt"


KITTY_KEYBOARD_ALL :: "\x1b[>31u"
KITTY_KEYBOARD_POP :: "\x1b[<u"
KEYBOARD_QUERY :: "\x1b[?u"

enable_kitty_keyboard :: proc() {
	fmt.print(KITTY_KEYBOARD_ALL)
}

disable_kitty_keyboard :: proc() {
	fmt.print(KITTY_KEYBOARD_POP)
}

query_kitty_keyboard :: proc() {
	fmt.print(KEYBOARD_QUERY)
}

split_parts :: proc(data: []u8) -> ([]u8, []u8, []u8) {
	parts := split(data, ';')

	codes_part: []u8 = parts[0]
	modifiers_part: []u8
	text_part: []u8


	if len(parts) > 1 {
		modifiers_part = parts[1]
	}

	if len(parts) > 2 {
		text_part = parts[2]
	}

	return codes_part, modifiers_part, text_part
}

split_codes :: proc(data: []u8) -> (u32, u32, u32) {
	parts := split(data, ':')

	key, ok := parse_decimal(parts[0])
	shifted: u32
	base: u32

	if len(parts) > 1 {
		shifted, ok = parse_decimal(parts[1])
	}

	if len(parts) > 2 {
		base, ok = parse_decimal(parts[2])
	}

	if base == 0 {
		base = key
	}

	return key, shifted, base
}

split_modifiers_and_type :: proc(data: []u8) -> (u32, Key_Event_Type) {
	parts := split(data, ':')
	modifiers, ok := parse_decimal(parts[0])
	if modifiers > 0 {
		modifiers = modifiers - 1
	}
	type: u32 = 1
	if len(parts) > 1 {
		type, ok = parse_decimal(parts[1])
	}
	event_type: Key_Event_Type
	switch type {
	case 1:
		event_type = .Press
	case 2:
		event_type = .Repeat
	case 3:
		event_type = .Release
	case:
		event_type = .Press
	}
	return modifiers, event_type
}

split_codepoints :: proc(data: []u8) -> []u32 {
	if len(data) == 0 {
		return []u32{}
	}
	parts := split(data, ':')
	text := make([]u32, len(parts), context.temp_allocator)
	ok: bool
	for i in 0 ..< len(parts) {
		text[i], ok = parse_decimal(parts[i])
	}
	return text
}

// CSI unicode-key-code:shifted-key:base-layout-key;modifiers:event-type;text u
parse_kitty_event :: proc(data: []u8) -> (Key_Event, bool) {
	event: Key_Event

	codes, modifiers_and_type, texts := split_parts(data)

	event.key, event.shifted_key, event.base_key = split_codes(codes)

	event.modifiers, event.event_type = split_modifiers_and_type(modifiers_and_type)

	event.text = split_codepoints(texts)


	return event, true
}
