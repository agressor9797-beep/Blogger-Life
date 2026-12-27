extends RefCounted
## All input is engine-drawn frame *intervals* in monotonic microseconds.
## 1% low = reciprocal of the arithmetic mean of the worst ceil(N/100)
## intervals. P99 is a separate nearest-rank duration; neither is min FPS.
static func summarize(samples_usec: PackedInt32Array) -> Dictionary:
	var sorted := PackedInt32Array()
	var elapsed := 0
	for us in samples_usec:
		if us > 0:
			sorted.append(us)
			elapsed += us
	var count := sorted.size()
	if count == 0:
		return {"sample_count": 0, "elapsed_sample_seconds": 0.0, "average_fps": null,
			"one_percent_low_fps": null, "p99_frame_ms": null, "median_frame_ms": null,
			"max_frame_ms": null, "tail_sample_count": 0, "one_percent_low_reliable": false}
	sorted.sort()
	var tail_count := maxi(1, ceili(float(count) * 0.01))
	var tail_usec := 0
	for i in range(count - tail_count, count):
		tail_usec += sorted[i]
	return {"sample_count": count, "elapsed_sample_seconds": float(elapsed) / 1000000.0,
		"average_fps": 1000000.0 * float(count) / float(elapsed),
		"one_percent_low_fps": 1000000.0 * float(tail_count) / float(tail_usec),
		"p99_frame_ms": float(sorted[clampi(ceili(float(count) * 0.99) - 1, 0, count - 1)]) / 1000.0,
		"median_frame_ms": (float(sorted[(count - 1) >> 1]) + float(sorted[count >> 1])) * 0.0005,
		"max_frame_ms": float(sorted[count - 1]) / 1000.0,
		"tail_sample_count": tail_count, "one_percent_low_reliable": count >= 100}
