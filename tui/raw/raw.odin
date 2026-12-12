package raw

import "core:sys/posix"

Terminal_State :: struct {
	original: posix.termios,
	active:   bool,
}

terminal_enter_raw :: proc(state: ^Terminal_State) -> bool {
	result := posix.tcgetattr(posix.STDIN_FILENO, &state.original)

	if result != .OK {
		return false
	}

	raw := state.original

	raw.c_lflag -= {.ECHO, .ICANON, .ISIG, .IEXTEN}

	raw.c_iflag -= {.BRKINT, .ICRNL, .INPCK, .ISTRIP, .IXON}

	raw.c_oflag -= {.OPOST}

	raw.c_cc[posix.Control_Char(posix.VMIN)] = 1
	raw.c_cc[posix.Control_Char(posix.VTIME)] = 0

	result = posix.tcsetattr(posix.STDIN_FILENO, .TCSANOW, &raw)

	if result != .OK {
		return false
	}

	state.active = true
	return true
}

terminal_leave_raw :: proc(state: ^Terminal_State) {
	if !state.active {
		return
	}

	_ = posix.tcsetattr(posix.STDIN_FILENO, .TCSANOW, &state.original)

	state.active = false
}
