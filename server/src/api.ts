import { Hono } from 'hono'
import { db } from './db.js'
import { feed, meJson, personFor } from './feed.js'
import { connect, deleteUser, disconnect, userByInvite } from './friends.js'
import { endSession, requireUser, type Auth } from './sessions.js'

const api = new Hono<Auth>()

api.use(requireUser)

api.get('/feed', async c => c.json(await feed(c.get('user'))))

api.patch('/me', async c => {
  const { sharing } = await c.req.json<{ sharing?: unknown }>().catch(() => ({ sharing: undefined }))
  if (typeof sharing !== 'boolean') return c.json({ error: 'sharing must be true or false' }, 400)
  const r = await db.execute({ sql: 'update users set sharing = ? where id = ? returning *', args: [sharing ? 1 : 0, c.get('user').id] })
  return c.json({ me: meJson(r.rows[0] as any) })
})

api.post('/friends', async c => {
  const { code } = await c.req.json<{ code?: string }>().catch(() => ({ code: undefined }))
  const me = c.get('user')
  const friend = await userByInvite(code)
  if (!friend) return c.json({ error: "That invite code doesn't work" }, 400)
  if (friend.id === me.id) return c.json({ error: "That's your own invite code" }, 409)
  if (!(await connect(me.id, friend.id))) return c.json({ error: "You're already connected" }, 409)
  return c.json({ person: await personFor(friend, Date.now()) })
})

api.delete('/friends/:id', async c => {
  await disconnect(c.get('user').id, c.req.param('id'))
  return c.body(null, 204)
})

api.post('/signout', async c => {
  await endSession(c.get('token'))
  return c.body(null, 204)
})

api.delete('/me', async c => {
  await deleteUser(c.get('user').id)
  return c.body(null, 204)
})

export default api
