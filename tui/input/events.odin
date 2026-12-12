package input

import "core:fmt"
import "core:strings"


Key_Event_Type :: enum {
	Press,
	Repeat,
	Release,
}

Key_Event :: struct {
	key:         u32,
	shifted_key: u32,
	base_key:    u32,
	modifiers:   u32,
	event_type:  Key_Event_Type,
	text:        []u32,
}

Key_Modifier :: enum u32 {
	Shift     = 1,
	Alt       = 2,
	Ctrl      = 4,
	Super     = 8,
	Hyper     = 16,
	Meta      = 32,
	Caps_Lock = 64,
	Num_Lock  = 128,
}

to_string :: proc(event: Key_Event) -> string {
	builder: strings.Builder
	strings.builder_init(&builder, context.temp_allocator)

	fmt.sbprintf(
		&builder,
		"Key: %d | ShiftKey: %d | BaseKey: %d | Modifiers: %d | Type: %v\r\n",
		event.key,
		event.shifted_key,
		event.base_key,
		event.modifiers,
		event.event_type,
	)
	for codepoint in event.text {
		fmt.sbprintf(&builder, "Codepoint: %d (U+%04X)\r\n", codepoint, codepoint)
	}

	return strings.to_string(builder)
}
