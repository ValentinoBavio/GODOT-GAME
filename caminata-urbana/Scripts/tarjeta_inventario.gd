class_name TarjetaInventario
extends PanelContainer

@onready var icono: TextureRect = $Caja/Icono
@onready var etiqueta_nombre: Label = $Caja/LabelNombre
@onready var etiqueta_desc: Label = $Caja/LabelDescripcion
@onready var bloqueo: Control = $Bloqueo

func mostrar(mejora: Mejora, desbloqueada: bool) -> void:
	var color: Color = mejora.color_rareza()

	icono.texture = mejora.icono
	etiqueta_nombre.text = "%s\n%s" % [mejora.nombre, mejora.nombre_rareza()]
	etiqueta_nombre.add_theme_color_override("font_color", color)

	# Las bloqueadas explican cómo se consiguen
	etiqueta_desc.text = mejora.descripcion
	if not desbloqueada:
		etiqueta_desc.text += "\n\n" + mejora.texto_desbloqueo()
	bloqueo.visible = not desbloqueada   # las que nunca conseguiste quedan tapadas

	# Borde del color de la rareza
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0.0, 0.0, 0., 0.)
	estilo.border_color = color
	estilo.border_width_left = 2
	estilo.border_width_right = 2
	estilo.border_width_top = 2
	estilo.border_width_bottom = 10

	estilo.set_corner_radius_all(50)	
	
	add_theme_stylebox_override("panel", estilo)
