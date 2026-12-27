extends RefCounted

# Observe the same pointer as the orbit controls, without consuming its events.
const MOUSE := -2
const SLOP_SQ := 12. * 12.
var pointer := -1
var start := Vector2.ZERO
var since := 0

func cancel():
 pointer=-1

func begin(id:int,p:Vector2):
 pointer=id
 start=p
 since=Time.get_ticks_msec()

func moved(id:int,p:Vector2):
 if pointer==id and start.distance_squared_to(p)>SLOP_SQ:cancel()

func finish(id:int,p:Vector2)->bool:
 if pointer!=id:return false
 cancel()
 return Time.get_ticks_msec()-since<=350 and start.distance_squared_to(p)<=SLOP_SQ
