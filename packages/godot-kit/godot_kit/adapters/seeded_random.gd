class_name SeededRandom
extends RandomProvider
## Repeatable randomness from a seed, for build-time tools (the same seed makes
## the same puzzle bank). Not for anything a player could exploit: production
## play uses SecureRandom.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value


func next_int(min_inclusive: int, max_inclusive: int) -> int:
	if max_inclusive <= min_inclusive:
		return min_inclusive
	return _rng.randi_range(min_inclusive, max_inclusive)
