extends RefCounted
class_name WaterAmbience

static func make_loop(
	seed_value: int,
	filter_amount: float,
	swell_frequency: float,
	amplitude: float,
	duration: float = 2.5,
	sample_rate: int = 22050
) -> AudioStreamWAV:
	var sample_count := int(duration * float(sample_rate))
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var filtered_noise := 0.0
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var noise := rng.randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, noise, clampf(filter_amount, 0.01, 1.0))
		var swell := 0.78 + 0.22 * sin(TAU * swell_frequency * time)
		var low_rumble := sin(TAU * 37.0 * time) * 0.075 + sin(TAU * 61.0 * time) * 0.035
		samples[i] = clampf((filtered_noise * 0.72 + low_rumble) * swell * amplitude, -0.9, 0.9)

	# Fade both ends toward the same midpoint so the loop does not click.
	var fade_count := mini(512, int(sample_count / 8))
	if fade_count > 1:
		var midpoint := (samples[0] + samples[sample_count - 1]) * 0.5
		for i in range(fade_count):
			var blend := float(i) / float(fade_count - 1)
			samples[i] = lerpf(midpoint, samples[i], blend)
			var tail_index := sample_count - fade_count + i
			samples[tail_index] = lerpf(samples[tail_index], midpoint, blend)

	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var pcm := int(round(samples[i] * 32767.0))
		bytes[i * 2] = pcm & 0xff
		bytes[i * 2 + 1] = (pcm >> 8) & 0xff

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream


static func make_splash(seed_value: int, strength: float = 0.32, duration: float = 0.48, sample_rate: int = 22050) -> AudioStreamWAV:
	var sample_count := int(duration * float(sample_rate))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var filtered_noise := 0.0
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var envelope := exp(-time * 8.5)
		var noise := rng.randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, noise, 0.42)
		var splash_tone := sin(TAU * (92.0 - 48.0 * time) * time) * 0.18
		var ripple_tone := sin(TAU * 214.0 * time) * 0.07
		samples[i] = clampf((filtered_noise * 0.62 + splash_tone + ripple_tone) * envelope * strength, -0.9, 0.9)

	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var pcm := int(round(samples[i] * 32767.0))
		bytes[i * 2] = pcm & 0xff
		bytes[i * 2 + 1] = (pcm >> 8) & 0xff

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream
