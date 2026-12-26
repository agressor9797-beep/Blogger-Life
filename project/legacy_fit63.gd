extends RefCounted

static func mesh_for(id:String)->ArrayMesh:
 if "--bake-legacy63" in OS.get_cmdline_user_args():return null
 var path="res://data/fitted63/"+id+".res"
 if not ResourceLoader.exists(path):return null
 return ResourceLoader.load(path,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
