import { db } from './db.js'
import type { Person, Track } from './person.js'
import { createSession } from './sessions.js'
import { baseUrl, newInvite } from './util.js'

function track(n: number, name: string, artists: string, album: string, duration: number): Track {
  return {
    id: `demo${n}`,
    name,
    artists,
    album,
    art: `${baseUrl()}/dev/art/${n}.png`,
    url: `https://open.spotify.com/search/${encodeURIComponent(`${name} ${artists}`)}`,
    duration,
  }
}

export type Demo =
  | { mode: 'me' | 'idle' | 'off' }
  | { mode: 'playing'; start: number; tracks: Track[] }
  | { mode: 'paused'; track: Track; progress: number }

export async function seed() {
  const now = Date.now()
  const avatar = (n: number) => `${baseUrl()}/dev/art/${n}.png`
  const people: { id: string; name: string; image: string | null; sharing: number; demo: Demo; last?: Track; lastSeenAt?: number }[] = [
    { id: 'u_demo_me', name: 'tot', image: avatar(21), sharing: 1, demo: { mode: 'me' } },
    {
      id: 'u_demo_sam', name: 'Sam', image: avatar(22), sharing: 1,
      demo: {
        mode: 'playing',
        start: now - 61000,
        tracks: [
          track(1, 'Glass Harbor', 'Juniper Vale', 'Low Tide Radio', 152000),
          track(2, 'Northbound', 'Juniper Vale, Ola Marsh', 'Northbound', 198000),
          track(3, 'Paper Satellites', 'The Hollow Arcade', 'Static Bloom', 174000),
          track(4, 'Slow Fade Summer', 'Mira Kestrel', 'Afterlight', 213000),
        ],
      },
    },
    {
      id: 'u_demo_jordan', name: 'Jordan', image: avatar(23), sharing: 1,
      demo: { mode: 'paused', track: track(5, 'Copper Skies', 'Dune Parade', 'Mileage', 231000), progress: 95000 },
    },
    {
      id: 'u_demo_riley', name: 'Riley', image: avatar(24), sharing: 1, demo: { mode: 'idle' },
      last: track(6, 'Neon Orchard', 'Sable & Finch', 'Night Market', 187000), lastSeenAt: now - 20 * 60000,
    },
    { id: 'u_demo_alex', name: 'Alex', image: null, sharing: 0, demo: { mode: 'off' } },
  ]

  for (const p of people) {
    await db.execute({
      sql: `insert into users (id, name, image, sharing, invite, last_track, last_seen_at, demo, created_at)
            values (?, ?, ?, ?, ?, ?, ?, ?, ?)
            on conflict (id) do update set name = excluded.name, image = excluded.image, sharing = excluded.sharing,
              last_track = excluded.last_track, last_seen_at = excluded.last_seen_at, demo = excluded.demo`,
      args: [p.id, p.name, p.image, p.sharing, newInvite(), p.last ? JSON.stringify(p.last) : null, p.lastSeenAt ?? null, JSON.stringify(p.demo), now],
    })
  }

  for (const p of people.slice(1)) {
    await db.execute({
      sql: `insert or ignore into connections (user_id, friend_id, created_at) values (?, ?, ?), (?, ?, ?)`,
      args: ['u_demo_me', p.id, now, p.id, 'u_demo_me', now],
    })
  }

  return createSession('u_demo_me')
}

export function demoPerson(base: Pick<Person, 'id' | 'name' | 'image'>, demo: Demo, now: number): Person | null {
  if (demo.mode === 'paused') {
    return { ...base, state: 'paused', track: demo.track, progress: demo.progress, at: now, lastSeenAt: null }
  }
  if (demo.mode !== 'playing') return null
  const tracks = demo.tracks
  let i = 0
  let progress = (now - demo.start) % tracks.reduce((sum, t) => sum + t.duration, 0)
  while (progress >= tracks[i].duration) progress -= tracks[i++].duration
  const next = []
  let startsAt = now - progress + tracks[i].duration
  for (let k = 1; k < tracks.length; k++) {
    const t = tracks[(i + k) % tracks.length]
    next.push({ track: t, startsAt })
    startsAt += t.duration
  }
  return { ...base, state: 'playing', track: tracks[i], progress, at: now, lastSeenAt: null, next }
}
