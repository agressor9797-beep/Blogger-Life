# Provenance / regeneration
Source: the MakeHuman2 hm08 edition of punkduck's Tennis Set. Original OBJ headers identify **punkduck, CC BY 3.0** individually. The distribution README and .mhmat records are preserved. The project credits file accompanies exported resources (include filter *.txt).
Original archive: https://github.com/Makehuman-2/MH2_Asset_Repository_CC-By/releases/download/CC-by/hm08-PD_Tennis_Set_CC-by.zip
Original ZIP SHA-256: 6c82dd4d0db45bdce8f9d13161647285a82505030ee0723ad696a8300d506bfc
Upstream collection: https://github.com/Makehuman-2/MH2_Asset_Repository_CC-By
License: https://creativecommons.org/licenses/by/3.0/
This folder contains just the three selected items (not body, poses, footwear, etc.). Objects are independent authored meshes, not shells created by expanding One. Tennis dress skirt construction: fitted athletic A-line skirt, not a simulation of a pleated skirt.

## Reproduce textile data
Run python tools/court_sources/prepare.py (requires NumPy, Pillow, scipy). Main colour/trim modulation uses the original UV; subtle raised stitch rows follow contrast band edges; roughness/AO are derived, the original author supplied base and normal maps. Neutralized grayscale texture retains the original material values; independent dye and roughness/occlusion pack occupies one RGB map. Normal maps are normalized after resizing, not upscaled fabric photos. Original sources can be inspected independently of Blender / Godot. Sport top and visor derive from 1024-square textures; the dress uses 1536-square game textures downsampled from 2048.
