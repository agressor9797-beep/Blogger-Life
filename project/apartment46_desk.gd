extends "res://desk_set.gd"
# Keep the original mic, phone, ring and tabletop prints. Refold the same
# string-light geometry to the new studio window, not through the bedroom wall.
func lights_wire(a, b, n, drop, night):
	if a.x < -2.:
		super.lights_wire(Vector3(-.84,1.94,-1.96),Vector3(-.09,1.94,-1.96),16,.045,night)
		return
	a.x = remap(a.x,-2.87,.51,-1.23,.56)
	b.x = remap(b.x,-2.87,.51,-1.23,.56)
	super.lights_wire(a,b,n,drop*.77,night)
