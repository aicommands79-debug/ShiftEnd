extends SceneTree
## Generate runtime notices from the exact Godot version used for export.
func _initialize() -> void:
	var out := FileAccess.open("res://build/Windows/Godot-LICENSE.txt",FileAccess.WRITE)
	out.store_line("Godot Engine   /   https://godotengine.org")
	out.store_line(Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		out.store_line("\n"+str(component.name))
		for part: Dictionary in component.parts:
			out.store_line(str(part.copyright))
			out.store_line(str(part.license))
	var licenses := Engine.get_license_info()
	for id: String in licenses:
		out.store_line("\n"+id+"\n"+str(licenses[id]))
	out.close()
	quit()
