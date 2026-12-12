class_name ComponenteInventario
extends Node

## Inventario de carga de recursos transportados por una unidad recolectora.

@export var capacidad_maxima: int = 10

var tipo_recurso_actual: int = -1
var cantidad_actual: int = 0


func esta_lleno() -> bool:
	return cantidad_actual >= capacidad_maxima


func esta_vacio() -> bool:
	return cantidad_actual <= 0


func espacio_disponible() -> int:
	return maxi(capacidad_maxima - cantidad_actual, 0)


func preparar_para_tipo(tipo_recurso: int) -> void:
	if tipo_recurso_actual != tipo_recurso:
		tipo_recurso_actual = tipo_recurso
		cantidad_actual = 0


func agregar(tipo_recurso: int, cantidad: int) -> int:
	if cantidad <= 0:
		return 0
	preparar_para_tipo(tipo_recurso)
	var espacio: int = espacio_disponible()
	var agregado: int = mini(cantidad, espacio)
	cantidad_actual += agregado
	return agregado


func vaciar() -> int:
	var entregado: int = cantidad_actual
	cantidad_actual = 0
	return entregado
