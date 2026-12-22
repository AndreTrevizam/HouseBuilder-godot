class_name Card
extends Button
## Um cartão com figura e nome, usado para itens, acabamentos e climas.

const BLANK := preload("res://ui/icons/white.svg")


func set_content(caption: String, picture: Texture2D, tint := Color.WHITE) -> void:
	$Content/Caption.text = caption
	$Content/Frame/Picture.texture = picture if picture else BLANK
	$Content/Frame/Picture.modulate = tint


func show_finish(finish: SurfaceFinish) -> void:
	set_content(finish.name, finish.material.albedo_texture, finish.material.albedo_color)
	$Content/Frame/Picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
