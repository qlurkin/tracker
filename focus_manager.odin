package tracker
import "core:math"
import rl "vendor:raylib"


FocusManager :: struct {
	next_id:       u32,
	in_focus_zone: bool,
	current_id:    u32,
	focused_id:    u32,
	areas:         map[u32]rl.Rectangle,
}

_FOCUS_MANAGER: FocusManager

init_focus_manager :: proc() {
	_FOCUS_MANAGER.areas = make(map[u32]rl.Rectangle)
}

destroy_focus_manager :: proc() {
	delete(_FOCUS_MANAGER.areas)
}

new_focus_frame :: proc() {
	_FOCUS_MANAGER.next_id = 0
}

begin_focus_area :: proc() -> bool {
	assert(_FOCUS_MANAGER.in_focus_zone == false, "Already in Focus Zone")
	_FOCUS_MANAGER.in_focus_zone = true
	_FOCUS_MANAGER.current_id = _FOCUS_MANAGER.next_id
	_FOCUS_MANAGER.next_id += 1
	return _FOCUS_MANAGER.current_id == _FOCUS_MANAGER.focused_id
}

end_focus_area :: proc(area: rl.Rectangle) {
	_FOCUS_MANAGER.areas[_FOCUS_MANAGER.current_id] = area
	_FOCUS_MANAGER.in_focus_zone = false
}

dist_down :: proc(from: rl.Rectangle, to: rl.Rectangle) -> f32 {
	xf := from.x + from.width / 2
	yf := from.y + from.height / 2
	xt := to.x + to.width / 2
	yt := to.y + to.height / 2
	if yt > yf {
		return 2 * abs(xt - xf) + (yt - yf)
	}
	return math.inf_f32(1)
}

dist_up :: proc(from: rl.Rectangle, to: rl.Rectangle) -> f32 {
	xf := from.x + from.width / 2
	yf := from.y + from.height / 2
	xt := to.x + to.width / 2
	yt := to.y + to.height / 2
	if yt < yf {
		return 2 * abs(xt - xf) + (yf - yt)
	}
	return math.inf_f32(1)
}

dist_right :: proc(from: rl.Rectangle, to: rl.Rectangle) -> f32 {
	xf := from.x + from.width / 2
	yf := from.y + from.height / 2
	xt := to.x + to.width / 2
	yt := to.y + to.height / 2
	if xt > xf {
		return 2 * (xt - xf) + abs(yt - yf)
	}
	return math.inf_f32(1)
}

dist_left :: proc(from: rl.Rectangle, to: rl.Rectangle) -> f32 {
	xf := from.x + from.width / 2
	yf := from.y + from.height / 2
	xt := to.x + to.width / 2
	yt := to.y + to.height / 2
	if xt < xf {
		return 2 * (xf - xt) + abs(yt - yf)
	}
	return math.inf_f32(1)
}

focus_search :: proc(dist_fn: proc(from: rl.Rectangle, to: rl.Rectangle) -> f32) -> bool {
	next := _FOCUS_MANAGER.focused_id
	best := math.inf_f32(1)
	if !(next in _FOCUS_MANAGER.areas) {
		return false
	}
	cur := _FOCUS_MANAGER.areas[next]
	for id, area in _FOCUS_MANAGER.areas {
		dist := dist_fn(cur, area)
		if dist < best {
			best = dist
			next = id
		}
	}
	if next == _FOCUS_MANAGER.focused_id {
		return false
	}
	_FOCUS_MANAGER.focused_id = next
	return true
}

move_focus_down :: proc() -> bool {
	return focus_search(dist_down)
}
move_focus_up :: proc() -> bool {
	return focus_search(dist_up)
}
move_focus_right :: proc() -> bool {
	return focus_search(dist_right)
}
move_focus_left :: proc() -> bool {
	return focus_search(dist_left)
}
