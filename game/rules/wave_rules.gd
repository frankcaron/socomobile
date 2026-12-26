class_name WaveRules
## Difficulty and payout curves. Waves count from 1. Tune the run here.

const MAX_ALIVE := 8
const INTERMISSION_SECONDS := 20.0
const FIRST_WAVE_DELAY := 4.0
const SPAWN_INTERVAL := 1.2


static func enemy_count(wave: int) -> int:
	return 4 + 2 * (wave - 1)


static func health_multiplier(wave: int) -> float:
	return 1.0 + 0.12 * (wave - 1)


static func clear_bonus(wave: int) -> int:
	return 100 + 50 * (wave - 1)
