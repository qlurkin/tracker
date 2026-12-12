package input

import "core:os"
import "core:sync/chan"
import "core:thread"

ThreadData :: struct {
	running: ^bool,
	channel: chan.Chan(Key_Event, .Send),
	parser:  ^Parser,
}

InputThread :: struct {
	t:        ^thread.Thread,
	_channel: chan.Chan(Key_Event),
	running:  bool,
	channel:  chan.Chan(Key_Event, .Recv),
	parser:   Parser,
	events:   [dynamic]Key_Event,
}


input_thread_proc :: proc(t: ^thread.Thread) {
	d := (^ThreadData)(t.data)

	buffer: [1024]u8

	for d.running^ {
		n, err := os.read(os.stdin, buffer[:])

		if err != nil || n <= 0 {
			continue
		}

		for b in buffer[:n] {
			event, ok := feed(d.parser, b)

			if ok {
				chan.send(d.channel, event)
			}
		}
	}
}


start_input_thread :: proc() -> ^InputThread {
	t := new(InputThread)

	t.running = true
	t.events = make([dynamic]Key_Event, 0, 32)

	channel, err := chan.create_buffered(chan.Chan(Key_Event), 32, context.allocator)
	assert(err == .None)

	t._channel = channel
	t.channel = chan.as_recv(t._channel)


	d := new(ThreadData)
	d.running = &t.running
	d.channel = chan.as_send(channel)
	d.parser = &t.parser


	t.t = thread.create(input_thread_proc)
	assert(t.t != nil)
	t.t.data = d
	thread.start(t.t)

	return t
}

stop_input_thread :: proc(t: ^InputThread) {
	d := t.t.data
	t.running = false
	// thread.terminate(t.t, 0)
	// thread.join(t.t)
	thread.destroy(t.t)
	chan.destroy(t.channel)
	delete(t.events)
	free(d)
	free(t)
}

get_events :: proc(t: ^InputThread) -> []Key_Event {
	clear(&t.events)
	for chan.can_recv(t.channel) {
		event, ok := chan.recv(t.channel)
		if ok {
			append(&t.events, event)
		}
	}

	event, ok := check_timeout(&t.parser)
	if ok {
		append(&t.events, event)
	}

	return t.events[:]
}
