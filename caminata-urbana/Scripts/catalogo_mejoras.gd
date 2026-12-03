class_name CatalogoMejoras
extends Resource

@export var mejoras: Array[Mejora] = []

# Probabilidad relativa de cada rareza (no hace falta que sumen 100)
@export var peso_especial: float = 60.0
@export var peso_epico: float = 30.0
@export var peso_legendario: float = 10.0

func peso_de(rareza: Mejora.Rareza) -> float:
	match rareza:
		Mejora.Rareza.EPICO:
			return peso_epico
		Mejora.Rareza.LEGENDARIO:
			return peso_legendario
		_:
			return peso_especial
