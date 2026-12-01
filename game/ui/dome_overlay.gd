extends ColorRect
## Keeps the dome shader in step with the dome radius.


func _process(_delta: float) -> void:
    var glass := material as ShaderMaterial
    glass.set_shader_parameter(&"radius", RunState.gs_stats.dome_radius)
    glass.set_shader_parameter(&"distortion", RunState.world_stats.dome_distortion)
