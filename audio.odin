package flushwhy_player

import "core:fmt"
import "core:math"
import "core:os"
import "core:path/filepath"
import "core:strings"
import rl "vendor:raylib"

audio_callback :: proc "c" (bufferdata: rawptr, frames: u32) {
	samples := ([^]f32)(bufferdata)
	for i in 0 ..< int(frames) {
		if i < SAMPLE_COUNT {
			state.audio_samples[i] = math.abs(samples[i])
		}
	}
}

refresh_playlist :: proc(playlist: ^[dynamic]string) {
	clear(playlist)
	handle, err := os.open("./bin/")
	if err == os.ERROR_NONE {
		infos, _ := os.read_dir(handle, -1)
		for info in infos {
			ext := strings.to_lower(filepath.ext(info.name))
			if ext == ".mp3" || ext == ".wav" || ext == ".ogg" || ext == ".flac" {
				append(playlist, strings.clone(info.name))
			}
		}
	}
}

load_track :: proc(playlist: [dynamic]string, index: int) -> (rl.Music, bool) {
	if len(playlist) == 0 do return {}, false
	path := fmt.tprintf("./bin/%s", playlist[index])
	m := rl.LoadMusicStream(strings.clone_to_cstring(path))

	if m.stream.buffer != nil {
		rl.AttachAudioStreamProcessor(m.stream, audio_callback)
		rl.PlayMusicStream(m)
		state.toast_timer = 2.5
		state.toast_msg = "[ OK ] Waveform signal locked."
		return m, true
	}
	return m, false
}
