import { T, group, shadow, ring, flat, clamp, pi } from './mesh'
import { avatar, load, defaults, tones, eyes, hairs, colors } from './avatar'
import {
  createIcons,
  UserRound,
  ScanFace,
  Scissors,
  PersonStanding,
  Shirt,
  Dices,
  Pencil,
  ArrowRight,
  RotateCcw,
  RotateCw,
  ZoomIn,
  ZoomOut,
  ChevronLeft,
  ChevronRight,
  Scan,
  Check,
} from 'lucide'
const icons = {
  UserRound,
  ScanFace,
  Scissors,
  PersonStanding,
  Shirt,
  Dices,
  Mars: [
    'svg',
    Dices[1],
    [
      ['circle', { cx: 9, cy: 15, r: 6 }],
      ['path', { d: 'M13 11L21 3M14 3H21V10' }],
    ],
  ],
  Venus: [
    'svg',
    Dices[1],
    [
      ['circle', { cx: 12, cy: 8, r: 6 }],
      ['path', { d: 'M12 14V22M8 18H16' }],
    ],
  ],
  Pencil,
  ArrowRight,
  RotateCcw,
  RotateCw,
  ZoomIn,
  ZoomOut,
  ChevronLeft,
  ChevronRight,
  Scan,
  Check,
}
const $ = (s) => document.querySelector(s),
  ui = $('#ui'),
  canvas = $('#view')
const renderer = new T.WebGLRenderer({
  canvas,
  alpha: true,
  antialias: true,
  powerPreference: 'high-performance',
})
renderer.shadowMap.enabled = true
renderer.shadowMap.type = T.PCFSoftShadowMap
const scene = new T.Scene(),
  camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.05, 60)
let actor,
  a = { ...defaults },
  tab = 0,
  turn = -0.23,
  zoom = 1,
  viewZoom = 1,
  mode = 'edit',
  time = 0
try {
  Object.assign(a, JSON.parse(localStorage.getItem('look-v1') || '{}'))
} catch {}
const studio = group(scene)
studio.add(new T.HemisphereLight(0xfffaff, 0xffd5e0, 0.6))
function light(parent, c, i, ...xyz) {
  let l = new T.DirectionalLight(c, i)
  parent.add(l)
  l.position.set(...xyz)
  return l
}
let keyLight = light(studio, 0xfff3e8, 0.83, -3, 4, 5)
keyLight.castShadow = true
keyLight.shadow.mapSize.set(1024, 1024)
Object.assign(keyLight.shadow.camera, {
  left: -1.6,
  right: 1.6,
  bottom: -0.3,
  top: 2.4,
  near: 3,
  far: 10,
})
keyLight.shadow.bias = -0.00032
keyLight.shadow.normalBias = 0.006
light(studio, 0xd3f9ff, 1.17, 2, 3, -3)
light(studio, 0xb5deff, 0.19, 5, 0, 2)
shadow(studio, 0, 0, 0, 1.8, 0.94, 0.72)
shadow(studio, 0, 0, 0, 1.06, 0.51, 0.73)
for (let s of [-1, 1]) shadow(studio, s * 0.22, 0.002, 0.054, 0.4, 0.45, 0.85)
let halo = ring(studio, flat('#a1fbe4'), 0, -0.005, 0, 0.68, 0.004)
halo.rotation.x = -pi / 2
function rebuild() {
  if (actor) actor.root.removeFromParent()
  actor = avatar(a)
  studio.add(actor.root)
}
function resize() {
  let scale = Math.min(
    Math.max(1.45, devicePixelRatio || 1),
    1.85,
    Math.sqrt(2350000 / (innerWidth * innerHeight)),
  )
  renderer.setPixelRatio(scale)
  renderer.setSize(innerWidth, innerHeight, false)
}
onresize = resize
resize()
function frame(h, x = 0.5, y = 0.5) {
  let w = (h * innerWidth) / innerHeight
  Object.assign(camera, {
    left: -x * w,
    right: (1 - x) * w,
    top: y * h,
    bottom: -(1 - y) * h,
  })
  camera.updateProjectionMatrix()
}
const icon = (i) => '<i data-lucide="' + i + '"></i>',
  btn = (label, action, content = '', cls = '') =>
    '<button aria-label="' +
    label +
    '" data-do="' +
    action +
    '" class="' +
    cls +
    '">' +
    content +
    '</button>'
