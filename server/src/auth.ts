import { Hono } from 'hono'
import { html } from 'hono/html'
import { db } from './db'
import { page } from './page'
import { createSession } from './sessions'
import { authorizeUrl, exchangeCode, hasKeys, SpotifyError, spotifyGet } from './spotify'
import { pickImage } from './person'
import { newId, newInvite, newToken } from './util'

const tenMinutes = 10 * 60 * 1000

const auth = new Hono()

auth.get('/start', async c => {
  if (!hasKeys()) {
    return c.html(page('Not set up', html`<h1>spotu isn't set up yet</h1><p>The Spotify keys in server/.env are still blank.</p>`), 500)
  }
  if (c.req.query('client') !== 'app') return c.json({ error: 'Unknown client' }, 400)
  const state = newToken()
  const now = Date.now()
  await db.batch([
    { sql: 'delete from auth_states where created_at < ?', args: [now - tenMinutes] },
    { sql: 'insert into auth_states (state, client, created_at) values (?, ?, ?)', args: [state, 'app', now] },
  ], 'write')
  return c.redirect(authorizeUrl(state))
})

async function saveUser(code: string) {
  const tokens = await exchangeCode(code)
  const profile = await spotifyGet('/me', tokens.access_token)
  const r = await db.execute({
    sql: `insert into users (id, spotify_id, name, image, invite, access_token, refresh_token, expires_at, created_at)
          values (?, ?, ?, ?, ?, ?, ?, ?, ?)
          on conflict (spotify_id) do update set name = excluded.name, image = excluded.image,
            access_token = excluded.access_token, refresh_token = coalesce(excluded.refresh_token, users.refresh_token),
            expires_at = excluded.expires_at, needs_reconnect = 0
          returning id`,
    args: [
      newId(), profile.id, profile.display_name || profile.id, pickImage(profile.images), newInvite(),
      tokens.access_token, tokens.refresh_token ?? null, Date.now() + tokens.expires_in * 1000, Date.now(),
    ],
  })
  return String(r.rows[0].id)
}

auth.get('/callback', async c => {
  const { code, state, error } = c.req.query()
  const r = state ? await db.execute({ sql: 'delete from auth_states where state = ? returning *', args: [state] }) : null
  const s = r?.rows[0]
  if (!s || Number(s.created_at) < Date.now() - tenMinutes) {
    return c.html(page('Link expired', html`<h1>This sign-in link expired</h1><p>Go back and try connecting Spotify again.</p>`), 400)
  }
  const fail = (reason: string) => c.redirect(`spotu://signed-in?error=${reason}`)
  if (error || !code) return fail('denied')
  let userId
  try {
    userId = await saveUser(code)
  } catch (e) {
    console.error(e)
    return fail(e instanceof SpotifyError && e.status === 403 ? 'not_registered' : 'failed')
  }
  return c.redirect(`spotu://signed-in?token=${await createSession(userId)}`)
})

export default auth
