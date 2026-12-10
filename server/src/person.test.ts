import assert from 'node:assert/strict'
import { test } from 'node:test'
import { playbackPerson } from './person.js'

const base = { id: 'u_sam', name: 'Sam', image: null }
const at = 1_000_000

const song = (id: string, duration: number) => ({
  type: 'track',
  id,
  name: `Song ${id}`,
  artists: [{ name: 'A' }, { name: 'B' }],
  album: {
    name: 'Album',
    images: [
      { url: 'https://i/640', width: 640 },
      { url: 'https://i/300', width: 300 },
      { url: 'https://i/64', width: 64 },
    ],
  },
  external_urls: { spotify: `https://open.spotify.com/track/${id}` },
  duration_ms: duration,
})

const episode = { type: 'episode', id: 'ep', name: 'Episode', duration_ms: 3_600_000 }

const player = (extra: object) => ({
  device: { is_private_session: false },
  currently_playing_type: 'track',
  progress_ms: 60_000,
  is_playing: true,
  repeat_state: 'off',
  item: song('s1', 200_000),
  ...extra,
})

const last = { track: { id: 'old', name: 'Old', artists: 'C', album: 'X', art: null, url: 'u', duration: 1 }, at: 5 }

test('playing maps the track and predicts queue start times', () => {
  const queue = { queue: [song('s2', 100_000), song('s3', 150_000)] }
  const { person, seen } = playbackPerson(base, null, player({}), queue, at)
  assert.equal(person.state, 'playing')
  assert.deepEqual(person.track, {
    id: 's1', name: 'Song s1', artists: 'A, B', album: 'Album',
    art: 'https://i/300', url: 'https://open.spotify.com/track/s1', duration: 200_000,
  })
  assert.equal(person.progress, 60_000)
  assert.equal(person.at, at)
  assert.deepEqual(person.next?.map(n => [n.track.id, n.startsAt]), [['s2', at + 140_000], ['s3', at + 240_000]])
  assert.equal(seen?.track.id, 's1')
})

test('the queue stops at 5 songs and at the first non-song', () => {
  const many = { queue: Array.from({ length: 8 }, (_, i) => song(`q${i}`, 1000)) }
  assert.equal(playbackPerson(base, null, player({}), many, at).person.next?.length, 5)
  const withEpisode = { queue: [song('q1', 1000), episode, song('q2', 1000)] }
  assert.deepEqual(playbackPerson(base, null, player({}), withEpisode, at).person.next?.map(n => n.track.id), ['q1'])
})

test('repeating one song queues that song again', () => {
  const { person } = playbackPerson(base, null, player({ repeat_state: 'track' }), { queue: [song('s2', 1)] }, at)
  assert.deepEqual(person.next?.map(n => n.track.id), ['s1', 's1', 's1', 's1', 's1'])
  assert.equal(person.next?.[1].startsAt, at + 140_000 + 200_000)
})

test('paused has progress and no queue', () => {
  const { person, seen } = playbackPerson(base, last, player({ is_playing: false }), null, at)
  assert.equal(person.state, 'paused')
  assert.equal(person.progress, 60_000)
  assert.equal(person.next, undefined)
  assert.equal(seen?.track.id, 's1')
})

test('nothing playing shows the last seen song', () => {
  const { person, seen } = playbackPerson(base, last, null, null, at)
  assert.equal(person.state, 'idle')
  assert.equal(person.track?.id, 'old')
  assert.equal(person.lastSeenAt, 5)
  assert.equal(seen, null)
})

test('a Private Session is idle and never saved as last seen', () => {
  const { person, seen } = playbackPerson(base, last, player({ device: { is_private_session: true } }), null, at)
  assert.equal(person.state, 'idle')
  assert.equal(person.track?.id, 'old')
  assert.equal(seen, null)
})

test('podcasts and ads are idle', () => {
  const ad = player({ currently_playing_type: 'ad', item: null })
  assert.equal(playbackPerson(base, null, ad, null, at).person.state, 'idle')
  const podcast = player({ currently_playing_type: 'episode', item: episode })
  const { person, seen } = playbackPerson(base, null, podcast, null, at)
  assert.equal(person.state, 'idle')
  assert.equal(person.track, null)
  assert.equal(seen, null)
})
