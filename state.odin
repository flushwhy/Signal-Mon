package flushwhy_player

import rl "vendor:raylib"

// --- FLUSHWHY SPEC: LUMINESCENCE SPECTRUM ---
COLOR_TERMINAL_BLACK :: rl.Color{10, 10, 11, 255}
COLOR_SIGNAL_CYAN :: rl.Color{0, 217, 255, 255}
COLOR_DEEP_NEURAL_PURPLE :: rl.Color{59, 0, 102, 255}
COLOR_DATA_GREY :: rl.Color{136, 136, 139, 255}
COLOR_AUTHORIZED_RED :: rl.Color{255, 66, 77, 255}

SAMPLE_COUNT :: 512

// --- GLOBAL SYSTEM STATE ---
State :: struct {
	should_exit:        bool,
	is_paused:          bool,
	window_drag_offset: rl.Vector2,
	toast_timer:        f32,
	toast_msg:          string,
	search_query:       [32]u8,
	search_len:         int,
	audio_samples:      [SAMPLE_COUNT]f32,
	volume:             f32,
	current_track:      int,
	is_loaded:          bool,
}

// Global instance
state := State {
	volume = 0.7,
}
