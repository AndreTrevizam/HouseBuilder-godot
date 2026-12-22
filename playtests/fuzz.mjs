// Regras do jogo para o godot-pilot: ele joga ações sorteadas e confere o que nunca pode quebrar.
//   godot-pilot fuzz rules=playtests/fuzz.mjs minutes=5 mode=browser
import fs from 'node:fs'
import { fileURLToPath } from 'node:url'

const PROJECT = fileURLToPath(new URL('..', import.meta.url))
const ITEMS = fs.readdirSync(`${PROJECT}/furniture/items`).map(file =>
  fs.readFileSync(`${PROJECT}/furniture/items/${file}`, 'utf8').match(/^name = "(.*)"/m)[1])
const HUD = '/root/Main/Interface/Hud'
const FLOOR = 0, RUG = 1, SURFACE = 2, WALL = 3, CEILING = 4, OPENING = 5
const ON_WALL = [WALL, OPENING]
const AUTOSAVE_MS = 900

const wait = ms => new Promise(resolve => setTimeout(resolve, ms))
let scale = 1
const at = ([x, y]) => ({ x: x * scale, y: y * scale })

async function read(session, node, property) {
  return (await session.inspect({ node, property })).value
}

async function observe(session) {
  const items = (await read(session, '/root/Room', 'layout.items')).map(({ data, ...item }) => ({
    ...item, name: data.name, attachment: data.attachment, size: data.size, top: data.top_size,
  }))
  const [x, z, width, depth] = (await read(session, '/root/Room', 'layout.area')).match(/-?[\d.]+/g).map(Number)
  const room = {
    items, area: { x, z, width, depth },
    ceiling: await read(session, '/root/Room', 'layout.ceiling_height'),
    floor: await read(session, '/root/Room', 'layout.floor_finish'),
    walls: await read(session, '/root/Room', 'layout.inner_finishes'),
  }
  return {
    room,
    drawn: Object.keys(await read(session, '/root/Main/RoomView', '_views')),
    isDragging: (await read(session, '/root/Room', '_before_drag')) !== null,
    isPhoto: await read(session, '/root/Main', '_is_photo_mode'),
    notice: (await read(session, `${HUD}/Toast`, 'visible')) ? await read(session, `${HUD}/Toast/Text`, 'text') : '',
  }
}

const same = (a, b) => JSON.stringify(a.room) === JSON.stringify(b.room)

async function openTab(session, name) {
  const tab = `${HUD}/Building/TopBar/Row/Tabs/${name}`
  if (!(await read(session, tab, 'button_pressed'))) await session.click({ node: tab })
}

const undo = session => session.key({ keys: ['ControlOrMeta', 'KeyZ'] })
const redo = session => session.key({ keys: ['ControlOrMeta', 'Shift', 'KeyZ'] })
const letGo = session => session.key({ keys: 'Escape' })
const inRoom = rng => [rng.between(330, 860), rng.between(180, 590)]

async function forgetNotice(session) {
  if (await read(session, `${HUD}/Toast`, 'visible')) await session.wait({ node: `${HUD}/Toast`, property: 'visible', equals: false })
}

// Guarda o que cada ação composta viu no meio do caminho, para as regras compararem.
let memory = {}
let knownErrors = 0

