class_name SecureRandom
extends RandomProvider
## Dice rolls from the operating system's cryptographic random source, with
## rejection sampling so every value is exactly as likely as every other.

var _crypto := Crypto.new()


func next_int(min_inclusive: int, max_inclusive: int) -> int:
	var span := max_inclusive - min_inclusive + 1
	# Largest multiple of span below 2^32; values above it would bias the result.
	var limit := (4294967296 / span) * span
	while true:
		var bytes := _crypto.generate_random_bytes(4)
		var value := bytes.decode_u32(0)
		if value < limit:
			return min_inclusive + value % span
	return min_inclusive
