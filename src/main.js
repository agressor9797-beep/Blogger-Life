import { groups, portraits } from './face'
let region = 0
import { profiles } from './surfaces'
import { T, group, shadow, ring, flat, clamp, pi } from './mesh'
import { avatar, prepare, defaults, tones, eyes, hairs, colors } from './avatar'
import {
  createIcons,
  UserRound,
  ScanFace,
  Scissors,
  PersonStanding,
  Shirt,
  Settings2,
  Dices,
  Pencil,
  ArrowRight,
  RotateCcw,
  RotateCw,
  ZoomIn,
  ZoomOut,
  Glasses,
  Watch,
  Headphones,
  Link,
  CircleDot,
  Crown,
  CircleOff,
  Scan,
  Check,
} from 'lucide'
const icons = {
  UserRound,
  ScanFace,
  Scissors,
  PersonStanding,
  Shirt,
  Settings2,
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
  Glasses,
  Watch,
  Headphones,
  Link,
  CircleDot,
  Crown,
  CircleOff,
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
  const saved = JSON.parse(localStorage.getItem('look-v1') || '{}')
  if (saved.extra) {
    saved.phones = +(saved.extra === 1)
    saved.glasses = +(saved.extra === 2)
  }
  for (const k in a) if (typeof saved[k] === typeof a[k]) a[k] = saved[k]
} catch {}
const studio = group(scene)
studio.add(new T.HemisphereLight(0xfff7f2, 0xffe6e1, 0.55))
function light(parent, c, i, ...xyz) {
  let l = new T.DirectionalLight(c, i)
  parent.add(l)
  l.position.set(...xyz)
  return l
}
let keyLight = light(studio, 0xfff1e7, 0.89, -4.4, 4.2, 5.4)
keyLight.castShadow = true
const mobile = matchMedia('(pointer:coarse)').matches
let quality = mobile ? 'medium' : 'high'
try {
  const saved = localStorage.getItem('graphics-v1')
  if (Object.hasOwnProperty.call(profiles, saved)) quality = saved
} catch {}
function configure() {
  const { shadow } = profiles[quality]
  keyLight.shadow.map?.dispose()
  keyLight.shadow.map = null
  keyLight.shadow.mapSize.set(shadow, shadow)
  renderer.shadowMap.type =
    quality === 'low' ? T.PCFShadowMap : T.PCFSoftShadowMap
  keyLight.shadow.radius = 1.65
  keyLight.shadow.needsUpdate = true
  resize()
}

Object.assign(keyLight.shadow.camera, {
  left: -0.9,
  right: 0.9,
  bottom: -0.3,
  top: 2.4,
  near: 3,
  far: 10,
})
keyLight.shadow.bias = -0.00032
keyLight.shadow.normalBias = 0.0038
light(studio, 0xffe1cd, 1.1, 2.8, 3.9, -3.8)
light(studio, 0xd3e6ff, 0.32, 4, 1.2, 3)
shadow(studio, 0, 0, 0, 1.8, 0.94, 0.72)
shadow(studio, 0, 0, 0, 1.06, 0.51, 0.73)
const contactsAtFeet = [0, 1].map(() =>
  shadow(studio, 0, 0.002, 0, 0.245, 0.475, 0.94),
)
const sole = new T.Vector3()
const floor = new T.Mesh(
  new T.PlaneGeometry(3, 3),
  new T.ShadowMaterial({ opacity: 0.27, color: 0x101324, depthWrite: false }),
)
floor.rotation.x = -pi / 2
floor.receiveShadow = true
floor.material.onBeforeCompile = (shader) => {
  shader.vertexShader =
    'varying vec2 floorUV;\n' +
    shader.vertexShader.replace(
      '#include <begin_vertex>',
      '#include <begin_vertex>\n floorUV=position.xy;',
    )
  shader.fragmentShader =
    'varying vec2 floorUV;\n' +
    shader.fragmentShader.replace(
      'opacity * ( 1.0 - getShadowMask() )',
      'opacity*(1.-smoothstep(.19,.97,length(floorUV)))*(1.-getShadowMask())',
    )
}
studio.add(floor)
let halo = ring(studio, flat('#a1fbe4'), 0, -0.005, 0, 0.68, 0.004)
halo.rotation.x = -pi / 2

