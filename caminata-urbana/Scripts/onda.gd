class_name Onda
extends MeshInstance3D

const DURACION: float = 0.3

func _init() -> void:
	# Un aro fino y plano
	var aro: TorusMesh = TorusMesh.new()
	aro.inner_radius = 0.9
	aro.outer_radius = 1.0
	mesh = aro
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Hay que llamarla después de agregar la onda a la escena
func lanzar(radio: float, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # sin luces: se ve siempre igual
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material_override = material

	# Arranca chica y se expande hasta el radio del área, mientras se desvanece
	scale = Vector3(radio * 0.1, 0.05, radio * 0.1)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(radio, 0.05, radio), DURACION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, DURACION)
	tween.chain().tween_callback(queue_free)
