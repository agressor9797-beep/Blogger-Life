# Independent offline footwear QA
Run from source root, with a writable temporary empty Godot user profile:
```sh
mkdir -p /tmp/soletrace
TRACE_OUT=/tmp/soletrace XDG_DATA_HOME=$(mktemp -d) godot --headless --path project --script "$PWD/tools/qa_sole_geometry/trace.gd"
g++ -O3 -shared -fPIC tools/qa_sole_geometry/exact.cpp -o tools/qa_sole_geometry/exact.so
python3 tools/qa_sole_geometry/exact.py /tmp/soletrace
```
Python requires NumPy; use Godot 4.5.1 for the published check. Binary matrices
are 3x4 rows of animated global affine transforms times inverse bind pose. Each
footwear mode walks kitchen → bath → rug under Godot at 60 Hz. Sample every
third tick and include final stops. Audit every source vertex below ankle/low
shoe collar for actual visible mesh combination, its original skin weights plus
the released Stride binding correction. Ray intersections use barycentric tests on
upward-facing, low walkable original room triangles (not the generated IK atlas).
The check samples geometry: it does not prove the result for every possible pose
or Android framerate, nor test intersection with furniture.