const actions = [
  {
    name: 'colocar', weight: 9,
    make: rng => ({ item: rng.pick(ITEMS), spot: inRoom(rng), turns: rng.integer(0, 3) }),
    async play(session, { item, spot, turns }) {
      await letGo(session)
      await openTab(session, 'CatalogTab')
      await session.reveal({ text: item })
      await session.click({ text: item })
      for (let i = 0; i < turns; i++) await session.key({ keys: 'r' })
      await forgetNotice(session)
      await session.click(at(spot))
      memory = { wasRefused: true }
      await letGo(session)
    },
  },
  {
    name: 'escolher e mexer', weight: 6,
    make: (rng, state) => state.room.items.length
      ? { spot: inRoom(rng), keys: rng.pick(['r', ['Shift', 'r'], 'Delete', ['ControlOrMeta', 'd']]) } : null,
    async play(session, { spot, keys }) {
      await letGo(session)
      await session.click(at(spot))
      await session.key({ keys })
    },
  },
  {
    name: 'arrastar item', weight: 6,
    make: (rng, state) => state.room.items.length ? { index: rng.integer(0, state.room.items.length - 1), to: inRoom(rng) } : null,
    async play(session, { index, to }) {
      await letGo(session)
      const items = (await session.look({ image: false })).items.filter(item => /Furniture\/[^/]*$/.test(item.node))
      const item = items[index % Math.max(1, items.length)]
      if (!item) return
      const from = [item.x, item.y - 6 * scale]
      const before = await observe(session)
      await session.click({ x: from[0], y: from[1] })
      if (!(await read(session, '/root/Builder', 'selected_id'))) return
      await session.drag({ from, to: Object.values(at(to)), steps: 5, ms: 60 })
      const after = await observe(session)
      if (same(before, after)) return
      await undo(session)
      memory = { before, undone: await observe(session) }
      await redo(session)
    },
  },
  {
    name: 'empurrar parede', weight: 3,
    make: rng => ({ wall: rng.pick(['Right', 'Front']), by: [rng.between(-160, 160), rng.between(-120, 120)] }),
    async play(session, { wall, by }) {
      await letGo(session)
      await openTab(session, 'RoomTab')
      const { items } = await session.look({ image: false })
      const handle = items.find(item => item.node.endsWith(`/${wall}Handle`))
      if (handle && handle.x < 890 * scale) await session.drag({ from: [handle.x, handle.y], by: by.map(value => value * scale), steps: 5, ms: 60 })
    },
  },
  {
    name: 'mudar teto', weight: 2,
    make: rng => ({ by: rng.between(-150, 150) }),
    async play(session, { by }) {
      await openTab(session, 'RoomTab')
      const slider = `${HUD}/Building/Panel/Lines/Pages/Cômodo/Content/CeilingHeight`
      await session.reveal({ node: slider })
      await session.drag({ from: { node: slider }, by: [by * scale, 0], steps: 5, ms: 60 })
    },
  },
  {
    name: 'pintar', weight: 2,
    make: rng => ({ finish: rng.pick(['Sálvia', 'Terracota', 'Bolinhas', 'Lavanda']) }),
    async play(session, { finish }) {
      await openTab(session, 'RoomTab')
      await session.reveal({ text: finish, index: 0 })
      await session.click({ text: finish, index: 0 })
    },
  },
  {
    name: 'desfazer e refazer', weight: 3,
    async play(session) {
      const before = await observe(session)
      if (await read(session, `${HUD}/Building/TopBar/Row/Undo`, 'disabled')) return
      await undo(session)
      await redo(session)
      memory = { before, returned: await observe(session) }
    },
  },
  { name: 'só desfazer', weight: 1, play: undo },
  {
    name: 'mudar ambiente', weight: 2,
    make: rng => ({ moment: rng.pick(['Manhã', 'Meio-dia', 'Pôr do sol', 'Noite']), weather: rng.pick(['Limpo', 'Nublado', 'Chuva', 'Tempestade', 'Neve', 'Neblina']) }),
    async play(session, { moment, weather }) {
      await openTab(session, 'AmbienceTab')
      await session.click({ text: moment })
      await session.click({ text: weather })
    },
  },
  {
    name: 'andar por dentro', weight: 2,
    make: rng => ({ keys: Array.from({ length: 3 }, () => rng.pick(['w', 'a', 's', 'd', ['w', 'a'], ['s', 'd']])) }),
    async play(session, { keys }) {
      await session.click({ node: `${HUD}/Building/TopBar/Row/Photo` })
      await session.click({ text: 'Interna' })
      memory = { path: [] }
      for (const pressed of keys) {
        await session.key({ keys: pressed, ms: 500 })
        memory.path.push(await read(session, '/root/Main/InsideCamera', 'position'))
      }
      await session.key({ keys: 'Escape' })
    },
  },
  {
    name: 'fechar e abrir', weight: 1,
    async play(session) {
      if (!session.game.reload) return
      const before = await observe(session)
      await wait(AUTOSAVE_MS)
      await session.reload()
      memory = { before, returned: await observe(session) }
    },
  },
]

function corners({ position: [x, z], rotation, size: [width, , depth] }) {
  const [cos, sin] = [Math.cos(rotation), Math.sin(rotation)]
  return [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([sideX, sideZ]) => {
    const [dx, dz] = [(sideX * width) / 2, (sideZ * depth) / 2]
    return [x + dx * cos + dz * sin, z - dx * sin + dz * cos]
  })
}

// Dois retângulos não se tocam se existe um lado que separa os dois.
function overlap(a, b, slack = 0.002) {
  const [first, second] = [corners(a), corners(b)]
  for (const angle of [a.rotation, a.rotation + Math.PI / 2, b.rotation, b.rotation + Math.PI / 2]) {
    const along = ([x, z]) => x * Math.cos(angle) - z * Math.sin(angle)
    const [one, two] = [first.map(along), second.map(along)]
    if (Math.min(Math.max(...one), Math.max(...two)) - Math.max(Math.min(...one), Math.min(...two)) < slack) return false
  }
  return true
}

