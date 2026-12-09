import { Hono } from 'hono'
import { html } from 'hono/html'
import { userByInvite } from './friends'
import { page } from './page'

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

export default web
