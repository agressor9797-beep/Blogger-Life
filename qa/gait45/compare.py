from pathlib import Path
import json
import sys
def take(p):
 s=Path(p).read_text('utf-8')
 return json.loads(next(l[7:] for l in s.splitlines() if l.startswith('GAIT45 ')))
def text(x):
 return f"{x:.2f}"
def table(labels,docs):
 print('| Метрика | '+' | '.join(labels)+' |')
 print('|---|'+'---:|'*len(labels))
 def p(name,key):
  val=[key(j) for j in docs]
  print(f"| {name} | "+' | '.join(text(v) if isinstance(v,float) else str(v) for v in val)+" |")
 p('Всего последовательных кадров',lambda j:j['total_frames'])
 p('Число кадров переключения стопы/начала/прекращения MoCap',lambda j:j['support_switch']['ankle_mm']['n'])
 p('Максимальный сдвиг кости щиколотки за 1/60 с, мм',lambda j:j['worst_consecutive']['ankle_mm']['max'])
 p('Максимальный сдвиг щиколотки на стыках, мм',lambda j:j['support_switch']['ankle_mm']['max'])
 p('P95 сдвига щиколотки на стыках, мм',lambda j:j['support_switch']['ankle_mm']['p95'])
 p('Максимальное изменение угла колена за кадр, °',lambda j:j['worst_consecutive']['knee_deg']['max'])
 p('Максимальное изменение угла колена на стыке, °',lambda j:j['support_switch']['knee_deg']['max'])
 p('Максимальный сдвиг таза по вертикали за кадр, мм',lambda j:j['worst_consecutive']['pelvis_mm']['max'])
 p('Максимальный сдвиг кисти за кадр, мм',lambda j:j['worst_consecutive']['wrist_mm']['max'])
 p('Кадры с перекрещиванием стоп больше 20 мм',lambda j:j['crossed_over_by_20mm'])
 p('Кадры с пересечением пола больше 3 мм',lambda j:j['floor_penetration_gt_3mm'])
 p('Кадры завершения шага после остановки у стены',lambda j:j['wall_stationary_animated_frames'])
 p('P95 сдвига той же контактной точки на опоре, мм',lambda j:j['support_midphase_drift_mm'].get('p95','?'))
 cases=[('forward_launch','старт прямо'),('slow_walk','малая скорость'),('reverse_180','первая смена хода 180°'),('straight_door','дверь и прямой участок'),('turn_90_and_wall','поворот 90° и стена'),('reverse_from_wall','новый старт от стены'),('door_return_rotating_camera','обратный проём с одновременным обзором'),('approach_desk','подход к столу'),('desk_handoff','остановка у стола')]
 for c,cn in cases:
  p(f'Максимальный угол колена за кадр, {cn}',lambda j:j['case'].get(c,{}).get('knee',{}).get('max','—'))
if __name__=='__main__':
 pairs=[s.split('=',1) for s in sys.argv[1:]]
 table([p[0] for p in pairs],[take(p[1]) for p in pairs])
