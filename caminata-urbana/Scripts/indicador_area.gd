class_name IndicadorArea
extends MeshInstance3D

func _init() -> void:
	# Un aro fino y plano
	var aro: TorusMesh = TorusMesh.new()
	aro.inner_radius = 0.94
	aro.outer_radius = 1.0
	mesh = aro
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func configurar(color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # sin luces: se ve siempre igual
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material_override = material

# El radio del aro es el radio del área
func actualizar_radio(radio: float) -> void:
	scale = Vector3(radio, 0.05, radio)
