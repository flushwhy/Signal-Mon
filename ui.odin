package flushwhy_player

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

vec4_lerp :: proc(v1, v2: rl.Vector4, amount: f32) -> rl.Vector4 {
	return rl.Vector4 {
		v1.x + amount * (v2.x - v1.x),
		v1.y + amount * (v2.y - v1.y),
		v1.z + amount * (v2.z - v1.z),
		v1.w + amount * (v2.w - v1.w),
	}
}

draw_status_label :: proc(font: rl.Font, x, y: f32, active, paused: bool) {
	keyword: string = active ? (paused ? "HALTED" : "ACTIVE") : "READY"
	keyword_color: rl.Color =
		active ? (paused ? COLOR_AUTHORIZED_RED : COLOR_SIGNAL_CYAN) : COLOR_DATA_GREY

	rl.DrawTextEx(font, "[ ", {x, y}, 11, 1, COLOR_DATA_GREY)
	offset := rl.MeasureTextEx(font, "[ ", 11, 1).x

	c_key := strings.clone_to_cstring(keyword); defer delete(c_key)
	rl.DrawTextEx(font, c_key, {x + offset, y}, 11, 1, keyword_color)
	offset += rl.MeasureTextEx(font, c_key, 11, 1).x

	rl.DrawTextEx(font, " ]", {x + offset, y}, 11, 1, COLOR_DATA_GREY)
}

draw_progress_bar :: proc(font: rl.Font, x, y: i32, progress: f32) {
	bar_width: i32 = 20
	filled := i32(progress * f32(bar_width))
	bar_str := strings.builder_make(); defer strings.builder_destroy(&bar_str)
	strings.write_string(&bar_str, "BUFFER: [ ")
	for i: i32 = 0; i < bar_width; i += 1 {
		if i < filled do strings.write_string(&bar_str, "X")
		else do strings.write_string(&bar_str, "-")
	}
	strings.write_string(&bar_str, " ] ")
	fmt.sbprintf(&bar_str, "%v%%", i32(progress * 100))
	c_bar := strings.clone_to_cstring(strings.to_string(bar_str)); defer delete(c_bar)
	rl.DrawTextEx(font, c_bar, {f32(x), f32(y)}, 12, 1, COLOR_SIGNAL_CYAN)
}

draw_realtime_waveform :: proc(x, y, w, h: i32) {
	bar_width: i32 = 3
	spacing: i32 = 1
	for i in 0 ..< SAMPLE_COUNT {
		if i32(i) * (bar_width + spacing) > w do break
		amplitude := state.audio_samples[i] * f32(h) * 3.5
		t := f32(i) / f32(SAMPLE_COUNT)
		color := rl.ColorFromNormalized(
			vec4_lerp(
				rl.ColorNormalize(COLOR_SIGNAL_CYAN),
				rl.ColorNormalize(COLOR_DEEP_NEURAL_PURPLE),
				t,
			),
		)
		rl.DrawRectangle(
			x + i32(i) * (bar_width + spacing),
			y + (h / 2) - i32(amplitude / 2),
			bar_width,
			i32(amplitude) + 2,
			color,
		)
	}
}

draw_button :: proc(font: rl.Font, label: string, x, y: i32, base_color: rl.Color) -> bool {
	c_label := strings.clone_to_cstring(label); defer delete(c_label)
	size := rl.MeasureTextEx(font, c_label, 13, 1)
	rect := rl.Rectangle{f32(x), f32(y), size.x, size.y}
	hover := rl.CheckCollisionPointRec(rl.GetMousePosition(), rect)
	rl.DrawTextEx(font, c_label, {f32(x), f32(y)}, 13, 1, hover ? rl.WHITE : base_color)
	return hover && rl.IsMouseButtonPressed(.LEFT)
}

update_and_draw_slider :: proc(
	font: rl.Font,
	label: string,
	x, y, w: i32,
	current_val: f32,
) -> f32 {
	new_val := current_val
	slider_rect := rl.Rectangle{f32(x), f32(y), f32(w), 30}
	if rl.CheckCollisionPointRec(rl.GetMousePosition(), slider_rect) &&
	   rl.IsMouseButtonDown(.LEFT) {
		new_val = (f32(rl.GetMouseX()) - f32(x)) / f32(w)
		new_val = math.clamp(new_val, 0.0, 1.0)
	}
	c_label := strings.clone_to_cstring(label); defer delete(c_label)
	rl.DrawTextEx(font, c_label, {f32(x), f32(y)}, 10, 1, COLOR_DATA_GREY)
	rl.DrawLine(x, y + 15, x + w, y + 15, COLOR_DATA_GREY)
	rl.DrawRectangle(x + i32(new_val * f32(w)) - 4, y + 9, 8, 12, COLOR_SIGNAL_CYAN)
	return new_val
}

draw_blueprint_grid :: proc() {
	grid_color := rl.Fade(COLOR_SIGNAL_CYAN, 0.03)
	for i := i32(0); i < 800; i += 50 {rl.DrawLine(i, 0, i, 600, grid_color)}
	for j := i32(0); j < 600; j += 50 {rl.DrawLine(0, j, 800, j, grid_color)}
}

draw_data_frame :: proc(x, y, w, h: i32) {
	rl.DrawRectangleLines(x, y, w, h, COLOR_DATA_GREY)
	bracket := i32(10)
	rl.DrawLine(x, y, x + bracket, y, COLOR_SIGNAL_CYAN)
	rl.DrawLine(x, y, x, y + bracket, COLOR_SIGNAL_CYAN)
	rl.DrawLine(x + w - 1, y + h - 1, x + w - bracket, y + h - 1, COLOR_SIGNAL_CYAN)
	rl.DrawLine(x + w - 1, y + h - 1, x + w - 1, y + h - bracket, COLOR_SIGNAL_CYAN)
}
