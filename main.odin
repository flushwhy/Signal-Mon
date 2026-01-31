package flushwhy_player

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"
import rl "vendor:raylib"

main :: proc() {
	rl.SetConfigFlags({.WINDOW_UNDECORATED, .WINDOW_HIGHDPI, .VSYNC_HINT, .MSAA_4X_HINT})
	rl.InitWindow(800, 600, "FLUSHWHY // SIGNAL_MONITOR")
	defer rl.CloseWindow()
	rl.InitAudioDevice()
	defer rl.CloseAudioDevice()

	rl.SetTargetFPS(60)
	font := rl.LoadFont("font/JetBrainsMono-Bold.ttf")
	defer rl.UnloadFont(font)

	shader := rl.LoadShader(nil, "scanlines.fs")
	defer rl.UnloadShader(shader)
	target := rl.LoadRenderTexture(800, 600)

	playlist: [dynamic]string
	defer delete(playlist)
	refresh_playlist(&playlist)

	music: rl.Music
	if len(playlist) > 0 do music, state.is_loaded = load_track(playlist, state.current_track)

	for !state.should_exit && !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		if state.toast_timer > 0 do state.toast_timer -= dt

		// File Drop logic
		if rl.IsFileDropped() {
			dropped := rl.LoadDroppedFiles()
			defer rl.UnloadDroppedFiles(dropped)
			for i in 0 ..< dropped.count {
				file_path := string(dropped.paths[i])
				ext := strings.to_lower(filepath.ext(file_path))
				if ext == ".mp3" || ext == ".wav" || ext == ".ogg" || ext == ".flac" {
					file_name := filepath.base(file_path)
					dest_path := fmt.tprintf("./bin/%s", file_name)
					if data, ok := os.read_entire_file(file_path); ok {
						os.write_entire_file(dest_path, data)
						delete(data)
						refresh_playlist(&playlist)
						state.toast_timer, state.toast_msg =
							3.0, fmt.tprintf("[ IMPORT ] %s integrated.", file_name)
					}
				}
			}
		}

		// Input logic
		key := rl.GetCharPressed()
		for key > 0 {
			if state.search_len < 31 {
				state.search_query[state.search_len] = u8(key)
				state.search_len += 1
			}
			key = rl.GetCharPressed()
		}
		if rl.IsKeyPressed(.BACKSPACE) && state.search_len > 0 do state.search_len -= 1

		// Audio state updates
		if state.is_loaded {
			if !state.is_paused do rl.UpdateMusicStream(music)
			rl.SetMusicVolume(music, state.volume)
			if rl.GetMusicTimePlayed(music) >= rl.GetMusicTimeLength(music) - 0.1 {
				rl.DetachAudioStreamProcessor(music.stream, audio_callback)
				rl.UnloadMusicStream(music)
				state.current_track = (state.current_track + 1) % len(playlist)
				music, state.is_loaded = load_track(playlist, state.current_track)
			}
		}

		// Window dragging
		if rl.IsMouseButtonPressed(.LEFT) && rl.GetMouseY() < 45 do state.window_drag_offset = rl.GetMousePosition()
		if rl.IsMouseButtonDown(.LEFT) && rl.GetMouseY() < 45 {
			pos, mouse := rl.GetWindowPosition(), rl.GetMousePosition()
			rl.SetWindowPosition(
				i32(pos.x + (mouse.x - state.window_drag_offset.x)),
				i32(pos.y + (mouse.y - state.window_drag_offset.y)),
			)
		}

		// --- DRAWING ---
		rl.BeginTextureMode(target)
		rl.ClearBackground(COLOR_TERMINAL_BLACK)
		draw_blueprint_grid()
		draw_data_frame(0, 0, 800, 600)

		// Header & Close
		rl.DrawRectangle(0, 0, 800, 45, {15, 15, 17, 255})
		rl.DrawTextEx(font, "FLUSHWHY // SIGNAL_MONITOR", {20, 15}, 16, 1, COLOR_SIGNAL_CYAN)
		if draw_button(font, "[ X ]", 740, 15, COLOR_AUTHORIZED_RED) do state.should_exit = true

		// Playlist UI
		filter_str := string(state.search_query[:state.search_len])
		display_count := 0
		for track, i in playlist {
			if state.search_len > 0 && !strings.contains(strings.to_lower(track), strings.to_lower(filter_str)) do continue
			y_pos := f32(110 + (display_count * 25))
			display_count += 1
			is_active := (i == state.current_track)
			color := is_active ? COLOR_SIGNAL_CYAN : COLOR_DATA_GREY

			if rl.CheckCollisionPointRec(rl.GetMousePosition(), {40, y_pos - 5, 420, 20}) {
				color = rl.WHITE
				if rl.IsMouseButtonPressed(.LEFT) {
					rl.DetachAudioStreamProcessor(music.stream, audio_callback)
					rl.UnloadMusicStream(music)
					state.current_track = i
					music, state.is_loaded = load_track(playlist, state.current_track)
				}
			}
			c_t := strings.clone_to_cstring(track); defer delete(c_t)
			rl.DrawTextEx(font, c_t, {40, y_pos}, 12, 1, color)
			draw_status_label(font, 400, y_pos, is_active, state.is_paused)
		}

		draw_realtime_waveform(40, 320, 720, 120)

		if state.is_loaded {
			if draw_button(font, "[ << PREV ]", 40, 465, COLOR_SIGNAL_CYAN) {
				rl.DetachAudioStreamProcessor(music.stream, audio_callback)
				rl.UnloadMusicStream(music)
				state.current_track = (state.current_track - 1 + len(playlist)) % len(playlist)
				music, state.is_loaded = load_track(playlist, state.current_track)
			}
			play_label := state.is_paused ? "[ > PLAY ]" : "[ || PAUSE ]"
			if draw_button(font, play_label, 160, 465, COLOR_SIGNAL_CYAN) {
				state.is_paused = !state.is_paused
				if state.is_paused do rl.PauseMusicStream(music)
				else do rl.ResumeMusicStream(music)
			}
			if draw_button(font, "[ NEXT >> ]", 280, 465, COLOR_SIGNAL_CYAN) {
				rl.DetachAudioStreamProcessor(music.stream, audio_callback)
				rl.UnloadMusicStream(music)
				state.current_track = (state.current_track + 1) % len(playlist)
				music, state.is_loaded = load_track(playlist, state.current_track)
			}

			// Search & Volume
			rl.DrawRectangle(40, 500, 350, 25, {20, 20, 22, 255})
			q_str := fmt.tprintf("QUERY: %s_", filter_str)
			rl.DrawTextEx(
				font,
				strings.clone_to_cstring(q_str),
				{45, 506},
				11,
				1,
				COLOR_SIGNAL_CYAN,
			)
			draw_progress_bar(
				font,
				400,
				506,
				rl.GetMusicTimePlayed(music) / rl.GetMusicTimeLength(music),
			)
		}

		state.volume = update_and_draw_slider(font, "VOL_BUFFER", 40, 540, 200, state.volume)
		final_status :=
			(state.toast_timer > 0) ? state.toast_msg : (state.is_paused ? "[ || ] SIGNAL_HALTED" : "[ > ] PLAYING_SIGNAL")
		rl.DrawTextEx(
			font,
			strings.clone_to_cstring(final_status),
			{40, 575},
			12,
			1,
			COLOR_SIGNAL_CYAN,
		)
		rl.EndTextureMode()

		rl.BeginDrawing()
		rl.BeginShaderMode(shader)
		rl.DrawTextureRec(
			target.texture,
			{0, 0, f32(target.texture.width), f32(-target.texture.height)},
			{0, 0},
			rl.WHITE,
		)
		rl.EndShaderMode()
		rl.EndDrawing()
	}
}