const ib = (i, label, act, cls) => btn(label, act, icon(i), cls)
function controls() {
  return (
    '<div class="controls">' +
    ib('rotate-ccw', 'Повернуть влево', 'left') +
    ib('rotate-cw', 'Повернуть вправо', 'right') +
    '<span class="divider"></span>' +
    ib('zoom-out', 'Отдалить', 'out') +
    ib('zoom-in', 'Приблизить', 'in') +
    ib('scan', 'Сбросить камеру', 'reset', 'accent') +
    '</div>'
  )
}
function refresh() {
  createIcons({ icons })
}
let timeout
function toast(message) {
  let e = $('#toast')
  e.textContent = message
  e.style.opacity = 1
  clearTimeout(timeout)
  timeout = setTimeout(() => (e.style.opacity = 0), 1800)
}
const tabs = ['Общее', 'Лицо', 'Волосы', 'Тело', 'Стиль'],
  symbols = ['user-round', 'scan-face', 'scissors', 'person-standing', 'shirt']
const logo =
  '<div class="logo"><svg viewBox="0 0 60 60"><rect x="3" y="12" width="50" height="41" rx="13" fill="#65f4cd"/><path d="M22 23 Q22 20 25 22 L40 31 Q42 33 39 35 L25 44 Q22 45 22 42Z" fill="#17323f"/><path d="M44 6l2 -4M53 11l5 -4M56 19h4" stroke="white" stroke-width="3" stroke-linecap="round"/></svg>Blogger <b>Life</b></div>'
