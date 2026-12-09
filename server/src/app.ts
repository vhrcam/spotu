import { Hono } from 'hono'
import { ready } from './db'

const app = new Hono()

app.use(async (_c, next) => {
  await ready
  await next()
})

app.notFound(c => c.json({ error: 'Not found' }, 404))

app.onError((err, c) => {
  console.error(err)
  return c.json({ error: 'Something went wrong' }, 500)
})

export default app
