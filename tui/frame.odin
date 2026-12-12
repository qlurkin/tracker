package tui

import "core:fmt"
import "core:os"
import "core:terminal"
import "core:terminal/ansi"
import "raw"

Frame :: struct {
	buffer:         [dynamic]u8,
	width:          int,
	height:         int,
	terminal_state: ^raw.Terminal_State,
}

frame_flush :: proc(frame: ^Frame) {
	if len(frame.buffer) == 0 {
		return
	}

	fmt.print(string(frame.buffer[:]))

	clear(&frame.buffer)
}

enter_alternate_screen :: proc(frame: ^Frame) {
	write_text(frame, ansi.enter_alt_screen())
	write_text(frame, ansi.hide_cursor())
	frame_flush(frame)
}

exit_alternate_screen :: proc(frame: ^Frame) {
	write_text(frame, ansi.show_cursor())
	write_text(frame, ansi.exit_alt_screen())
	frame_flush(frame)
}

write_bytes :: proc(frame: ^Frame, data: []u8) {
	append(&frame.buffer, ..data)
}

write_text :: proc(frame: ^Frame, text: string) {
	write_bytes(frame, transmute([]u8)text)
}

clear_frame :: proc(frame: ^Frame) {
	write_text(frame, ansi.clear_screen())
}

move_cursor :: proc(frame: ^Frame, column: int, row: int) {
	write_text(frame, ansi.move_cursor(row + 1, column + 1))
}

get_size :: proc() -> (int, int) {
	width, height, ok := terminal.get_terminal_size()

	if ok {
		return width, height
	}

	return 0, 0
}

set_fg :: proc(frame: ^Frame, index: int, bright: bool = false) {
	// BLACK :: "0"
	// RED :: "1"
	// GREEN :: "2"
	// YELLOW :: "3"
	// BLUE :: "4"
	// MAGENTA :: "5"
	// CYAN :: "6"
	// WHITE :: "7"

	if index < 0 || index > 7 {
		return
	}

	write_text(frame, ansi.CSI)
	if bright {
		write_text(frame, "9")
	} else {
		write_text(frame, "3")
	}
	write_text(frame, fmt.tprint(index))
	write_text(frame, ansi.SGR)
}

set_fg_rgb :: proc(frame: ^Frame, r: int, g: int, b: int) {
	write_text(frame, ansi.CSI + ansi.FG_COLOR_24_BIT)
	write_text(frame, fmt.tprintf(";%d;%d;%d", r, g, b))
	write_text(frame, ansi.SGR)
}

reset_fg :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.FG_DEFAULT + ansi.SGR)
}

set_bg :: proc(frame: ^Frame, index: int, bright: bool = false) {
	// BLACK :: "0"
	// RED :: "1"
	// GREEN :: "2"
	// YELLOW :: "3"
	// BLUE :: "4"
	// MAGENTA :: "5"
	// CYAN :: "6"
	// WHITE :: "7"

	if index < 0 || index > 7 {
		return
	}

	write_text(frame, ansi.CSI)
	if bright {
		write_text(frame, "10")
	} else {
		write_text(frame, "4")
	}
	write_text(frame, fmt.tprint(index))
	write_text(frame, ansi.SGR)
}

set_bg_rgb :: proc(frame: ^Frame, r: int, g: int, b: int) {
	write_text(frame, ansi.CSI + ansi.BG_COLOR_24_BIT)
	write_text(frame, fmt.tprintf(";%d;%d;%d", r, g, b))
	write_text(frame, ansi.SGR)
}

reset_bg :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.BG_DEFAULT + ansi.SGR)
}

set_bold :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.BOLD + ansi.SGR)
}

reset_bold :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.NO_BOLD_FAINT + ansi.SGR)
}

set_italic :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.ITALIC + ansi.SGR)
}

reset_italic :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.NO_ITALIC_BLACKLETTER + ansi.SGR)
}

set_underline :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.UNDERLINE + ansi.SGR)
}

reset_underline :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.NO_UNDERLINE + ansi.SGR)
}

set_strikethrough :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.STRIKE + ansi.SGR)
}

reset_strikethrough :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.NO_STRIKE + ansi.SGR)
}

