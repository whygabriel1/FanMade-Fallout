class_name Inventory
extends Resource

## Contenedor lógico de ítems. Maneja pila, peso y ordenamiento.
## Emite `inventory_changed` cuando cualquier operación modifica el contenido.

signal inventory_changed
signal item_added(item: ItemData)
signal item_removed(item: ItemData)

# ─────────────────────────────────────────────────────────
#  Estado
# ─────────────────────────────────────────────────────────
var items: Array[ItemData] = []
var label: String          = "Inventario"  ## Nombre mostrado en la UI

# Ranuras de equipo (nil = vacío)
var slot_armor: ItemData   = null
var slot_item1: ItemData   = null
var slot_item2: ItemData   = null

# ─────────────────────────────────────────────────────────
#  Operaciones de ítems
# ─────────────────────────────────────────────────────────

## Agrega un ítem al inventario. Intenta apilar si es posible.
## Retorna true si se pudo agregar.
func add_item(item: ItemData) -> bool:
	if item == null or item.stack_size <= 0:
		return false

	# Intentar apilar en un slot existente compatible
	if item.max_stack > 1:
		for existing in items:
			if existing.id == item.id and existing.stack_size < existing.max_stack:
				var space   := existing.max_stack - existing.stack_size
				var to_add  := mini(item.stack_size, space)
				existing.stack_size += to_add
				item.stack_size     -= to_add
				if item.stack_size <= 0:
					inventory_changed.emit()
					item_added.emit(existing)
					return true

	# Agregar como nueva entrada
	items.append(item)
	inventory_changed.emit()
	item_added.emit(item)
	return true

## Remueve `qty` unidades del ítem. Elimina el ítem si llega a 0.
## Retorna true si tuvo éxito.
func remove_item(item: ItemData, qty: int = 1) -> bool:
	for i in range(items.size()):
		if items[i] == item:
			if items[i].stack_size > qty:
				items[i].stack_size -= qty
			else:
				items.remove_at(i)
			inventory_changed.emit()
			item_removed.emit(item)
			return true
	return false

## Transfiere un ítem (o parte de él) a otro inventario.
func transfer_to(other: Inventory, item: ItemData, qty: int = -1) -> bool:
	if qty == -1:
		qty = item.stack_size
	qty = mini(qty, item.stack_size)
	if qty <= 0:
		return false

	var clone := item.clone(qty)
	if other.add_item(clone):
		remove_item(item, qty)
		return true
	return false

## Transfiere TODOS los ítems a otro inventario.
func transfer_all_to(other: Inventory) -> void:
	var snapshot := items.duplicate()
	for item in snapshot:
		transfer_to(other, item, item.stack_size)

# ─────────────────────────────────────────────────────────
#  Equipar / Desequipar
# ─────────────────────────────────────────────────────────

## Equipa un ítem en la ranura correspondiente a su tipo.
## Devuelve el ítem desplazado (o null).
func equip(item: ItemData) -> ItemData:
	var prev: ItemData = null
	match item.item_type:
		ItemData.Type.ARMOR:
			prev       = slot_armor
			slot_armor = item
		_:
			if slot_item1 == null:
				slot_item1 = item
			elif slot_item2 == null:
				slot_item2 = item
			else:
				prev       = slot_item1
				slot_item1 = item

	remove_item(item)
	if prev != null:
		add_item(prev)
	inventory_changed.emit()
	return prev

## Desequipa una ranura y devuelve el ítem al inventario.
func unequip_slot(slot: String) -> void:
	var released: ItemData = null
	match slot:
		"armor":
			released   = slot_armor
			slot_armor = null
		"item1":
			released   = slot_item1
			slot_item1 = null
		"item2":
			released   = slot_item2
			slot_item2 = null
	if released != null:
		add_item(released)
	inventory_changed.emit()

# ─────────────────────────────────────────────────────────
#  Peso
# ─────────────────────────────────────────────────────────
func get_total_weight() -> float:
	var total := 0.0
	for item in items:
		total += item.get_total_weight()
	# Incluir equipo activo
	if slot_armor != null: total += slot_armor.get_total_weight()
	if slot_item1 != null: total += slot_item1.get_total_weight()
	if slot_item2 != null: total += slot_item2.get_total_weight()
	return total

# ─────────────────────────────────────────────────────────
#  Ordenamiento
# ─────────────────────────────────────────────────────────
func sort_by_name() -> void:
	items.sort_custom(func(a, b): return a.display_name.to_lower() < b.display_name.to_lower())
	inventory_changed.emit()

func sort_by_weight() -> void:
	items.sort_custom(func(a, b): return a.weight > b.weight)
	inventory_changed.emit()

func sort_by_type() -> void:
	items.sort_custom(func(a, b): return a.item_type < b.item_type)
	inventory_changed.emit()

## Auto-sort: agrupa por tipo, luego alfabético.
func auto_sort() -> void:
	items.sort_custom(func(a, b):
		if a.item_type != b.item_type:
			return a.item_type < b.item_type
		return a.display_name.to_lower() < b.display_name.to_lower()
	)
	inventory_changed.emit()

# ─────────────────────────────────────────────────────────
#  Consultas
# ─────────────────────────────────────────────────────────
func has_item(item_id: String) -> bool:
	for item in items:
		if item.id == item_id:
			return true
	return false

func get_item(item_id: String) -> ItemData:
	for item in items:
		if item.id == item_id:
			return item
	return null

func count_item(item_id: String) -> int:
	var total := 0
	for item in items:
		if item.id == item_id:
			total += item.stack_size
	return total

func is_empty() -> bool:
	return items.is_empty()

func clear() -> void:
	items.clear()
	slot_armor = null
	slot_item1 = null
	slot_item2 = null
	inventory_changed.emit()
