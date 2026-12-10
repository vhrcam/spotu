import { db, type User } from './db.js'
import { demoPerson } from './demo.js'
import { playbackPerson, type Person } from './person.js'
import { refreshTokens, SpotifyError, spotifyGet } from './spotify.js'
import { baseUrl } from './util.js'

export const meJson = (u: User) => ({
  id: u.id,
  name: u.name,
  image: u.image,
  sharing: !!u.sharing,
  invite: u.invite,
  inviteUrl: `${baseUrl()}/join/${u.invite}`,
  needsReconnect: !!u.needs_reconnect,
})

const base = (u: User) => ({ id: u.id, name: u.name, image: u.image })

const idle = (u: User): Person => ({
  ...base(u),
  state: 'idle',
  track: u.last_track ? JSON.parse(u.last_track) : null,
  lastSeenAt: u.last_seen_at,
})

const off = (u: User): Person => ({ ...base(u), state: 'off', track: null, lastSeenAt: null })

async function accessToken(u: User, force = false) {
  if (!force && u.access_token && (u.expires_at ?? 0) > Date.now() + 60000) return u.access_token
  try {
    const t = await refreshTokens(u.refresh_token!)
    await db.execute({
      sql: 'update users set access_token = ?, refresh_token = coalesce(?, refresh_token), expires_at = ? where id = ?',
      args: [t.access_token, t.refresh_token ?? null, Date.now() + t.expires_in * 1000, u.id],
    })
    return t.access_token
  } catch (e) {
    if (!(e instanceof SpotifyError && e.code === 'invalid_grant')) throw e
    await db.execute({ sql: 'update users set needs_reconnect = 1, access_token = null where id = ?', args: [u.id] })
    return null
  }
}

async function ask(token: string) {
  const at = Date.now()
  const player = await spotifyGet('/me/player', token)
  const queue = player?.is_playing && !player.device?.is_private_session ? await spotifyGet('/me/player/queue', token) : null
  return { at, player, queue }
}

async function playback(u: User) {
  const token = await accessToken(u)
  if (!token) return null
  try {
    return await ask(token)
  } catch (e) {
    if (!(e instanceof SpotifyError && e.status === 401)) throw e
    const fresh = await accessToken(u, true)
    return fresh ? ask(fresh) : null
  }
}

async function live(u: User): Promise<Person> {
  const last = u.last_track ? { track: JSON.parse(u.last_track), at: u.last_seen_at! } : null
  try {
    const p = await playback(u)
    if (!p) return off(u)
    const { person, seen } = playbackPerson(base(u), last, p.player, p.queue, p.at)
    if (seen) {
      await db.execute({
        sql: 'update users set last_track = ?, last_seen_at = ? where id = ?',
        args: [JSON.stringify(seen.track), seen.at, u.id],
      })
    }
    return person
  } catch (e) {
    console.error(e)
    return idle(u)
  }
}

const cache = new Map<string, { time: number; person: Promise<Person> }>()

export async function personFor(u: User, now: number): Promise<Person> {
  if (!u.sharing || u.needs_reconnect || (!u.demo && !u.refresh_token)) return off(u)
  if (u.demo) return demoPerson(base(u), JSON.parse(u.demo), now) ?? idle(u)
  const hit = cache.get(u.id)
  if (hit && now - hit.time < 15000) return hit.person
  const person = live(u)
  cache.set(u.id, { time: now, person })
  return person
}

const rank = { playing: 0, paused: 1, idle: 2, off: 3 }

export const sortPeople = (people: Person[]) =>
  people.sort((a, b) =>
    rank[a.state] - rank[b.state] ||
    (a.state === 'idle' ? (b.lastSeenAt ?? 0) - (a.lastSeenAt ?? 0) : 0) ||
    a.name.localeCompare(b.name))

export async function friendsOf(id: string) {
  const r = await db.execute({
    sql: 'select u.* from connections c join users u on u.id = c.friend_id where c.user_id = ?',
    args: [id],
  })
  return r.rows as unknown as User[]
}

export async function feed(me: User) {
  const now = Date.now()
  const people = await Promise.all((await friendsOf(me.id)).map(u => personFor(u, now)))
  return { serverTime: now, me: meJson(me), people: sortPeople(people) }
}