let generation = 0
function persist() {
  try {
    localStorage.setItem('look-v1', JSON.stringify(a))
    return true
  } catch {
    toast('Не удалось сохранить образ на устройстве')
    return false
  }
}
async function rebuild() {
  const id = ++generation
  const look = { ...a }
  canvas.dataset.ready = '0'
  try {
    const maps = await prepare(look, quality)
    if (id !== generation) return
    const next = avatar(look, maps)
    if (actor && actor.root !== next.root) actor.root.removeFromParent()
    actor = next
    if (!actor.root.parent) studio.add(actor.root)
    canvas.dataset.ready = '1'
  } catch (err) {
    console.error(err)
    toast('Не удалось загрузить образ')
    if (!actor) throw err
  }
}
function resize() {
  const scale = Math.min(
    quality === 'high'
      ? Math.max(1.35, devicePixelRatio || 1)
      : devicePixelRatio || 1,
    quality === 'low' ? 1 : quality === 'medium' ? 1.5 : 2,
    Math.sqrt(profiles[quality].pixels / (innerWidth * innerHeight)),
  )
  renderer.setPixelRatio(scale)
  renderer.setSize(innerWidth, innerHeight, false)
}
onresize = resize
configure()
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
  hatStyle: ['Бини', 'Панама'],
  cut: [
    'Пучок с косой',
    'Распущенные',
    'Короткая',
    'Хвост',
    'Без волос',
    'Афро',
    'Боб',
    'Каре',
    'Коса',
    'Ёжик',
    'Пробор',
    'Полубокс',
    'Взъерошенные',
    'Чёлка',
    'Прямое каре',
    'Волны',
  ],
  top: [
    'Свитер',
    'Футболка',
    'Худи',
    'Поло',
    'Рубашка',
    'Галстук',
    'Вязка',
    'Водолазка',
    'Кардиган',
    'Бохо',
  ],
  bottom: [
    'Карго',
    'Джинсы',
    'Шорты',
    'Шаровары',
    'Брюки',
    'Буткат',
    'С цепью',
    'Скинни',
    'Вышивка',
    'Палаццо',
  ],
  shoe: [
    'Кеды',
    'Ботинки',
    'Кроссовки',
    'Теннисные',
    'Оксфорды',
    'Дерби',
    'Классика',
    'Хайтопы',
  ],
  beard: ['Нет', 'Усы', 'Борода'],
  makeup: ['Нет', 'Персик', 'Ягоды'],
  tattoo: ['Нет', 'Ромб', 'Точки'],
  splitEyes: ['Одинаковые', 'Разные'],
  browMode: ['Как волосы', 'Свой цвет'],
  portraitMode: ['Исходное', 'Студийное'],
  fringe: ['Без прядей', 'С прядями'],
  midnight: ['Обычный', 'Полночь'],
  mood: ['Авто', 'Покой', 'Радость', 'Удивление'],
}
const accessories = {
  glasses: ['Очки', 'glasses'],
  watch: ['Часы', 'watch'],
  chain: ['Цепочка', 'link'],
  earrings: ['Серьги', 'circle-dot'],
  hat: ['Шапка', 'crown'],
  phones: ['Наушники', 'headphones'],
}
let style = 0,
  facePage = 0,
  viewPan = 0,
  viewTurn = turn,
  screenX = 0.285
