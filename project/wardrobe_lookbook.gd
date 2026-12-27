extends RefCounted

var owner_ref: WeakRef
func setup(owner):
 owner_ref=weakref(owner)

func snapshot():
 var state:Dictionary=owner_ref.get_ref().state
 return {"aster_color":int(state.aster_color),"outfit":str(state.get("outfit","aster"))}

func apply_item(state,offer):
 var id:String=str(offer.get("id",""))
 if id not in ["aster","ivory"]:return false
 if id=="ivory" and not owner_ref.get_ref().stage.ivory.ready:return false
 state.outfit=id
 return true

func draw_starter(editor):
 var pane=editor.pane
 editor.label(pane,"Aster",26,134,540,49,32,editor.paper,true)
 editor.label(pane,"Спортивный топ и шорты   ·   Стартовый комплект",26,187,540,36,18,editor.muted)
 editor.label(pane,"Цвет комплекта",26,264,540,34,21,editor.paper,true)
 for i in 4:
  var x=26+276*(i%2)
  var y=318+86*floori(i/2.)
  var b=editor.button(pane,"      "+editor.stage.aster.NAMES[i],x,y,260,69,editor.state.aster_color==i,19)
  b.name="AsterShade"+str(i)
  for j in 3:
   var swatch=ColorRect.new()
   swatch.color=Color(editor.stage.aster.COLORS[i][j])
   swatch.mouse_filter=Control.MOUSE_FILTER_IGNORE
   editor.place(b,swatch,18+j*12,19,12,31)
  b.pressed.connect(editor.choose.bind("aster_color",i))
 editor.label(pane,"Изменить цвет можно и дома, у шкафа.",26,520,540,36,17,editor.muted)
