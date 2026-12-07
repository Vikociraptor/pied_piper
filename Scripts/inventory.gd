extends Node
## Autoload "Inventory": the metal the player has picked up.
## Lives for as long as the game is running; it isn't written to disk.

signal changed(metal: MetalType, total: int)

var _counts: Dictionary = {}   # metal id -> int
var _metals: Dictionary = {}   # metal id -> MetalType, for listing what's been found

func add(metal: MetalType, amount := 1) -> void:
	_metals[metal.id] = metal
	_counts[metal.id] = count(metal) + amount
	changed.emit(metal, _counts[metal.id])

## Takes `amount` away if there's enough. Returns false (and takes nothing) if not.
func spend(metal: MetalType, amount: int) -> bool:
	if count(metal) < amount:
		return false
	_counts[metal.id] -= amount
	changed.emit(metal, _counts[metal.id])
	return true

func count(metal: MetalType) -> int:
	return _counts.get(metal.id, 0)

## True once any of this metal has ever been picked up, even if it's been spent since.
func has_found(metal: MetalType) -> bool:
	return _metals.has(metal.id)

## Every metal picked up so far, in the order it was first found.
func found_metals() -> Array[MetalType]:
	var list: Array[MetalType] = []
	list.assign(_metals.values())
	return list
