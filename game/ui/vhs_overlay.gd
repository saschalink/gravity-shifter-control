extends ColorRect
## Keeps the tape shader in step with the wear; at 0 the overlay is hidden.


func _process(_delta: float) -> void:
    var wear: float = RunState.world_stats.vhs_strength
    visible = wear > 0.0
    if visible:
        (material as ShaderMaterial).set_shader_parameter(&"strength", wear)
