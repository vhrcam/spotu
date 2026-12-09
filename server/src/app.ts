import { Hono } from 'hono'
import api from './api'
import auth from './auth'
import { ready } from './db'
import dev from './dev'
import web from './web'

const app = new Hono()

app.use(async (_c, next) => {
  await ready
  await next()
})

app.route('/api', api)
app.route('/auth', auth)
app.route('/', web)

if (process.env.DEV === '1') app.route('/dev', dev)

app.notFound(c => c.json({ error: 'Not found' }, 404))

app.onError((err, c) => {
  console.error(err)
  return c.json({ error: 'Something went wrong' }, 500)
})

export default app
