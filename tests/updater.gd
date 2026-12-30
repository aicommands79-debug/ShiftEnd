extends SceneTree
const Update := preload("res://scripts/updater.gd")
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		errors += 1

func _run() -> void:
	check(Update.newer("1.10.0","1.9.9") and not Update.newer("1.3.0","1.3.1"),"numeric ordering")
	for invalid in ["1.3.1","1.4.0-beta","1.5","11../x","3.1.-5","01.7.0"]:
		check(not Update.newer(invalid,"1.3.1"), "reject " + invalid)
	var app := preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var u = app.updater
	for mobile in [true,false]:
		var file := "ShiftEnd-1.4.0-" + ("Android.apk" if mobile else "Windows-x64.exe")
		var asset := {"name":file,"browser_download_url": Update.DOWNLOADS+"v1.4.0/"+file,"digest":"sha256:"+"a".repeat(64),"size":123456789}
		var data := {"tag_name":"v1.4.0","draft":false,"prerelease":false,"assets":[asset]}
		u.android = mobile
		u.offer = Update.select_asset(data,"1.3.1",mobile)
		check(not u.offer.is_empty() and Update.select_asset(data,"1.3.1",not mobile).is_empty(),"platform selection")
		app.handle("updates")
		check(app.menu.page == "update" and u.request == null,"ask before download")
		if "--shots" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/update-"+str(mobile)+".png")
		app._back()
		check(app.menu.page == "home" and u.request == null,"defer")
		data.prerelease = true
		check(Update.select_asset(data,"1.3.1",mobile).is_empty(),"ignore prerelease")
		data.prerelease = false
		asset.browser_download_url = "https://example.com/game.exe"
		check(Update.select_asset(data,"1.3.1",mobile).is_empty(),"ignore other URLs")
	var path := ProjectSettings.globalize_path("user://check-install-%d" % OS.get_process_id())
	var source := path + ".part"
	var backup := path + ".bak"
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string("old")
	f.close()
	f = FileAccess.open(source,FileAccess.WRITE)
	f.store_string("new")
	f.close()
	check(not Update.install(path,source,backup,"invalid") and FileAccess.get_file_as_string(path)=="old","reject corrupt files")
	check(Update.install(path,source,backup,"new".sha256_text()) and FileAccess.get_file_as_string(path)=="new" and FileAccess.get_file_as_string(backup)=="old","replace and back up")
	for item in [source,backup,path]:
		if FileAccess.file_exists(item):
			DirAccess.remove_absolute(item)
	if "--online" in OS.get_cmdline_user_args():
		u.current = "0.0.0"
		u.offer = {}
		u.check(true)
		while u.request:
			await process_frame
		check(not u.offer.is_empty(),"GitHub release lookup")
		print(u.offer)
	quit(1 if errors else 0)