StyleAction :: enum {
	Unchanged,
	Set,
	Reset,
}

set_style :: proc(
	frame: ^Frame,
	color: int = -1,
	bright: bool = false,
	r: int = -1,
	g: int = -1,
	b: int = -1,
	reset_color: bool = false,
	b_color: int = -1,
	b_bright: bool = false,
	b_r: int = -1,
	b_g: int = -1,
	b_b: int = -1,
	reset_b_color: bool = false,
	bold: StyleAction = .Unchanged,
	italic: StyleAction = .Unchanged,
	underline: StyleAction = .Unchanged,
	strikethrough: StyleAction = .Unchanged,
) {

	write_text(frame, ansi.CSI)

	if color >= 0 && color < 8 {
		if bright {
			write_text(frame, "9")
		} else {
			write_text(frame, "3")
		}
		write_text(frame, fmt.tprint(color))
		write_text(frame, ";")
	}

	if r >= 0 && r < 256 && g >= 0 && g < 256 && b >= 0 && b < 256 {
		write_text(frame, ansi.FG_COLOR_24_BIT)
		write_text(frame, fmt.tprintf(";%d;%d;%d;", r, g, b))
	}

	if reset_color {
		write_text(frame, ansi.FG_DEFAULT)
		write_text(frame, ";")
	}

	if b_color >= 0 && b_color < 8 {
		if bright {
			write_text(frame, "10")
		} else {
			write_text(frame, "4")
		}
		write_text(frame, fmt.tprint(color))
		write_text(frame, ";")
	}

	if b_r >= 0 && b_r < 256 && b_g >= 0 && b_g < 256 && b_b >= 0 && b_b < 256 {
		write_text(frame, ansi.BG_COLOR_24_BIT)
		write_text(frame, fmt.tprintf(";%d;%d;%d;", r, g, b))
	}

	if reset_b_color {
		write_text(frame, ansi.BG_DEFAULT)
		write_text(frame, ";")
	}

	if bold == .Set {
		write_text(frame, ansi.BOLD)
		write_text(frame, ";")
	}
	if bold == .Reset {
		write_text(frame, ansi.NO_BOLD_FAINT)
		write_text(frame, ";")
	}

	if italic == .Set {
		write_text(frame, ansi.ITALIC)
		write_text(frame, ";")
	}
	if italic == .Reset {
		write_text(frame, ansi.NO_ITALIC_BLACKLETTER)
		write_text(frame, ";")
	}

	if underline == .Set {
		write_text(frame, ansi.UNDERLINE)
		write_text(frame, ";")
	}
	if underline == .Reset {
		write_text(frame, ansi.NO_UNDERLINE)
		write_text(frame, ";")
	}

	if strikethrough == .Set {
		write_text(frame, ansi.STRIKE)
		write_text(frame, ";")
	}
	if strikethrough == .Reset {
		write_text(frame, ansi.NO_STRIKE)
		write_text(frame, ";")
	}

	pop(&frame.buffer) // remove the last ";"

	write_text(frame, ansi.SGR)

}

reset :: proc(frame: ^Frame) {
	write_text(frame, ansi.CSI + ansi.RESET + ansi.SGR)
}

create_frame :: proc() -> ^Frame {
	frame := new(Frame)
	frame.buffer = make([dynamic]u8, 0, 40 * 120)
	frame.terminal_state = new(raw.Terminal_State)
	ok := raw.terminal_enter_raw(frame.terminal_state)
	if !ok {
		fmt.println("Unable to enter raw mode")
		os.exit(1)
	}
	refresh_size(frame)
	enter_alternate_screen(frame)
	return frame
}

destroy_frame :: proc(frame: ^Frame) {
	exit_alternate_screen(frame)
	delete(frame.buffer)
	raw.terminal_leave_raw(frame.terminal_state)
	free(frame.terminal_state)
	free(frame)
}

refresh_size :: proc(frame: ^Frame) {
	frame.width, frame.height = get_size()
}

// Fonction to call from the user loop to exit the app
exit :: proc(frame: ^Frame) {
	destroy_frame(frame)
	os.exit(0)
}