const opts = {
  cut: ['Пучок с косой', 'Распущенные', 'Короткая', 'Хвост', 'Без волос'],
  beard: ['Без бороды', 'Усы', 'Борода'],
  top: ['Свитер', 'Футболка', 'Худи'],
  bottom: ['Карго', 'Джинсы', 'Шорты'],
  shoe: ['Кеды', 'Ботинки', 'Кроссовки'],
  extra: ['Без аксессуаров', 'Наушники', 'Очки'],
}
const palettes = {
  eye: eyes,
  skin: tones,
  hair: hairs,
  color: colors,
  trousers: colors,
}
function field(name, html) {
  return (
    '<div class="field"><div class="label">' + name + '</div>' + html + '</div>'
  )
}
function palette(key, name) {
  return field(
    name,
    '<div class="colors ' +
      (key === 'eye' ? 'iris' : '') +
      '">' +
      palettes[key]
        .map((c, i) =>
          btn(
            name + ' ' + (i + 1),
            key + ':' + i,
            '',
            a[key] === i ? 'on' : '',
          ).replace('<button', '<button style="background-color:' + c + '"'),
        )
        .join('') +
      '</div>',
  )
}
function slider(key, title) {
  return field(
    title + '<output>' + a[key] + '</output>',
    '<input type="range" min="0" max="100" aria-label="' +
      title +
      '" data-key="' +
      key +
      '" value="' +
      a[key] +
      '">',
  )
}
function pick(key, name) {
  return field(
    name,
    '<div class="switch">' +
      ib('chevron-left', 'Назад · ' + name, key + ':-') +
      opts[key][a[key]] +
      ib('chevron-right', 'Далее · ' + name, key + ':+') +
      '</div>',
  )
}
function renderEdit() {
  const sparkle = [
    [11, 32, 1],
    [43, 24, 1.5],
    [46, 27, 0.56],
    [17, 68, 0.76],
    [41, 62, 0.9],
    [14, 42, 0.53],
  ]
    .map(
      ([x, y, r]) =>
        '<svg class="spark" style="left:' +
        x +
        '%;top:' +
        y +
        '%;transform:scale(' +
        r +
        ')" viewBox="0 0 20 20"><path d="M10 0Q11 9 20 10Q11 11 10 20Q9 11 0 10Q9 9 10 0"/></svg>',
    )
    .join('')
  ui.innerHTML =
    logo +
    sparkle +
    controls() +
    '<section class="panel"><header><h1>Создание персонажа</h1>' +
    ib('dices', 'Случайная внешность', 'random', 'dice') +
    '</header><nav></nav><div class="fields"></div>' +
    btn('Сохранить образ', 'start', 'Сохранить образ' + icon('check'), 'go') +
    '</section>'
  fields()
}
function styleRange(el) {
  el.style.background =
    'linear-gradient(to right,#65f4cd ' +
    el.value +
    '%,#425060 ' +
    el.value +
    '%)'
}
function fields() {
  $('nav').innerHTML = tabs
    .map((name, i) =>
      btn(name, 'tab:' + i, icon(symbols[i]) + name, i === tab ? 'on' : ''),
    )
    .join('')
  let el = $('.fields')
  let general =
    '<div class="field"><label for="name">Имя персонажа</label><input id="name" type="text" maxlength="18" placeholder="Введите имя" autocomplete="off">' +
    icon('pencil') +
    '</div>' +
    field(
      'Пол',
      '<div class="choices">' +
        ['Мужской', 'Женский']
          .map((name, i) =>
            btn(
              name,
              'sex:' + (1 - i),
              icon(i ? 'venus' : 'mars') + name,
              a.sex !== i ? 'on' : '',
            ),
          )
          .join('') +
        '</div>',
    ) +
    palette('skin', 'Цвет кожи') +
    palette('eye', 'Цвет глаз')
  el.innerHTML = [
    general,
    slider('face', 'Ширина лица') +
      slider('eyeSize', 'Размер глаз') +
      slider('nose', 'Размер носа') +
      slider('lips', 'Объём губ') +
      slider('chin', 'Подбородок'),
    pick('cut', 'Причёска') +
      palette('hair', 'Цвет волос') +
      pick('beard', 'Борода и усы'),
    slider('height', 'Рост') +
      slider('weight', 'Вес') +
      slider('muscle', 'Мускулатура'),
    pick('top', 'Верх') +
      palette('color', 'Цвет верха') +
      pick('bottom', 'Низ') +
      palette('trousers', 'Цвет низа') +
      pick('shoe', 'Обувь') +
      pick('extra', 'Аксессуары'),
  ][tab]
  if ($('#name')) {
    $('#name').value = a.name
    $('#name').oninput = (e) => (a.name = e.target.value)
  }
  for (let f of el.querySelectorAll('input[type=range]')) {
    styleRange(f)
    f.oninput = () => {
      styleRange(f)
      f.previousElementSibling.lastElementChild.textContent = f.value
      a[f.dataset.key] = +f.value
      dirty = true
    }
  }
  refresh()
}
let dirty = false
ui.onclick = (e) => {
  let b = e.target.closest('button')
  if (!b) return
  let [k, v] = b.dataset.do.split(':')
  if (k === 'left' || k === 'right') {
    turn += ((k === 'left' ? -1 : 1) * pi) / 4
    return
  }
  if (k === 'in' || k === 'out') {
    zoom = clamp(zoom * (k === 'in' ? 1.4 : 1 / 1.4), 0.84, 5.25)
    return
  }
  if (k === 'edit') {
    mode = 'edit'
    tab = 0
    pan = 0
    zoom = 1
    renderEdit()
    return
  }
  if (k === 'reset') {
    pan = 0
    zoom = 1
    turn = -0.23
    return
  }
  if (k === 'tab') {
    pan = 0
    tab = +v
    zoom = tab === 1 || tab === 2 ? 4.1 : 1
    turn = -0.13
    $('.fields').scrollTop = 0
    fields()
    return
  }
  if (k === 'random') {
    for (let key in a)
      if (key !== 'name')
        a[key] = Math.floor(
          Math.random() *
            (opts[key]?.length ||
              palettes[key]?.length ||
              (key === 'sex' ? 2 : 101)),
        )
    if (!a.sex) a.beard = 0
  } else if (k === 'sex') {
    if (a.sex === +v) return
    a.sex = +v
    a.cut = a.sex ? 2 : 1
    a.beard = 0
    if (['Алиса', 'Марк'].includes(a.name)) a.name = a.sex ? 'Марк' : 'Алиса'
  } else if (k === 'start') {
    start()
    return
  } else if (opts[k])
    a[k] = (a[k] + (v === '+' ? 1 : -1) + opts[k].length) % opts[k].length
  else a[k] = +v
  fields()
  rebuild()
}
let prev = performance.now()
function loop(now) {
  let dt = Math.min(0.12, (now - prev) / 1000)
  prev = now
  time += dt
  if (dirty) {
    rebuild()
    dirty = false
  }
  viewZoom += (zoom - viewZoom) * (1 - Math.exp(-dt * 12))
  let y = clamp(
    (0.95 + 0.94 * (1 - 1 / viewZoom)) * actor.size + pan,
    0.925 / viewZoom,
    1.98 * actor.size - 0.84 / viewZoom,
  )
  if (zoom <= 1.1) pan = 0
  camera.position.set(0, y + 0.48 / viewZoom, 7)
  camera.lookAt(0, y, 0)
  frame(
    2.29 / viewZoom,
    mode === 'view' ? 0.48 : innerWidth / innerHeight > 1.5 ? 0.285 : 0.26,
    0.45,
  )
  actor.root.rotation.y = turn
  actor.pose(time, dt, turn)
  renderer.render(scene, camera)
  requestAnimationFrame(loop)
}
Promise.all([load(0), load(1)])
  .then(() => {
    rebuild()
    renderEdit()
    requestAnimationFrame(loop)
  })
  .catch((e) => {
    console.error(e)
    toast('Не удалось загрузить модель')
  })

