"""Build the optional, self-contained shader overlay for the released Windows 93 pack."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import sys
src=Path(sys.argv[1])
target=Path(sys.argv[2])
# A separate main pack keeps the original resources on disk unmodified.
p=src.joinpath('project.godot').read_text()
p=p.replace('[autoload]','[autoload]\nBase93="*res://base93.gd"')
boot='''extends Node
func _init():
 var pack=OS.get_executable_path().get_base_dir().path_join("BloggerLife.pck")
 if not FileAccess.file_exists(pack) or FileAccess.get_sha256(pack)!="92b2d71524dcd827562b7e137e9ac693fc6ce12d859af9e0c0fe8f70b791d432":
  OS.alert("Рядом с игрой нужен оригинальный BloggerLife.pck из выпуска №93 для Windows.", "Blogger Life Atelier")
  return
 if not ProjectSettings.load_resource_pack(pack,false):
  OS.alert("Не удалось открыть BloggerLife.pck", "Blogger Life Atelier")
  return
 print("Atelier 94: verified Windows 93 base")
'''
with ZipFile(target,'w',ZIP_DEFLATED) as z:
 z.writestr('project.godot',p)
 z.writestr('base93.gd',boot)
 for f in ['desktop92.gd','sewn_linen.gd','satin.gdshader','one.gdshader','cloth.gdshader','studio_hair.gdshader','graphics49.gd','diagnostics50.gd']:
  z.write(src/f,f)
