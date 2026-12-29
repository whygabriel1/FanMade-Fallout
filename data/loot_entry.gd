class_name LootEntry
extends Resource

## Una entrada de una LootTable.
## Define qué ítem puede caer, cuántos, y con qué probabilidad.

## Nombre de la función estática en ItemData.
## Ejemplos: "make_stimpak", "make_caps", "make_10mm_pistol", "make_ammo_10mm"
@export var factory_method: String = "make_stimpak"

## Cantidad del ítem (stack_size resultante). Ej: 40 balas, 3 stimpaks.
@export var qty: int = 1

## Probabilidad de que caiga este ítem.
## 1.0 = siempre cae | 0.5 = 50% | 0.1 = 10% | 0.0 = nunca
@export_range(0.0, 1.0, 0.01) var chance: float = 1.0
