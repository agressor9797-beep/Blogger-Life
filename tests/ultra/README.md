№73 Ultra extra tests (Godot 4.5.1)
===================================
Run from the root of the candidate repository. BASE is the absolute path to the
unmodified source tree at commit 8ada47164c49c3b008ba9e072fb41a20ad2a743a.
Use the same CPU allocation for both sides. All timing below is synthetic, not
an Android FPS result. The driver uses the actual studio hair shader and all five
styles; compares 99,000 guide positions and the final uploaded 66-entry uniform.
Set GODOT to the Godot 4.5.1 executable. Keep XDG directories isolated if needed.

"$GODOT" --headless --path project -s "$PWD/tests/ultra/check_ultra_policy.gd"
"$GODOT" --headless --path project -s "$PWD/tests/ultra/bench_hair.gd" -- "$BASE/project/hair_motion.gd"
python3 tools/ultra/bake_contacts.py --check
