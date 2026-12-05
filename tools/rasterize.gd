extends SceneTree
func _init() -> void:
	for dir in ["res://assets/badges","res://assets/brand"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".svg"):
				var img=Image.new()
				var err=img.load_svg_from_string(FileAccess.get_file_as_string(dir+"/"+f))
				if err!=OK: quit(1);return
				img.convert(Image.FORMAT_RGB8)
				img.save_png(dir+"/"+f.replace(".svg",".png"))
	quit()
