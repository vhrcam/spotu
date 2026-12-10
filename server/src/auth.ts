import { Hono } from 'hono'
import { setCookie } from 'hono/cookie'
import { html } from 'hono/html'
import { db } from './db.js'
import { connect, userByInvite } from './friends.js'
import { page } from './page.js'
import { createSession } from './sessions.js'
import { authorizeUrl, exchangeCode, hasKeys, SpotifyError, spotifyGet } from './spotify.js'
import { pickImage } from './person.js'
import { baseUrl, newId, newInvite, newToken } from './util.js'
import { badInvite } from './web.js'

const tenMinutes = 10 * 60 * 1000

const auth = new Hono()

auth.get('/start', async c => {
  if (!hasKeys()) {
    return c.html(page('Not set up', html`<h1>spotu isn't set up yet</h1><p>The Spotify keys in server/.env are still blank.</p>`), 500)
  }
  const code = c.req.query('invite')
  const inviter = code ? await userByInvite(code) : null
  if (code && !inviter) return c.html(badInvite(), 404)
  if (!inviter && c.req.query('client') !== 'app') return c.json({ error: 'Unknown client' }, 400)
  const state = newToken()
  const now = Date.now()
  await db.batch([
    { sql: 'delete from auth_states where created_at < ?', args: [now - tenMinutes] },
    {
      sql: 'insert into auth_states (state, client, invite, created_at) values (?, ?, ?, ?)',
      args: [state, inviter ? 'web' : 'app', inviter?.invite ?? null, now],
    },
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

const webErrors: Record<string, string> = {
  not_registered: "Spotify hasn't approved this account for spotu yet. Ask the person who set up spotu to add your Spotify email in the Spotify developer dashboard.",
  denied: "Spotify wasn't connected. Open your invite link to try again.",
  failed: 'Something went wrong connecting Spotify. Open your invite link to try again.',
}

auth.get('/callback', async c => {
  const { code, state, error } = c.req.query()
  const r = state ? await db.execute({ sql: 'delete from auth_states where state = ? returning *', args: [state] }) : null
  const s = r?.rows[0]
  if (!s || Number(s.created_at) < Date.now() - tenMinutes) {
    return c.html(page('Link expired', html`<h1>This sign-in link expired</h1><p>Go back and try connecting Spotify again.</p>`), 400)
  }
  const invite = s.invite ? String(s.invite) : null
  const fail = (reason: string) => invite
    ? c.html(page("Couldn't connect", html`<h1>Couldn't connect Spotify</h1><p>${webErrors[reason]}</p>
        <a class="button quiet" href="/join/${invite}">Try again</a>`), 400)
    : c.redirect(`spotu://signed-in?error=${reason}`)
  if (error || !code) return fail('denied')
  let userId
  try {
    userId = await saveUser(code)
  } catch (e) {
    console.error(e)
    return fail(e instanceof SpotifyError && e.status === 403 ? 'not_registered' : 'failed')
  }
  const token = await createSession(userId)
  if (!invite) return c.redirect(`spotu://signed-in?token=${token}`)
  setCookie(c, 'spotu_session', token, {
    httpOnly: true,
    sameSite: 'Lax',
    secure: baseUrl().startsWith('https'),
    path: '/',
    maxAge: 365 * 24 * 60 * 60,
  })
  const inviter = await userByInvite(invite)
  if (inviter && inviter.id !== userId) await connect(inviter.id, userId)
  return c.redirect('/me')
})

export default auth
