import { Hono } from 'hono'
import { db } from './db'
import { feed, meJson } from './feed'
import { requireUser, type Auth } from './sessions'

const api = new Hono<Auth>()

api.use(requireUser)

api.get('/feed', async c => c.json(await feed(c.get('user'))))

api.patch('/me', async c => {
  const { sharing } = await c.req.json<{ sharing?: unknown }>().catch(() => ({ sharing: undefined }))
  if (typeof sharing !== 'boolean') return c.json({ error: 'sharing must be true or false' }, 400)
  const r = await db.execute({ sql: 'update users set sharing = ? where id = ? returning *', args: [sharing ? 1 : 0, c.get('user').id] })
  return c.json({ me: meJson(r.rows[0] as any) })
})

export default api
