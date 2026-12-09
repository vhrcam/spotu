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