const pairs = list => list.flatMap((a, i) => list.slice(i + 1).map(b => [a, b]))
const standing = room => room.items.filter(item => item.attachment === FLOOR)

const invariants = {
  'nada no piso se sobrepõe': ({ after }) => {
    const bad = pairs(standing(after.room)).find(([a, b]) => overlap(a, b))
    return bad && `${bad[0].name} e ${bad[1].name}`
  },
  'nada sai do cômodo': ({ after: { room } }) => {
    const { x, z, width, depth } = room.area
    const outside = room.items.filter(item => [FLOOR, RUG, CEILING].includes(item.attachment)).find(item =>
      corners(item).some(([cx, cz]) => cx < x + 0.07 || cz < z + 0.07 || cx > x + width - 0.07 || cz > z + depth - 0.07))
    const offWall = room.items.filter(item => ON_WALL.includes(item.attachment)).find(({ position: [offset, height], wall, size }) =>
      offset - size[0] / 2 < 0 || offset + size[0] / 2 > (wall % 2 ? depth : width) || height < -0.001 || height + size[1] > room.ceiling)
    return (outside ?? offWall)?.name
  },
  'nada é mais alto que o teto': ({ after: { room } }) => standing(room).find(item => item.size[1] > room.ceiling + 0.001)?.name,
  'todo item empilhado tem apoio': ({ after: { room } }) => room.items.filter(item => item.attachment === SURFACE).find(item => {
    const parent = room.items.find(other => other.id === item.parent_id)
    return !parent || Math.abs(item.position[0]) > parent.top[0] / 2 || Math.abs(item.position[1]) > parent.top[1] / 2
  })?.name,
  'nada na parede se sobrepõe': ({ after: { room } }) => {
    const bad = pairs(room.items.filter(item => ON_WALL.includes(item.attachment))).find(([a, b]) =>
      a.wall === b.wall && Math.abs(a.position[0] - b.position[0]) < (a.size[0] + b.size[0]) / 2 - 0.002 &&
      a.position[1] < b.position[1] + b.size[1] - 0.002 && b.position[1] < a.position[1] + a.size[1] - 0.002)
    return bad && `${bad[0].name} e ${bad[1].name}`
  },
  'a tela mostra os mesmos itens': ({ after }) => {
    const [saved, drawn] = [after.room.items.map(item => item.id).sort(), [...after.drawn].sort()]
    return String(saved) !== String(drawn) && `${saved.length} no cômodo, ${drawn.length} na tela`
  },
  'toda recusa avisa o motivo': ({ before, after, action }) =>
    action === 'colocar' && memory.wasRefused && same(before, after) && !after.notice && 'nada mudou e nenhum aviso apareceu',
  'desfazer e refazer voltam ao mesmo cômodo': ({ action }) =>
    ['desfazer e refazer', 'fechar e abrir'].includes(action) && memory.returned && !same(memory.before, memory.returned) && action,
  'um arrasto é um passo só': ({ action }) =>
    action === 'arrastar item' && memory.undone && !same(memory.before, memory.undone) && 'desfazer não voltou ao começo do arrasto',
  'nenhum arrasto fica preso': ({ after }) => after.isDragging && 'o arrasto continua depois de soltar',
  'quem anda não atravessa nada': ({ after: { room, isPhoto }, action }) => {
    if (isPhoto) return 'o modo foto não fechou'
    if (action !== 'andar por dentro') return
    const { x, z, width, depth } = room.area
    for (const [px, , pz] of memory.path) {
      if (px < x + 0.3 || pz < z + 0.3 || px > x + width - 0.3 || pz > z + depth - 0.3) return `parede em ${px}, ${pz}`
      const body = { position: [px, pz], rotation: 0, size: [0.3, 0, 0.3] }
      const hit = standing(room).find(item => item.size[1] >= 0.5 && overlap(item, body))
      if (hit) return `${hit.name} em ${px}, ${pz}`
    }
  },
  'nenhum erro no registro': ({ session }) => session.errors()[knownErrors],
}

for (const action of actions) {
  const { play } = action
  action.play = async (session, args) => {
    memory = {}
    await play(session, args)
  }
}

export default {
  open: { project: PROJECT },
  async reset(session) {
    scale = (await session.look({ image: false })).window[0] / 1280
    for (let i = 0; i < 3; i++) await letGo(session)
    knownErrors = session.errors().length
    await openTab(session, 'SavesTab')
    await session.click({ text: 'Novo cantinho' })
    return observe(session)
  },
  observe,
  actions,
  invariants,
}
