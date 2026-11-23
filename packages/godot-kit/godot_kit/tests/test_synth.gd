extends TestSuite


func test_render_makes_a_mono_16_bit_stream() -> void:
	var stream := Synth.render(func(t: float, _i: int, _state: Dictionary) -> float: return Synth.tone(t, 440.0, 5.0), 0.1)
	expect_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
	expect_eq(stream.data.size(), int(0.1 * Synth.RATE) * 2)
	expect_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED)


func test_wrap_tail_folds_ringing_notes_onto_the_start() -> void:
	var samples := PackedFloat32Array([1.0, 2.0, 3.0, 0.5, 0.25])
	expect_eq(Synth.wrap_tail(samples, 3), PackedFloat32Array([1.5, 2.25, 3.0]))


func test_a_looping_stream_loops_over_every_sample() -> void:
	var stream := Synth.to_wav(PackedFloat32Array([0.0, 0.5, -0.5, 0.0]), true)
	expect_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	expect_eq(stream.loop_end, 4)


func test_pitch_is_equal_tempered() -> void:
	expect_true(is_equal_approx(Synth.pitch(69), 440.0))
	expect_true(is_equal_approx(Synth.pitch(81), 880.0))
