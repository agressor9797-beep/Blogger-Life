extends RefCounted
## Simulated composition and capture only. No device input, media file or
## 3D camera move; a real effect on the existing timed job and its score.
const DAYLIGHT := preload("res://career/room_actions.gd")
const DEFAULT_FRAME := "waist"
const FRAME_NAMES := {"close":"Крупный план","waist":"По пояс","full":"В полный рост"}
const FRAME_HELP := {
 "close":"Удачный выбор для разговора, реакции и демонстрации деталей.",
 "waist":"Универсальная композиция. Съёмка идёт в обычном темпе.",
 "full":"Больше пространства и движений в кадре. Особенно подходит влогам, но подготовка камеры занимает чуть дольше."
}

static func tier(gear:Dictionary,id:String) -> int:
 return clampi(int(gear.get(id,0)),0,3)

static func unlocked(frame:String,gear:Dictionary) -> bool:
 return FRAME_NAMES.has(frame) and (frame!="full" or tier(gear,"tripod")>=1)

static func current(draft:Dictionary,gear:Dictionary) -> String:
 var frame:=str(draft.get("framing",DEFAULT_FRAME))
 return frame if unlocked(frame,gear) else DEFAULT_FRAME

static func duration_multiplier(frame:String) -> float:
 return 1.14 if frame=="full" else 1.0

static func evaluate(topic:String,frame:String,minute:int,gear:Dictionary) -> Dictionary:
 var weights:=DAYLIGHT.clock_weights(minute)
 # Use the same exterior darkness as the apartment; sunrise/dusk do not flip
 # abruptly. Heavy sunset counts only faintly while natural sunlight remains.
 var low_light:=clampf(weights.z+weights.y*.26*(1.-weights.z),0.0,1.0)
 var mic:=tier(gear,"mic")
 var lamp:=tier(gear,"light")
 var camera:=tier(gear,"camera")
 var general:float=8.*(camera*.41+mic*.34+lamp*.25)
 var microphone:float=float(mic)*float({"talk":3.0,"react":2.4,"reviews":1.25}.get(topic,0.0))
 var illumination:=float(lamp)*4.5*low_light
 var darkness:=7.0*low_light
 var composition:=0.0
 if frame=="close":
  composition=float({"talk":3.5,"react":3.0,"reviews":2.0,"games":1.0,"vlog":0.0}.get(topic,0.0))
 elif frame=="full":
  composition=float({"talk":-2.0,"react":-1.0,"reviews":2.5,"games":1.0,"vlog":5.0}.get(topic,0.0))
 return {"framing":frame,"camera_tier":camera,"mic_tier":mic,"light_tier":lamp,"tripod_tier":tier(gear,"tripod"),
  "low_light":low_light,"equipment_bonus":general,"microphone_bonus":microphone,
  "lamp_bonus":illumination,"darkness":darkness,"framing_bonus":composition,
  "quality_delta":general+microphone+illumination-darkness+composition}
