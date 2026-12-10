import { Hono, type Context } from 'hono'
import { deleteCookie, getCookie } from 'hono/cookie'
import { html } from 'hono/html'
import { db } from './db.js'
import { friendsOf } from './feed.js'
import { deleteUser, userByInvite } from './friends.js'
import { page } from './page.js'
import { cookieName, cookieOptions, userForToken } from './sessions.js'

const web = new Hono()

export const badInvite = () =>
  page('Invite not found', html`<h1>This invite link doesn't work</h1><p>Ask the person who sent it for a new one.</p>`)

web.get('/join/:code', async c => {
  const inviter = await userByInvite(c.req.param('code'))
  if (!inviter) return c.html(badInvite(), 404)
  return c.html(page('Join', html`
    <h1>${inviter.name} wants to see what you're playing on Spotify.</h1>
    <p>They'll see the song you're playing. Private Sessions never show, and you can turn sharing off anytime.</p>
    <a class="button" href="/auth/start?invite=${inviter.invite}">Connect Spotify</a>
    <p class="small"><a href="spotu://join/${inviter.invite}">Have the app? Open spotu</a></p>
  `))
})

const cookieUser = (c: Context) => userForToken(getCookie(c, cookieName))

web.get('/me', async c => {
  const me = await cookieUser(c)
  if (!me) return c.html(page('spotu', html`<h1>Open your invite link to connect.</h1>`))
  const friends = await friendsOf(me.id)
  return c.html(page('Your sharing', html`
    <h1>You're sharing with</h1>
    ${friends.length ? html`<ul>${friends.map(f => html`
      <li>${f.image ? html`<img src="${f.image}" alt="">` : html`<span class="dot"></span>`}${f.name}</li>`)}
    </ul>` : html`<p>No one yet.</p>`}
    ${me.needs_reconnect ? html`<p>Your Spotify connection stopped working. Open your invite link again to reconnect.</p>` : ''}
    ${me.sharing ? '' : html`<p>Sharing is paused. No one can see what you're playing.</p>`}
    <form method="post" action="/me/sharing">
      <button class="button${me.sharing ? ' quiet' : ''}">${me.sharing ? 'Pause sharing' : 'Turn sharing back on'}</button>
    </form>
    <form method="post" action="/me/delete" onsubmit="return confirm('Disconnect Spotify and delete your spotu account?')">
      <button class="button danger">Disconnect and delete</button>
    </form>
  `))
})

web.post('/me/sharing', async c => {
  const me = await cookieUser(c)
  if (me) await db.execute({ sql: 'update users set sharing = ? where id = ?', args: [me.sharing ? 0 : 1, me.id] })
  return c.redirect('/me', 303)
})

web.post('/me/delete', async c => {
  const me = await cookieUser(c)
  if (me) await deleteUser(me.id)
  deleteCookie(c, cookieName, cookieOptions())
  return c.html(page('Deleted', html`<h1>Your spotu account is deleted.</h1><p>Spotify is disconnected and no one can see what you play.</p>`))
})

export default web
