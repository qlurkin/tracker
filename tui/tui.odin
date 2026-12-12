package tui

import "core:time"

import "input"


run :: proc(
	state: ^$T,
	loop: proc(state: ^T, frame: ^Frame, dt: f64, events: []input.Key_Event),
	fps: u32 = 60,
) {

	frame := create_frame()
	defer {
		destroy_frame(frame)
	}

	running := true
	tick: time.Tick
	first_tick := true
	target_frame_time: time.Duration = time.Second / time.Duration(fps)

	t := input.start_input_thread()
	defer input.stop_input_thread(t)

	for running {
		start := time.tick_now()
		frame_time := time.tick_diff(tick, start)
		tick = start
		if first_tick {
			frame_time = 0
			first_tick = false
		}
		events := input.get_events(t)
		refresh_size(frame)
		loop(state, frame, time.duration_seconds(frame_time), events)
		frame_flush(frame)
		free_all(context.temp_allocator)
		end := time.tick_now()
		execution_time := time.tick_diff(start, end)
		time.accurate_sleep(target_frame_time - execution_time)
	}
}
