class_name RngStreams
extends RefCounted
## RNG determinista por stream (F0 de la aplicación de KDR).
##
## Regla: la simulación nunca llama `randf()`/`randi()` global. Cada sistema que
## necesita azar recibe un stream propio derivado del seed de la run:
##   run   → director de oleadas, variantes, decisiones de simulación
##   loot  → drops, rarezas, niveles, afijos
##   ui    → cosmético (partículas, variantes de presentación); no debe alterar la run
##
## La derivación usa FNV-1a de 32 bits sobre "seed:stream", estable entre procesos y
## versiones de Godot (a diferencia de `hash()` global). Se mantiene el estado por
## stream para que consumir loot no desplace la secuencia del director.

const STREAM_NAMES: Array[String] = ["run", "loot", "ui"]
const SEED_MASK: int = 0x7FFFFFFF
const FNV_OFFSET: int = 0x811C9DC5
const FNV_PRIME: int = 0x01000193
const SEED_SALT: int = 0x9E3779B9
const UINT32_MASK: int = 0xFFFFFFFF

var run_seed: int = 0
var streams: Dictionary = {}


func _init(seed_value: int = 0) -> void:
	run_seed = seed_value & SEED_MASK
	streams.clear()


## Devuelve el RandomNumberGenerator del stream, creándolo de forma perezosa.
func stream(name: String) -> RandomNumberGenerator:
	if not streams.has(name):
		var generator: RandomNumberGenerator = RandomNumberGenerator.new()
		generator.seed = stream_seed(run_seed, name)
		streams[name] = generator
	return streams[name] as RandomNumberGenerator


## Reinicia todos los streams para un seed nuevo (no reutilizar generadores viejos).
func reset(seed_value: int) -> void:
	run_seed = seed_value & SEED_MASK
	streams.clear()


## Seed estable de un stream para un seed de run. Rango int positivo de 31 bits.
static func stream_seed(seed_value: int, name: String) -> int:
	var value: int = ((seed_value & SEED_MASK) ^ SEED_SALT) & UINT32_MASK
	for index: int in range(name.length()):
		value = ((value ^ name.unicode_at(index)) * FNV_PRIME) & UINT32_MASK
	return value & SEED_MASK


## Copia independiente con el mismo seed (para comparar dos simulaciones).
func duplicate_streams():
	var copy: Variant = get_script().new(run_seed)
	return copy