function segments(k, names, val) {
  return (
    '<div class="segments">' +
    names
      .map((n, i) => btn(n, k + ':' + i, n, i === val ? 'on' : ''))
      .join('') +
    '</div>'
  )
}
function catalog(k) {
  const hair = k === 'cut'
  const items = opts[k]
    .map((n, i) => {
      const id = { cut: 0, top: 16, bottom: 26, shoe: 36 }[k] + i
      const picture =
        id === 4
          ? icon('circle-off')
          : '<span class="art" style="background-position:' +
            ((id % 8) * 100) / 7 +
            '% ' +
            Math.floor(id / 8) * 20 +
            '%"></span>'
      return btn(
        n,
        k + ':' + i,
        picture + (hair ? '' : '<span>' + n + '</span>'),
        i === a[k] && !(k === 'top' && a.midnight) ? 'on' : '',
      )
    })
    .join('')
  return (
    '<div class="catalog ' +
    (hair ? 'cuts' : k === 'shoe' ? 'shoes' : '') +
    '">' +
    items +
    '</div>'
  )
}
function extras() {
  return (
    '<div class="extras">' +
    Object.entries(accessories)
      .map(([k, [name, symbol]]) =>
        btn(name, k + ':' + (1 - a[k]), icon(symbol) + name, a[k] ? 'on' : ''),
      )
      .join('') +
    '</div>' +
    (a.hat ? segments('hatStyle', opts.hatStyle, a.hatStyle) : '')
  )
}
function focusPart() {
  const target =
    tab === 1
      ? [4.06, 0.02]
      : tab === 2
        ? [3.17, 0.019]
        : tab === 4
          ? [
              [1.32, -0.03],
              [1.68, -0.72],
              [2.65, -1.23],
              [1.37, -0.08],
            ][style]
          : [1, 0]
  zoom = target[0]
  pan = target[1]
  turn =
    Math.round(turn / (pi * 2)) * pi * 2 +
    (tab === 4 && style === 2 ? -0.68 : -0.13)
}
const palettes = {
  eye: eyes,
  secondEye: eyes,
  browColor: hairs,
  skin: tones,
  hair: hairs,
  tips: hairs,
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
      (key === 'eye' || key === 'secondEye' ? 'iris' : '') +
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
    ib('settings-2', 'Качество графики', 'graphics', 'dice graphics') +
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
    (!a.sex
      ? '<div class="segments">' +
        btn(
          'Примерить образ Полночь',
          'midnight:1',
          'Примерить «Полночь»',
          a.midnight ? 'on' : '',
        ) +
        '</div>'
      : '') +
    (!a.sex
      ? field(
          'Лицо',
          segments('portraitMode', opts.portraitMode, a.portraitMode),
        )
      : '') +
    slider('stylize', 'Стилизация') +
    palette('skin', 'Цвет кожи') +
    palette('eye', 'Цвет глаз')

  el.className = 'fields page' + tab
  const selected = portraits.findIndex((p) =>
    Object.keys(p).every((k) => p[k] === a[k]),
  )
  const picker = (id, label, items, index) =>
    '<select class="faceSelect" aria-label="' +
    label +
    '" id="' +
    id +
    '">' +
    items
      .map(
        (item, i) =>
          '<option value="' +
          i +
          '" ' +
          (index === i ? 'selected' : '') +
          '>' +
          item +
          '</option>',
      )
      .join('') +
    '</select>'
  const features =
    '<div class="faceTools">' +
    picker(
      'portrait',
      'Готовое лицо',
      [
        'Свой образ',
        ...portraits.map((_, i) => 'Лицо ' + (i + 1)),
        'Сбросить черты',
      ],
      selected + 1,
    ) +
    picker('region', 'Область лица', Object.keys(groups), region) +
    '</div>' +
    Object.entries(Object.values(groups)[region])
      .map(([k, row]) => slider(k, region ? row[0] : row))
      .join('')
  const choices = (k, title) => field(title, segments(k, opts[k], a[k]))
  const details =
    slider('freckles', 'Веснушки') +
    choices('splitEyes', 'Цвет глаз') +
    (a.splitEyes
      ? palette('eye', 'Справа на лице персонажа') +
        palette('secondEye', 'Слева на лице персонажа')
      : '') +
    choices('beard', 'Борода и усы') +
    choices('makeup', 'Макияж') +
    choices('tattoo', 'Татуировка под глазом') +
    choices('mood', 'Эмоция')
  el.innerHTML = [
    general,
    segments('facePage', ['Черты лица', 'Детали и эмоции'], facePage) +
      (facePage ? details : features),
    '<div class="row"><strong>' +
      opts.cut[a.cut] +
      '</strong><output>' +
      (a.cut === 4 ? '—' : (a.cut < 4 ? a.cut + 1 : a.cut) + ' / 15') +
      '</output></div>' +
      catalog('cut') +
      (!a.sex && a.cut === 1 ? choices('fringe', 'Передние пряди') : '') +
      palette('hair', 'Цвет волос') +
      (a.cut === 4 ? '' : slider('roots', 'Затемнение корней')) +
      (!a.sex && a.portraitMode && a.cut === 1
        ? (a.fringe && !a.hat && !a.phones
            ? slider('lockLength', 'Длина передних прядей') +
              slider('lockVolume', 'Объём прядей') +
              slider('lockDensity', 'Густота прядей')
            : '') +
          slider('ombre', 'Омбре') +
          palette('tips', 'Цвет кончиков')
        : '') +
      choices('browMode', 'Цвет бровей') +
      (a.browMode ? palette('browColor', 'Оттенок бровей') : ''),
    slider('height', 'Рост') +
      slider('weight', 'Вес') +
      slider('muscle', 'Мускулатура') +
      slider('shoulders', 'Ширина плеч') +
      slider('waist', 'Талия') +
      slider('hips', 'Бёдра'),
    segments('style', ['Верх', 'Низ', 'Обувь', 'Аксессуары'], style) +
      (style === 3 ? extras() : catalog(['top', 'bottom', 'shoe'][style])) +
      (style === 0
        ? (!a.sex ? choices('midnight', 'Верх') : '') +
          (a.midnight ? '' : palette('color', 'Цвет верха'))
        : style === 1
          ? palette('trousers', 'Цвет низа')
          : ''),
  ][tab]
  if ($('#name')) {
    $('#name').value = a.name
    $('#name').oninput = (e) => {
      a.name = e.target.value
      persist()
    }
  }
  if (el.querySelector('#portrait')) {
    el.querySelector('#portrait').onchange = (e) => {
      const preset =
        +e.target.value === portraits.length + 1
          ? Object.keys(portraits[0]).reduce((p, k) => {
              p[k] = defaults[k]
              return p
            }, {})
          : portraits[+e.target.value - 1]
      if (preset) {
        Object.assign(a, preset)
        persist()
        dirty = true
      }
      fields()
    }
    el.querySelector('#region').onchange = (e) => {
      region = +e.target.value
      fields()
      el.scrollTop = 0
    }
  }
  for (let f of el.querySelectorAll('input[type=range]')) {
    styleRange(f)
    f.oninput = () => {
      styleRange(f)
      f.previousElementSibling.lastElementChild.textContent = f.value
      a[f.dataset.key] = +f.value
      if (el.querySelector('#portrait')) el.querySelector('#portrait').value = 0
      persist()
      dirty = true
    }
  }
  refresh()
}
let dirty = false
let sampleStart = 0,
  frames = 0,
  fps = 0
