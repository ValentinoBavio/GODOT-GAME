class_name TarjetaInventario
extends PanelContainer

@onready var icono: TextureRect = $Caja/Icono
@onready var etiqueta_nombre: Label = $Caja/LabelNombre
@onready var etiqueta_desc: Label = $Caja/LabelDescripcion
@onready var bloqueo: Control = $Bloqueo

func mostrar(mejora: Mejora, desbloqueada: bool) -> void:
	icono.texture = mejora.icono
	etiqueta_nombre.text = mejora.nombre
	etiqueta_desc.text = mejora.descripcion
	bloqueo.visible = not desbloqueada   # las que nunca elegiste quedan tapadas
