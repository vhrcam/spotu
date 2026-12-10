import { baseUrl } from './util.js'

export class SpotifyError extends Error {
  constructor(public status: number, public code?: string) {
    super(`Spotify ${status}${code ? ` ${code}` : ''}`)
  }
}

export const hasKeys = () => !!(process.env.SPOTIFY_CLIENT_ID && process.env.SPOTIFY_CLIENT_SECRET)

const redirectUri = () => `${baseUrl()}/auth/callback`

export const authorizeUrl = (state: string) =>
  'https://accounts.spotify.com/authorize?' + new URLSearchParams({
    response_type: 'code',
    client_id: process.env.SPOTIFY_CLIENT_ID!,
    scope: 'user-read-playback-state user-read-currently-playing',
    redirect_uri: redirectUri(),
    state,
  })

type Tokens = { access_token: string; refresh_token?: string; expires_in: number }

async function tokenRequest(body: Record<string, string>): Promise<Tokens> {
  const key = Buffer.from(`${process.env.SPOTIFY_CLIENT_ID}:${process.env.SPOTIFY_CLIENT_SECRET}`).toString('base64')
  const res = await fetch('https://accounts.spotify.com/api/token', {
    method: 'POST',
    headers: { Authorization: `Basic ${key}`, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams(body),
  })
  const json = await res.json().catch(() => ({}))
  if (!res.ok) throw new SpotifyError(res.status, json.error)
  return json
}

export const exchangeCode = (code: string) =>
  tokenRequest({ grant_type: 'authorization_code', code, redirect_uri: redirectUri() })

export const refreshTokens = (refreshToken: string) =>
  tokenRequest({ grant_type: 'refresh_token', refresh_token: refreshToken })

export async function spotifyGet(path: string, accessToken: string) {
  const res = await fetch(`https://api.spotify.com/v1${path}`, { headers: { Authorization: `Bearer ${accessToken}` } })
  if (res.status === 204) return null
  if (!res.ok) throw new SpotifyError(res.status)
  const text = await res.text()
  return text ? JSON.parse(text) : null
}
