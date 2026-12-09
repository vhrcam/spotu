import { Hono } from 'hono'
import { feed } from './feed'
import { requireUser, type Auth } from './sessions'

const api = new Hono<Auth>()

api.use(requireUser)

api.get('/feed', async c => c.json(await feed(c.get('user'))))

export default api
