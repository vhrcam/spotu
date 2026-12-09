export type Track = {
  id: string
  name: string
  artists: string
  album: string
  art: string | null
  url: string
  duration: number
}

export type Person = {
  id: string
  name: string
  image: string | null
  state: 'playing' | 'paused' | 'idle' | 'off'
  track: Track | null
  progress?: number
  at?: number
  lastSeenAt: number | null
  next?: { track: Track; startsAt: number }[]
}

type Image = { url: string; width?: number | null }

export function pickImage(images: Image[] | null | undefined, size = 300) {
  if (!images?.length) return null
  const fits = images.filter(i => (i.width ?? 0) >= size).sort((a, b) => a.width! - b.width!)
  return (fits[0] ?? images[0]).url
}

export function toTrack(item: any): Track | null {
  if (item?.type !== 'track') return null
  return {
    id: item.id ?? item.uri,
    name: item.name,
    artists: (item.artists ?? []).map((a: any) => a.name).join(', '),
    album: item.album?.name ?? '',
    art: pickImage(item.album?.images),
    url: item.external_urls?.spotify ?? `https://open.spotify.com/search/${encodeURIComponent(item.name)}`,
    duration: item.duration_ms,
  }
}

type Base = Pick<Person, 'id' | 'name' | 'image'>
type Seen = { track: Track; at: number } | null

export function playbackPerson(base: Base, last: Seen, player: any, queue: any, at: number): { person: Person; seen: Seen } {
  const track = player?.device?.is_private_session ? null : toTrack(player?.item)
  if (!track) {
    return { person: { ...base, state: 'idle', track: last?.track ?? null, lastSeenAt: last?.at ?? null }, seen: null }
  }
  const progress = player.progress_ms ?? 0
  const seen = { track, at }
  if (!player.is_playing) {
    return { person: { ...base, state: 'paused', track, progress, at, lastSeenAt: null }, seen }
  }
  const upcoming = player.repeat_state === 'track' ? Array(5).fill(player.item) : (queue?.queue ?? [])
  const next = []
  let startsAt = at - progress + track.duration
  for (const item of upcoming.slice(0, 5)) {
    const t = toTrack(item)
    if (!t) break
    next.push({ track: t, startsAt })
    startsAt += t.duration
  }
  return { person: { ...base, state: 'playing', track, progress, at, lastSeenAt: null, next }, seen }
}