function showGraphics() {
  $('.quality')?.remove()
  const card = document.createElement('section')
  card.className = 'quality'
  card.innerHTML =
    '<h2>Качество графики</h2>' +
    Object.entries(profiles)
      .map(([k, p], i) =>
        btn(
          p.label,
          'quality:' + k,
          '<strong>' +
            p.label +
            '</strong><span>' +
            [
              'Базовые текстуры',
              'Рельеф и мягкие тени',
              'Детальные текстуры и сглаживание',
            ][i] +
            ' · до ' +
            p.limit +
            ' кадр/с</span>',
          k === quality ? 'on' : '',
        ),
      )
      .join('') +
    '<div class="metrics"></div>' +
    btn('Готово', 'done', 'Готово', 'go')
  $('.panel').append(card)
  updateStats()
}
function updateStats() {
  const label = $('.metrics')
  if (label)
    label.textContent =
      canvas.width +
      ' × ' +
      canvas.height +
      '  ·  ' +
      (fps ? fps + ' кадр/с' : 'Измеряем частоту кадров…')
}

ui.onclick = (e) => {
  let b = e.target.closest('button')
  if (!b) return
  let [k, v] = b.dataset.do.split(':')
  if (k === 'graphics') {
    showGraphics()
    return
  }
  if (k === 'done') {
    $('.quality')?.remove()
    return
  }
  if (k === 'quality') {
    if (v === quality) return
    quality = v
    try {
      localStorage.setItem('graphics-v1', quality)
    } catch {
      toast('Не удалось сохранить качество')
    }
    frames = fps = sampleStart = 0
    configure()
    showGraphics()
    rebuild()
    return
  }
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
  if (['tab', 'style', 'facePage'].includes(k)) {
    if (k === 'tab') tab = +v
    if (k === 'style') style = +v
    if (k === 'facePage') facePage = +v
    focusPart()
    $('.fields').scrollTop = 0
    fields()
    return
  }
  if (k === 'midnight' && +v) {
    Object.assign(a, {
      midnight: 1,
      portraitMode: 1,
      fringe: 1,
      cut: 1,
      hair: 0,
      top: 1,
      bottom: 2,
      trousers: 4,
      shoe: 2,
      hat: 0,
      phones: 0,
      chain: 1,
      watch: 1,
      stylize: 95,
      makeup: 1,
      glasses: 0,
    })
  } else if (k === 'random') {
    for (let key in a)
      if (key !== 'name')
        a[key] = Math.floor(
          Math.random() *
            (opts[key]?.length ||
              palettes[key]?.length ||
              (key === 'sex' || key in accessories ? 2 : 101)),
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
  } else a[k] = +v
  if (a.sex || k === 'top' || k === 'random') a.midnight = 0
  if (k === 'phones' && a.phones) {
    a.hat = a.earrings = 0
  }
  if (a.hat || a.earrings) a.phones = 0
  if (k === 'random' && a.cut === 4) a.phones = 0
  persist()
  fields()
  rebuild()
}
let prev = performance.now(),
  prevFrame = prev
function loop(now) {
  let dt = clamp((now - prev) / 1000, 0, 0.12)
  prev = now
  time += dt
  if (now - prevFrame < 1000 / profiles[quality].limit - 1) {
    requestAnimationFrame(loop)
    return
  }
  dt = clamp((now - prevFrame) / 1000, 0, 0.12)
  prevFrame = now
  if (dirty) {
    rebuild()
    dirty = false
  }
  viewZoom += (zoom - viewZoom) * (1 - Math.exp(-dt * 12))
  const ease = 1 - Math.exp(-dt * 11)
  viewTurn += (turn - viewTurn) * ease
  viewPan += (pan - viewPan) * ease
  screenX +=
    ((mode === 'view' ? 0.48 : innerWidth / innerHeight > 1.5 ? 0.285 : 0.26) -
      screenX) *
    ease
  let y = clamp(
    (0.95 + 0.94 * (1 - 1 / viewZoom)) * actor.size + viewPan,
    0.969 / viewZoom,
    (a.hat ? 2.055 : 2.012) * actor.size - 0.84 / viewZoom,
  )
  if (zoom <= 1.1) pan = 0
  camera.position.set(0, y + 0.48 / viewZoom, 7)
  camera.lookAt(0, y, 0)
  frame(2.29 / viewZoom, screenX, 0.45)
  actor.root.rotation.y = viewTurn
  actor.pose(time, dt, viewTurn)
  for (let i = 0; i < 2; i++) {
    actor.feet[i].updateWorldMatrix(true, false)
    sole.set(0, -0.055, 0.052).applyMatrix4(actor.feet[i].matrixWorld)
    contactsAtFeet[i].position.set(sole.x, 0.002, sole.z)
    contactsAtFeet[i].rotation.z = viewTurn + (i ? -0.09 : 0.09)
  }
  renderer.render(scene, camera)
  if (!sampleStart) sampleStart = now
  else frames++
  if (now - sampleStart >= 1200) {
    fps = Math.round((1000 * frames) / (now - sampleStart))
    sampleStart = now
    frames = 0
    updateStats()
  }
  requestAnimationFrame(loop)
}
rebuild()
  .then(() => {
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
    focusPart()
    toast('Введите имя персонажа')
    return
  }
  if (!persist()) return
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
