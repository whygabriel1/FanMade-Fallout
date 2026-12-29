class_name LootTable
extends Resource

## Tabla de loot reutilizable.
## Crea un archivo .tres desde el editor (click derecho → New Resource → LootTable)
## y asígnalo al campo "Loot Table" de cualquier cofre en el Inspector.

@export var entries: Array[LootEntry] = []

# ─────────────────────────────────────────────────────────
#  API pública
# ─────────────────────────────────────────────────────────

## Genera la lista de ítems que caen en esta tirada.
## Cada entrada tira su probabilidad de forma independiente.
func generate() -> Array:
	var result: Array = []
	# Instancia dummy solo para poder llamar métodos estáticos por nombre
	var dummy := ItemData.new()

	for entry in entries:
		if entry.factory_method == "":
			continue
		# Tirada de azar
		if randf() > entry.chance:
			continue
		# Llamar al factory por nombre de método
		if not dummy.has_method(entry.factory_method):
			push_warning("LootTable: el método '%s' no existe en ItemData." % entry.factory_method)
			continue
		var item = dummy.call(entry.factory_method) as ItemData
		if item == null:
			push_warning("LootTable: '%s' no devolvió un ItemData válido." % entry.factory_method)
			continue
		# Aplicar cantidad (respetando el máximo apilable del ítem)
		item.stack_size = clampi(entry.qty, 1, item.max_stack)
		result.append(item)

	return result
