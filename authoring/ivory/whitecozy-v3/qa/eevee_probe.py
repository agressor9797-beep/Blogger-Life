import os,bpy
sc=bpy.context.scene
sc.render.engine="CYCLES" if os.environ.get("WC3_ENGINE")=="CYCLES" else "CYCLES" if False else 'CYCLES' if False else 'BLENDER_EEVEE_NEXT'
sc.render.resolution_percentage=42;sc.eevee.taa_render_samples=16
sc.render.filepath=os.path.abspath('whitecozy-v3/qa/baseline-v2-eevee.png')
bpy.ops.render.render(write_still=True)
