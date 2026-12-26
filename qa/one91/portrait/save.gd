extends SceneTree
func _initialize():
 var pixels=FileAccess.get_file_as_bytes(OS.get_environment("OUT")+"/proximity.raw")
 var texture=ImageTexture.create_from_image(Image.create_from_data(256,pixels.size()/1024,false,Image.FORMAT_RGBA8,pixels))
 quit(ResourceSaver.save(texture,"res://data/studio/wardrobe91.res",ResourceSaver.FLAG_COMPRESS))