function start() {
  if (!a.name.trim()) {
    tab = 0
    fields()
    $('#name').focus()
    toast('Введите имя персонажа')
    return
  }
  try {
    localStorage.setItem('look-v1', JSON.stringify(a))
  } catch (e) {
    toast('Не удалось сохранить образ на устройстве')
    return
  }
  toast('Образ сохранён на устройстве')
  mode = 'view'
  zoom = 1
  pan = 0
  ui.innerHTML =
    logo +
    controls() +
    '<section class="summary"><h1></h1>' +
    btn(
      'Продолжить редактирование',
      'edit',
      icon('pencil') + 'Редактировать',
      'go',
    ) +
    '</section>'
  $('.summary h1').textContent = a.name
  refresh()
}
let pan = 0,
  contacts = new Map()
function spacing() {
  let [u, v] = Array.from(contacts.values())
  return v ? Math.hypot(u.clientX - v.clientX, u.clientY - v.clientY) : 0
}
canvas.onpointerdown = (e) => {
  canvas.setPointerCapture(e.pointerId)
  contacts.set(e.pointerId, e)
}
canvas.onpointermove = (e) => {
  let last = contacts.get(e.pointerId)
  if (!last) return
  let old = spacing()
  contacts.set(e.pointerId, e)
  if (contacts.size === 2 && old > 0)
    zoom = clamp((zoom * spacing()) / old, 0.84, 5.25)
  if (contacts.size === 1) {
    turn += ((e.clientX - last.clientX) * 5) / innerHeight
    if (zoom > 1.1)
      pan = clamp(
        pan + ((e.clientY - last.clientY) * 2.29) / (innerHeight * zoom),
        -1.6,
        0.12,
      )
  }
}
canvas.onpointerup =
  canvas.onlostpointercapture =
  canvas.onpointercancel =
    (e) => contacts.delete(e.pointerId)
canvas.onwheel = (e) => {
  zoom = clamp(zoom * Math.exp(-e.deltaY * 0.0015), 0.84, 5.25)
}
