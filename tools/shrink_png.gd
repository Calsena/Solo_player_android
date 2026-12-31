# FILE: shrink_png.gd
# PURPOSE: Paliitin sa 256 px ang mga icon PNG. Patakbuhin sa Godot: buksan sa Script editor, File > Run.
# VERSION: v1 | 2026-12-31 | bago
@tool
extends EditorScript

const FOLDERS := ["res://assets/items", "res://assets/status", "res://assets/skills", "res://assets/sites", "res://assets/mobs/icons"]
const MAX_SIDE := 256


func _run() -> void:
	var done := 0
	for folder: String in FOLDERS:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() != "png":
				continue
			var path := ProjectSettings.globalize_path(folder.path_join(file))
			var image := Image.load_from_file(path)
			if image == null:
				print("Hindi mabasa: ", file)
				continue
			var longest := maxi(image.get_width(), image.get_height())
			if longest <= MAX_SIDE:
				continue
			var ratio := float(MAX_SIDE) / longest
			image.resize(maxi(roundi(image.get_width() * ratio), 1), maxi(roundi(image.get_height() * ratio), 1), Image.INTERPOLATE_LANCZOS)
			if image.save_png(path) == OK:
				done += 1
			else:
				print("Hindi na-save: ", file)
	print("Pinaliit: ", done, " PNG")
	EditorInterface.get_resource_filesystem().scan()
