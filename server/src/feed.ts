import { db, type User } from './db'
import { demoPerson } from './demo'
import type { Person } from './person'
import { baseUrl } from './util'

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

export async function personFor(u: User, now: number): Promise<Person> {
  if (!u.sharing || u.needs_reconnect || (!u.demo && !u.refresh_token)) {
    return { ...base(u), state: 'off', track: null, lastSeenAt: null }
  }
  if (u.demo) return demoPerson(base(u), JSON.parse(u.demo), now) ?? idle(u)
  return idle(u)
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
